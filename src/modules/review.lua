-- Objects that no longer match a picker's ownership record: what changed, which choices apply, and applying them.
return {order=27,install=function(panel)
    -- Edit and Repair always rebuild these, so they cannot promise to leave a change alone.
    local rebuilt={Macro=true,Image=true,Layout=true}

    local function kindOf(address) return address:match('^%a+') end

    local function nameOf(snapshot)
        return xmlUnescape(snapshot:match('^%s*<[%a_]+[^>]-%sname="([^"]*)"') or '')
    end

    local function count(text,pattern)
        local _,total=text:gsub(pattern,'')
        return total
    end

    local function cues(snapshot)
        local found,order={},{}
        for index,body in snapshot:gmatch('<Cue%sindex="(%d+)"[^>]*>(.-)</Cue>') do
            local name=body:match('<CuePart[^>]-%sname="([^"]*)"')
            found[index]={body=body,label=name and xmlUnescape(name) or 'Cue '..index};order[#order+1]=index
        end
        return found,order
    end

    local function listed(title,names)
        local shown=table.concat(names,', ',1,math.min(#names,5))
        return title..': '..shown..(#names>5 and ' and '..(#names-5)..' more' or '')
    end

    local describe={}

    function describe.Macro(old,new)
        local details={}
        local function lines(snapshot)
            local result={}
            for text in snapshot:gmatch('<text>(.-)</text>') do result[#result+1]=text end
            return table.concat(result,'\n')
        end
        if lines(old)~=lines(new) then details[1]='Its commands were edited' end
        return details
    end

    function describe.Image(old,new)
        local function pixels(snapshot) return (snapshot:match('<Image>(.-)</Image>') or ''):gsub('%s+','') end
        return {pixels(old)~=pixels(new) and 'Its picture was replaced' or 'Its name or properties were changed'}
    end

    function describe.Layout(old,new)
        local before,after=count(old,'<LayoutCObject%s'),count(new,'<LayoutCObject%s')
        if before~=after then return {before..' buttons became '..after} end
        return {'Buttons or labels were moved or edited'}
    end

    function describe.Sequence(old,new)
        local before,oldOrder=cues(old)
        local after,newOrder=cues(new)
        local edited,added,removed,details={},{},{},{}
        for _,index in ipairs(oldOrder) do
            if not after[index] then removed[#removed+1]=before[index].label
            elseif after[index].body~=before[index].body then edited[#edited+1]=before[index].label end
        end
        for _,index in ipairs(newOrder) do if not before[index] then added[#added+1]=after[index].label end end
        if #edited>0 then details[#details+1]=listed('Edited cues',edited) end
        if #added>0 then details[#details+1]=listed('Added cues',added) end
        if #removed>0 then details[#details+1]=listed('Removed cues',removed) end
        return details
    end

    function describe.Executor(old,new)
        local function assigned(snapshot) return xmlUnescape(snapshot:match('<Assignment%sname="([^"]*)"') or 'nothing') end
        if assigned(old)~=assigned(new) then return {'Now runs '..assigned(new)..' instead of '..assigned(old)} end
        return {'Its options or buttons were changed'}
    end

    local function detailsOf(problem)
        if problem.status=='missing' then return {'It is no longer in the show'} end
        if problem.status=='unreadable' then return {problem.reason} end
        local old,new=problem.record.snapshot,problem.current.snapshot
        local details=describe[kindOf(problem.record.address)](old,new)
        -- Images are renamed by every button press, so only their picture says something.
        if kindOf(problem.record.address)~='Image' and nameOf(old)~=nameOf(new) then table.insert(details,1,'Renamed to '..nameOf(new)) end
        if #details==0 then details[1]='Its properties were changed' end
        return details
    end

    -- accept: the change becomes part of the picker. recreate: rebuilt from the record.
    -- release: left in the show and no longer managed by the plugin.
    local function actionsFor(problem,context)
        local kind,status=kindOf(problem.record.address),problem.status
        local building=context=='edit' or context=='repair'
        local actions={}
        if status=='changed' then actions[1]='accept' end
        if rebuilt[kind] and (status=='changed' and context=='check' or status=='missing' and context~='delete') then actions[#actions+1]='recreate' end
        if kind~='Layout' and not (building and rebuilt[kind]) then actions[#actions+1]='release' end
        return actions
    end

    -- Runs inside a browser session created by modules/session.lua. Returns decisions by address, or nil if cancelled.
    local function ask(layout,context,problems)
        local objects={}
        for index,problem in ipairs(problems) do
            objects[index]={address=problem.record.address,name=nameOf(problem.record.snapshot),status=problem.status,
                details=detailsOf(problem),actions=actionsFor(problem,context)}
            if #objects[index].actions==0 then
                panel.inform('ERROR',problem.record.address..' cannot be settled here. Use Check & fix on this picker first.')
                return nil
            end
        end
        local packet=panel.askReview({layout=layout,context=context,objects=objects})
        if not packet then return nil end
        local decisions={}
        for _,decision in ipairs(packet.decisions) do decisions[decision.address]=decision.action end
        return decisions
    end

    function panel.validateDecisions(decisions,review)
        assert(type(decisions)=='table' and #decisions==#review.objects,'Choose what to do with every object.')
        for index,object in ipairs(review.objects) do
            local decision=decisions[index]
            assert(type(decision)=='table' and decision.address==object.address,'The decisions do not match the reviewed objects.')
            for key in pairs(decision) do assert(key=='address' or key=='action','Unexpected decision field.') end
            local allowed=false
            for _,action in ipairs(object.actions) do if action==decision.action then allowed=true end end
            assert(allowed,'Choose a valid action for '..object.address..'.')
        end
    end

    -- The record holds the exported object, so putting it back is importing that export again.
    local function recreate(record)
        local kind=kindOf(record.address)
        local major,minor,stream=tostring(gma.show.getvar('VERSION') or ''):match('^(%d+)%.(%d+)%.(%d+)')
        local header=major and xmlHeader:gsub('major_vers="%d+" minor_vers="%d+" stream_vers="%d+"',
            'major_vers="'..major..'" minor_vers="'..minor..'" stream_vers="'..stream..'"') or xmlHeader
        importXml('the-picker-plugin-restore.xml',header..record.snapshot..'</MA>',record.address,handle(record.address)~=nil,
            kind=='Macro' and 'macros' or nil)
    end

    -- Returns the objects that could not be recreated. The registry only changes for decisions that worked.
    function panel.applyDecisions(registry,problems,decisions)
        local failed,released={},{}
        for _,problem in ipairs(problems) do
            local record=problem.record
            local action=decisions[record.address]
            if action=='accept' then
                record.snapshot,record.identity=problem.current.snapshot,problem.current.identity
            elseif action=='release' then
                released[record]=true
                if problem.status~='missing' then registry.kept[record.address]=true end
            elseif action=='recreate' then
                local ok,result=pcall(function()
                    recreate(record)
                    return panel.snapshotOwnedObject(record.address)
                end)
                if ok and panel.matchesRecord(registry,record,result) then record.snapshot,record.identity=result.snapshot,result.identity
                else failed[#failed+1]=record.address..(ok and ' was imported but is not identical.' or ': '..tostring(result)) end
            end
        end
        for index=#registry.records,1,-1 do
            if released[registry.records[index]] then table.remove(registry.records,index) end
        end
        registry.images=nil
        return failed
    end

    -- Verifies a picker and lets the user settle every difference. Returns the verified registry, or nil and
    -- the reason. Nothing in the show changes unless the user chose to recreate an object.
    function panel.resolveOwnership(layout,context)
        local read,registry=pcall(panel.readOwnership,layout)
        if not read then
            panel.warn('Ownership: '..tostring(registry))
            return nil,tostring(registry)
        end
        local reviewed=false
        while true do
            local bar=startProgress('The Picker Plugin',#registry.records)
            local ok,problems=pcall(panel.findMismatches,registry,bar)
            bar.stop()
            if not ok then error(problems,0) end
            if #problems==0 then return registry,nil,reviewed end
            local summary=panel.describeMismatches(problems)
            panel.warn('Layout '..layout..': '..summary)
            local cancel=context=='check' and 'Cancel leaves everything as it is.'
                or context=='delete' and 'Cancel stops. Nothing will be deleted.'
                or 'Cancel continues without them: groups cannot be removed and the picker cannot be deleted automatically.'
            if not gma.gui.confirm('The Picker Plugin - review objects',summary..'\n\nPress OK to review them in the browser. '..cancel) then
                panel.log('DECISION','Layout '..layout..': review cancelled.')
                return nil,summary
            end
            local decisions=ask(layout,context,problems)
            if not decisions then return nil,summary end
            for _,problem in ipairs(problems) do
                local address=problem.record.address
                panel.log('DECISION',address..' '..decisions[address]..': '..table.concat(detailsOf(problem),'; '))
            end
            gma.cmd('SelectDrive 1')
            local failed=panel.applyDecisions(registry,problems,decisions)
            assert(#registry.records>0,'The ownership record is empty.')
            panel.saveOwnership(registry)
            reviewed=true
            if #failed>0 then
                panel.log('ERROR','Could not recreate:\n'..table.concat(failed,'\n'))
                gma.gui.msgbox('The Picker Plugin','Could not recreate:\n'..table.concat(failed,'\n',1,math.min(#failed,8)))
            end
        end
    end

    function panel.checkPicker(layout)
        local registry,reason,reviewed=panel.resolveOwnership(layout,'check')
        panel.inform(registry and 'RESULT' or 'ERROR',registry and 'Layout '..layout..': '..(reviewed and 'your choices were applied. ' or '')
            ..'All '..#registry.records..' objects match. Save the show to keep the result.'
            or 'Layout '..layout..' still has objects that do not match.\n'..reason)
    end
end}
