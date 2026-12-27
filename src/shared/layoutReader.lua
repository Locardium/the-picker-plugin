-- order: 50
-- Reads an existing picker layout so Edit and Repair can reuse its objects.
local function exportLayoutXml(id)
    local filename = 'the-picker-plugin-repair-audit-' .. id .. '.xml'
    gma.cmd('SelectDrive 1')
    gma.cmd('Export Layout ' .. id .. ' ' .. quote(filename) .. ' /o /p=' .. quote(gma.show.getvar('PATH') .. '/importexport'))
    gma.sleep(0.1)
    local auditPath = gma.show.getvar('PATH') .. '/importexport/' .. filename
    local file = io.open(auditPath, 'rb')
    if not file then error('Cannot read exported layout for repair.') end
    local data = file:read('*a'); file:close()
    os.remove(auditPath)
    return data
end

local function readExistingLayout(id)
    if not handle('Layout ' .. id) then error('Layout ' .. id .. ' does not exist.') end
    local layoutName = gma.show.getobj.label(handle('Layout ' .. id))
    if layoutName ~= 'Color Picker' then
        error('Repair only accepts a layout named Color Picker.')
    end
    local data = exportLayoutXml(id)
    local required = compatibility.missingVersion(id, data)
    if required then error(compatibility.explain(id, required), 0) end
    local macros, images = {}, {}
    for element in data:gmatch('<LayoutCObject[%s>].-</LayoutCObject>') do
        local macro = element:match('<CObject[^>]*>%s*<No>13</No>%s*<No>1</No>%s*<No>(%d+)</No>')
        local image = element:match('<image[^>]*>%s*<No>8</No>%s*<No>(%d+)</No>')
        if not image then error('Unexpected layout element. Repair canceled.') end
        if macro then macros[#macros + 1] = tonumber(macro) end
        images[#images + 1] = tonumber(image)
    end
    -- New pickers keep range/group metadata on their macros, including hidden
    -- disabled slots. This allows sparse color-wheel rows to be repaired safely.
    local marker
    for _, macroId in ipairs(macros) do
        local object = handle('Macro 1.' .. macroId)
        local info = object and gma.show.property.get(object, 'Info') or ''
        if tostring(info):match('^TPPW[23] L=' .. id .. ' ') then marker=info;break end
    end
    if marker then
        local macroStart,imageStart,rowCount=tostring(marker):match(' M=(%d+) I=(%d+) R=(%d+)')
        macroStart,imageStart,rowCount=tonumber(macroStart),tonumber(imageStart),tonumber(rowCount)
        assert(macroStart and imageStart and rowCount and rowCount>=1 and rowCount<=90,'Invalid picker metadata.')
        local version=tonumber(tostring(marker):match('^TPPW(%d)'))
        local count=version==3 and tonumber(tostring(marker):match(' C=(%d+)')) or 12
        assert(count and count>=1 and count<=24,'Invalid picker palette size.')
        local prefix='TPPW'..version..' L='..id..' M='..macroStart..' I='..imageStart..' R='..rowCount..(version==3 and ' C='..count or '')
        local config={layout=id,macro=macroStart,image=imageStart,rowCount=rowCount,allowExisting=true,
            groupExecutors={},originalEnabled={},groupOrder={},colorCount=count,version=version}
        local seenImages={}
        for _, imageId in ipairs(images) do seenImages[imageId]=true end
        for row=1,rowCount do
            local object=handle('Macro 1.'..(macroStart+count*row))
            local info=tostring(object and gma.show.property.get(object,'Info') or '')
            assert(info==prefix or info:sub(1,#prefix+1)==prefix..' ','Picker row ownership changed.')
            local groupId,executor=info:match(' G=(%d+) E=(%d+%.%d+)')
            groupId=tonumber(groupId)
            assert(groupId and executor and not config.groupExecutors[groupId],'Invalid picker row mapping.')
            config.groupExecutors[groupId]=executor
            config.groupOrder[row]=groupId
            local enabled={}
            for column=1,count do
                enabled[column]=seenImages[imageStart+3*count+(row-1)*count+column-1] or false
            end
            config.originalEnabled[groupId]=enabled
        end
        for offset=0,(rowCount+1)*count-1 do
            local object=handle('Macro 1.'..(macroStart+offset))
            local info=tostring(object and gma.show.property.get(object,'Info') or '')
            assert(info==prefix or info:sub(1,#prefix+1)==prefix..' ','Macro '..(macroStart+offset)..' is missing or no longer belongs to this picker. Use Check & fix to recreate it.')
        end
        return config
    end
    if #images < 24 or #images % #palette ~= 0 then error('Unexpected picker size. Repair canceled.') end
    table.sort(macros); table.sort(images)
    for index = 2, #images do
        if images[index] ~= images[1] + index - 1 then
            error('Picker ranges were changed. Automatic repair is not available.')
        end
    end
    local reuseMacros = #macros == #images
    for index = 2, #macros do
        if macros[index] ~= macros[1] + index - 1 then reuseMacros = false end
    end
    local macroStart = reuseMacros and macros[1] or findFreeRange('Macro', #images)
    return {layout=id, macro=macroStart, image=images[1] - 2 * #palette,
        rowCount=#images / #palette - 1, colorCount=#palette, allowExisting=true}
end
