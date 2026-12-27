-- The Picker Plugin v@build:version - @build:repo
-- (c) 2026 Locardium - MIT + Commons Clause (see LICENSE).
-- Licensed under MIT with the Commons Clause: may not be sold. Full text: @build:repo/blob/main/LICENSE
--
-- grandMA2 plugin entry point (source template).
-- build.py bundles shared/, modules/ and web/ into dist/the-picker-plugin.lua,
-- because the MA2 plugin pool loads a single Lua file.
-- Image/layout XML structure follows Florian ANAYA's ColorPicker v12:
-- https://github.com/FlorianANAYA/GrandMA2-help/tree/master/ColorPicker
-- Uses existing color presets or direct RGB/wheel values; never uses At Gel.

-- @build:shared

local panel = {modules={}, maxGroups=8, macroCount=80, marker='ThePickerPlugin:v1', version='@build:version', repository='@build:repo'}
compatibility.installed = panel.version

-- Module contract: a file in modules/ returns {order=<unique number>, install=function(panel) ... end}.
-- install() attaches the module's functions to the shared panel table. Lower order installs first.
local function registerModule(name, load)
    assert(panel.modules[name] == nil, 'Duplicate module: ' .. name)
    local ok, module = pcall(load)
    if not ok then error('Module ' .. name .. ' failed to load: ' .. tostring(module), 0) end
    assert(type(module) == 'table' and type(module.order) == 'number' and type(module.install) == 'function',
        'Invalid module contract: ' .. name)
    panel.modules[name] = module
end

-- @build:modules

local function installModules()
    local installOrder = {}
    for name, module in pairs(panel.modules) do
        installOrder[#installOrder + 1] = {name=name, module=module}
    end
    table.sort(installOrder, function(a, b) return a.module.order < b.module.order end)
    for index, entry in ipairs(installOrder) do
        local previous = installOrder[index - 1]
        -- Build the message only on failure: previous is nil for the first module.
        if previous and previous.module.order == entry.module.order then
            error('Modules share the same order: ' .. previous.name .. ' and ' .. entry.name, 0)
        end
        local ok, reason = pcall(entry.module.install, panel)
        if not ok then error('Module ' .. entry.name .. ' failed to install: ' .. tostring(reason), 0) end
    end
end

installModules()

local function start()
    -- The active copy is shared by every loaded copy of this plugin; loading a show or importing the plugin creates a new one.
    local active=ThePickerPluginActive
    if active==panel and panel.resumeWaiting() then return end
    -- A copy that only waits for its page gives way to this one: it notices and closes its session.
    if active and not (type(active)=='table' and active.waiting) then
        panel.inform('ERROR','The plugin is already running. Wait until it finishes.')
        return
    end
    ThePickerPluginActive=panel
    gma.feedback('The Picker Plugin v'..panel.version..' - '..(panel.repository:gsub('^https?://','')))
    panel.startLog()
    local ok,reason=pcall(panel.openWeb)
    if ThePickerPluginActive==panel then ThePickerPluginActive=false end
    -- Whatever ended the session (a saved page, Cancel or an error), its page and marker file must not outlive it.
    if panel.activeSession then pcall(panel.removeSessionHtml,panel.activeSession);panel.activeSession=nil end
    if not ok then panel.inform('ERROR',tostring(reason)) end
end

return start, function()
    if ThePickerPluginActive==panel then
        panel.log('ERROR','The plugin was stopped before it finished.')
        ThePickerPluginActive=false
    end
    if panel.activeSession then pcall(panel.removeSessionHtml,panel.activeSession);panel.activeSession=nil end
end
