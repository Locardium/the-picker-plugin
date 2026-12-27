-- Deletes a plugin-created picker after every object is verified against its ownership record.
return {order=26,install=function(panel)
    function panel.prepareDeletion(layout)
        local registry=panel.readOwnership(layout)
        local bar=startProgress('The Picker Plugin',#registry.records)
        local ok,result=pcall(panel.verifyOwnership,registry,bar)
        bar.stop()
        if not ok then error(result,0) end
        return result
    end

    function panel.runDeletion(plan)
        local groups={Layout={},Sequence={},Executor={},Macro={},Image={}}
        for _,record in ipairs(plan.records) do
            local kind,id=record.address:match('^(%a+) (.+)$')
            groups[kind][#groups[kind]+1]=id
        end
        local addresses={}
        for _,kind in ipairs({'Layout','Executor','Sequence','Macro','Image'}) do
            if #groups[kind]>0 then addresses[#addresses+1]=kind..' ('..#groups[kind]..'): '..table.concat(groups[kind],', ') end
        end
        local text='Delete this plugin-created picker: Layout '..plan.layout..'\n\n'
            ..table.concat(addresses,'\n')
            ..'\n\nGroups, fixtures, presets, pages and plugin files are kept.'
            ..'\nAny changed, replaced or unverifiable object blocks the entire deletion.'
        local confirmed=gma.gui.confirm('The Picker Plugin - delete owned objects',text)
        panel.log('DECISION',(confirmed and 'Confirmed: ' or 'Cancelled: ')..text)
        if not confirmed then return false end
        -- Re-read the durable record after confirmation and verify every object
        -- before the first Delete. A stale HTML/plan cannot authorize new targets.
        local current=panel.readOwnership(plan.layout)
        assert(current.owner==plan.owner,'Ownership changed after review. Nothing was deleted.')
        -- One step per object to verify and one per object to delete; the bar always stops, even on errors.
        local bar=startProgress('The Picker Plugin',#current.records*2)
        local ok,result=pcall(function()
        panel.verifyOwnership(current,bar)
        local ordered={}
        local priority={Executor=1,Layout=2,Sequence=3,Macro=4,Image=5}
        for _,record in ipairs(current.records) do ordered[#ordered+1]=record end
        table.sort(ordered,function(a,b)
            local left,right=priority[a.address:match('^(%a+)')],priority[b.address:match('^(%a+)')]
            if left==right then return a.address<b.address end
            return left<right
        end)
        for index,record in ipairs(ordered) do
            bar.step('Deleting '..index..'/'..#ordered)
            -- Keep addresses typed and singular. Never delete a pool, range or page.
            local object=panel.snapshotOwnedObject(record.address)
            assert(object.identity==record.identity and object.snapshot==record.snapshot,'Object changed during deletion. Deletion stopped.')
            gma.cmd('Delete '..record.address..' /nc')
            assert(not handle(record.address),'Could not delete '..record.address..'. Deletion stopped.')
        end
        return #ordered
        end)
        bar.stop()
        if not ok then error(result,0) end
        panel.inform('RESULT','Deleted '..result..' verified plugin objects from Layout '..plan.layout..'.\nGroups, fixtures, presets and pages were kept.')
        return true
    end
end}
