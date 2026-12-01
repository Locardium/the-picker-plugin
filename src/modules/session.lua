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
        local allowed={version=true,session=true,mode=true,groups=true,presets=true,rows=true,executor=true,fade=true,repairId=true,colors=true,revision=true,fadeTimes=true,spacing=true}
        for key in pairs(packet) do assert(allowed[key],'Unexpected configuration field: '..tostring(key)) end
        assert((packet.version==1 or packet.version==2 or packet.version==3) and packet.session==session.token,'This configuration belongs to another session. Save from the current HTML.')
        assert(packet.revision==nil or type(packet.revision)=='number' and packet.revision%1==0 and packet.revision>=0 and packet.revision<=20,'Invalid configuration revision.')
        if packet.mode=='delete' then
            assert(packet.version==3,'Invalid deletion configuration version.')
            for key in pairs(packet) do assert(key=='version' or key=='session' or key=='mode' or key=='repairId' or key=='revision','Unexpected deletion field.') end
            assert(type(packet.repairId)=='number' and packet.repairId%1==0 and packet.repairId>=1 and packet.repairId<=objectLimit,'Invalid deletion layout.')
            panel.readOwnership(packet.repairId)
            return packet
        end
        assert(packet.mode=='create' or packet.mode=='repair' or packet.mode=='edit','Invalid picker mode.')
        panel.resetPalette()
        if packet.version==3 then panel.useColors(packet.colors) end
        if packet.fadeTimes~=nil or packet.spacing~=nil then panel.validateLayoutOptions(packet) end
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
            panel.resetPalette()
            if best.version==3 and best.mode~='delete' then panel.useColors(best.colors) end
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
    function panel.exportSession()
        ThePickerPluginCounter=(ThePickerPluginCounter or 0)+1
        local token=tostring(os.time())..'-'..tostring(math.floor(os.clock()*1000000))..'-'..ThePickerPluginCounter
        local directory=tostring(gma.show.getvar('PATH'))..'/importexport'
        local session={token=token,filename='the-picker-plugin-'..token..'.json'}
        session.htmlPath=directory..'/the-picker-plugin.html'
        session.jsonPath=directory..'/'..session.filename
        session.directory=directory
        assert(not exists(session.jsonPath),'A configuration already exists for this session.')
        local definitions=panel.definitionsJson()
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
        local data='{"version":3,"session":'..panel.jsonString(token)..',"filename":'..panel.jsonString(session.filename)
            ..',"showId":'..panel.jsonString(showId)..',"showName":'..panel.jsonString(showName)
            ..',"directory":'..panel.jsonString(directory)..',"groups":'..listObjects('Group',panel.availableGroups)
            ..',"presets":'..listObjects('Preset 4',panel.availablePresets)..',"layouts":'..listObjects('Layout',panel.repairLayouts)
            ..',"deletableLayouts":'..panel.deletableLayoutsJson()
            ..',"colors":'..panel.colorsJson()..',"definitions":'..definitions..',"selected":'..numbers(panel.groups)
            ..',"rows":'..panel.rowsJson(panel.loadRowSettings())
            ..',"fadeTimes":[0,0.25,0.5,1,5,10],"spacing":{"columnGap":0.15,"rowGap":0.45,"allGap":1.35}'
            ..',"executor":'..panel.jsonString(panel.executor)..',"fade":'..panel.fade..',"repairId":'..panel.repairId..'}'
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
        if panel.lastPickerId then gma.user.setvar('TPPS_RESULT',tostring(panel.lastPickerId)) end
        panel.saveRowSettings()
    end
    function panel.openWeb()
        panel.resetPalette();panel.loadSettings();panel.refreshInventory()
        panel.saveSettings=saveWebSettings
        panel.render=function()
            gma.cmd('Select Layout '..panel.lastPickerId)
            gma.gui.msgbox('The Picker Plugin',panel.status)
        end
        local session=panel.exportSession()
        panel.activeSession=session
        local opened=panel.tryOpenBrowser(session.htmlPath)
        local message=(opened and 'The local HTML was sent to your browser.' or 'Open this local HTML in Chrome or Edge:\n'..session.htmlPath)
            ..'\n\nChoose your settings and press Save. The plugin checks your standard Downloads folder automatically.'
            ..'\n\nDownloads use this session name plus a revision number:\n'..session.filename
            ..'\n\nAfter saving, press OK here to continue. Cancel closes this session.'
        local missingAttempts=0
        while gma.gui.confirm('The Picker Plugin v'..panel.version..' - waiting for configuration',message) do
            local packet,reason,actualPath=panel.readPacket(session)
            if packet and packet.mode=='delete' then
                local ready,plan=pcall(panel.prepareDeletion,packet.repairId)
                if ready then
                    panel.consumeSession(session)
                    panel.removeSessionHtml(session)
                    panel.runDeletion(plan)
                    return
                end
                reason='Deletion blocked. Nothing was deleted:\n'..tostring(plan)
            elseif packet then
                panel.groups,panel.executor=packet.groups,packet.executor
                panel.presets=packet.presets or panel.presets
                panel.rows=packet.version>=2 and packet.rows or nil
                panel.fade,panel.repairId=packet.fade,packet.repairId
                panel.layoutOptions=packet.fadeTimes and {fadeTimes=packet.fadeTimes,spacing=packet.spacing} or nil
                local ready,problem=pcall(panel.prepare,packet.mode~='create' and packet.mode or false)
                if ready then
                    -- Consume exactly this validated session file before any show mutation.
                    panel.consumeSession(session)
                    panel.removeSessionHtml(session)
                    panel.saveSettings()
                    panel.run(packet.mode~='create' and packet.mode or false)
                    return
                end
                reason='The settings cannot be applied:\n'..tostring(problem)..'\nEdit the HTML and save again.'
            end
            if not packet and reason:find('not found',1,true) then
                missingAttempts=missingAttempts+1
                if missingAttempts==2 then
                    local folder=gma.textinput('Custom Downloads folder (blank = standard)',gma.user.getvar('TPPW_DOWNLOADS') or '')
                    if folder and folder~='' then gma.user.setvar('TPPW_DOWNLOADS',folder) end
                end
            end
            message=reason..'\n\nExpected filename:\n'..session.filename..'\n\nPress OK to check again, or Cancel to stop.'
        end
        -- Cancellation invalidates this unique session; unrelated files are untouched.
        local packet=panel.readPacket(session)
        if packet then panel.consumeSession(session) end
        panel.removeSessionHtml(session)
    end
end}
