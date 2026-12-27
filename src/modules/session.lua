-- Browser session: exports the HTML, waits in the background for the saved JSON packet and validates it.
return {order=30,install=function(panel)
    local checkInterval=1 -- seconds between looks at the Downloads folder
    local reminderInterval=300 -- seconds without a saved configuration before asking whether to keep waiting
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
    local function newerPickersJson()
        local list={}
        for index,picker in ipairs(panel.newerPickers or {}) do
            list[index]='{"id":'..picker.id..',"version":'..panel.jsonString(picker.version)..'}'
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
    -- Files already rejected are skipped until the page saves again, so each problem is reported once.
    function panel.readPacket(session)
        local best,bestPath,bestRevision,reason=nil,nil,-1,nil
        local contents={}
        for _,path in ipairs(panel.configurationPaths(session)) do
            local file=io.open(path,'rb')
            if file then
                local source=file:read(131073) or '';file:close()
                if source~='' and session.rejected[path]~=source then
                    contents[path]=source
                    local ok,result=pcall(function() return panel.validatePacket(panel.decodeJson(source),session) end)
                    if ok then
                        local revision=result.revision or 0
                        if revision>bestRevision then best,bestPath,bestRevision=result,path,revision end
                    elseif session.contents[path]==source then reason='Configuration could not be accepted:\n'..tostring(result) end
                    -- An invalid file that is new may still be downloading; it is judged on the next check.
                end
            end
        end
        session.contents=contents
        if best then
            -- A review can run in the middle of an Edit, whose colors must survive it.
            if best.mode~='fix' then panel.resetPalette() end
            if best.version==3 and best.colors then panel.useColors(best.colors) end
            return best,nil,bestPath
        end
        return nil,reason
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
        local session={token=token,filename='the-picker-plugin-'..token..'.json',contents={},rejected={}}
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
        session.draftId=draftId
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
                ..',"newerPickers":'..newerPickersJson()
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
        -- The show may have been saved under another name while the page was open.
        gma.user.setvar('TPPS_SHOW',tostring(gma.show.getvar('TPPW_DRAFT_ID'))..'/'..tostring(gma.show.getvar('SHOWFILE') or '<unnamed>'))
        if panel.lastPickerId then gma.user.setvar('TPPS_RESULT',tostring(panel.lastPickerId)) end
        panel.saveRowSettings()
    end
    -- Pauses the background checks while the question is open. Returns true to keep waiting.
    local function askToKeepWaiting(session,message)
        session.asking=true
        local ok,keep=pcall(gma.gui.confirm,'The Picker Plugin v'..panel.version..' - still waiting',message)
        session.asking=false
        session.askAt=os.time()+reminderInterval
        if not ok then error(keep,0) end
        return keep
    end
    -- Why the wait must stop without asking, or nil.
    local function endedReason(session)
        if ThePickerPluginActive~=panel then return 'The plugin was stopped or started again.' end
        if session.cancelled then return 'Cancelled while waiting for the browser.' end
        if gma.show.getvar('TPPW_DRAFT_ID')~=session.draftId then return 'Another show was loaded while waiting for the browser.' end
    end
    -- Looks for the configuration in the background, so the show can be used and saved meanwhile.
    local function waitForPacket(session,accept)
        while true do
            local ended=endedReason(session)
            if ended then return nil,ended end
            session.checkedAt=os.time()
            if not session.asking then
                local packet,reason=panel.readPacket(session)
                if packet then
                    -- Running the plugin again must not offer to cancel what is already being applied.
                    session.asking=true
                    local accepted,problem=accept(packet)
                    session.asking=false
                    if accepted then return packet end
                    reason=problem
                end
                if reason then
                    for path,source in pairs(session.contents) do session.rejected[path]=source end
                    panel.log('ERROR',reason)
                    if not askToKeepWaiting(session,reason..'\n\nPress OK to keep waiting: correct it in the page and save again.\nCancel closes this session.') then
                        session.cancelled=true
                    end
                elseif os.time()>=session.askAt then
                    if not askToKeepWaiting(session,'Are you still there? The setup page is open and nothing has been saved yet.'
                        ..'\n\nPress OK to keep working on it. Cancel closes this session.'
                        ..'\n\nIf you already saved, the file was not found. Run the plugin again to choose the Downloads folder.') then
                        session.cancelled=true
                    end
                    session.resumed=session.resumed or 1
                end
            end
            gma.sleep(checkInterval)
        end
    end
    -- Shows a page and waits until accept(packet) takes a saved configuration. Returns that packet, or nil when
    -- the session ends first. accept returns true, or nil and the reason to keep waiting.
    local function converse(session,accept)
        panel.activeSession=session
        session.askAt=os.time()+reminderInterval
        if panel.tryOpenBrowser(session.htmlPath) then
            gma.feedback('The Picker Plugin: waiting for the setup page in the background. Run the plugin again to reopen the page or cancel.')
        else gma.gui.msgbox('The Picker Plugin','Open this local HTML in Chrome or Edge:\n'..session.htmlPath) end
        panel.waiting=session
        local ok,packet,ended=pcall(waitForPacket,session,accept)
        panel.waiting=nil
        if not ok then error(packet,0) end
        if packet then
            panel.log('DECISION','Accepted from the browser: '..packet.mode..((packet.repairId or 0)>0 and ', Layout '..packet.repairId or ''))
            -- Consume exactly this validated session file before any show mutation.
            panel.consumeSession(session)
        else
            panel.log('DECISION',ended)
            gma.feedback('The Picker Plugin: '..ended)
            -- Ending invalidates this unique session; unrelated files are untouched.
            if panel.readPacket(session) then panel.consumeSession(session) end
        end
        panel.removeSessionHtml(session)
        return packet
    end
    -- Running the plugin again while it waits. Returns false when nothing is waiting any more, which happens if
    -- MA2 dropped the background plugin without calling its cleanup.
    function panel.resumeWaiting()
        local session=panel.waiting
        if not session or not session.asking and os.time()-session.checkedAt>10 then return false end
        if session.asking then return true end
        if not askToKeepWaiting(session,'The setup page is still open and grandMA2 is waiting for it.'
            ..'\n\nPress OK to open the page again and keep waiting. Cancel closes this session.') then
            session.cancelled=true
            return true
        end
        -- The first time only reopens the page; if that did not help, the file may be in another folder.
        session.resumed=(session.resumed or 0)+1
        if session.resumed>1 then
            local folder=gma.textinput('Custom Downloads folder (blank = standard)',gma.user.getvar('TPPW_DOWNLOADS') or '')
            if folder then gma.user.setvar('TPPW_DOWNLOADS',folder) end
        end
        panel.tryOpenBrowser(session.htmlPath)
        return true
    end
    function panel.askReview(review)
        return converse(panel.exportSession(review),function() return true end)
    end
    local function acceptPicker(packet)
        -- The show stayed editable while the page was open.
        panel.refreshInventory()
        for _,picker in ipairs(panel.newerPickers or {}) do
            if packet.mode~='create' and picker.id==packet.repairId then return nil,compatibility.explain(picker.id,picker.version) end
        end
        if packet.mode=='delete' or packet.mode=='check' then return true end
        panel.groups,panel.executor=packet.groups,packet.executor
        panel.presets=packet.presets or panel.presets
        panel.rows=packet.version>=2 and packet.rows or nil
        panel.fade,panel.repairId=packet.fade,packet.repairId
        panel.layoutOptions=packet.fadeTimes and {fadeTimes=packet.fadeTimes,spacing=packet.spacing,fadeScope=packet.fadeScope} or nil
        local ready,problem=pcall(panel.prepare,packet.mode~='create' and packet.mode or false)
        if ready then return true end
        return nil,'The settings cannot be applied:\n'..tostring(problem)
    end
    local function confirmStart()
        return gma.gui.confirm('The Picker Plugin v'..panel.version,'The setup page will open in your browser. There you create, edit, repair, check or delete a color picker.'
            ..'\n\n1. Choose your settings in the page and save.'
            ..'\n2. Come back here. The plugin finds the saved file by itself in a few seconds.'
            ..'\n3. Check the summary and confirm. No picker is built or deleted before that.'
            ..'\n\nYou can keep using and saving the show while the page is open. If nothing is saved in '..math.floor(reminderInterval/60)..' minutes, the plugin asks whether you are still there.'
            ..'\nTo reopen the page or cancel, run the plugin again.'
            ..'\n\nPress OK to open the page. It can take a few seconds.')
    end
    function panel.openWeb()
        if not confirmStart() then
            panel.log('DECISION','Cancelled before opening the setup page.')
            return
        end
        panel.resetPalette();panel.loadSettings();panel.refreshInventory()
        panel.forgetShowData();panel.copyRecordsToShow();panel.restoreFadeVariables()
        panel.saveSettings=saveWebSettings
        panel.render=function()
            gma.cmd('Select Layout '..panel.lastPickerId)
            gma.gui.msgbox('The Picker Plugin',panel.status)
        end
        local packet=converse(panel.exportSession(),acceptPicker)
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
