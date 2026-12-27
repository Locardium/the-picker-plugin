-- Reads a picker definition back from its macro Info metadata and prepares Edit/Repair from it.
return {order=23,install=function(panel)
    function panel.readDefinition(id,config)
        config=config or readExistingLayout(id)
        assert(config.version==3,'This picker has no saved editable definition. Repair preserves its cues; Create new configures colors from scratch.')
        local colors,rows={},{}
        for column=1,config.colorCount do
            local object=handle('Macro 1.'..(config.macro+column-1))
            local info=tostring(gma.show.property.get(object,'Info') or '')
            local key,name,rgb=info:match(' K=(%x+) N=(%x+) RGB=([%d%.,%-]+)')
            assert(key and name and rgb,'Color definition metadata is missing.')
            local values={}
            for value in rgb:gmatch('[^,]+') do values[#values+1]=assert(tonumber(value)) end
            assert(#values==3,'Invalid saved RGB definition.')
            colors[column]={key=unhexString(key),name=unhexString(name),rgb=values}
        end
        local first,page,fade
        for row,id in ipairs(config.groupOrder) do
            local executor=config.groupExecutors[id]
            local label=panel.name('Executor',executor):gsub('^Color ','')
            local settings={group=id,name=label,presets={},cues={},refresh=0}
            local usedCues={}
            for column=1,config.colorCount do
                local object=handle('Macro 1.'..(config.macro+config.colorCount*row+column-1))
                local info=tostring(gma.show.property.get(object,'Info') or '')
                local source,preset=info:match(' S=(%a+) P=(%d+)')
                assert(source=='rgb' or source=='preset' or source=='wheel','Saved row source is missing.')
                assert(not settings.source or settings.source==source,'Inconsistent row source.')
                settings.source=source;settings.presets[column]=tonumber(preset)
                -- Pickers built before per-row timing have no T= and follow the fade buttons.
                settings.timing=info:find(' T=instant',1,true) and 'instant' or 'buttons'
                if source=='wheel' then
                    local attribute,value=info:match(' A=(%w+) W=([%d%.%-]+)')
                    value=tonumber(value)
                    assert(panel.wheelAttributes[attribute] and value and (value==-1 or value>=0 and value<=100),'Invalid saved wheel definition.')
                    assert(not settings.wheelAttribute or settings.wheelAttribute==attribute,'Inconsistent wheel attribute.')
                    settings.wheelAttribute=attribute;settings.wheelValues=settings.wheelValues or {};settings.wheelValues[column]=value
                end
                local cue=tonumber(info:match(' Q=(%d+)')) or column
                assert(cue>=1 and cue<=objectLimit and not usedCues[cue],'Invalid saved cue mapping.')
                usedCues[cue]=true;settings.cues[column]=cue
                fade=fade or tonumber(info:match(' F=([%d%.]+)')) or 0
            end
            rows[row]=settings
            local pageText,button=executor:match('^(%d+)%.(%d+)$')
            assert(not page or page==tonumber(pageText),'Picker executors span different pages.')
            page=tonumber(pageText);first=math.min(first or tonumber(button),tonumber(button))
        end
        local extra=panel.readLayoutSettings(config)
        return {id=config.layout,colors=colors,rows=rows,executor=page..'.'..first,fade=extra and extra.fade or fade or 0,fadeTimes=extra and extra.fadeTimes,spacing=extra and extra.spacing,fadeScope=extra and extra.fadeScope}
    end
    function panel.definitionJson(definition)
        return '{"id":'..definition.id..',"colors":'..panel.colorsJson(definition.colors)
            ..',"rows":'..panel.rowsJson(definition.rows)..',"executor":'..panel.jsonString(definition.executor)
            ..',"fade":'..definition.fade..(definition.fadeTimes and panel.layoutOptionsJson(definition) or '')..'}'
    end
    function panel.definitionsJson()
        local values={}
        for _,id in ipairs(panel.repairLayouts) do
            local ok,definition=pcall(panel.readDefinition,id)
            if ok then values[#values+1]=panel.definitionJson(definition)
            else panel.log('ERROR','Layout '..id..' cannot be edited: '..tostring(definition)) end
        end
        return '['..table.concat(values,',')..']'
    end
    function panel.configureExisting(config,mode)
        local ok,definition=pcall(panel.readDefinition,config.layout,config)
        if mode=='edit' then assert(ok,definition) end
        if not ok then
            assert(#palette==(config.colorCount or 12),'Repair must keep the original palette size.')
            return
        end
        local saved={}
        for _,row in ipairs(definition.rows) do saved[row.group]=row end
        local oldColumns={}
        for column,color in ipairs(definition.colors) do oldColumns[color.key]=column end
        if mode=='repair' then
            assert(#palette==#definition.colors,'Repair keeps the existing palette.')
            for column,color in ipairs(definition.colors) do assert(palette[column].key==color.key,'Use Edit to reorder or remove columns.') end
        end
        config.writeDefinition=true
        if mode=='repair' then
            assert(not panel.graphicsKeptApart(config),'Some macros or images of this picker were kept apart. Use Edit, which builds new ones.')
            palette=definition.colors
            config.rgbColors={}
            config.cues={}
            for column,color in ipairs(palette) do config.rgbColors[column]=color.rgb end
            for index,id in ipairs(config.groups) do
                local old=assert(saved[id],'Original group is missing.')
                config.rows[index]={group=id,name=panel.rows and panel.rows[index].name or old.name,source=old.source,presets=old.presets,timing=old.timing,wheelAttribute=old.wheelAttribute,wheelValues=old.wheelValues}
                config.cues[index]=old.cues
            end
            config.fade=definition.fade
            return
        end
        config.edit,config.changed,config.changedCount,config.cues=true,{},0,{}
        config.timingChanged={}
        for index,id in ipairs(config.groups) do
            local row,old=config.rows[index],saved[id]
            config.changed[index]={}
            config.cues[index]={}
            config.timingChanged[index]=old~=nil and (row.timing or 'buttons')~=old.timing
            if not old then
                -- Group added in Edit: its sequence is new, so every enabled color is recorded with cue = column.
                for column=1,#palette do
                    config.cues[index][column]=column
                    local active=colorEnabled(row,column)
                    config.changed[index][column]=active
                    if active then config.changedCount=config.changedCount+1 end
                end
            else
                local nextCue=0
                for _,cue in ipairs(old.cues) do nextCue=math.max(nextCue,cue) end
                for column,color in ipairs(palette) do
                    local oldColumn=oldColumns[color.key]
                    if oldColumn then config.cues[index][column]=old.cues[oldColumn]
                    else
                        nextCue=nextCue+1
                        -- Cues still live on the original executor until a pending move has run.
                        while handle('Cue '..nextCue..' Executor '..(config.originalExecutors or config.executors)[index]) do nextCue=nextCue+1 end
                        assert(nextCue<=objectLimit,'No cue number available for a new color.')
                        config.cues[index][column]=nextCue
                    end
                    local active=colorEnabled(row,column)
                    local changed=row.refresh==1 or row.source~=old.source or not oldColumn
                    if row.source=='preset' then changed=changed or row.presets[column]~=old.presets[oldColumn]
                    elseif row.source=='wheel' then
                        changed=changed or row.wheelAttribute~=old.wheelAttribute or not oldColumn or not old.wheelValues or row.wheelValues[column]~=old.wheelValues[oldColumn]
                    elseif oldColumn then
                        for channel=1,3 do if config.rgbColors[column][channel]~=definition.colors[oldColumn].rgb[channel] then changed=true end end
                    end
                    config.changed[index][column]=active and changed or false
                    if active and changed then config.changedCount=config.changedCount+1 end
                end
            end
        end
        local newGraphics=#palette~=config.colorCount or config.groupsChanged==true or panel.graphicsKeptApart(config)
        for column,color in ipairs(palette) do
            if not definition.colors[column] or definition.colors[column].key~=color.key then newGraphics=true end
            if oldColumns[color.key] then
                for channel=1,3 do if color.rgb[channel]~=definition.colors[oldColumns[color.key]].rgb[channel] then newGraphics=true end end
            end
        end
        if newGraphics then
            -- The previous ranges stay until the build succeeds; Edit deletes them afterwards when it may.
            config.oldMacro,config.oldImage,config.oldRowCount,config.oldColorCount=config.macro,config.image,config.rowCount,config.colorCount
            config.macro=panel.findPickerRange('Macro',(#config.groups+1)*#palette)
            config.image=panel.findPickerRange('Image',(#config.groups+3)*#palette)
            config.newGraphics=true
        end
    end
end}
