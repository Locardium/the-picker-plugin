-- Browser session: exports the HTML, validates the saved JSON packet and runs the wait-for-OK loop.
return {order=30,install=function(panel)
    local htmlTemplate=[====[@build:html]====]
    local function exists(path)
        local file=io.open(path,'rb')
        if not file then return false end
        file:close();return true
    end
    local function writeFile(path,text)
        if exists(path) then
            local previous=assert(io.open(path,'rb'))
            local header=previous:read(512) or '';previous:close()
            assert(header:find('<!-- ThePickerPlugin configurator',1,true),'Refusing to replace an unrelated HTML file: '..path)
        end
        local file,reason=io.open(path,'wb');assert(file,reason)
        local written,writeReason=file:write(text);file:close();assert(written,writeReason)
    end
    -- 1x1 transparent PNG. The page polls this file; when the session ends it is deleted and the page says so.
    local sentinelPng='\137\080\078\071\013\010\026\010\000\000\000\013\073\072\068\082\000\000\000\001\000\000\000\001\008\006\000\000\000\031\021\196\137\000\000\000\013\073\068\065\084\120\156\099\096\096\096\096\000\000\000\005\000\001\165\246\069\064\000\000\000\000\073\069\078\068\174\066\096\130'
    local function listObjects(kind,ids)
        local list={}
        for _,id in ipairs(ids) do
            list[#list+1]='{"id":'..id..',"name":'..panel.jsonString(panel.name(kind,id))..'}'
        end
        return '['..table.concat(list,',')..']'
    end
    local function numbers(values)
        local list={}
        for _,value in ipairs(values) do list[#list+1]=tostring(value) end
        return '['..table.concat(list,',')..']'
    end
    local function validateIds(values,count,kind)
        assert(type(values)=='table','Invalid '..kind..' list.')
        local seen,total={},0
        for key,id in pairs(values) do
            assert(type(key)=='number' and key%1==0 and key>=1 and key<=#values,'Invalid array.')
            assert(type(id)=='number' and id%1==0 and id>=1 and id<=objectLimit and not seen[id],'Invalid or duplicate '..kind..' ID.')
            assert(handle((kind=='Preset' and 'Preset 4.' or 'Group ')..id),'Missing '..kind..' '..id)
            seen[id]=true;total=total+1
        end
        assert(total==#values and (count and total==count or not count and total>=1 and total<=panel.maxGroups),'Invalid '..kind..' count.')
    end
    function panel.validatePacket(packet,session)
        assert(type(packet)=='table','Invalid configuration.')
        if session.review then
            assert(packet.version==3 and packet.mode=='fix' and packet.session==session.token,'This page only accepts the review of the picker objects.')
            for key in pairs(packet) do assert(key=='version' or key=='session' or key=='mode' or key=='decisions' or key=='revision','Unexpected review field.') end
            assert(type(packet.revision)=='number' and packet.revision%1==0 and packet.revision>=1 and packet.revision<=20,'Invalid configuration revision.')
            panel.validateDecisions(packet.decisions,session.review)
            return packet
        end
        local allowed={version=true,session=true,mode=true,groups=true,presets=true,rows=true,executor=true,fade=true,repairId=true,colors=true,revision=true,fadeTimes=true,spacing=true,fadeScope=true}
        for key in pairs(packet) do assert(allowed[key],'Unexpected configuration field: '..tostring(key)) end
        assert((packet.version==1 or packet.version==2 or packet.version==3) and packet.session==session.token,'This configuration belongs to another session. Save from the current HTML.')
        assert(packet.revision==nil or type(packet.revision)=='number' and packet.revision%1==0 and packet.revision>=0 and packet.revision<=20,'Invalid configuration revision.')
        if packet.mode=='delete' or packet.mode=='check' then
            assert(packet.version==3,'Invalid configuration version for this operation.')
            for key in pairs(packet) do assert(key=='version' or key=='session' or key=='mode' or key=='repairId' or key=='revision','Unexpected field for this operation.') end
            assert(type(packet.repairId)=='number' and packet.repairId%1==0 and packet.repairId>=1 and packet.repairId<=objectLimit,'Invalid picker layout.')
            panel.readOwnership(packet.repairId)
            return packet
        end
        assert(packet.mode=='create' or packet.mode=='repair' or packet.mode=='edit','Invalid picker mode.')
        panel.resetPalette()
        if packet.version==3 then panel.useColors(packet.colors) end
        if packet.fadeTimes~=nil or packet.spacing~=nil or packet.fadeScope~=nil then panel.validateLayoutOptions(packet) end
        assert(packet.revision==nil or type(packet.revision)=='number' and packet.revision%1==0 and packet.revision>=0 and packet.revision<=20,'Invalid configuration revision.')
        validateIds(packet.groups,nil,'Group')
        if packet.version>=2 then panel.validateRows(packet.rows,packet.groups,packet.mode~='repair')
        else validateIds(packet.presets,#palette,'Preset') end
        assert(type(packet.executor)=='string' and packet.executor:match('^%d+%.%d+$'),'Invalid executor address.')
        assert(type(packet.fade)=='number' and packet.fade>=0 and packet.fade<=60,'Fade must be between 0 and 60 seconds.')
        assert(type(packet.repairId)=='number' and packet.repairId%1==0 and packet.repairId>=0 and packet.repairId<=objectLimit,'Invalid repair layout.')
        return packet
    end
    function panel.readPacket(session)
        local best,bestPath,bestRevision,reason=nil,nil,-1,nil
        for _,path in ipairs(panel.configurationPaths(session)) do
            local file=io.open(path,'rb')
            if file then
                local source=file:read(131073);file:close()
                local ok,result=pcall(function() return panel.validatePacket(panel.decodeJson(source or ''),session) end)
                if ok then
                    local revision=result.revision or 0
                    if revision>bestRevision then best,bestPath,bestRevision=result,path,revision end
                else reason='Configuration could not be accepted:\n'..tostring(result) end
            end
        end
        if best then
            -- A review can run in the middle of an Edit, whose colors must survive it.
            if best.mode~='fix' then panel.resetPalette() end
            if best.version==3 and best.colors then panel.useColors(best.colors) end
            return best,nil,bestPath
        end
        return nil,reason or 'Configuration not found yet. Download the JSON, then press OK again.'
    end
    function panel.consumeSession(session)
        local activePalette=palette
        for _,path in ipairs(panel.configurationPaths(session)) do
            local file=io.open(path,'rb')
            if file then
                local source=file:read(131073);file:close()
                local valid=pcall(function() return panel.validatePacket(panel.decodeJson(source or ''),session) end)
                if valid then local removed,reason=os.remove(path);assert(removed,'Cannot consume configuration: '..tostring(reason)) end
            end
        end
        palette=activePalette
    end
    local function stringsJson(values)
        local list={}
        for index,value in ipairs(values) do list[index]=panel.jsonString(value) end
        return '['..table.concat(list,',')..']'
    end
    local function reviewJson(review)
        local objects={}
        for index,object in ipairs(review.objects) do
            objects[index]='{"address":'..panel.jsonString(object.address)..',"name":'..panel.jsonString(object.name)
                ..',"status":'..panel.jsonString(object.status)..',"details":'..stringsJson(object.details)
                ..',"actions":'..stringsJson(object.actions)..'}'
        end
        return '{"layout":'..review.layout..',"context":'..panel.jsonString(review.context)..',"objects":['..table.concat(objects,',')..']}'
    end
    -- With `review` the page only shows those objects instead of the setup wizard.
    function panel.exportSession(review)
        ThePickerPluginCounter=(ThePickerPluginCounter or 0)+1
        local token=tostring(os.time())..'-'..tostring(math.floor(os.clock()*1000000))..'-'..ThePickerPluginCounter
        local directory=tostring(gma.show.getvar('PATH'))..'/importexport'
        local session={token=token,filename='the-picker-plugin-'..token..'.json'}
        session.htmlPath=directory..'/the-picker-plugin.html'
        session.jsonPath=directory..'/'..session.filename
        session.directory=directory
        session.review=review
        assert(not exists(session.jsonPath),'A configuration already exists for this session.')
        local showName=gma.show.getvar('SHOWFILE')
        showName=tostring(showName or '<unnamed>')
        local draftId=gma.show.getvar('TPPW_DRAFT_ID')
        if type(draftId)~='string' or not draftId:match('^[%w_-]+$') or #draftId>100 then
            draftId=token
            gma.cmd('SetVar $TPPW_DRAFT_ID = '..quote(draftId))
            local stored=gma.show.getvar('TPPW_DRAFT_ID')
            assert(stored==draftId,'Could not initialize the show draft identifier.')
        end
        local showId=directory..'/'..draftId..'/'..showName
        -- Saved settings live in the user profile, so they also show up in other shows and after Save As.
        -- carriedFrom names the show they come from; empty when an older version saved them without it.
        panel.showKey=draftId..'/'..showName
        local settingsShow=gma.user.getvar('TPPS_SHOW')
        local carriedFrom=#panel.groups>0 and settingsShow~=panel.showKey and tostring(settingsShow or ''):gsub('^[^/]*/','') or nil
        local data='{"version":3,"session":'..panel.jsonString(token)..',"filename":'..panel.jsonString(session.filename)
            ..',"showId":'..panel.jsonString(showId)..',"showName":'..panel.jsonString(showName)
        if review then
            data=data..',"groups":[],"presets":[],"layouts":[],"definitions":[],"selected":[],"rows":[],"executor":"","repairId":0,"colors":'
                ..panel.colorsJson(panel.defaultPalette)..',"review":'..reviewJson(review)..'}'
        else
            data=data..',"directory":'..panel.jsonString(directory)..',"groups":'..listObjects('Group',panel.availableGroups)
                ..',"presets":'..listObjects('Preset 4',panel.availablePresets)..',"layouts":'..listObjects('Layout',panel.repairLayouts)
                ..',"deletableLayouts":'..panel.deletableLayoutsJson()
                ..',"colors":'..panel.colorsJson()..',"definitions":'..panel.definitionsJson()..',"selected":'..numbers(panel.groups)
                ..',"wheels":'..panel.groupWheelsJson()
                ..',"rows":'..panel.rowsJson(panel.loadRowSettings())
                ..',"fadeTimes":[0,0.25,0.5,1,5,10],"spacing":{"columnGap":0.15,"rowGap":0.45,"allGap":1.35}'
                ..',"executor":'..panel.jsonString(panel.executor)..',"fade":'..panel.fade..',"repairId":'..panel.repairId
                ..(carriedFrom and ',"carriedFrom":'..panel.jsonString(carriedFrom) or '')..'}'
        end
        -- Object labels are untrusted text, including sequences such as </script>.
        data=data:gsub('<','\\u003c'):gsub('>','\\u003e'):gsub('&','\\u0026')
        writeFile(session.htmlPath,'\239\187\191'..(htmlTemplate:gsub('__SESSION_DATA__',function() return data end)))
        session.sentinelPath=directory..'/the-picker-plugin-session-'..token..'.png'
        assert(not exists(session.sentinelPath),'A session marker already exists.')
        local marker,markerReason=io.open(session.sentinelPath,'wb');assert(marker,markerReason)
        local markerWritten,markerWriteReason=marker:write(sentinelPng);marker:close();assert(markerWritten,markerWriteReason)
        return session
    end
    function panel.removeSessionHtml(session)
        -- The marker is named after the unique token, so it is always this session's own file.
        if session.sentinelPath then os.remove(session.sentinelPath) end
        local file=io.open(session.htmlPath,'rb')
        if not file then return end
        local source=file:read('*a') or '';file:close()
        if source:find('"session":'..panel.jsonString(session.token),1,true) then os.remove(session.htmlPath) end
    end
    function panel.tryOpenBrowser(path)
        if package.config:sub(1,1)~='\\' or type(os.execute)~='function' then return false end
        -- Keep shell expansion characters out of this generated local path.
        -- In particular, percent-encoded URLs can be expanded as CMD variables.
        if path:find('[^%w%s%-%._/:\\]') or path:find('[\r\n]') then return false end
        local ok,result=pcall(os.execute,'start "" "'..path:gsub('/','\\')..'"')
        return ok and (result==0 or result==true)
    end
    local function saveWebSettings()
        gma.user.setvar('TPPS_GROUPS',table.concat(panel.groups,','))
        gma.user.setvar('TPPS_PRESETS',table.concat(panel.presets,','))
        gma.user.setvar('TPPS_EXECUTOR',panel.executor)
        gma.user.setvar('TPPS_FADE',tostring(panel.fade))
        gma.user.setvar('TPPS_REPAIR',tostring(panel.repairId))
        gma.user.setvar('TPPS_SHOW',panel.showKey)
        if panel.lastPickerId then gma.user.setvar('TPPS_RESULT',tostring(panel.lastPickerId)) end
        panel.saveRowSettings()
    end
    -- Shows a page and waits until accept(packet) takes a saved configuration. Returns that packet, or nil when
    -- the user cancels. accept returns true, or nil and the reason to keep waiting.
    local function converse(session,instructions,accept)
        panel.activeSession=session
        local opened=panel.tryOpenBrowser(session.htmlPath)
        local message=(opened and 'The local HTML was sent to your browser.' or 'Open this local HTML in Chrome or Edge:\n'..session.htmlPath)
            ..'\n\n'..instructions..' The plugin checks your standard Downloads folder automatically.'
            ..'\n\nDownloads use this session name plus a revision number:\n'..session.filename
            ..'\n\nAfter saving, press OK here to continue. Cancel closes this session.'
        local missingAttempts=0
        while gma.gui.confirm('The Picker Plugin v'..panel.version..' - waiting for configuration',message) do
            local packet,reason=panel.readPacket(session)
            if packet then
                local accepted,problem=accept(packet)
                if accepted then
                    panel.log('DECISION','Accepted from the browser: '..packet.mode..((packet.repairId or 0)>0 and ', Layout '..packet.repairId or ''))
                    -- Consume exactly this validated session file before any show mutation.
                    panel.consumeSession(session)
                    panel.removeSessionHtml(session)
                    return packet
                end
                reason=problem
            elseif reason:find('not found',1,true) then
                missingAttempts=missingAttempts+1
                if missingAttempts==2 then
                    local folder=gma.textinput('Custom Downloads folder (blank = standard)',gma.user.getvar('TPPW_DOWNLOADS') or '')
                    if folder and folder~='' then gma.user.setvar('TPPW_DOWNLOADS',folder) end
                end
            end
            panel.log('ERROR',reason)
            message=reason..'\n\nExpected filename:\n'..session.filename..'\n\nPress OK to check again, or Cancel to stop.'
        end
        panel.log('DECISION','Cancelled while waiting for the browser.')
        -- Cancellation invalidates this unique session; unrelated files are untouched.
        if panel.readPacket(session) then panel.consumeSession(session) end
        panel.removeSessionHtml(session)
        return nil
    end
    function panel.askReview(review)
        return converse(panel.exportSession(review),'Choose what to do with each object and press Apply choices.',function() return true end)
    end
    local function acceptPicker(packet)
        if packet.mode=='delete' or packet.mode=='check' then return true end
        panel.groups,panel.executor=packet.groups,packet.executor
        panel.presets=packet.presets or panel.presets
        panel.rows=packet.version>=2 and packet.rows or nil
        panel.fade,panel.repairId=packet.fade,packet.repairId
        panel.layoutOptions=packet.fadeTimes and {fadeTimes=packet.fadeTimes,spacing=packet.spacing,fadeScope=packet.fadeScope} or nil
        local ready,problem=pcall(panel.prepare,packet.mode~='create' and packet.mode or false)
        if ready then return true end
        return nil,'The settings cannot be applied:\n'..tostring(problem)..'\nEdit the HTML and save again.'
    end
    function panel.openWeb()
        panel.resetPalette();panel.loadSettings();panel.refreshInventory()
        panel.forgetShowData();panel.copyRecordsToShow();panel.restoreFadeVariables()
        panel.saveSettings=saveWebSettings
        panel.render=function()
            gma.cmd('Select Layout '..panel.lastPickerId)
            gma.gui.msgbox('The Picker Plugin',panel.status)
        end
        local packet=converse(panel.exportSession(),'Choose your settings and press Save.',acceptPicker)
        if not packet then return end
        if packet.mode=='check' then panel.checkPicker(packet.repairId)
        elseif packet.mode=='delete' then
            local plan,reason=panel.resolveOwnership(packet.repairId,'delete')
            if plan then panel.runDeletion(plan) else panel.inform('ERROR','Nothing was deleted.\n'..reason) end
        else
            panel.saveSettings()
            panel.run(packet.mode~='create' and packet.mode or false)
        end
    end
end}
