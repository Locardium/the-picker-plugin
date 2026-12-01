-- order: 40
-- grandMA2 helpers: object handles, free-slot search, XML import and macro/layout element builders.
local function handle(object)
    return gma.show.getobj.handle(object)
end

-- Native MA2 progress bar. Every call is a no-op when this MA2 version has no gma.gui.progress,
-- and the bar never exceeds its range. Callers must stop() it on every path, errors included.
local function startProgress(title, total)
    local bar = {done = 0}
    local api = gma.gui and gma.gui.progress
    local started, id
    if api and api.start and total and total > 0 then started, id = pcall(api.start, title) end
    if not started or id == nil then
        function bar.step() end
        function bar.stop() end
        return bar
    end
    pcall(api.setrange, id, 0, total)
    function bar.step(text)
        bar.done = math.min(bar.done + 1, total)
        pcall(api.set, id, bar.done)
        if text then pcall(api.settext, id, title .. ' - ' .. text) end
    end
    function bar.stop()
        if bar.stopped then return end
        bar.stopped = true
        pcall(api.stop, id)
    end
    return bar
end

local function findFreeRange(kind, count, first)
    local candidate = first or 1
    while candidate + count - 1 <= objectLimit do
        local available = true
        for id = candidate, candidate + count - 1 do
            if handle(kind .. ' ' .. id) then
                candidate, available = id + 1, false
                break
            end
        end
        if available then return candidate end
    end
    error('No free range available for ' .. kind)
end

local xmlHeader = '<?xml version="1.0" encoding="utf-8"?><MA xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="http://schemas.malighting.de/grandma2/xml/MA" xsi:schemaLocation="http://schemas.malighting.de/grandma2/xml/MA http://schemas.malighting.de/grandma2/xml/3.7.0/MA.xsd" major_vers="1" minor_vers="0" stream_vers="0">'

local function importXml(filename, content, target, overwrite, folder)
    local directory = gma.show.getvar('PATH') .. '/' .. (folder or 'importexport')
    local path = directory .. '/' .. filename
    -- Refuse to overwrite a file left by an earlier interrupted installation.
    local existing = io.open(path, 'rb')
    if existing then existing:close(); error('Temporary file already exists: ' .. path) end
    local file, reason = io.open(path, 'wb')
    if not file then error('Cannot write ' .. path .. ': ' .. tostring(reason)) end
    local written, writeReason = file:write(content)
    file:close()
    if not written then
        os.remove(path)
        error('Cannot write XML: ' .. tostring(writeReason))
    end
    gma.cmd('Import ' .. quote(filename) .. ' At ' .. target .. (overwrite and ' /o' or '') .. ' /nc /p=' .. quote(directory))
    gma.sleep(0.05)
    os.remove(path)
    if not handle(target) then error('Import failed for ' .. target .. '.') end
end

local function imageXml(asset, name)
    return xmlHeader .. '<UserImage index="0" name="' .. xmlEscape(name)
        .. '" hasTransparency="false" width="29" height="29"><Image>'
        .. asset .. '</Image></UserImage></MA>'
end

local function layoutButton(macroId, imageId, name, x, y)
    return '<LayoutCObject font_size="Small" center_x="' .. x .. '" center_y="' .. y
        .. '" size_h="1" size_w="1" background_color="000000" border_color="000000"'
        .. ' icon="None" show_id="0" show_name="0" show_type="0" function_type="Simple"'
        .. ' select_group="1" image_size="Fit"><image><No>8</No><No>' .. imageId
        .. '</No></image><CObject name="' .. xmlEscape(name)
        .. '"><No>13</No><No>1</No><No>' .. macroId .. '</No></CObject></LayoutCObject>'
end

local function layoutLabel(name, y, x, width, height)
    return '<LayoutElement text_align_flags="18" center_x="' .. (x or -1.7) .. '" center_y="' .. y
        .. '" size_h="' .. (height or 1) .. '" size_w="' .. (width or 3) .. '" background_color="00000000" border_color="00000000"'
        .. ' icon="None" text="' .. xmlEscape(name)
        .. '" show_id="0" show_name="1" show_type="0" show_dimmer_bar="Off"'
        .. ' show_dimmer_value="Off" select_group="1"><image /></LayoutElement>'
end

local function createMacro(id, name, commands, color)
    local address = 'Macro 1.' .. id
    -- XML preserves the quotes required by Lua callbacks. Macro XML files belong
    -- in macros/, unlike images/layouts, which are imported from importexport/.
    local text = {xmlHeader, '<Macro index="0" name="' .. xmlEscape(name) .. '">'}
    for index, command in ipairs(commands) do
        text[#text + 1] = '<Macroline index="' .. (index - 1) .. '" delay="0"><text>'
            .. xmlEscape(command) .. '</text></Macroline>'
    end
    text[#text + 1] = '</Macro></MA>'
    importXml('the-picker-plugin-macro-' .. id .. '.xml', table.concat(text), address, handle(address) ~= nil, 'macros')
    for index, command in ipairs(commands) do
        local line = address .. '.' .. index
        local lineHandle = handle(line)
        if not lineHandle then error('Macro line was not created: ' .. line) end
        local stored = gma.show.property.get(lineHandle, 'CMD')
        -- MA2 canonicalizes keywords. Lua callback contents remain case-sensitive;
        -- generated lighting commands contain only keywords, options and addresses.
        local expected = command:gsub('^%a+', string.lower)
        local actual = tostring(stored or ''):gsub('\27%[[%d;]*m', ''):gsub('^%a+', string.lower)
        if not expected:match('^lua%s') then
            expected, actual = expected:lower(), actual:lower()
        end
        if actual ~= expected then
            error('Macro command was not imported correctly: ' .. line .. '. Check Command Line Feedback.')
        end
    end
    gma.cmd('Appearance ' .. address .. ' /r=' .. color[1]
        .. ' /g=' .. color[2] .. ' /b=' .. color[3])
end
