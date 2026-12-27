-- User-variable settings and the show inventory (groups, color presets, existing layouts).
return {order=10, install=function(panel)
    local function address(kind, id)
        return kind == 'Preset 4' and ('Preset 4.' .. id) or (kind .. ' ' .. id)
    end
    local function readVar(key)
        local value = gma.user.getvar(key)
        return value
    end

    local function readList(value)
        local result, seen = {}, {}
        for token in tostring(value or ''):gmatch('%d+') do
            local id = tonumber(token)
            if id > 0 and id <= objectLimit and not seen[id] then
                result[#result + 1], seen[id] = id, true
            end
        end
        return result
    end

    function panel.name(kind, id)
        local object = handle(address(kind, id))
        return object and (gma.show.getobj.label(object) or (kind .. ' ' .. id)) or ('Missing ' .. kind .. ' ' .. id)
    end

    function panel.discover(kind)
        local result = {}
        -- Preset child indices can differ from pool addresses. Resolve actual
        -- Color pool slots on every launch instead of deriving IDs from children.
        if kind == 'Preset 4' then
            for id = 1, objectLimit do
                if handle(address(kind, id)) then result[#result + 1] = id end
                if id % 500 == 0 then gma.sleep(0.001) end
            end
            return result
        end
        local pool = handle(kind)
        if pool and gma.show.getobj.amount and gma.show.getobj.child then
            for index = 0, gma.show.getobj.amount(pool) - 1 do
                local child = gma.show.getobj.child(pool, index)
                local id = child and tonumber(gma.show.getobj.number(child))
                if child and kind == 'Preset 4' and gma.show.getobj.index then id = gma.show.getobj.index(child) + 1 end
                if id and id > 0 then result[#result + 1] = id end
            end
        else
            for id = 1, objectLimit do
                if handle(address(kind, id)) then result[#result + 1] = id end
                if id % 500 == 0 then gma.sleep(0.001) end
            end
        end
        table.sort(result)
        return result
    end

    function panel.loadSettings()
        panel.groups = readList(readVar('TPPS_GROUPS'))
        local presets = readList(readVar('TPPS_PRESETS'))
        panel.presets = #presets == #palette and presets or {32,33,34,35,37,38,39,40,41,42,43,44}
        panel.executor = readVar('TPPS_EXECUTOR') or '1.101'
        panel.fade = tonumber(readVar('TPPS_FADE')) or 0
        panel.repairId = tonumber(readVar('TPPS_REPAIR')) or 0
        panel.lastPickerId = tonumber(readVar('TPPS_RESULT'))
        panel.layoutId = tonumber(readVar('TPPS_LAYOUT'))
        panel.macroStart = tonumber(readVar('TPPS_MACRO'))
        panel.imageStart = tonumber(readVar('TPPS_IMAGE'))
        panel.view = 'main'
        panel.groupPage, panel.presetPage = 1, 1
    end

    function panel.saveSettings()
        gma.user.setvar('TPPS_GROUPS', table.concat(panel.groups, ','))
        gma.user.setvar('TPPS_PRESETS', table.concat(panel.presets, ','))
        gma.user.setvar('TPPS_EXECUTOR', panel.executor)
        gma.user.setvar('TPPS_FADE', tostring(panel.fade))
        gma.user.setvar('TPPS_REPAIR', tostring(panel.repairId))
        gma.user.setvar('TPPS_RESULT', tostring(panel.lastPickerId or 0))
        gma.user.setvar('TPPS_LAYOUT', tostring(panel.layoutId))
        gma.user.setvar('TPPS_MACRO', tostring(panel.macroStart))
        gma.user.setvar('TPPS_IMAGE', tostring(panel.imageStart))
    end

    function panel.refreshInventory()
        panel.availableGroups = panel.discover('Group')
        panel.availablePresets = panel.discover('Preset 4')
        panel.repairLayouts = {}
        -- Pickers this version must not touch, with the version each one needs.
        panel.newerPickers = {}
        for _, id in ipairs(panel.discover('Layout')) do
            local name = panel.name('Layout', id)
            if name == 'Color Picker' then
                -- A layout that cannot be exported stays listed, so the operation that needs it reports why.
                local read, required = pcall(function() return compatibility.missingVersion(id, exportLayoutXml(id)) end)
                if read and required then
                    panel.newerPickers[#panel.newerPickers + 1] = {id=id, version=required}
                    panel.log('ERROR', compatibility.explain(id, required))
                else panel.repairLayouts[#panel.repairLayouts + 1] = id end
            end
        end
        if panel.repairId == 0 and #panel.repairLayouts == 1 then panel.repairId = panel.repairLayouts[1] end
    end
end}
