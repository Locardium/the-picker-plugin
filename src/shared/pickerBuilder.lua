-- order: 60
-- Builds or rebuilds one picker: cues, images, macros, executors and layout XML.
local function colorEnabled(settings,column)
    if not settings or settings.source=='rgb' then return true end
    if settings.source=='wheel' then return settings.wheelValues[column]>=0 end
    return settings.presets[column]>0
end

-- Joins commands into as few macro lines as possible. The longest line seen in MA2's own macros has 733 characters.
local function macroLines(commands)
    local lines={}
    for _,command in ipairs(commands) do
        local last=lines[#lines]
        if last and #last+2+#command<=700 then lines[#lines]=last..'; '..command
        else lines[#lines+1]=command end
    end
    return lines
end

local function buildPicker(config)
    local spacing=config.spacing or {}
    local spacingX,spacingY=1+(spacing.columnGap or 0.15),1+(spacing.rowGap or 0.45)
    local allRowGap=1+(spacing.allGap or 1.35)
    local count = #palette
    local objects, labels = {}, {}
    local function progress(text) if config.progress then config.progress.step(text) end end
    local allImages = config.image + 2 * count
    local groupImages = allImages + count
    local groupMacros = config.macro + count
    local groupNames = {}
    -- Turns off a row of indicators and, with a column, lights that one. Only macros run this: cue commands
    -- run at the same time as the macro and each other, and from a remote station MA2 then rejects some copies
    -- with "MULTIUSER ACCESS CONFLICT".
    local function indicatorCommands(firstImage,column)
        local commands={'Copy Image '..config.image..' Thru '..(config.image+count-1)..' At Image '..firstImage..' /m /nc'}
        if column then commands[2]='Copy Image '..(config.image+count+column-1)..' At Image '..(firstImage+column-1)..' /m /nc' end
        return commands
    end
    local function enabled(row,column)
        if not config.edit and config.originalEnabled then return config.originalEnabled[config.groups[row]][column] end
        if config.allowExisting and not config.edit then return true end
        local settings=config.rows and config.rows[row]
        return colorEnabled(settings,column)
    end
    -- Instant rows never follow the fade buttons. Rows without a saved definition keep the shared timing.
    local function isInstant(row)
        local settings=config.writeDefinition and config.rows and config.rows[row]
        return settings and settings.timing=='instant' or false
    end
    local function gotoSuffix(row) return isInstant(row) and ' Fade 0' or config.gotoSuffix or '' end
    local function metadata(row,column)
        if not config.rows and not config.groupExecutors then return nil end
        local text=(config.writeDefinition and 'TPPW3' or 'TPPW2')..' L='..config.layout..' M='..config.macro..' I='..config.image..' R='..#config.groups
        if config.writeDefinition then text=text..' C='..count end
        if row then
            local executor=config.executors and config.executors[row] or (config.page..'.'..(config.button+row-1))
            text=text..' REQ='..compatibility.requiredBy(config)..' G='..config.groups[row]..' E='..executor
            if config.writeDefinition then
                local settings=config.rows[row]
                local cue=config.cues and config.cues[row][column] or column
                text=text..' S='..settings.source..' P='..(settings.source=='preset' and settings.presets[column] or 0)..' F='..config.fade..' Q='..cue
                if settings.source=='wheel' then text=text..' A='..settings.wheelAttribute..' W='..settings.wheelValues[column] end
                if isInstant(row) then text=text..' T=instant' end
            end
        elseif config.writeDefinition then
            local color=palette[column]
            local rgb=config.rgbColors and config.rgbColors[column] or color.rgb
            text=text..' K='..hexString(color.key)..' N='..hexString(color.name)..' RGB='..table.concat(rgb,',')
        end
        return text
    end
    local function storeMetadata(macroId,text)
        if not text then return end
        local address='Macro 1.'..macroId
        gma.cmd('Assign '..address..' /info='..quote(text))
        assert(gma.show.property.get(handle(address),'Info')==text,'Could not save picker definition on '..address)
    end
    if config.createPage and not handle('Page '..config.page) then
        gma.cmd('Store Page '..config.page..' /nc')
        assert(handle('Page '..config.page),'Could not create executor page '..config.page)
        gma.cmd('Label Page '..config.page..' '..quote('Color Picker'))
    end

    -- Import the exact PNG bytes from the show, including original border colors.
    for column, color in ipairs(palette) do
        for state = 1, 2 do
            local imageId = config.image + (state - 1) * count + column - 1
            local imageName = 'Color Picker ' .. color.name .. (state == 1 and ' Empty' or ' Full')
            if config.allowExisting and not config.newGraphics then
                if not handle('Image ' .. imageId) then error('Original template Image ' .. imageId .. ' is missing.') end
                gma.cmd('Label Image ' .. imageId .. ' ' .. quote(imageName))
            else
                local assets=color.empty and {color.empty,color.full} or imageAssets[color.key] or {color.empty,color.full}
                importXml('the-picker-plugin-image-' .. imageId .. '.xml', imageXml(assets[state], imageName), 'Image ' .. imageId)
            end
        end
        progress('Images ' .. column .. '/' .. count)
    end

    for row, groupId in ipairs(config.groups) do
        local rowSettings=config.rows and config.rows[row]
        local groupName = rowSettings and rowSettings.name or gma.show.getobj.label(handle('Group ' .. groupId)) or ('Group ' .. groupId)
        groupNames[row] = groupName
        -- Rows added during Edit get a new sequence and are recorded like a created row.
        local newSequence = config.newRows and config.newRows[row]
        local freshRow = not config.allowExisting or newSequence ~= nil
        local sequenceId = newSequence or (config.sequence and (config.sequence + row - 1)) or nil
        local executor = config.executors and config.executors[row] or (config.page .. '.' .. (config.button + row - 1))
        local rowImage = groupImages + (row - 1) * count
        local rowFade = isInstant(row) and 0 or config.fade
        local timingChanged = config.timingChanged and config.timingChanged[row]
        for column, color in ipairs(palette) do
            local cue = config.cues and config.cues[row][column] or column
            progress('Cues ' .. groupName .. ' ' .. column .. '/' .. count)
            local cueTarget = not freshRow and ('Cue ' .. cue .. ' Executor ' .. executor)
                or ('Sequence ' .. sequenceId .. ' Cue ' .. cue)
            local active=enabled(row,column)
            local record=active and (freshRow or config.edit and config.changed[row][column])
            if active and not freshRow and not record then
                if not handle(cueTarget) then error('Original ' .. cueTarget .. ' is missing.') end
            elseif record then
                gma.cmd('ClearAll')
                gma.cmd('Group ' .. groupId)
                if rowSettings and rowSettings.source=='rgb' then
                    local rgb=config.rgbColors[column]
                    -- Write only RGB. A gel command could also move this fixture's wheel.
                    for channel=1,3 do gma.cmd('Attribute "ColorRGB'..channel..'" At '..rgb[channel]) end
                elseif rowSettings and rowSettings.source=='wheel' then
                    gma.cmd('Attribute '..quote(rowSettings.wheelAttribute)..' At '..rowSettings.wheelValues[column])
                else
                    local presetId=rowSettings and rowSettings.presets[column] or config.presets[column]
                    gma.cmd('At Preset 4.' .. presetId)
                end
                gma.cmd('Store ' .. cueTarget .. (config.edit and not freshRow and ' /o' or '') .. ' /use=active /values=true /effects=false /nc')
                if not handle(cueTarget) then error('Could not store ' .. cueTarget) end
                gma.cmd('Label ' .. cueTarget .. ' ' .. quote(color.name))
            end
            if active and (record or timingChanged) then gma.cmd('Assign ' .. cueTarget .. ' /fade=' .. rowFade) end
            local imageId = rowImage + column - 1
            gma.cmd('Copy Image ' .. (config.image + column - 1) .. ' At Image ' .. imageId .. (handle('Image '..imageId) and ' /m' or '') .. ' /nc')
            local macroId = groupMacros + (row - 1) * count + column - 1
            -- The Goto goes first: if another station rejects a copy, the color has already changed.
            local commands = {'Goto Cue ' .. cue .. ' Executor ' .. executor .. gotoSuffix(row)}
            for _, command in ipairs(indicatorCommands(rowImage, column)) do commands[#commands + 1] = command end
            commands[#commands + 1] = indicatorCommands(allImages)[1]
            createMacro(macroId, groupName .. ' ' .. color.name .. (active and '' or ' Disabled'), active and macroLines(commands) or {}, color.rgb)
            storeMetadata(macroId,metadata(row,column))
            if active then objects[#objects + 1] = layoutButton(macroId, imageId, color.name, (column - 1) * spacingX, (row - 1) * spacingY) end
        end
        if freshRow then
            gma.cmd('Label Sequence ' .. sequenceId .. ' ' .. quote('Color ' .. groupName))
            gma.cmd('Assign Sequence ' .. sequenceId .. ' At Executor ' .. executor)
        end
        gma.cmd('Label Executor ' .. executor .. ' ' .. quote('Color ' .. groupName))
        if not handle('Executor ' .. executor) then error('Could not assign executor ' .. executor) end
        -- Pickers from earlier versions copied their images from the cues. MA2 ignores an empty /cmd, so the
        -- executor is told not to run its cue commands.
        if not freshRow then gma.cmd('Assign Executor ' .. executor .. ' /cmddisable=on') end
        -- The Exec Time master would still slow an instant row down, so its executor ignores it.
        if isInstant(row) then gma.cmd('Assign Executor ' .. executor .. ' /ignoreexectime=on')
        elseif timingChanged then gma.cmd('Assign Executor ' .. executor .. ' /ignoreexectime=off') end
        labels[#labels + 1] = layoutLabel(groupName, (row - 1) * spacingY)
    end

    for column, color in ipairs(palette) do
        local commands, indicators = {}, {}
        for row = 1, #config.groups do
            if enabled(row,column) then
                local cue=config.cues and config.cues[row][column] or column
                local executor=config.executors and config.executors[row] or (config.page..'.'..(config.button+row-1))
                commands[#commands + 1] = 'Goto Cue ' .. cue .. ' Executor ' .. executor .. gotoSuffix(row)
                for _, command in ipairs(indicatorCommands(groupImages + (row - 1) * count, column)) do indicators[#indicators + 1] = command end
            end
        end
        local active=#commands>0
        if active then
            for _, command in ipairs(indicatorCommands(allImages, column)) do indicators[#indicators + 1] = command end
            for _, command in ipairs(indicators) do commands[#commands + 1] = command end
        end
        local macroId = config.macro + column - 1
        -- Every Goto comes before the copies, so all rows change color together.
        createMacro(macroId, 'ALL ' .. color.name .. (active and '' or ' Disabled'), active and macroLines(commands) or {}, color.rgb)
        storeMetadata(macroId,metadata(nil,column))
        gma.cmd('Copy Image ' .. (config.image + column - 1) .. ' At Image ' .. (allImages + column - 1) .. (handle('Image '..(allImages+column-1)) and ' /m' or '') .. ' /nc')
        if active then objects[#objects + 1] = layoutButton(macroId, allImages + column - 1, color.name, (column - 1) * spacingX, (#config.groups - 1) * spacingY + allRowGap) end
        progress('Macros ALL ' .. column .. '/' .. count)
    end
    labels[#labels + 1] = layoutLabel('ALL', (#config.groups - 1) * spacingY + allRowGap)
    if config.buildLayoutExtras then
        progress('Fade buttons')
        config.buildLayoutExtras(config,objects,labels,spacingX,spacingY)
    end
    progress('Layout')
    local layout = xmlHeader .. '<Group index="0" name="Color Picker"><LayoutData index="0" fast_call="true" marker_visible="false"'
        .. ' background_color="000000" visible_grid_h="0" visible_grid_w="0" snap_grid_h="0.05" snap_grid_w="0.05"'
        .. ' default_gauge="Filled &amp; Symbol" subfixture_view_mode="DMX Layer"><CObjects>'
        .. table.concat(objects) .. '</CObjects><Texts>' .. table.concat(labels) .. '</Texts></LayoutData></Group></MA>'
    importXml('the-picker-plugin-layout-' .. config.layout .. '.xml', layout, 'Layout ' .. config.layout, config.allowExisting)
    gma.feedback('The Picker Plugin: layout ' .. config.layout .. ', executors ' .. config.page .. '.' .. config.button .. '-' .. (config.button + #config.groups - 1)
        .. ', macros ' .. config.macro .. '-' .. (config.macro + (#config.groups + 1) * count - 1)
        .. ', images ' .. config.image .. '-' .. (config.image + (#config.groups + 3) * count - 1))
end
