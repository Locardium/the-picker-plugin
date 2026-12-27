-- Fade-time buttons and layout gaps: validation, metadata and the extra layout elements.
return {order=21,install=function(panel)
    function panel.validateLayoutOptions(options)
        assert(type(options.fadeTimes)=='table' and #options.fadeTimes>=1 and #options.fadeTimes<=12,'Choose between 1 and 12 fade times.')
        local seen,total={},0
        for index,value in pairs(options.fadeTimes) do
            assert(type(index)=='number' and index%1==0 and index>=1 and index<=#options.fadeTimes,'Invalid fade time list.')
            assert(type(value)=='number' and value>=0 and value<=60 and not seen[value],'Use unique fade times from 0 to 60 seconds.')
            seen[value]=true;total=total+1
        end
        assert(total==#options.fadeTimes and seen[options.fade],'The selected fade must be in the fade time list.')
        assert(type(options.spacing)=='table','Configure layout spacing.')
        for key,value in pairs(options.spacing) do
            assert(key=='columnGap' or key=='rowGap' or key=='allGap','Invalid spacing field.')
            assert(type(value)=='number' and value>=0 and value<=10,'Layout gaps must be between 0 and 10.')
        end
        for _,key in ipairs({'columnGap','rowGap','allGap'}) do assert(options.spacing[key]~=nil,'A layout gap is missing.') end
        assert(options.fadeScope==nil or options.fadeScope=='colors' or options.fadeScope=='show','Invalid fade button mode.')
    end

    function panel.layoutOptionsJson(options)
        local spacing=options.spacing
        return ',"fadeTimes":['..table.concat(options.fadeTimes,',')..'],"spacing":{"columnGap":'..spacing.columnGap
            ..',"rowGap":'..spacing.rowGap..',"allGap":'..spacing.allGap..'},"fadeScope":"'..(options.fadeScope or 'colors')..'"'
    end

    function panel.readLayoutSettings(config)
        -- After Edit allocated fresh ranges, the fade controls are still linked from the previous first macro.
        local first=handle('Macro 1.'..(config.oldMacro or config.macro))
        local info=tostring(first and gma.show.property.get(first,'Info') or '')
        local macro=tonumber(info:match(' XT=(%d+)'))
        if not macro then return nil end
        local object=handle('Macro 1.'..macro)
        local text=tostring(object and gma.show.property.get(object,'Info') or '')
        -- M= was added later: pickers built before it have no mode and time only their colors.
        local layout,image,count,values,gaps,selected,scope=text:match('^TPPWT L=(%d+) I=(%d+) N=(%d+) V=(%S+) SP=(%S+) D=(%S+) M=(%a+)$')
        if not layout then
            layout,image,count,values,gaps,selected=text:match('^TPPWT L=(%d+) I=(%d+) N=(%d+) V=(%S+) SP=(%S+) D=(%S+)$')
        end
        assert(tonumber(layout)==config.layout,'Fade control ownership changed.')
        local result={macro=macro,image=tonumber(image),count=tonumber(count),fadeTimes={},spacing={},fade=tonumber(selected),fadeScope=scope or 'colors'}
        for value in values:gmatch('[^,]+') do result.fadeTimes[#result.fadeTimes+1]=tonumber(value) end
        local index=1
        for value in gaps:gmatch('[^,]+') do result.spacing[({'columnGap','rowGap','allGap'})[index]]=tonumber(value);index=index+1 end
        assert(result.count==#result.fadeTimes and result.image,'Invalid fade controls.')
        panel.validateLayoutOptions(result)
        if result.fadeScope=='colors' then
            -- The variable may not have loaded with the show; tonumber fails when getvar returns nothing at all.
            local chosen=gma.show.getvar('TPPW_FADE_'..config.layout)
            local current=tonumber(chosen)
            for _,value in ipairs(result.fadeTimes) do if value==current then result.fade=current end end
        end
        for offset=0,result.count-1 do
            local control=handle('Macro 1.'..(macro+offset))
            assert(control and gma.show.property.get(control,'Info')==text,'Fade macro ownership changed.')
        end
        for offset=0,result.count+1 do assert(handle('Image '..(result.image+offset)),'Fade image is missing.') end
        return result
    end

    -- What one time button does: choose the time and light up its own image.
    local function fadeCommands(layout,image,count,index,value)
        local commands={'SetVar $TPPW_FADE_'..layout..' = '..value}
        for offset=1,count do commands[#commands+1]='Copy Image '..image..' At Image '..(image+1+offset)..' /m /nc' end
        commands[#commands+1]='Copy Image '..(image+1)..' At Image '..(image+1+index)..' /m /nc'
        return commands
    end

    -- The color macros need this variable, and it may be missing on a computer that did not create the picker.
    function panel.restoreFadeVariables()
        for _,layout in ipairs(panel.repairLayouts) do
            if tostring(gma.show.getvar('TPPW_FADE_'..layout) or '')=='' then
                local ok,settings=pcall(function() return panel.readLayoutSettings(readExistingLayout(layout)) end)
                if ok and settings and settings.fadeScope=='colors' then
                    for index,value in ipairs(settings.fadeTimes) do
                        if value==settings.fade then
                            for _,command in ipairs(fadeCommands(layout,settings.image,settings.count,index,value)) do gma.cmd(command) end
                            panel.log('RESULT','The color time of Layout '..layout..' was missing and is now '..value..' s.')
                        end
                    end
                end
            end
        end
    end

    local function buildControls(config,objects,labels,spacingX,spacingY)
        local times,previous=config.fadeTimes,config.previousLayout
        local count=#times
        local reuse=previous and previous.count==count
            and not panel.keptApart(config.layout,'Macro 1.',previous.macro,count) and not panel.keptApart(config.layout,'Image ',previous.image,count+2)
        local macro=reuse and previous.macro or panel.findPickerRange('Macro',count)
        local image=reuse and previous.image or panel.findPickerRange('Image',count+2)
        if config.registerOwned and not reuse then
            for offset=0,count-1 do config.registerOwned('Macro 1.'..(macro+offset)) end
            for offset=0,count+1 do config.registerOwned('Image '..(image+offset)) end
        end
        local spacing=config.spacing
        local scope=config.fadeScope or 'colors'
        local text='TPPWT L='..config.layout..' I='..image..' N='..count..' V='..table.concat(times,',')
            ..' SP='..spacing.columnGap..','..spacing.rowGap..','..spacing.allGap..' D='..config.fade..' M='..scope
        for state=1,2 do
            importXml('the-picker-plugin-time-image-'..(image+state-1)..'.xml',imageXml(imageAssets.white[state],'Color Picker Time'),
                'Image '..(image+state-1),handle('Image '..(image+state-1))~=nil)
        end
        for index,value in ipairs(times) do
            local target=image+1+index
            -- colors: the color macros read this variable in their Goto Fade.
            -- show: Exec Time (SpecialMaster 2.3) overrides the cue timing of every executor.
            local commands=fadeCommands(config.layout,image,count,index,value)
            if scope=='show' then
                commands[1]='SpecialMaster 2.3 At '..value
                table.insert(commands,1,'On SpecialMaster 2.3')
            end
            createMacro(macro+index-1,(scope=='show' and 'Exec time ' or 'Color time ')..value..'s',{table.concat(commands,'; ')},{100,100,100})
            local address='Macro 1.'..(macro+index-1)
            gma.cmd('Assign '..address..' /info='..quote(text))
            assert(gma.show.property.get(handle(address),'Info')==text,'Could not save fade controls.')
            -- Building never changes Exec Time, so in show mode no button can claim to be active yet.
            local lit=scope=='colors' and value==config.fade
            gma.cmd('Copy Image '..(lit and image+1 or image)..' At Image '..target..(handle('Image '..target) and ' /m' or '')..' /nc')
            local x=#palette*spacingX+0.75+((index-1)%2)*spacingX
            local y=math.floor((index-1)/2)*math.max(spacingY,1.6)
            objects[#objects+1]=layoutButton(macro+index-1,target,value..'s',x,y)
            labels[#labels+1]=layoutLabel(value..'s',y-0.72,x,1,0.35)
        end
        local first='Macro 1.'..config.macro
        local info=gma.show.property.get(handle(first),'Info')
        info=info:gsub(' XT=%d+','')..' XT='..macro
        gma.cmd('Assign '..first..' /info='..quote(info))
        assert(gma.show.property.get(handle(first),'Info')==info,'Could not link fade controls.')
        if scope=='colors' then gma.cmd('SetVar $TPPW_FADE_'..config.layout..' = '..config.fade) end
    end

    function panel.configureLayout(config,mode)
        local previous=config.allowExisting and panel.readLayoutSettings(config) or nil
        local options=mode=='repair' and previous or panel.layoutOptions or previous
        if not options then return end
        config.previousLayout=previous
        config.fadeTimes=options.fadeTimes
        config.spacing=options.spacing
        config.fadeScope=options.fadeScope or 'colors'
        if mode=='repair' and previous then config.fade=previous.fade end
        panel.validateLayoutOptions(config)
        -- Without Fade the Goto keeps MA2's own timing, so Exec Time applies to the colors too.
        config.gotoSuffix=config.fadeScope=='colors' and ' Fade $TPPW_FADE_'..config.layout or nil
        config.buildLayoutExtras=buildControls
    end
end}
