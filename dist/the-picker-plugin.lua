-- The Picker Plugin v1.1.0 - https://github.com/Locardium/the-picker-plugin
-- (c) 2026 Locardium - MIT + Commons Clause (see LICENSE).
-- Licensed under MIT with the Commons Clause: may not be sold. Full text: https://github.com/Locardium/the-picker-plugin/blob/main/LICENSE
--
-- grandMA2 plugin entry point (source template).
-- build.py bundles shared/, modules/ and web/ into dist/the-picker-plugin.lua,
-- because the MA2 plugin pool loads a single Lua file.
-- Image/layout XML structure follows Florian ANAYA's ColorPicker v12:
-- https://github.com/FlorianANAYA/GrandMA2-help/tree/master/ColorPicker
-- Uses existing color presets or direct RGB/wheel values; never uses At Gel.

-- Original 29x29 PNG icons (empty and full) for each default color, taken from a reference show.
local imageAssets = {
    ["white"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAD5JREFUSEvtzbEJAEEMxED337Q/EleB3okGFjbT7IHb6MzoQ1FlKKoMRZWhqDIUVYaiylBUGYoqw3s/OojufqQvy3tgNH2AAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADNJREFUSEvtzbEBACAMhMA3+++sFlmBr7iGknO/lM22yinKKcopyinKKcopyinKKcopKHlVzgQ2NOHW1gAAAABJRU5ErkJggg=="},
    ["red"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEtJREFUSEtjfCuj8p+BzoAJStMVwH0q/OQOWICWAGgXmB4Qn45aSlMwailNwailNAWjltIUjFpKUzBqKU3BqKU0BSPH0pHSrWBgAAB5Cwm8DwRmagAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADhJREFUSEvtzaEBACAMxMCHOSq7/2bMAIYVUpUzkVmn+mbY/h3lFOUU5RTlFOUU5RTlFOUU5RSUPFL/Ambb33zgAAAAAElFTkSuQmCC"},
    ["orange"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEtJREFUSEtj/F+v/p+BzoAJStMVwH3K2HgTLEBLALQLTA+IT0ctpSkYtZSmYNRSmoJRS2kKRi2lKRi1lKZg1FKagpFj6UjpVjAwAAC1LAskJT4xSgAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADZJREFUSEvtzTEBACAMxMAvZpBZ6WXBQjrlloyp6TtZdn5XOUU5RTlFOUU5RTlFOUU5RTkFJQ+I8ALezjtwTQAAAABJRU5ErkJggg=="},
    ["yellow"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEdJREFUSEvt17ENACAIBVFwAPef0wXQEOMGhwX/NYTqQonHsrBi485S71KfuaNOK325VFGUoihFUYqiFEUpilIU1Sfa5a0w2yiFCwhopt8TAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADVJREFUSEvtzaEBADAIxMCn+0/LAmC6QlA5E5mazuTY+z3lFOUU5RTlFOUU5RTlFOUU5RSULHgHAyrZU5LSAAAAAElFTkSuQmCC"},
    ["green"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEtJREFUSEtjVNro85+BzoAJStMVwH16z38LWICWAGgXmB4Qn45aSlMwailNwailNAWjltIUjFpKUzBqKU3BqKU0BSPH0pHSrWBgAAAI0wmSgnfciwAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADhJREFUSEvtzTEBACAMxMAHKdVTsyiEBQvplFsyZtXpm2H7d5RTlFOUU5RTlFOUU5RTlFOUU1DyAJiLAlhb7UeBAAAAAElFTkSuQmCC"},
    ["sea-green"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEVJREFUSEvt1zEKADAIBEHNxyUvNyCBvGBN4U1z5WKpW0Zas3W31bvUdw0qo+bLpYqiFEUpilIUpShKUZSiqDnRKW+F2QFojwmvTs6DeQAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADRJREFUSEvtzaEBADAIxMCnizM6mK4QVM5EpjI9OfZ+TzlFOUU5RTlFOUU5RTlFOUU5BSULguICt7Z6v74AAAAASUVORK5CYII="},
    ["cyan"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAENJREFUSEvt17ENADAIA0GT/XcmUoTEBE8KfA3lyyWhzNSwU3dUL414B1WpL0sdRTmKchTlKMpRlKMoR1F7olveCukCc9ILLyYRfAsAAAAASUVORK5CYII=", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADNJREFUSEvtzaEBADAMhMBv9t/5a7ICUZxB8tI2x2Z7yinKKcopyinKKcopyinKKcopKPkiSwM39hINuQAAAABJRU5ErkJggg=="},
    ["lavender"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEVJREFUSEvt1zEOACAIBEHw48SXY6ImvmCx4Kah3FyJW2RasXFvqbd0+j6oOKkvSxVFKYpSFKUoSlGUoihFUX2iXd4KswVnDwmvumzpawAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADRJREFUSEvtzaEBADAIxMCnizM6mK4QVM5EptIzOfZ+TzlFOUU5RTlFOUU5RTlFOUU5BSULgmICt6Bo09oAAAAASUVORK5CYII="},
    ["blue"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEJJREFUSEvt17ENACAMxMCH/XcOSFCwgKHA1ySdlTItqcplfc+rjkvnilupJ5caRRlFGUUZRRlFGUUZRf0T/eWtSAYmsAcyOG9ShgAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADNJREFUSEvtzaEBACAQgEB0/53f4gp84gqRAzMsu7+rmqqaqpqqmqqaqpqqmqqaqpqK4AHvuAI4qQNX1AAAAABJRU5ErkJggg=="},
    ["violet"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEdJREFUSEvt1zEKACAMBMHTj4svjxLEH6wWuWkCaZaUaUMReqyf+dS9dKrlgrRbOb9c6ijKUZSjKEdRjqIcRTmKqhOt8lZIC2mMCa8XElxgAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADRJREFUSEvtzaEBADAIxMCnizM6mK4QVM5EpjozOfZ+TzlFOUU5RTlFOUU5RTlFOUU5BSULguECt7P3Ct0AAAAASUVORK5CYII="},
    ["magenta"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAENJREFUSEvt1zEOACAIBMHD//8ZiTH+YLHghoJyQ0mkMtVs3d3qXRo1tGqd/eVSR1GOohxFOYpyFOUoylHUnOiUt0Lad88LL7kJMLMAAAAASUVORK5CYII=", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADNJREFUSEvtzaEBADAMhMBv9t/5a7ICUZxB8po2x2Z7yinKKcopyinKKcopyinKKcopKPkjSgM3lwH7ngAAAABJRU5ErkJggg=="},
    ["pink"] = {"iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEdJREFUSEvt1zEKACAMBMHTj4svjxLEH6wWuWkCaZaUaaEReqyf+dS9tGnmgrRbOb9c6ijKUZSjKEdRjqIcRTmKqhOt8lZIC2yMCa8Uk0OJAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAADRJREFUSEvtzaEBADAIxMCnizM6mK4QVM5EpiY9OfZ+TzlFOUU5RTlFOUU5RTlFOUU5BSULg+ECt43v1qAAAAAASUVORK5CYII="},
}

-- Default 12-color palette and the highest object number the plugin uses.
local palette = {
    {name="White", key="white", rgb={100.0,100.0,100.0}},
    {name="Red", key="red", rgb={92.9412,10.9804,14.1176}},
    {name="Orange", key="orange", rgb={100.0,49.8039,15.2941}},
    {name="Yellow", key="yellow", rgb={100.0,94.902,0.0}},
    {name="Green", key="green", rgb={13.3333,69.4118,29.8039}},
    {name="Sea Green", key="sea-green", rgb={0.0,100.0,49.8039}},
    {name="Cyan", key="cyan", rgb={0.0,100.0,100.0}},
    {name="Lavender", key="lavender", rgb={0.0,49.8039,100.0}},
    {name="Blue", key="blue", rgb={0.0,0.0,100.0}},
    {name="Violet", key="violet", rgb={49.8039,0.0,100.0}},
    {name="Magenta", key="magenta", rgb={100.0,0.0,100.0}},
    {name="Pink", key="pink", rgb={100.0,0.0,49.8039}},
}
local objectLimit = 9999

-- String helpers for XML escaping, MA command quoting and hex-encoded metadata.
local function xmlEscape(value)
    return tostring(value):gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;')
        :gsub('"', '&quot;'):gsub("'", '&apos;')
end

local function xmlUnescape(value)
    return (tostring(value):gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&quot;', '"'):gsub('&apos;', "'"):gsub('&amp;', '&'))
end

local function quote(value)
    return '"' .. tostring(value):gsub('["\r\n]', ' ') .. '"'
end

local function hexString(value)
    return tostring(value):gsub('.',function(c) return string.format('%02x',c:byte()) end)
end

local function unhexString(value)
    assert(type(value)=='string' and #value%2==0 and not value:find('[^%x]'),'Invalid picker text metadata.')
    return (value:gsub('%x%x',function(pair) return string.char(tonumber(pair,16)) end))
end

-- Packs MA2 object exports into base64 characters and unpacks them.
-- MA2 runs about 100,000 Lua instructions per second, so nothing here loops over single characters: repeated
-- lines are found line by line and the rest is left to string functions, which run at full speed.
local compression = {}

do
    local alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    -- Control characters never appear in XML, so they can stand for something else.
    local digits, wordBreak, manyEqual, someEqual = '\1', '\2', '\3', '\4'
    local streamCount, longestCode, stretchWidth, damaged = 5, 15, 9, 'Compressed data is damaged.'

    local function toBits(value, count)
        local bits = {}
        for position = count, 1, -1 do
            bits[position] = value % 2 == 1 and '1' or '0'
            value = math.floor(value / 2)
        end
        return table.concat(bits)
    end

    local function countSymbols(text)
        local weights = {}
        for symbol = 0, 255 do
            local character = string.char(symbol)
            if text:find(character, 1, true) then
                local _, amount = text:gsub(character:match('%w') or '%' .. character, '')
                weights[#weights + 1] = {symbol=symbol, weight=amount}
            end
        end
        return weights
    end

    -- Huffman code length of every symbol, as symbols grouped by length.
    local function groupByLength(weights)
        while true do
            local keys, nodes = {}, {}
            for index, entry in ipairs(weights) do keys[index] = entry.weight * 256 + entry.symbol end
            table.sort(keys)
            for index, key in ipairs(keys) do nodes[index] = {weight=math.floor(key / 256), symbol=key % 256} end
            local leaf, joined, leaves = 1, #nodes + 1, #nodes
            local function lightest()
                local fromLeaves = leaf <= leaves and (not nodes[joined] or nodes[leaf].weight <= nodes[joined].weight)
                if fromLeaves then leaf = leaf + 1; return nodes[leaf - 1] end
                joined = joined + 1
                return nodes[joined - 1]
            end
            for _ = 2, leaves do
                local first, second = lightest(), lightest()
                local parent = {weight=first.weight + second.weight}
                first.parent, second.parent = parent, parent
                nodes[#nodes + 1] = parent
            end
            local groups, longest = {}, 0
            for length = 1, longestCode do groups[length] = {} end
            for index = #nodes, 1, -1 do
                local node = nodes[index]
                node.depth = node.parent and node.parent.depth + 1 or 0
                if node.symbol then
                    local length = math.max(node.depth, 1)
                    longest = math.max(longest, length)
                    if length <= longestCode then table.insert(groups[length], node.symbol) end
                end
            end
            if longest <= longestCode then return groups end
            for _, entry in ipairs(weights) do entry.weight = math.ceil(entry.weight / 2) end
        end
    end

    -- Both sides rebuild the same codes from the groups alone.
    local function eachCode(groups, use)
        local code = 0
        for length = 1, longestCode do
            for _, symbol in ipairs(groups[length]) do
                use(toBits(code, length), string.char(symbol))
                code = code + 1
            end
            code = code * 2
        end
    end

    local function encode(text)
        local groups = groupByLength(countSymbols(text))
        local header, codes = {toBits(#text, 24)}, {}
        for length = 1, longestCode do header[#header + 1] = toBits(#groups[length], 9) end
        for length = 1, longestCode do
            for _, symbol in ipairs(groups[length]) do header[#header + 1] = toBits(symbol, 8) end
        end
        eachCode(groups, function(bits, character) codes[character] = bits end)
        return table.concat(header) .. text:gsub('.', codes)
    end

    -- Returns the decoded text and where the next one starts.
    local function decode(bits, position)
        local function number(count)
            local value = tonumber(bits:sub(position, position + count - 1), 2)
            assert(value and position + count - 1 <= #bits, damaged)
            position = position + count
            return value
        end
        local size, groups, amounts = number(24), {}, {}
        for length = 1, longestCode do amounts[length] = number(9) end
        for length = 1, longestCode do
            groups[length] = {}
            for index = 1, amounts[length] do groups[length][index] = number(8) end
        end
        local characters = {}
        eachCode(groups, function(code, character) characters[code] = character end)
        -- Short stretches repeat constantly, so each one is worked out once with every character that fits in it.
        local texts, sizes, widths = {}, {}, {}
        local function readStretch(stretch)
            local found, used, length = {}, 0, 1
            while used + length <= #stretch do
                local character = characters[stretch:sub(used + 1, used + length)]
                if character then found[#found + 1] = character; used, length = used + length, 1
                else length = length + 1 end
            end
            texts[stretch], sizes[stretch], widths[stretch] = table.concat(found), #found, used
        end
        local function readOne()
            for length = 1, longestCode do
                local character = characters[bits:sub(position, position + length - 1)]
                if character then position = position + length; return character end
            end
            error(damaged, 0)
        end
        local parts, count, done, last = {}, 0, 0, stretchWidth - 1
        local cut = string.sub
        while done < size do
            local stretch = cut(bits, position, position + last)
            local amount = sizes[stretch]
            if not amount then readStretch(stretch); amount = sizes[stretch] end
            count = count + 1
            if amount > 0 and done + amount <= size then
                parts[count], position, done = texts[stretch], position + widths[stretch], done + amount
            else
                -- A code longer than the stretch, or the end of this text.
                parts[count], done = readOne(), done + 1
            end
        end
        return table.concat(parts), position
    end

    -- Splits the text into distinct lines and the order they are used in, with repeated blocks as copies.
    local function readLines(text)
        local ids, distinct, order = {}, {}, {}
        for line in (text .. '\n'):gmatch('([^\n]*)\n') do
            local id = ids[line]
            if not id then id = #distinct + 1; ids[line], distinct[id] = id, line end
            order[#order + 1] = id
        end
        return distinct, order
    end

    local function packOrder(order)
        local steps, latest, position, seen, size = {}, {}, 1, 0, #order
        while position <= size do
            local id = order[position]
            local start = latest[id * 1048576 + (order[position + 1] or 0)]
            local length = 1
            if start then
                length = 2
                while position + length <= size and order[start + length] == order[position + length] do length = length + 1 end
                steps[#steps + 1] = 'c' .. length .. ',' .. (position - start)
            elseif id > seen then steps[#steps + 1] = 'n'; seen = id
            else steps[#steps + 1] = 'r' .. (seen - id) end
            for index = position, position + length - 1 do
                latest[order[index] * 1048576 + (order[index + 1] or 0)] = index
            end
            position = position + length
        end
        return table.concat(steps)
    end

    -- Lines that only differ in their numbers share a template; numbers are stored as the change since its last use.
    local function packLines(distinct)
        local ids, templates, uses, numbers, previous = {}, {}, {}, {}, {}
        for _, line in ipairs(distinct) do
            local template, amount = line:gsub('%d+', digits)
            local id = ids[template]
            if id then uses[#uses + 1] = 'r' .. (#templates - id)
            else id = #templates + 1; ids[template], templates[id] = id, template; uses[#uses + 1] = 'n' end
            if amount > 0 then
                local before, current, index = previous[id], {}, 0
                for number in line:gmatch('%d+') do
                    index = index + 1
                    current[index] = number
                    local old = before and before[index]
                    if old == number then numbers[#numbers + 1] = '='
                    elseif old and #number < 9 and #old < 9 and not number:find('^0.') and not old:find('^0.') then
                        local change = tonumber(number) - tonumber(old)
                        numbers[#numbers + 1] = change > 0 and '+' .. change or tostring(change)
                    else numbers[#numbers + 1] = ' ' .. number end
                end
                previous[id] = current
            end
        end
        local changes = table.concat(numbers):gsub('========', manyEqual):gsub('===', someEqual)
        return templates, table.concat(uses), changes
    end

    -- Words are written as one or two characters: their position in the word list.
    local function packWords(text)
        local codes, words, coded = {}, {}, {}
        local function add(word)
            local code = codes[word]
            if not code then
                local index = #words
                words[index + 1] = word
                code = index < 200 and string.char(index + 56)
                    or string.char(math.floor((index - 200) / 256), (index - 200) % 256)
                assert(index < 14536, 'The picker data has too many different words.')
                codes[word] = code
            end
            coded[#coded + 1] = code
        end
        for word, separator in text:gmatch('(%w*)(%W*)') do
            if word ~= '' then add(word) end
            if separator ~= '' then add(separator) end
        end
        return table.concat(words, wordBreak), table.concat(coded)
    end

    function compression.pack(text)
        assert(not text:find('[\1-\8]'), 'The picker data has unexpected control characters.')
        local distinct, order = readLines(text)
        local templates, uses, numbers = packLines(distinct)
        local words, coded = packWords(table.concat(templates, '\n'))
        local bits = {}
        for index, stream in ipairs({packOrder(order), uses, numbers, words, coded}) do bits[index] = encode(stream) end
        bits = table.concat(bits)
        bits = bits .. ('0'):rep(-#bits % 6)
        local characters = {}
        for index = 0, 63 do characters[toBits(index, 6)] = alphabet:sub(index + 1, index + 1) end
        return (bits:gsub('......', characters))
    end

    function compression.unpack(packed)
        local values = {}
        for index = 0, 63 do values[alphabet:sub(index + 1, index + 1)] = toBits(index, 6) end
        local bits = packed:gsub('.', values)
        assert(not bits:find('[^01]'), damaged)
        local streams, position = {}, 1
        for index = 1, streamCount do streams[index], position = decode(bits, position) end
        local order, uses, numbers, wordList, coded = streams[1], streams[2], streams[3], streams[4], streams[5]

        local words, parts = {}, {}
        for word in (wordList .. wordBreak):gmatch('([^\2]*)\2') do words[#words + 1] = word end
        for high, low in coded:gmatch('([\0-\55]?)(.)') do
            local index = high == '' and low:byte() - 56 or high:byte() * 256 + low:byte() + 200
            parts[#parts + 1] = assert(words[index + 1], damaged)
        end
        local templates = {}
        for template in (table.concat(parts) .. '\n'):gmatch('([^\n]*)\n') do templates[#templates + 1] = template end

        local nextNumber = numbers:gsub(manyEqual, '========'):gsub(someEqual, '==='):gmatch('([=+%- ])(%d*)')
        local distinct, previous, used = {}, {}, 0
        for kind, back in uses:gmatch('(%a)(%d*)') do
            local id = kind == 'n' and used + 1 or used - tonumber(back)
            if kind == 'n' then used = id end
            local before, current, index = previous[id], {}, 0
            distinct[#distinct + 1] = assert(templates[id], damaged):gsub(digits, function()
                index = index + 1
                local sign, amount = nextNumber()
                assert(sign, damaged)
                local value = amount
                if sign == '=' then value = before[index]
                elseif sign ~= ' ' then
                    value = tostring(tonumber(before[index]) + (sign == '+' and tonumber(amount) or -tonumber(amount)))
                end
                current[index] = value
                return value
            end)
            if index > 0 then previous[id] = current end
        end

        local lines, seen = {}, 0
        for kind, first, second in order:gmatch('(%a)(%d*),?(%d*)') do
            if kind == 'n' then seen = seen + 1; lines[#lines + 1] = distinct[seen]
            elseif kind == 'r' then lines[#lines + 1] = distinct[seen - tonumber(first)]
            else
                local start = #lines + 1 - tonumber(second)
                assert(start >= 1, damaged)
                for index = start, start + tonumber(first) - 1 do lines[#lines + 1] = lines[index] end
            end
        end
        return table.concat(lines, '\n')
    end

    -- Detects missing or altered pieces; it is not a protection against deliberate changes.
    function compression.checksum(text)
        local sum = #text
        for part in text:gsub('[+/]', '0'):gmatch('%w%w?%w?%w?%w?%w?%w?%w?%w?%w?') do
            sum = (sum * 31 + tonumber(part, 36)) % 2147483647
        end
        local _, lowercase = text:gsub('%l', '')
        return string.format('%08x%04x', sum, lowercase % 65536)
    end
end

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

-- Minimum plugin version each picker needs. It is saved with the picker, so an older plugin can refuse a picker
-- it would misread instead of damaging it. v1.0.0 does not know about this and cannot be warned.
--
-- When a change alters what a picker saves, decide which case it is:
--   Older versions ignore it and lose nothing, even if they edit the picker: add nothing.
--   Older versions would misread it, reject it or drop it when editing: add an entry that is true only for the
--   pickers that use it, with the version that introduces it.
--   Every new picker is affected (macros, ranges, ownership record): raise the first entry.
-- Never change where the version is saved: " REQ=x.y.z" in the Info of the row macros, which starts with
-- "TPPW<number> L=<layout> ". Every version since 1.1.0 looks for it there.
local compatibility = {
    installed=nil, -- set by picker.lua
    features={
        {name='Picker format', since='1.1.0', usedBy=function() return true end},
        {name='Always instant rows', since='1.1.0', usedBy=function(config)
            for _,row in ipairs(config.rows or {}) do if row.timing=='instant' then return true end end
            return false
        end},
        {name='Whole show fade buttons', since='1.1.0', usedBy=function(config) return config.fadeScope=='show' end},
    },
}

local function isNewer(version,other)
    local major,minor,patch=version:match('^(%d+)%.(%d+)%.(%d+)$')
    local otherMajor,otherMinor,otherPatch=other:match('^(%d+)%.(%d+)%.(%d+)$')
    if major~=otherMajor then return tonumber(major)>tonumber(otherMajor) end
    if minor~=otherMinor then return tonumber(minor)>tonumber(otherMinor) end
    return tonumber(patch)>tonumber(otherPatch)
end

function compatibility.requiredBy(config)
    local required=compatibility.features[1].since
    for _,feature in ipairs(compatibility.features) do
        if feature.usedBy(config) and isNewer(feature.since,required) then required=feature.since end
    end
    return required
end

-- Version a picker needs when it is newer than this plugin, or nil. layoutXml is the exported layout.
function compatibility.missingVersion(id,layoutXml)
    local newest
    for macro in layoutXml:gmatch('<No>13</No>%s*<No>1</No>%s*<No>(%d+)</No>') do
        local object=handle('Macro 1.'..macro)
        local info=tostring(object and gma.show.property.get(object,'Info') or '')
        local required=info:match('^TPPW%d+ L='..id..' ') and info:match(' REQ=(%d+%.%d+%.%d+)')
        if required and isNewer(required,newest or compatibility.installed) then newest=required end
    end
    return newest
end

function compatibility.explain(id,required)
    return 'Layout '..id..' was made with a newer version of The Picker Plugin. It needs v'..required..' or newer and this is v'
        ..compatibility.installed..'. Update the plugin to use it here. The picker was not changed.'
end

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


local panel = {modules={}, maxGroups=8, macroCount=80, marker='ThePickerPlugin:v1', version='1.1.0', repository='https://github.com/Locardium/the-picker-plugin'}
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

registerModule("allocation", function()
-- Finds free Macro/Image/Sequence blocks in slots 5000-9999 so picker objects stay away from everyday programming.
return {order=11,install=function(panel)
    local firstSlot=5000

    function panel.findPickerRange(kind,count)
        assert(kind=='Macro' or kind=='Image' or kind=='Sequence','Unsupported picker storage pool.')
        assert(type(count)=='number' and count%1==0 and count>=1 and count<=objectLimit-firstSlot+1,'Invalid picker storage size.')
        local ok,result=pcall(findFreeRange,kind,count,firstSlot)
        assert(ok,'Cannot allocate '..count..' '..kind..' objects in slots '..firstSlot..'-'..objectLimit..'. Lower slots will not be used. '..tostring(result))
        return result
    end
end}
end)
registerModule("definitions", function()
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
end)
registerModule("deletion", function()
-- Deletes a plugin-created picker after every object is verified against its ownership record.
return {order=26,install=function(panel)
    function panel.runDeletion(plan)
        local groups={Layout={},Sequence={},Executor={},Macro={},Image={}}
        for _,record in ipairs(plan.records) do
            local kind,id=record.address:match('^(%a+) (.+)$')
            groups[kind][#groups[kind]+1]=id
        end
        local addresses={}
        for _,kind in ipairs({'Layout','Executor','Sequence','Macro','Image'}) do
            if #groups[kind]>0 then addresses[#addresses+1]=kind..' ('..#groups[kind]..'): '..table.concat(groups[kind],', ') end
        end
        local text='Delete this plugin-created picker: Layout '..plan.layout..'\n\n'
            ..table.concat(addresses,'\n')
            ..'\n\nGroups, fixtures, presets, pages and plugin files are kept.'
            ..'\nAny changed, replaced or unverifiable object blocks the entire deletion.'
        local confirmed=gma.gui.confirm('The Picker Plugin - delete owned objects',text)
        panel.log('DECISION',(confirmed and 'Confirmed: ' or 'Cancelled: ')..text)
        if not confirmed then return false end
        -- Re-read the durable record after confirmation and verify every object
        -- before the first Delete. A stale HTML/plan cannot authorize new targets.
        local current=panel.readOwnership(plan.layout)
        assert(current.owner==plan.owner,'Ownership changed after review. Nothing was deleted.')
        -- One step per object to verify and one per object to delete; the bar always stops, even on errors.
        local bar=startProgress('The Picker Plugin',#current.records*2)
        local ok,result=pcall(function()
        panel.verifyOwnership(current,bar)
        local ordered={}
        local priority={Executor=1,Layout=2,Sequence=3,Macro=4,Image=5}
        for _,record in ipairs(current.records) do ordered[#ordered+1]=record end
        table.sort(ordered,function(a,b)
            local left,right=priority[a.address:match('^(%a+)')],priority[b.address:match('^(%a+)')]
            if left==right then return a.address<b.address end
            return left<right
        end)
        for index,record in ipairs(ordered) do
            bar.step('Deleting '..index..'/'..#ordered)
            -- Keep addresses typed and singular. Never delete a pool, range or page.
            local object=panel.snapshotOwnedObject(record.address)
            assert(object.identity==record.identity and panel.matchesRecord(current,record,object),'Object changed during deletion. Deletion stopped.')
            gma.cmd('Delete '..record.address..' /nc')
            assert(not handle(record.address),'Could not delete '..record.address..'. Deletion stopped.')
        end
        return #ordered
        end)
        bar.stop()
        if not ok then error(result,0) end
        panel.clearShowData(plan.layout)
        panel.inform('RESULT','Deleted '..result..' verified plugin objects from Layout '..plan.layout..'.\nGroups, fixtures, presets and pages were kept.')
        return true
    end
end}
end)
registerModule("downloads", function()
-- Lists the places where the browser may have saved the configuration JSON.
return {order=5,install=function(panel)
    function panel.configurationPaths(session)
        local paths,seen={},{}
        local function add(directory)
            if not directory or directory=='' then return end
            local path=directory:gsub('\\','/'):gsub('/+$','')..'/'..session.filename
            if not seen[path] then
                paths[#paths+1]=path;seen[path]=true
                for revision=1,20 do paths[#paths+1]=path:gsub('%.json$','-r'..revision..'.json') end
            end
        end
        local custom=gma.user.getvar('TPPW_DOWNLOADS')
        add(custom)
        local profile=os.getenv('USERPROFILE')
        if profile then add(profile..'/Downloads') end
        add(session.directory)
        return paths
    end
end}
end)
registerModule("fixtures", function()
-- Color wheels of the patched fixtures: which fixture types a group uses and the DMX position of each slot.
return {order=22,install=function(panel)
    local maxBytes=33554432

    local function attribute(tag,name)
        local value=tag:match('%s'..name..'="([^"]*)"')
        return value and xmlUnescape(value)
    end

    local function exportXml(objects,filename)
        local root=gma.show.getvar('PATH')
        local path=root..'/importexport/'..filename
        os.remove(path)
        gma.cmd('Export '..objects..' '..quote(filename)..' /o /nc /p='..quote(root..'/importexport'))
        gma.sleep(0.05)
        local file=io.open(path,'rb')
        if not file then error('MA2 did not export '..objects..'.',0) end
        local data=file:read(maxBytes+1);file:close()
        os.remove(path)
        if not data or #data>maxBytes then error('The export of '..objects..' is too large.',0) end
        return data
    end

    -- Slots keep the first position listed for them; later ones are repeats, split colors or shakes.
    local function readSlots(channel,wheel,wheelName)
        local media={}
        for tag in wheel:gmatch('<Slot%s([^>]*)>') do media[#media+1]=' '..tag end
        local highest=0
        for value in channel:gmatch('%sto_dmx="(%d+)"') do highest=math.max(highest,tonumber(value)) end
        local fullScale=highest>65535 and 16777215 or highest>255 and 65535 or 255
        local slots,used={},{}
        for head,body in channel:gmatch('<ChannelFunction(%s[^>]*)>(.-)</ChannelFunction>') do
            -- Spin, random and audio functions share the channel under another subattribute.
            if (attribute(head,'subattribute') or wheelName):upper()==wheelName then
                for set in body:gmatch('<ChannelSet(%s[^>]*)>') do
                    local first,last=tonumber(attribute(set,'from_dmx')),tonumber(attribute(set,'to_dmx'))
                    local name=attribute(set,'name') or ''
                    local index=tonumber(attribute(set,'slot_index'))
                    if not index then
                        for position,tag in ipairs(media) do
                            if (attribute(tag,'media_name') or ''):lower()==name:lower() then index=position-1;break end
                        end
                    end
                    -- slot_from/slot_to say how far the wheel is from the slot's center across this range.
                    local from,to=tonumber(attribute(set,'slot_from')) or 0,tonumber(attribute(set,'slot_to')) or 0
                    if first and last and index and from*to<=0 and not used[index] then
                        used[index]=true
                        local tag=media[index+1] or ''
                        local red,green,blue=attribute(tag,'r'),attribute(tag,'g'),attribute(tag,'b')
                        -- MA2 leaves out channels at 255, so a slot without any of them has no known color.
                        local rgb=(red or green or blue) and {tonumber(red) or 255,tonumber(green) or 255,tonumber(blue) or 255} or nil
                        local position=from==to and (first+last)/2 or first+(last-first)*from/(from-to)
                        local value=math.floor(position/fullScale*100000+0.5)/1000
                        name=name:gsub('%s*%(%d+%)$','')
                        slots[#slots+1]={name=name~='' and name or attribute(tag,'media_name') or 'Slot '..index,rgb=rgb,value=value}
                    end
                end
            end
        end
        return slots
    end

    function panel.parseFixtureType(xml)
        local result={mixes=xml:find('<ChannelType[^>]-%sattribute="COLORRGB1"')~=nil or xml:find('<ChannelType[^>]-%sattribute="COLORMIX')~=nil,wheels={}}
        for number=1,3 do
            local name='COLOR'..number
            local channel=xml:match('<ChannelType[^>]-%sattribute="'..name..'"[^>]*>.-</ChannelType>')
            local wheel=xml:match('<Wheel[^>]-%sattribute="'..name..'"[^>]*>.-</Wheel>') or ''
            local slots=channel and readSlots(channel,wheel,name) or {}
            if #slots>1 then result.wheels[#result.wheels+1]={attribute='Color'..number,slots=slots} end
        end
        return result
    end

    -- "Fixture Type" reads like "2 BEAM 250W 19CH": pool number, then name.
    local function fixtureTypeOf(address)
        local object=handle(address)
        if not object then return nil end
        for index=0,gma.show.property.amount(object)-1 do
            if gma.show.property.name(object,index)=='Fixture Type' then
                local id,name=tostring(gma.show.property.get(object,index) or ''):match('^%s*(%d+)%s*(.*)$')
                return tonumber(id),name
            end
        end
        return nil
    end

    local function groupFixtures(xml)
        local groups={}
        local position=xml:find('<Group%s')
        while position do
            local following=xml:find('<Group%s',position+1)
            local block=xml:sub(position,(following or #xml+1)-1)
            local index=tonumber(block:match('^<Group%s[^>]-index="(%d+)"'))
            -- Layout elements repeat the members of the group, so only the member list is read.
            local members=block:match('<Subfixtures>(.-)</Subfixtures>') or ''
            local fixtures,seen={},{}
            for tag in members:gmatch('<Subfixture(%s[^>]*)>') do
                local fixture,channel=attribute(tag,'fix_id'),attribute(tag,'cha_id')
                local address=fixture and 'Fixture '..fixture or channel and 'Channel '..channel
                if address and not seen[address] then seen[address]=true;fixtures[#fixtures+1]=address end
            end
            if index then groups[index+1]=fixtures end
            position=following
        end
        return groups
    end

    -- Detection only suggests values: any problem is reported and the wizard keeps working without it.
    function panel.readGroupWheels()
        local types,order,groups={},{},{}
        local function scan()
            if #panel.availableGroups==0 then return end
            local first,last=panel.availableGroups[1],panel.availableGroups[#panel.availableGroups]
            local members=groupFixtures(exportXml('Group '..first..(last~=first and ' Thru '..last or ''),'the-picker-plugin-groups.xml'))
            for _,group in ipairs(panel.availableGroups) do
                local ids,seen={},{}
                for _,address in ipairs(members[group] or {}) do
                    local id,name=fixtureTypeOf(address)
                    if id and not types[id] then types[id]={id=id,name=name};order[#order+1]=id end
                    if id and not seen[id] then seen[id]=true;ids[#ids+1]=id end
                end
                groups[#groups+1]={group=group,types=ids}
            end
        end
        local ok,reason=pcall(scan)
        if not ok then panel.warn('Color wheels: '..tostring(reason)) end
        for _,id in ipairs(order) do
            local read,result=pcall(function() return panel.parseFixtureType(exportXml('FixtureType '..id,'the-picker-plugin-fixture-type.xml')) end)
            if read then types[id].mixes,types[id].wheels=result.mixes,result.wheels
            else panel.warn('Color wheels: '..tostring(result)) end
        end
        return {types=types,order=order,groups=groups}
    end

    function panel.groupWheelsJson()
        local found=panel.readGroupWheels()
        local types,groups={},{}
        for _,id in ipairs(found.order) do
            local entry=found.types[id]
            local wheels={}
            for _,wheel in ipairs(entry.wheels or {}) do
                local slots={}
                for _,slot in ipairs(wheel.slots) do
                    slots[#slots+1]='{"name":'..panel.jsonString(slot.name)..',"value":'..slot.value
                        ..(slot.rgb and ',"rgb":['..table.concat(slot.rgb,',')..']' or '')..'}'
                end
                wheels[#wheels+1]='{"attribute":'..panel.jsonString(wheel.attribute)..',"slots":['..table.concat(slots,',')..']}'
            end
            -- "known" is false when the type could not be read, so the page never treats it as having no wheel.
            types[#types+1]='{"id":'..id..',"name":'..panel.jsonString(entry.name)..',"known":'..tostring(entry.wheels~=nil)
                ..',"mixes":'..tostring(entry.mixes==true)..',"wheels":['..table.concat(wheels,',')..']}'
        end
        for _,entry in ipairs(found.groups) do groups[#groups+1]='{"group":'..entry.group..',"types":['..table.concat(entry.types,',')..']}' end
        return '{"types":['..table.concat(types,',')..'],"groups":['..table.concat(groups,',')..']}'
    end
end}
end)
registerModule("json", function()
-- Small strict JSON codec. Configuration is data and is never executed as Lua.
return {order=1,install=function(panel)
    local escapes={['"']='\\"',['\\']='\\\\',['\b']='\\b',['\f']='\\f',['\n']='\\n',['\r']='\\r',['\t']='\\t'}
    function panel.jsonString(value)
        return '"'..tostring(value):gsub('[%z\1-\31\\"]',function(c)
            return escapes[c] or string.format('\\u%04x',c:byte())
        end)..'"'
    end
    function panel.decodeJson(source)
        assert(type(source)=='string' and #source<=131072,'Configuration file is too large.')
        local position,depth=1,0
        local parse
        local function whitespace()
            local _,last=source:find('^[ \n\r\t]*',position)
            position=(last or position-1)+1
        end
        local function readString()
            assert(source:sub(position,position)=='"','Expected JSON string.')
            position=position+1
            local out={}
            while position<=#source do
                local c=source:sub(position,position);position=position+1
                if c=='"' then return table.concat(out) end
                if c=='\\' then
                    local e=source:sub(position,position);position=position+1
                    local mapped={['"']='"',['\\']='\\',['/']='/',b='\b',f='\f',n='\n',r='\r',t='\t'}
                    if e=='u' then
                        local hex=source:sub(position,position+3)
                        assert(hex:match('^%x%x%x%x$'),'Invalid Unicode escape.')
                        local code=tonumber(hex,16);position=position+4
                        assert(code<128,'Configuration identifiers must use ASCII.')
                        out[#out+1]=string.char(code)
                    else assert(mapped[e],'Invalid JSON escape.');out[#out+1]=mapped[e] end
                else assert(c:byte()>=32,'Invalid JSON string.');out[#out+1]=c end
            end
            error('Unfinished JSON string.')
        end
        parse=function()
            whitespace();depth=depth+1;assert(depth<=8,'JSON is nested too deeply.')
            local c=source:sub(position,position)
            local value
            if c=='"' then value=readString()
            elseif c=='{' or c=='[' then
                local object=c=='{';local ending=object and '}' or ']'
                position=position+1;whitespace();value={}
                if source:sub(position,position)~=ending then
                    while true do
                        whitespace()
                        local key
                        if object then
                            key=readString();whitespace()
                            assert(source:sub(position,position)==':','Expected JSON colon.');position=position+1
                            assert(value[key]==nil,'Duplicate JSON key.')
                        else key=#value+1 end
                        value[key]=parse();whitespace()
                        c=source:sub(position,position)
                        if c==ending then break end
                        assert(c==',','Expected JSON comma.');position=position+1
                    end
                end
                position=position+1
            else
                local token=source:sub(position):match('^-?%d+%.?%d*[eE]?[+-]?%d*')
                assert(token and tonumber(token),'Expected JSON value.')
                assert(not token:match('^-?0%d'),'Invalid JSON number.')
                assert(token:match('^-?%d+$') or token:match('^-?%d+%.%d+$'),'Unsupported JSON number.')
                value=tonumber(token);position=position+#token
            end
            depth=depth-1;return value
        end
        local result=parse();whitespace();assert(position>#source,'Unexpected data after JSON.')
        return result
    end
end}
end)
registerModule("layout", function()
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
end)
registerModule("log", function()
-- Keeps a text file with every session, decision and error, so a problem can be read after its message is closed.
return {order=2,install=function(panel)
    local maxBytes=1048576

    local function logPath(suffix)
        return tostring(gma.show.getvar('PATH'))..'/importexport/the-picker-plugin'..(suffix or '')..'.log'
    end

    -- A log that cannot be written must never stop the work it describes, so failures are ignored here.
    function panel.log(kind,text)
        pcall(function()
            local file=io.open(logPath(),'ab')
            if not file then return end
            local lines=tostring(text):gsub('\r',''):gsub('\n+$',''):gsub('\n+','\r\n    ')
            file:write(os.date('%Y-%m-%d %H:%M:%S')..' '..kind..': '..lines..'\r\n')
            file:close()
        end)
    end

    function panel.warn(text)
        panel.log('ERROR',text)
        gma.feedback('The Picker Plugin: '..text)
    end

    function panel.inform(kind,text)
        panel.log(kind,text)
        gma.gui.msgbox('The Picker Plugin',text)
    end

    -- One previous file is kept, so the log never takes more than about twice the limit.
    function panel.startLog()
        pcall(function()
            local file=io.open(logPath(),'rb')
            if not file then return end
            local size=file:seek('end');file:close()
            if size<maxBytes then return end
            os.remove(logPath('-old'))
            os.rename(logPath(),logPath('-old'))
        end)
        panel.log('SESSION','The Picker Plugin v'..panel.version..', MA2 '..tostring(gma.show.getvar('VERSION'))
            ..', show '..tostring(gma.show.getvar('SHOWFILE'))..', host '..tostring(gma.show.getvar('HOSTNAME')))
    end
end}
end)
registerModule("ownership", function()
-- Creation ownership records: which objects this plugin made, used to gate deletion.
return {order=24,install=function(panel)
    local counter=0
    local maxBytes=33554432

    local function token()
        counter=counter+1
        return tostring(os.time())..'-'..tostring(math.floor(os.clock()*1000000))..'-'..counter
    end

    local function validAddress(address)
        if type(address)~='string' then return false end
        local kind,id=address:match('^(%a+) (%d+)$')
        if kind=='Layout' or kind=='Image' or kind=='Sequence' then
            id=tonumber(id);return id>=1 and id<=objectLimit
        end
        id=address:match('^Macro 1%.(%d+)$')
        if id then return tonumber(id)>=1 and tonumber(id)<=objectLimit end
        local page,slot=address:match('^Executor (%d+)%.(%d+)$')
        page,slot=tonumber(page),tonumber(slot)
        return page and page>=1 and page<=objectLimit and slot and (slot>=1 and slot<=90 or slot>=101 and slot<=190)
    end

    local function ownerPath(owner)
        assert(type(owner)=='string' and #owner<=100 and owner:match('^%d+%-%d+%-%d+$'),'Invalid ownership identifier.')
        return gma.show.getvar('PATH')..'/importexport/the-picker-plugin-owned-'..owner..'.dat'
    end

    local function showIdentity()
        local id=gma.show.getvar('TPPW_DRAFT_ID')
        assert(type(id)=='string' and id~='','Show ownership identity is unavailable.')
        return id..'/'..tostring(gma.show.getvar('SHOWFILE') or '<unnamed>')
    end

    local function field(value)
        value=tostring(value)
        return #value..'\n'..value
    end

    -- MA2 adds a rendered copy of an image to its export once it has drawn it. It says nothing about the image
    -- itself and is 60 times larger, so it is neither compared nor recorded.
    local function withoutThumbnail(snapshot)
        return (snapshot:gsub('%s*<Thumbnail>.-</Thumbnail>',''))
    end

    -- The file next to MA2's exports, or nil on a computer that did not create the picker.
    local function readOwnerFile(owner)
        local file=io.open(ownerPath(owner),'rb')
        if not file then return nil end
        local data=file:read(maxBytes+1);file:close()
        return data
    end

    -- insideShow: the show itself names this record, so the show identifier (a variable that may not have
    -- loaded on this computer) is not needed to tell whose it is.
    local function parseOwnership(data,layout,owner,insideShow)
        local format=data and #data<=maxBytes and data:match('^TPPWO([12])\n')
        assert(format,'Invalid ownership record.')
        local position=8
        local function read()
            local ending=data:find('\n',position,true)
            assert(ending,'Truncated ownership record.')
            local length=data:sub(position,ending-1)
            assert(length:match('^%d+$') and #length<=8,'Invalid ownership field.')
            length=tonumber(length)
            assert(length<=4194304 and ending+length<=#data,'Invalid ownership field size.')
            position=ending+length+1
            return data:sub(ending+1,ending+length)
        end
        assert(read()==owner,'Ownership record belongs to another picker.')
        -- Save As keeps the show's draft id and only changes its file name. The renamed show still holds
        -- these objects, and every one is compared with the record before anything is deleted.
        local recordedShow=read():match('^[^/]*')
        assert((insideShow or recordedShow==showIdentity():match('^[^/]*')) and read()==tostring(layout),'Ownership record belongs to another picker or show.')
        local count=tonumber(read())
        assert(count and count%1==0 and count>=1 and count<=1024,'Invalid ownership object count.')
        local records,seen={},{}
        for index=1,count do
            local record={address=read(),identity=read(),snapshot=read()}
            assert(validAddress(record.address) and not seen[record.address] and record.identity~='' and record.snapshot~='','Invalid owned object.')
            if record.address:match('^Image ') then record.snapshot=withoutThumbnail(record.snapshot) end
            seen[record.address]=true;records[index]=record
        end
        -- Version 2 adds the objects the user kept apart from the picker.
        local kept={}
        if format=='2' then
            local total=tonumber(read())
            assert(total and total%1==0 and total>=1 and total<=1024,'Invalid number of kept objects.')
            for _=1,total do
                local address=read()
                assert(validAddress(address) and not seen[address],'Invalid kept object.')
                kept[address]=true
            end
        end
        assert(position==#data+1 and seen['Layout '..layout],'Incomplete ownership record.')
        return {layout=layout,owner=owner,records=records,kept=kept}
    end

    -- The record lives in a local file and inside the show; either one is enough.
    function panel.readOwnership(layout)
        assert(type(layout)=='number' and layout%1==0 and layout>=1 and layout<=objectLimit,'Invalid picker layout.')
        -- Variables can be missing or come from another show, so the record inside the show decides.
        local ownerInShow=panel.showDataOwner(layout)
        local owner=ownerInShow or gma.show.getvar('TPPW_DELETE_'..layout)
        assert(owner,'This picker has no creation ownership record. Automatic deletion is blocked.')
        local data=readOwnerFile(owner)
        local valid,result=pcall(parseOwnership,data,layout,owner,ownerInShow~=nil)
        if valid then return result end
        local stored,reason=panel.readShowData(layout)
        if stored then
            local registry=parseOwnership(stored,layout,owner,true)
            -- Unpacking takes several seconds, so this computer keeps a file for the next time.
            local file=not data and io.open(ownerPath(owner),'wb')
            if file then file:write(stored);file:close() end
            return registry
        end
        if data then error(result,0) end
        error('The ownership record is not on this computer. '..reason..' Automatic deletion is blocked.',0)
    end

    function panel.snapshotOwnedObject(address)
        assert(validAddress(address),'Deletion does not support this object type.')
        local object=assert(handle(address),'Owned object is missing: '..address)
        local filename='the-picker-plugin-delete-audit-'..token()..'.xml'
        local directory=gma.show.getvar('PATH')..'/importexport'
        local path=directory..'/'..filename
        local existing=io.open(path,'rb')
        if existing then existing:close();error('Audit file already exists. No file was replaced.') end
        gma.cmd('SelectDrive 1')
        gma.cmd('Export '..address..' '..quote(filename)..' /p='..quote(directory))
        gma.sleep(0.05)
        local file=assert(io.open(path,'rb'),'Cannot verify '..address..'. Deletion is blocked.')
        local data=file:read(4194305);file:close()
        os.remove(path)
        assert(data and #data<=4194304,'Object export is too large.')
        data=data:gsub('^\239\187\191',''):gsub('\r\n','\n')
        -- MA2 sequence and executor exports put <?xml-stylesheet?> instructions after the XML declaration.
        local stripped
        repeat data,stripped=data:gsub('^%s*<%?.-%?>','',1) until stripped==0
        local body=data:match('^%s*<MA%s[^>]*>(.-)</MA>%s*$') or data:match('^%s*<MA>(.-)</MA>%s*$')
        assert(body,'Unrecognized object export. Deletion is blocked.')
        -- Only the export envelope timestamp is ignored. Object contents stay exact.
        body=body:gsub('^%s*<Info%s[^>]-/>','')
        local kind=address:match('^(%a+) ')
        local tag=body:match('^%s*<([%a_]+)[%s>]')
        local tags={Layout={Group=true},Image={UserImage=true},Macro={Macro=true},Sequence={Sequ=true,Sequence=true},Executor={Exec=true,Executor=true}}
        assert(tag and tags[kind][tag],'Unexpected exported object type. Deletion is blocked.')
        assert(handle(address)==object,'Object identity changed during verification.')
        if kind=='Image' then body=withoutThumbnail(body) end
        return {address=address,identity=tostring(object),snapshot=body}
    end

    -- Splits an exported image into its name (without the #N MA2 appends to copies), its pixels and the rest.
    local function imageParts(snapshot)
        local head,name,tail=snapshot:match('^(%s*<UserImage[^>]- name=")([^"]*)(".*)$')
        local before,pixels,after=(tail or ''):match('^(.-<Image>)(.-)(</Image>.*)$')
        if not pixels then return nil end
        return (name:gsub('#%d+$','')),(pixels:gsub('%s+','')),head..before..after
    end

    -- Names and pixels of every image recorded for this picker: all a state image can ever show.
    local function recordedImages(registry)
        if registry.images then return registry.images end
        local images={names={},pixels={}}
        for _,record in ipairs(registry.records) do
            if record.snapshot and record.address:match('^Image ') then
                local name,pixels=imageParts(record.snapshot)
                if name then images.names[name],images.pixels[pixels]=true,true end
            end
        end
        registry.images=images
        return images
    end

    -- Pressing a color or time button copies template images over the state images, which changes their
    -- pixels, their names and the image names inside the layout. Everything else must match the record.
    function panel.matchesRecord(registry,record,current)
        if not record.snapshot then return false end
        if current.snapshot==record.snapshot then return true end
        local kind=record.address:match('^%a+')
        if kind=='Macro' then
            -- MA2 stamps the date whenever the Info text is written, also when an object is imported back.
            local function withoutDate(snapshot) return (snapshot:gsub('(<Info) date="[^"]*"','%1')) end
            return withoutDate(current.snapshot)==withoutDate(record.snapshot)
        elseif kind=='Image' then
            local _,_,recordedRest=imageParts(record.snapshot)
            local name,pixels,rest=imageParts(current.snapshot)
            local images=recordedImages(registry)
            return name~=nil and rest==recordedRest and images.names[name]==true and images.pixels[pixels]==true
        elseif kind=='Layout' then
            local function withoutImageNames(snapshot) return (snapshot:gsub('(<image[^>]- name=")[^"]*"','%1"')) end
            return withoutImageNames(current.snapshot)==withoutImageNames(record.snapshot)
        end
        return false
    end

    -- Compares every object with its record. Returns one entry per object that is missing, changed or unreadable.
    function panel.findMismatches(registry,progress)
        local problems={}
        for index,record in ipairs(registry.records) do
            if progress then progress.step('Verifying ownership '..index..'/'..#registry.records) end
            if not handle(record.address) then problems[#problems+1]={record=record,status='missing'}
            else
                local ok,current=pcall(panel.snapshotOwnedObject,record.address)
                if not ok then problems[#problems+1]={record=record,status='unreadable',reason=tostring(current)}
                elseif not panel.matchesRecord(registry,record,current) then problems[#problems+1]={record=record,status='changed',current=current}
                -- Handles are only compared within this run: a reloaded show may hand out different ones.
                else record.identity=current.identity end
            end
        end
        return problems
    end

    function panel.describeMismatches(problems)
        local lines={}
        for index=1,math.min(#problems,8) do
            local problem=problems[index]
            lines[index]=problem.record.address..(problem.status=='missing' and ' is missing.'
                or problem.status=='changed' and ' was changed or replaced.' or ' could not be read: '..problem.reason)
        end
        if #problems>8 then lines[#lines+1]='... and '..(#problems-8)..' more.' end
        return #problems..' object'..(#problems==1 and ' does' or 's do')..' not match what the plugin created:\n'..table.concat(lines,'\n')
    end

    function panel.verifyOwnership(registry,progress)
        local problems=panel.findMismatches(registry,progress)
        if #problems>0 then error('Nothing will be deleted. '..panel.describeMismatches(problems),0) end
        return registry
    end

    -- Edit and Repair write over the picker's macros and images, but never over one the user kept apart in a review.
    function panel.keptApart(layout,prefix,first,count)
        local ok,registry=pcall(panel.readOwnership,layout)
        if not ok then return false end
        for offset=0,count-1 do if registry.kept[prefix..(first+offset)] then return true end end
        return false
    end

    function panel.graphicsKeptApart(config)
        return panel.keptApart(config.layout,'Macro 1.',config.macro,(config.rowCount+1)*config.colorCount)
            or panel.keptApart(config.layout,'Image ',config.image,(config.rowCount+3)*config.colorCount)
    end

    function panel.beginOwnership(config)
        local registry
        if config.allowExisting then
            -- panel.run resolved it just before; without a verified record nothing is adopted.
            registry=config.verifiedOwnership
            if not registry then return end
        else registry={layout=config.layout,records={},kept={}} end
        -- Edit deletes and moves records, so "already registered" is read from the live list.
        config.registerOwned=function(address)
            assert(validAddress(address),'Invalid new picker object.')
            for _,record in ipairs(registry.records) do
                if record.address==address then return end
            end
            assert(not handle(address),'Refusing to register a pre-existing object: '..address)
            registry.records[#registry.records+1]={address=address}
            registry.kept[address]=nil
        end
        if not config.allowExisting then
            config.registerOwned('Layout '..config.layout)
            for row=1,#config.groups do
                config.registerOwned('Sequence '..(config.sequence+row-1))
                config.registerOwned('Executor '..config.page..'.'..(config.button+row-1))
            end
        end
        if not config.allowExisting or config.newGraphics then
            for offset=0,(#config.groups+1)*#palette-1 do config.registerOwned('Macro 1.'..(config.macro+offset)) end
            for offset=0,(#config.groups+3)*#palette-1 do config.registerOwned('Image '..(config.image+offset)) end
        end
        config.ownership=registry
    end

    -- A moved executor keeps its record under the new address; its identity is re-read when the record is saved.
    function panel.moveOwned(config,from,to)
        local registry=config.ownership
        if not registry then return end
        for _,record in ipairs(registry.records) do
            if record.address=='Executor '..from then
                record.address='Executor '..to
                record.identity=nil
                return
            end
        end
    end

    -- Every picker row is registered as a Sequence record immediately followed by its Executor record
    -- (creation and Edit both append them in that order), which is how a row's sequence is found.
    function panel.sequenceOfOwnedExecutor(registry,executor)
        local address='Executor '..executor
        for index,record in ipairs(registry.records) do
            if record.address==address then
                local previous=registry.records[index-1]
                -- A review can take one of the two out of the record, leaving another row's sequence in front.
                local assigned=record.snapshot and record.snapshot:match('<Assignment.-<No>%d+</No>%s*<No>%d+</No>%s*<No>(%d+)</No>')
                if previous and previous.address:match('^Sequence %d+$') and (not record.snapshot or previous.address=='Sequence '..tostring(assigned)) then
                    return previous.address
                end
                return nil
            end
        end
        return nil
    end

    -- Deletes one registered object and its record. Unless `trusted`, the object is exported and compared
    -- with its record first; trusted is for objects beginOwnership verified moments ago and nothing touched since.
    function panel.deleteOwned(config,address,trusted)
        local registry=config.ownership
        assert(registry,'Cannot delete without a verified ownership record.')
        local index
        for position,record in ipairs(registry.records) do
            if record.address==address then index=position;break end
        end
        assert(index,address..' is not registered to this picker. Nothing was deleted.')
        local record=registry.records[index]
        if not trusted then
            local current=panel.snapshotOwnedObject(address)
            assert(current.identity==record.identity and panel.matchesRecord(registry,record,current),address..' changed since it was verified. Deletion stopped.')
        end
        gma.cmd('Delete '..address..' /nc')
        assert(not handle(address),'Could not delete '..address..'. Deletion stopped.')
        table.remove(registry.records,index)
    end

    -- Removes a picker row: its Executor and the Sequence registered right before it.
    function panel.deleteOwnedRow(config,executor)
        local registry=config.ownership
        assert(registry,'Cannot delete without a verified ownership record.')
        local sequence=panel.sequenceOfOwnedExecutor(registry,executor)
        assert(sequence,'Cannot identify the sequence of Executor '..executor..'. Nothing was deleted.')
        panel.deleteOwned(config,'Executor '..executor)
        panel.deleteOwned(config,sequence)
    end

    -- After Edit built a fresh macro/image range, the previous range is no longer used by the layout.
    function panel.deleteOldRanges(config)
        local registry=config.ownership
        if not registry or not config.oldMacro then return end
        local old={}
        for offset=0,(config.oldRowCount+1)*config.oldColorCount-1 do old['Macro 1.'..(config.oldMacro+offset)]=true end
        for offset=0,(config.oldRowCount+3)*config.oldColorCount-1 do old['Image '..(config.oldImage+offset)]=true end
        local doomed={}
        for _,record in ipairs(registry.records) do
            if old[record.address] then doomed[#doomed+1]=record.address end
        end
        for index,address in ipairs(doomed) do
            if config.progress then config.progress.step('Removing old objects '..index..'/'..#doomed) end
            panel.deleteOwned(config,address,true)
        end
    end

    function panel.finishOwnership(config)
        if not config.ownership then return false end
        local registry=config.ownership
        local bar=startProgress('The Picker Plugin',#registry.records)
        local read,problem=pcall(function()
            for index,record in ipairs(registry.records) do
                bar.step('Saving ownership record '..index..'/'..#registry.records)
                local current=panel.snapshotOwnedObject(record.address)
                assert(not record.identity or current.identity==record.identity,'Object was replaced during the build. Ownership was not refreshed.')
                record.identity,record.snapshot=current.identity,current.snapshot
            end
        end)
        bar.stop()
        if not read then error(problem,0) end
        panel.saveOwnership(registry)
        return true
    end

    local function recordText(registry,owner)
        local kept={}
        for address in pairs(registry.kept) do kept[#kept+1]=address end
        table.sort(kept)
        local data={#kept>0 and 'TPPWO2\n' or 'TPPWO1\n',field(owner),field(showIdentity()),field(registry.layout),field(#registry.records)}
        for _,record in ipairs(registry.records) do
            data[#data+1]=field(record.address)..field(record.identity)..field(record.snapshot)
        end
        if #kept>0 then
            data[#data+1]=field(#kept)
            for _,address in ipairs(kept) do data[#data+1]=field(address) end
        end
        return table.concat(data)
    end

    -- Writes the registry to a new file and points the show at it; earlier files are left alone.
    function panel.saveOwnership(registry)
        local owner=token()
        local data=recordText(registry,owner)
        assert(#data<=maxBytes,'Ownership record is too large. Automatic deletion remains unavailable.')
        local path=ownerPath(owner)
        local existing=io.open(path,'rb')
        if existing then existing:close();error('Ownership file already exists. No file was replaced.') end
        local file=assert(io.open(path,'wb'))
        local written,reason=file:write(data);file:close();assert(written,reason)
        gma.cmd('SetVar $TPPW_DELETE_'..registry.layout..' = '..quote(owner))
        assert(gma.show.getvar('TPPW_DELETE_'..registry.layout)==owner,'Could not save the ownership identifier.')
        registry.owner=owner
        -- The file above already protects this computer, so a failure here only affects other ones.
        local stored,problem=pcall(panel.saveShowData,registry.layout,owner,data)
        registry.missingInShow=not stored
        if not stored then
            -- An older copy would be taken as the current record.
            pcall(panel.clearShowData,registry.layout)
            panel.warn('Layout '..registry.layout..' cannot be deleted from another computer: '..tostring(problem))
        end
    end

    -- Pickers made before the show kept a copy only have the local file.
    function panel.copyRecordsToShow()
        for _,layout in ipairs(panel.repairLayouts) do
            local readable,registry=false,nil
            if not panel.hasShowData(layout) then readable,registry=pcall(panel.readOwnership,layout) end
            if readable then
                local stored,result=pcall(function()
                    return panel.saveShowData(layout,registry.owner,recordText(registry,registry.owner))
                end)
                if stored then
                    local text='The data of Layout '..layout..' was copied into '..result..'. Save the show to keep it.'
                    panel.log('RESULT',text)
                    gma.feedback('The Picker Plugin: '..text)
                else panel.warn('The data of Layout '..layout..' could not be copied into the show: '..tostring(result)) end
            end
        end
    end

    function panel.deletableLayoutsJson()
        local layouts={}
        for _,id in ipairs(panel.repairLayouts) do
            local ok,reason=pcall(panel.readOwnership,id)
            if ok then layouts[#layouts+1]=id
            else panel.log('ERROR','Layout '..id..' cannot be checked or deleted: '..tostring(reason)) end
        end
        return '['..table.concat(layouts,',')..']'
    end
end}
end)
registerModule("palette", function()
-- Color column definitions: validation, custom colors and JSON export.
return {order=15,install=function(panel)
    local initial={}
    for index,color in ipairs(palette) do initial[index]=color end
    panel.defaultPalette=initial
    function panel.resetPalette() palette=initial end
    function panel.validateColors(colors)
        assert(type(colors)=='table' and #colors>=1 and #colors<=24,'Use between 1 and 24 color columns.')
        local result,keys,names={},{},{}
        for index,color in ipairs(colors) do
            assert(type(color)=='table','Invalid color column.')
            for key in pairs(color) do assert(key=='key' or key=='name' or key=='rgb' or key=='empty' or key=='full','Unexpected color field.') end
            assert(type(color.key)=='string' and color.key:match('^[%w_-]+$') and #color.key<=32 and not keys[color.key],'Invalid or duplicate color key.')
            assert(type(color.name)=='string' and #color.name>0 and #color.name<=32 and not color.name:find('[%z\1-\31";{}%[%]]'),'Invalid color name.')
            assert(not names[color.name:lower()],'Use a different name for each color.')
            assert(type(color.rgb)=='table' and #color.rgb==3,'Invalid RGB color.')
            for _,value in ipairs(color.rgb) do assert(type(value)=='number' and value>=0 and value<=100,'RGB values must be between 0 and 100.') end
            if color.empty or color.full or not imageAssets[color.key] then
                for _,field in ipairs({'empty','full'}) do
                    local data=color[field]
                    assert(type(data)=='string' and #data<=2048 and data:match('^iVBORw0KGgo') and not data:find('[^%w+/=]'),'Invalid custom color image.')
                end
            end
            keys[color.key],names[color.name:lower()]=true,true
            result[index]=color
        end
        local count=0
        for key in pairs(colors) do assert(type(key)=='number' and key%1==0 and key>=1 and key<=#colors,'Invalid color array.');count=count+1 end
        assert(count==#result,'Invalid color array.')
        return result
    end
    function panel.useColors(colors) palette=panel.validateColors(colors) end
    function panel.colorsJson(colors)
        local values={}
        for _,color in ipairs(colors or palette) do
            values[#values+1]='{"key":'..panel.jsonString(color.key)..',"name":'..panel.jsonString(color.name)
                ..',"rgb":['..table.concat(color.rgb,',')..']}'
        end
        return '['..table.concat(values,',')..']'
    end
end}
end)
registerModule("pickerActions", function()
-- Create / Edit / Repair flow: validates the packet, asks for confirmation and builds the picker.
return {order=25, install=function(panel)
    -- Edit may relocate the picker and add or remove rows. Rows are re-packed contiguously:
    -- row N goes to page.(first+N-1). Fills config.moves (kept rows, ordered so each target is free
    -- when its move runs) and keeps config.removed / config.newRows for the build.
    local function planExecutors(config,page,first)
        local original,originalPage,originalFirst={},nil,nil
        for _,groupId in ipairs(config.groupOrder) do
            local address=config.groupExecutors[groupId]
            local pageText,buttonText=address:match('^(%d+)%.(%d+)$')
            local executorPage,button=tonumber(pageText),tonumber(buttonText)
            assert(executorPage and button and (not originalPage or originalPage==executorPage),'Picker executors span different pages.')
            originalPage,originalFirst=executorPage,math.min(originalFirst or button,button)
            original[address]=true
        end
        if not config.groupsChanged and originalPage==page and originalFirst==first then return end
        -- Removed rows are deleted before any move, so their executors count as already free.
        local vacated={}
        for _,item in ipairs(config.removed) do vacated[item.executor]=true end
        local targets,pending={},{}
        for row=1,#config.groups do
            local target=page..'.'..(first+row-1)
            assert(original[target] or not handle('Executor '..target),'Executor '..target..' is occupied. Choose another destination.')
            targets[row]=target
            local current=config.executors[row]
            if current and current~=target then pending[#pending+1]={from=current,to=target} end
        end
        local moves={}
        while #pending>0 do
            local chosen
            for index,move in ipairs(pending) do
                if not original[move.to] or vacated[move.to] then chosen=index;break end
            end
            assert(chosen,'These executors cannot be moved in one step. Move the picker to a free range first.')
            local move=table.remove(pending,chosen)
            moves[#moves+1]=move;vacated[move.from]=true
        end
        config.originalExecutors,config.executors,config.moves=config.executors,targets,moves
        config.moveFrom=originalPage..'.'..originalFirst
    end

    function panel.moveExecutors(config)
        if not config.moves or #config.moves==0 then return end
        -- Same page creation buildPicker does; the page has to exist before executors can move onto it.
        if config.createPage and not handle('Page '..config.page) then
            gma.cmd('Store Page '..config.page..' /nc')
            assert(handle('Page '..config.page),'Could not create executor page '..config.page)
            gma.cmd('Label Page '..config.page..' '..quote('Color Picker'))
        end
        for index,move in ipairs(config.moves) do
            if config.progress then config.progress.step('Moving executors '..index..'/'..#config.moves) end
            assert(handle('Executor '..move.from),'Executor '..move.from..' to move is missing.')
            assert(not handle('Executor '..move.to),'Executor '..move.to..' is occupied. Nothing more was moved.')
            gma.cmd('Move Executor '..move.from..' At '..move.to)
            assert(handle('Executor '..move.to),'Executor '..move.to..' was not created by the move.')
            assert(not handle('Executor '..move.from),'Executor '..move.from..' is still assigned after the move.')
            if panel.moveOwned then panel.moveOwned(config,move.from,move.to) end
        end
    end

    -- Edit changes to the row set, in this order: delete removed rows, move kept rows, register new rows.
    -- Runs after beginOwnership verified the record, so every deletion and move is of a verified object.
    function panel.restructure(config)
        if config.removed and #config.removed>0 then
            assert(config.ownership,'Groups can only be removed from a picker with a verified ownership record. Nothing was changed.')
            for _,item in ipairs(config.removed) do
                if config.progress then config.progress.step('Removing rows') end
                panel.deleteOwnedRow(config,item.executor)
            end
        end
        panel.moveExecutors(config)
        if config.registerOwned and config.newRows then
            for row=1,#config.groups do
                local sequence=config.newRows[row]
                if sequence then
                    config.registerOwned('Sequence '..sequence)
                    config.registerOwned('Executor '..config.executors[row])
                end
            end
        end
    end

    function panel.prepare(repair)
        local mode=repair=='edit' and 'edit' or repair and 'repair' or 'create'
        if #panel.groups == 0 then error('Select at least one group.') end
        for _, id in ipairs(panel.groups) do
            if not handle('Group ' .. id) then error('Missing group ' .. id .. '. Refresh the list.') end
        end
        local pageText, buttonText = tostring(panel.executor):match('^(%d+)%.(%d+)$')
        local page, first = tonumber(pageText), tonumber(buttonText)
        if not page or page < 1 or page > objectLimit or not first or not (first>=1 and first+#panel.groups-1<=90 or first>=101 and first+#panel.groups-1<=190) then
            error('Choose fader executors 1-90 or button executors 101-190 on one page, without crossing ranges.')
        end
        local createPage=not handle('Page '..page)
        if mode=='repair' and createPage then error('The original executor page is missing: '..page) end
        local config
        if repair then
            if panel.repairId <= 0 then error('Choose the layout to repair first.') end
            config = readExistingLayout(panel.repairId)
            -- planExecutors and the executor loop below read these before the shared assignments further down.
            config.groups = panel.groups
            if mode=='repair' and #panel.groups ~= config.rowCount then error('Repair requires the exact groups used in the original picker.') end
            config.executors = {}
            local used = {}
            local metadataEdit = mode=='edit' and config.groupExecutors ~= nil
            for row, id in ipairs(panel.groups) do
                local name = panel.name('Group', id)
                if config.groupExecutors then
                    local address=config.groupExecutors[id]
                    -- Edit may add groups, which have no original executor yet.
                    if address or not metadataEdit then
                        assert(address and handle('Executor '..address),'Original executor missing for Group '..id)
                        if mode=='repair' then assert(tonumber(address:match('^(%d+)%.'))==page,'Use the original executor page for repair.') end
                        config.executors[row],used[address]=address,true
                    end
                end
                if not metadataEdit then
                    for offset = 0, #panel.groups - 1 do
                        local address = page .. '.' .. (first + offset)
                        local executor = handle('Executor ' .. address)
                        local label = executor and gma.show.getobj.label(executor)
                        if not config.executors[row] and not used[address] and label == 'Color ' .. name then
                            config.executors[row], used[address] = address, true
                            break
                        end
                    end
                    if not config.executors[row] then
                        error('Could not find executor Color ' .. name .. ' in this range. Enter the original FIRST executor.')
                    end
                end
            end
            if metadataEdit then
                local inPicker={}
                for _,id in ipairs(panel.groups) do inPicker[id]=true end
                config.removed={}
                for _,id in ipairs(config.groupOrder) do
                    if not inPicker[id] then config.removed[#config.removed+1]={group=id,executor=config.groupExecutors[id]} end
                end
                local added={}
                for row,id in ipairs(panel.groups) do
                    if not config.groupExecutors[id] then added[#added+1]=row end
                end
                config.groupsChanged=#config.removed>0 or #added>0
                if #config.removed>0 then
                    -- Same safety rule as Delete: only objects the ownership record vouches for may be removed.
                    local ok,registry=pcall(panel.readOwnership,config.layout)
                    if not ok then error('Groups cannot be removed from this picker. Keep them, or create a new picker.\n'..tostring(registry),0) end
                    for _,item in ipairs(config.removed) do
                        assert(panel.sequenceOfOwnedExecutor(registry,item.executor),'Cannot identify the sequence of Group '..item.group..'. Removal is blocked.')
                    end
                end
                if #added>0 then
                    local allocate=panel.findPickerRange or findFreeRange
                    local start=allocate('Sequence',#added)
                    config.newRows={}
                    for index,row in ipairs(added) do config.newRows[row]=start+index-1 end
                end
                planExecutors(config,page,first)
            end
            local lastMacro = config.macro + (#panel.groups + 1) * #palette - 1
            if panel.macroStart and config.macro < panel.macroStart + panel.macroCount and lastMacro >= panel.macroStart then
                error('The picker range overlaps the setup macros.')
            end
        else
            if panel.rows then panel.validateRows(panel.rows,panel.groups,true)
            else
                for _, id in ipairs(panel.presets) do
                    if not handle('Preset 4.' .. id) then error('Assign a valid preset to each color. Missing 4.' .. id) end
                end
            end
            for offset = 0, #panel.groups - 1 do
                local address = page .. '.' .. (first + offset)
                if handle('Executor ' .. address) then error('Executor ' .. address .. ' is occupied. Change the destination or use Repair.') end
            end
            local allocate=panel.findPickerRange or findFreeRange
            config = {layout=findFreeRange('Layout', 1), sequence=allocate('Sequence', #panel.groups),
                macro=allocate('Macro', (#panel.groups + 1) * #palette),
                image=allocate('Image', (#panel.groups + 3) * #palette, 14)}
        end
        config.groups, config.presets = panel.groups, panel.presets
        config.page, config.button, config.fade = page, first, panel.fade
        config.rows,config.createPage=panel.rows,createPage
        if panel.rows and mode~='repair' then
            panel.validateRows(panel.rows,panel.groups,true)
            for _,row in ipairs(panel.rows) do if row.source=='rgb' then config.rgbColors=panel.readRgbColors();break end end
        end
        if panel.configureExisting and repair then panel.configureExisting(config,mode)
        elseif panel.rows and panel.configureExisting then config.writeDefinition=true end
        if panel.configureLayout then panel.configureLayout(config,mode) end
        return config
    end

    -- MA2 reports no error for a rejected option, so the result is read back from the exported executor.
    local function instantWarning(config)
        local failed={}
        for row,settings in ipairs(config.writeDefinition and config.rows or {}) do
            if settings.timing=='instant' then
                local executor=config.executors and config.executors[row] or (config.page..'.'..(config.button+row-1))
                local ok,current=pcall(panel.snapshotOwnedObject,'Executor '..executor)
                if not ok or not current.snapshot:find('ignore_exec_time="true"',1,true) then failed[#failed+1]=executor end
            end
        end
        if #failed==0 then return '' end
        return ' Could not confirm Ignore Exec Time on executor '..table.concat(failed,', ')..': enable it by hand so these rows stay instant while Exec Time is on.'
    end

    -- Cue commands left from an older picker would still compete with the macros for the images.
    local function cueCommandWarning(config)
        local copiesImages,failed={},{}
        for _,record in ipairs(config.ownership.records) do
            if record.address:match('^Sequence ') and record.snapshot:find('Copy Image',1,true) then copiesImages[record.address]=true end
        end
        for _,record in ipairs(config.ownership.records) do
            local executor=record.address:match('^Executor (.+)$')
            if executor and not record.snapshot:find('cmd_disable="true"',1,true)
                and copiesImages[panel.sequenceOfOwnedExecutor(config.ownership,executor) or ''] then failed[#failed+1]=executor end
        end
        if #failed==0 then return '' end
        return ' Could not confirm Cmd Disable on executor '..table.concat(failed,', ')..': enable it by hand to avoid image conflicts between stations.'
    end

    function panel.run(repair)
        local config = panel.prepare(repair)
        if config.allowExisting then
            -- A review waits in the browser while the show stays usable, so it comes before the final confirmation:
            -- nothing can change between that confirmation and the build, which clears the programmer.
            local verified,problem = panel.resolveOwnership(config.layout,repair=='edit' and 'edit' or 'repair')
            config = panel.prepare(repair)
            config.verifiedOwnership,config.ownershipProblem = verified,problem
        end
        local names = {}
        for row, id in ipairs(panel.groups) do names[#names + 1] = panel.rows and panel.rows[row].name or panel.name('Group', id) end
        local addedNames,removedNames={},{}
        for row,id in ipairs(panel.groups) do
            if config.newRows and config.newRows[row] then addedNames[#addedNames+1]=panel.rows and panel.rows[row].name or panel.name('Group',id) end
        end
        for _,item in ipairs(config.removed or {}) do removedNames[#removedNames+1]=panel.name('Group',item.group) end
        local text = (config.edit and 'Edit Layout ' or repair and 'Repair Layout ' or 'Create Layout ') .. config.layout
            .. '\nRows: ' .. table.concat(names, ' > ')
            .. (#addedNames>0 and '\nAdded: '..table.concat(addedNames,', ') or '')
            .. (#removedNames>0 and '\nRemoved: '..table.concat(removedNames,', ')..' (executor and sequence will be deleted)' or '')
            .. (config.moves and #config.moves>0 and '\nExecutors: '..config.moveFrom..' -> '..panel.executor..' (moved)'
                or '\nExecutors: ' .. panel.executor .. ' and following')
            .. (config.createPage and '\nExecutor page '..config.page..' will be created.' or '')
            .. (config.edit and '\nChanged color cues to record: '..config.changedCount..'. Existing executors and sequences are reused.'
                or repair and '\nExisting color cues and enabled columns will be preserved.' or '\nUses each row\'s RGB or preset assignments.')
            .. '\nThis clears the programmer. Save your work before continuing.'
        local confirmed=gma.gui.confirm('The Picker Plugin', text)
        panel.log('DECISION',(confirmed and 'Confirmed: ' or 'Cancelled: ')..text)
        if not confirmed then return end
        gma.cmd('SelectDrive 1')
        if config.allowExisting then
            if #(config.removed or {})>0 then
                if not config.verifiedOwnership then
                    error('Groups cannot be removed from this picker. Nothing was changed.\n'..config.ownershipProblem,0)
                end
                for _,item in ipairs(config.removed) do
                    if not panel.sequenceOfOwnedExecutor(config.verifiedOwnership,item.executor) then
                        error('The executor or sequence of '..panel.name('Group',item.group)..' was kept apart from the picker, so the group cannot be removed. Nothing was changed.',0)
                    end
                end
            end
        end
        gma.cmd('BlindEdit On')
        -- One step per phase item buildPicker and the edit steps report; the bar is stopped right after the pcall.
        local columns = #palette
        local total = #(config.removed or {}) + #(config.moves or {}) + columns + #config.groups * columns + columns
            + (config.buildLayoutExtras and 1 or 0) + 1
        if config.edit and config.newGraphics and config.oldMacro then
            total = total + (config.oldRowCount + 1) * config.oldColorCount + (config.oldRowCount + 3) * config.oldColorCount
        end
        config.progress = startProgress('The Picker Plugin', total)
        local ok, reason = pcall(function()
            if panel.beginOwnership then panel.beginOwnership(config) end
            if config.edit then panel.restructure(config) end
            buildPicker(config)
            if config.edit and config.newGraphics and panel.deleteOldRanges then panel.deleteOldRanges(config) end
        end)
        config.progress.stop()
        gma.cmd('ClearAll')
        gma.cmd('BlindEdit Off')
        if not ok then error(tostring(reason) .. '\nSome objects may be incomplete. Check Command Line Feedback before retrying.') end
        local timingWarning=instantWarning(config)
        local ownershipWarning=''
        if panel.finishOwnership then
            local recorded,result=pcall(panel.finishOwnership,config)
            if not recorded then panel.warn('Ownership: '..tostring(result)) end
            if not recorded or not result then ownershipWarning=' Automatic deletion is unavailable: no complete verified ownership record.'
            elseif config.ownership.missingInShow then ownershipWarning=' Its data could not be kept in the show, so it can only be deleted from this computer.' end
            if recorded and result then ownershipWarning=ownershipWarning..cueCommandWarning(config) end
        end
        panel.repairId, panel.lastPickerId = config.layout, config.layout
        panel.status = (config.edit and 'Edited' or repair and 'Repaired' or 'Created') .. ': Layout ' .. config.layout .. '. Use Open picker to test it.'..ownershipWarning..timingWarning
        panel.log('RESULT',panel.status)
        panel.refreshInventory(); panel.saveSettings(); panel.render()
    end

end}
end)
registerModule("review", function()
-- Objects that no longer match a picker's ownership record: what changed, which choices apply, and applying them.
return {order=27,install=function(panel)
    -- Edit and Repair always rebuild these, so they cannot promise to leave a change alone.
    local rebuilt={Macro=true,Image=true,Layout=true}

    local function kindOf(address) return address:match('^%a+') end

    local function nameOf(snapshot)
        return xmlUnescape(snapshot:match('^%s*<[%a_]+[^>]-%sname="([^"]*)"') or '')
    end

    local function count(text,pattern)
        local _,total=text:gsub(pattern,'')
        return total
    end

    local function cues(snapshot)
        local found,order={},{}
        for index,body in snapshot:gmatch('<Cue%sindex="(%d+)"[^>]*>(.-)</Cue>') do
            local name=body:match('<CuePart[^>]-%sname="([^"]*)"')
            found[index]={body=body,label=name and xmlUnescape(name) or 'Cue '..index};order[#order+1]=index
        end
        return found,order
    end

    local function listed(title,names)
        local shown=table.concat(names,', ',1,math.min(#names,5))
        return title..': '..shown..(#names>5 and ' and '..(#names-5)..' more' or '')
    end

    local describe={}

    function describe.Macro(old,new)
        local details={}
        local function lines(snapshot)
            local result={}
            for text in snapshot:gmatch('<text>(.-)</text>') do result[#result+1]=text end
            return table.concat(result,'\n')
        end
        if lines(old)~=lines(new) then details[1]='Its commands were edited' end
        return details
    end

    function describe.Image(old,new)
        local function pixels(snapshot) return (snapshot:match('<Image>(.-)</Image>') or ''):gsub('%s+','') end
        return {pixels(old)~=pixels(new) and 'Its picture was replaced' or 'Its name or properties were changed'}
    end

    function describe.Layout(old,new)
        local before,after=count(old,'<LayoutCObject%s'),count(new,'<LayoutCObject%s')
        if before~=after then return {before..' buttons became '..after} end
        return {'Buttons or labels were moved or edited'}
    end

    function describe.Sequence(old,new)
        local before,oldOrder=cues(old)
        local after,newOrder=cues(new)
        local edited,added,removed,details={},{},{},{}
        for _,index in ipairs(oldOrder) do
            if not after[index] then removed[#removed+1]=before[index].label
            elseif after[index].body~=before[index].body then edited[#edited+1]=before[index].label end
        end
        for _,index in ipairs(newOrder) do if not before[index] then added[#added+1]=after[index].label end end
        if #edited>0 then details[#details+1]=listed('Edited cues',edited) end
        if #added>0 then details[#details+1]=listed('Added cues',added) end
        if #removed>0 then details[#details+1]=listed('Removed cues',removed) end
        return details
    end

    function describe.Executor(old,new)
        local function assigned(snapshot) return xmlUnescape(snapshot:match('<Assignment%sname="([^"]*)"') or 'nothing') end
        if assigned(old)~=assigned(new) then return {'Now runs '..assigned(new)..' instead of '..assigned(old)} end
        return {'Its options or buttons were changed'}
    end

    local function detailsOf(problem)
        if problem.status=='missing' then return {'It is no longer in the show'} end
        if problem.status=='unreadable' then return {problem.reason} end
        local old,new=problem.record.snapshot,problem.current.snapshot
        local details=describe[kindOf(problem.record.address)](old,new)
        -- Images are renamed by every button press, so only their picture says something.
        if kindOf(problem.record.address)~='Image' and nameOf(old)~=nameOf(new) then table.insert(details,1,'Renamed to '..nameOf(new)) end
        if #details==0 then details[1]='Its properties were changed' end
        return details
    end

    -- accept: the change becomes part of the picker. recreate: rebuilt from the record.
    -- release: left in the show and no longer managed by the plugin.
    local function actionsFor(problem,context)
        local kind,status=kindOf(problem.record.address),problem.status
        local building=context=='edit' or context=='repair'
        local actions={}
        if status=='changed' then actions[1]='accept' end
        if rebuilt[kind] and (status=='changed' and context=='check' or status=='missing' and context~='delete') then actions[#actions+1]='recreate' end
        if kind~='Layout' and not (building and rebuilt[kind]) then actions[#actions+1]='release' end
        return actions
    end

    -- Runs inside a browser session created by modules/session.lua. Returns decisions by address, or nil if cancelled.
    local function ask(layout,context,problems)
        local objects={}
        for index,problem in ipairs(problems) do
            objects[index]={address=problem.record.address,name=nameOf(problem.record.snapshot),status=problem.status,
                details=detailsOf(problem),actions=actionsFor(problem,context)}
            if #objects[index].actions==0 then
                panel.inform('ERROR',problem.record.address..' cannot be settled here. Use Check & fix on this picker first.')
                return nil
            end
        end
        local packet=panel.askReview({layout=layout,context=context,objects=objects})
        if not packet then return nil end
        local decisions={}
        for _,decision in ipairs(packet.decisions) do decisions[decision.address]=decision.action end
        return decisions
    end

    function panel.validateDecisions(decisions,review)
        assert(type(decisions)=='table' and #decisions==#review.objects,'Choose what to do with every object.')
        for index,object in ipairs(review.objects) do
            local decision=decisions[index]
            assert(type(decision)=='table' and decision.address==object.address,'The decisions do not match the reviewed objects.')
            for key in pairs(decision) do assert(key=='address' or key=='action','Unexpected decision field.') end
            local allowed=false
            for _,action in ipairs(object.actions) do if action==decision.action then allowed=true end end
            assert(allowed,'Choose a valid action for '..object.address..'.')
        end
    end

    -- The record holds the exported object, so putting it back is importing that export again.
    local function recreate(record)
        local kind=kindOf(record.address)
        local major,minor,stream=tostring(gma.show.getvar('VERSION') or ''):match('^(%d+)%.(%d+)%.(%d+)')
        local header=major and xmlHeader:gsub('major_vers="%d+" minor_vers="%d+" stream_vers="%d+"',
            'major_vers="'..major..'" minor_vers="'..minor..'" stream_vers="'..stream..'"') or xmlHeader
        importXml('the-picker-plugin-restore.xml',header..record.snapshot..'</MA>',record.address,handle(record.address)~=nil,
            kind=='Macro' and 'macros' or nil)
    end

    -- Returns the objects that could not be recreated. The registry only changes for decisions that worked.
    function panel.applyDecisions(registry,problems,decisions)
        local failed,released={},{}
        for _,problem in ipairs(problems) do
            local record=problem.record
            local action=decisions[record.address]
            if action=='accept' then
                record.snapshot,record.identity=problem.current.snapshot,problem.current.identity
            elseif action=='release' then
                released[record]=true
                if problem.status~='missing' then registry.kept[record.address]=true end
            elseif action=='recreate' then
                local ok,result=pcall(function()
                    recreate(record)
                    return panel.snapshotOwnedObject(record.address)
                end)
                if ok and panel.matchesRecord(registry,record,result) then record.snapshot,record.identity=result.snapshot,result.identity
                else failed[#failed+1]=record.address..(ok and ' was imported but is not identical.' or ': '..tostring(result)) end
            end
        end
        for index=#registry.records,1,-1 do
            if released[registry.records[index]] then table.remove(registry.records,index) end
        end
        registry.images=nil
        return failed
    end

    -- Verifies a picker and lets the user settle every difference. Returns the verified registry, or nil and
    -- the reason. Nothing in the show changes unless the user chose to recreate an object.
    function panel.resolveOwnership(layout,context)
        local read,registry=pcall(panel.readOwnership,layout)
        if not read then
            panel.warn('Ownership: '..tostring(registry))
            return nil,tostring(registry)
        end
        local reviewed=false
        while true do
            local bar=startProgress('The Picker Plugin',#registry.records)
            local ok,problems=pcall(panel.findMismatches,registry,bar)
            bar.stop()
            if not ok then error(problems,0) end
            if #problems==0 then return registry,nil,reviewed end
            local summary=panel.describeMismatches(problems)
            panel.warn('Layout '..layout..': '..summary)
            local cancel=context=='check' and 'Cancel leaves everything as it is.'
                or context=='delete' and 'Cancel stops. Nothing will be deleted.'
                or 'Cancel continues without them: groups cannot be removed and the picker cannot be deleted automatically.'
            if not gma.gui.confirm('The Picker Plugin - review objects',summary..'\n\nPress OK to review them in the browser. '..cancel) then
                panel.log('DECISION','Layout '..layout..': review cancelled.')
                return nil,summary
            end
            local decisions=ask(layout,context,problems)
            if not decisions then return nil,summary end
            for _,problem in ipairs(problems) do
                local address=problem.record.address
                panel.log('DECISION',address..' '..decisions[address]..': '..table.concat(detailsOf(problem),'; '))
            end
            gma.cmd('SelectDrive 1')
            local failed=panel.applyDecisions(registry,problems,decisions)
            assert(#registry.records>0,'The ownership record is empty.')
            panel.saveOwnership(registry)
            reviewed=true
            if #failed>0 then
                panel.log('ERROR','Could not recreate:\n'..table.concat(failed,'\n'))
                gma.gui.msgbox('The Picker Plugin','Could not recreate:\n'..table.concat(failed,'\n',1,math.min(#failed,8)))
            end
        end
    end

    function panel.checkPicker(layout)
        local registry,reason,reviewed=panel.resolveOwnership(layout,'check')
        panel.inform(registry and 'RESULT' or 'ERROR',registry and 'Layout '..layout..': '..(reviewed and 'your choices were applied. ' or '')
            ..'All '..#registry.records..' objects match. Save the show to keep the result.'
            or 'Layout '..layout..' still has objects that do not match.\n'..reason)
    end
end}
end)
registerModule("rows", function()
-- Per-group rows (RGB, preset or wheel source): validation, MA colors lookup and saved settings.
return {order=20,install=function(panel)
    function panel.validateRows(rows,groups,checkPresets)
        assert(type(rows)=='table' and #rows==#groups,'Configure one row per selected group.')
        local aliases={}
        for index,row in ipairs(rows) do
            assert(type(row)=='table' and row.group==groups[index],'Row/group order does not match.')
            for key in pairs(row) do assert(key=='group' or key=='name' or key=='source' or key=='presets' or key=='refresh' or key=='wheelAttribute' or key=='wheelValues' or key=='timing','Unexpected row field.') end
            assert(row.refresh==nil or row.refresh==0 or row.refresh==1,'Invalid row refresh flag.')
            assert(row.timing==nil or row.timing=='buttons' or row.timing=='instant','Invalid row timing.')
            assert(type(row.name)=='string' and #row.name>=1 and #row.name<=64 and row.name:find('%S')
                and not row.name:find('[%z\1-\31";{}%[%]]'),'Use a short row name without quotes, brackets or semicolons.')
            assert(not aliases[row.name:lower()],'Use a different display name for each row.')
            aliases[row.name:lower()]=true
            assert(row.source=='rgb' or row.source=='preset' or row.source=='wheel','Choose RGB, Color presets or Wheel value for each row.')
            if row.source=='wheel' then panel.validateWheel(row) end
            assert(type(row.presets)=='table' and #row.presets==#palette,'Invalid row color assignments.')
            local active,total=0,0
            for key,id in pairs(row.presets) do
                assert(type(key)=='number' and key%1==0 and key>=1 and key<=#palette,'Invalid color array.')
                assert(type(id)=='number' and id%1==0 and id>=0 and id<=objectLimit,'Invalid color preset.')
                total=total+1
                if id>0 then
                    active=active+1
                    if checkPresets and row.source=='preset' then assert(handle('Preset 4.'..id),'Missing Color Preset 4.'..id..' in '..row.name) end
                end
            end
            assert(total==#palette,'Invalid color array.')
            if checkPresets and row.source=='preset' then assert(active>0,'Enable at least one color in '..row.name) end
        end
        local total=0
        for key in pairs(rows) do assert(type(key)=='number' and key%1==0 and key>=1 and key<=#rows,'Invalid row array.');total=total+1 end
        assert(total==#groups,'Invalid row count.')
    end

    function panel.readRgbColors()
        local colors={}
        for column,color in ipairs(palette) do
            if color.empty or not imageAssets[color.key] then colors[column]=color.rgb
            else
            local swatchName=color.name
            for _,original in ipairs(panel.defaultPalette) do if original.key==color.key then swatchName=original.name;break end end
            local gel=handle('Gel "MA colors".'..quote(swatchName))
            assert(gel,'Missing MA colors swatch: '..color.name)
            local text=tostring(gma.show.property.get(gel,'Color') or '')
            local rgb={}
            for value in text:gmatch('[%+%-]?%d+%.?%d*') do
                local number=tonumber(value)
                assert(number and number>=0 and number<=100,'Unsupported MA colors RGB value for '..color.name)
                rgb[#rgb+1]=number
            end
            assert(#rgb==3,'Cannot read RGB from MA colors swatch: '..color.name)
            colors[column]=rgb
            end
        end
        return colors
    end

    function panel.loadRowSettings()
        local rows={}
        for _,id in ipairs(panel.groups) do
            local prefix='TPPW_ROW_'..id..'_'
            local name=gma.user.getvar(prefix..'NAME')
            local source=gma.user.getvar(prefix..'SOURCE')
            local values=gma.user.getvar(prefix..'PRESETS')
            if name and (source=='rgb' or source=='preset' or source=='wheel') then
                local presets={}
                for token in tostring(values or ''):gmatch('%d+') do presets[#presets+1]=tonumber(token) end
                if #presets==#palette then
                    local row={group=id,name=name,source=source,presets=presets}
                    local timing=gma.user.getvar(prefix..'TIMING')
                    if timing=='buttons' or timing=='instant' then row.timing=timing end
                    if source=='wheel' then
                        row.wheelAttribute=gma.user.getvar(prefix..'WHEEL_ATTRIBUTE')
                        row.wheelValues={}
                        local values=gma.user.getvar(prefix..'WHEEL_VALUES')
                        for value in tostring(values or ''):gmatch('[^,]+') do row.wheelValues[#row.wheelValues+1]=tonumber(value) end
                    end
                    if source~='wheel' or pcall(panel.validateWheel,row) then rows[#rows+1]=row end
                end
            end
        end
        return rows
    end

    function panel.rowsJson(rows)
        local result={}
        for _,row in ipairs(rows or {}) do
            result[#result+1]='{"group":'..row.group..',"name":'..panel.jsonString(row.name)
                ..',"source":'..panel.jsonString(row.source)..',"presets":['..table.concat(row.presets,',')..']'
                ..(row.timing and ',"timing":'..panel.jsonString(row.timing) or '')
                ..(row.source=='wheel' and ',"wheelAttribute":'..panel.jsonString(row.wheelAttribute)..',"wheelValues":['..table.concat(row.wheelValues,',')..']' or '')..'}'
        end
        return '['..table.concat(result,',')..']'
    end

    function panel.saveRowSettings()
        for _,row in ipairs(panel.rows or {}) do
            local prefix='TPPW_ROW_'..row.group..'_'
            gma.user.setvar(prefix..'NAME',row.name)
            gma.user.setvar(prefix..'SOURCE',row.source)
            gma.user.setvar(prefix..'PRESETS',table.concat(row.presets,','))
            gma.user.setvar(prefix..'TIMING',row.timing or 'buttons')
            if row.source=='wheel' then
                gma.user.setvar(prefix..'WHEEL_ATTRIBUTE',row.wheelAttribute)
                gma.user.setvar(prefix..'WHEEL_VALUES',table.concat(row.wheelValues,','))
            end
        end
    end
end}
end)
registerModule("session", function()
-- Browser session: exports the HTML, waits in the background for the saved JSON packet and validates it.
return {order=30,install=function(panel)
    local checkInterval=1 -- seconds between looks at the Downloads folder
    local reminderInterval=300 -- seconds without a saved configuration before asking whether to keep waiting
    local htmlTemplate=[====[<!doctype html>
<!-- ThePickerPlugin configurator v1.1.0 -->
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data: file:; connect-src 'none'; base-uri 'none'; form-action 'none'">
<title>The Picker Plugin  -  Setup</title>
<style>
:root {
    color-scheme: dark;
    --bg: oklch(15% .01 260);
    --panel: oklch(18.5% .011 260);
    --surface: oklch(23% .012 260);
    --surface-hover: oklch(27% .013 260);
    --line: oklch(32% .012 260);
    --line-strong: oklch(42% .013 260);
    --ink: oklch(95% .005 260);
    --muted: oklch(75% .012 260);
    --accent: oklch(86% .16 100);
    --accent-ink: oklch(20% .03 100);
    --accent-soft: oklch(86% .16 100 / .12);
    --accent-line: oklch(86% .16 100 / .55);
    --ok: oklch(80% .15 150);
    --warn: oklch(82% .14 75);
    --warn-soft: oklch(82% .14 75 / .12);
    --error: oklch(80% .13 25);
    --error-soft: oklch(80% .13 25 / .12);
}

* {
    box-sizing: border-box;
}

body {
    margin: 0;
    background: var(--bg);
    color: var(--ink);
    font: 15px/1.5 'Segoe UI', sans-serif;
}

button, input, select {
    font: inherit;
}

button {
    cursor: pointer;
}

button, input, select {
    border: 1px solid var(--line);
    background: var(--surface);
    color: var(--ink);
    border-radius: 6px;
    padding: 9px 12px;
}

button:hover:not(:disabled) {
    border-color: var(--muted);
}

button:focus-visible, input:focus-visible, select:focus-visible, a:focus-visible {
    outline: 2px solid var(--accent);
    outline-offset: 3px;
}

button:disabled {
    opacity: .45;
    cursor: default;
}

input, select {
    max-width: 100%;
    min-height: 42px;
}

h2 {
    font-size: 18px;
    margin: 0 0 16px;
    font-weight: 600;
}

h3 {
    font-size: 15px;
    margin: 0 0 8px;
    font-weight: 600;
}

p {
    max-width: 72ch;
    margin: 6px 0 16px;
    color: var(--muted);
}

a {
    color: var(--accent);
}

[hidden] {
    display: none !important;
}

/* App shell: the grid fills the viewport and only .content scrolls. */

.app {
    display: grid;
    height: 100vh;
    grid-template-columns: 208px minmax(0, 1fr) 360px;
    grid-template-rows: auto minmax(0, 1fr) auto;
    grid-template-areas:
        "header header header"
        "steps content preview"
        "steps footer preview";
}

.app-header {
    grid-area: header;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 20px;
    padding: 16px 24px;
    border-bottom: 1px solid var(--line);
    background: var(--panel);
}

h1 {
    font-size: 22px;
    letter-spacing: -.02em;
    margin: 0;
    font-weight: 650;
}

.title-sub {
    font-weight: 400;
    color: var(--muted);
}

.badge {
    font-size: 13px;
    border: 1px solid var(--line);
    border-radius: 999px;
    padding: 3px 12px;
    color: var(--muted);
    white-space: nowrap;
}

.steps {
    grid-area: steps;
    display: flex;
    flex-direction: column;
    padding: 22px 12px;
    border-right: 1px solid var(--line);
    background: var(--panel);
    overflow-y: auto;
}

.steps-source {
    margin: auto 0 0;
    padding: 16px 10px 0;
    font-size: 12px;
    color: var(--muted);
}

.steps-source a {
    color: inherit;
}

.steps-source a:hover {
    color: var(--accent);
}

.steps-title {
    margin: 0 0 12px 10px;
    font-size: 11px;
    letter-spacing: .12em;
    text-transform: uppercase;
    color: var(--muted);
}

#steps {
    list-style: none;
    margin: 0;
    padding: 0;
    display: grid;
    gap: 4px;
}

.step-item {
    display: flex;
    align-items: center;
    gap: 12px;
    width: 100%;
    padding: 9px 10px;
    border: 1px solid transparent;
    background: none;
    text-align: left;
    border-radius: 8px;
}

.step-item:hover:not(:disabled) {
    background: var(--surface);
    border-color: transparent;
}

.step-item[aria-current="step"] {
    background: var(--accent-soft);
    border-color: var(--accent-line);
}

.step-item:disabled {
    opacity: 1;
    cursor: default;
}

.step-item.unavailable {
    opacity: .35;
}

.step-index {
    flex: none;
    display: grid;
    place-items: center;
    width: 26px;
    height: 26px;
    border-radius: 50%;
    border: 1px solid var(--line-strong);
    font-size: 12px;
    font-variant-numeric: tabular-nums;
    color: var(--muted);
}

.step-title {
    font-weight: 600;
    font-size: 14px;
}

.step-item.locked .step-title {
    color: var(--muted);
}

.step-item[aria-current="step"] .step-index {
    background: var(--accent);
    border-color: var(--accent);
    color: var(--accent-ink);
    font-weight: 650;
}

.step-item.done .step-index {
    border-color: var(--ok);
    color: var(--ok);
}

.content {
    grid-area: content;
    overflow-y: auto;
    padding: 28px 32px 36px;
    min-width: 0;
}

.step-heading {
    margin-bottom: 20px;
}

.step-heading h2 {
    font-size: 24px;
    letter-spacing: -.02em;
    margin: 0 0 4px;
}

.preview-column {
    grid-area: preview;
    padding: 22px 20px;
    border-left: 1px solid var(--line);
    background: var(--panel);
    overflow-y: auto;
}

.preview-column h2 {
    font-size: 16px;
    margin-bottom: 14px;
}

.app-footer {
    grid-area: footer;
    display: grid;
    gap: 8px;
    padding: 12px 32px 16px;
    border-top: 1px solid var(--line);
    background: var(--panel);
}

.footer-notes {
    display: flex;
    justify-content: space-between;
    gap: 16px;
    min-height: 20px;
}

.footer-nav {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
}

.step-count {
    color: var(--muted);
    font-size: 14px;
    font-variant-numeric: tabular-nums;
}

.ghost {
    background: none;
}

.primary {
    background: var(--accent);
    color: var(--accent-ink);
    border-color: var(--accent);
    font-weight: 650;
    white-space: nowrap;
}

.primary:hover:not(:disabled) {
    border-color: var(--ink);
}

.danger {
    background: var(--error);
    border-color: var(--error);
    color: var(--bg);
    font-weight: 600;
}

.status {
    font-size: 14px;
    color: var(--muted);
    max-width: 78ch;
    overflow-wrap: anywhere;
}

.status.error {
    color: var(--error);
}

.caption {
    display: block;
    color: var(--muted);
    font-size: 13px;
    margin: 0 0 8px;
}

.note {
    font-size: 13px;
    margin-top: 14px;
}

/* Preview column */

.preview {
    background: oklch(12% .006 260);
    padding: 18px 14px;
    border-radius: 8px;
    overflow-x: auto;
}

.preview-canvas {
    display: flex;
    align-items: flex-start;
    width: max-content;
}

.preview-row {
    display: grid;
    grid-template-columns: 62px repeat(12, minmax(0, 1fr));
    gap: 3px;
    align-items: start;
    margin-bottom: 9px;
}

.preview-row.all {
    margin-top: 26px;
}

.preview-name {
    font-size: 10px;
    line-height: 24px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

.preview img {
    width: 100%;
    image-rendering: pixelated;
}

.missing-swatch {
    aspect-ratio: 1;
    border: 1px dashed var(--line);
    color: var(--muted);
    display: grid;
    place-items: center;
    font-size: 10px;
}

.time-preview {
    display: grid;
    grid-template-columns: repeat(2, 24px);
    padding-bottom: 18px;
}

.time-preview > span {
    position: relative;
    display: block;
    width: 24px;
    height: 24px;
    border: 2px solid var(--ink);
}

.time-label {
    position: absolute;
    top: 26px;
    left: 50%;
    transform: translateX(-50%);
    white-space: nowrap;
    font-size: 9px;
    line-height: 12px;
    color: var(--ink);
}

.time-preview [aria-current="true"] {
    background: var(--ink);
    color: var(--bg);
}

/* Cards and fields shared by the steps */

.mode-cards {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 12px;
    margin-bottom: 24px;
}

.mode-card {
    display: grid;
    grid-template-columns: auto minmax(0, 1fr) auto;
    align-items: center;
    gap: 14px;
    padding: 16px;
    text-align: left;
    border-radius: 10px;
    background: var(--panel);
}

.mode-card:hover:not(:disabled) {
    background: var(--surface);
}

.mode-card[aria-checked="true"] {
    border-color: var(--accent);
    background: var(--accent-soft);
}

.mode-card.destructive[aria-checked="true"] {
    border-color: var(--error);
    background: var(--error-soft);
}

.mode-icon {
    display: grid;
    place-items: center;
    width: 40px;
    height: 40px;
    border-radius: 8px;
    background: var(--surface);
    color: var(--muted);
}

.mode-card[aria-checked="true"] .mode-icon {
    color: var(--accent);
}

.mode-card.destructive[aria-checked="true"] .mode-icon {
    color: var(--error);
}

.mode-text {
    display: grid;
    min-width: 0;
}

.mode-title {
    font-weight: 600;
}

.mode-subtitle {
    font-size: 13px;
    color: var(--muted);
    line-height: 1.35;
}

.radio-dot {
    width: 18px;
    height: 18px;
    border-radius: 50%;
    border: 2px solid var(--line-strong);
}

.mode-card[aria-checked="true"] .radio-dot {
    border-color: var(--accent);
    background: radial-gradient(circle, var(--accent) 0 4px, transparent 5px);
}

.mode-card.destructive[aria-checked="true"] .radio-dot {
    border-color: var(--error);
    background: radial-gradient(circle, var(--error) 0 4px, transparent 5px);
}

.panel {
    padding: 20px;
    border: 1px solid var(--line);
    border-radius: 10px;
    background: var(--panel);
    margin-bottom: 16px;
}

.fields {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 16px;
}

/* Cards fill the column; single-value controls keep a readable width. */
.fields input, .fields select {
    max-width: 480px;
}

.fields label, .field {
    display: grid;
    gap: 6px;
}

.fields:not(:last-child) {
    margin-bottom: 16px;
}

.fields + .note {
    margin-top: 14px;
}

.delete-summary {
    border-color: var(--error);
    background: var(--error-soft);
}

.delete-summary dl {
    display: grid;
    grid-template-columns: max-content minmax(0, 1fr);
    gap: 6px 18px;
    margin: 12px 0;
}

.delete-summary dt {
    color: var(--muted);
}

.delete-summary dd {
    margin: 0;
    overflow-wrap: anywhere;
}

/* Chips: group picker and fade times */

.chips {
    display: flex;
    flex-wrap: wrap;
    align-content: start;
    gap: 8px;
}

.chip {
    border-radius: 999px;
    padding: 6px 14px;
    background: var(--surface);
}

.chip[aria-pressed="true"] {
    border-color: var(--accent);
    background: var(--accent-soft);
    color: var(--accent);
}

.fade-chip {
    display: inline-flex;
    padding: 0;
    border: 1px solid var(--line);
    overflow: hidden;
}

.fade-chip button {
    border: 0;
    border-radius: 0;
    background: none;
}

.fade-chip .chip-main {
    padding: 6px 8px 6px 14px;
}

.fade-chip .chip-remove {
    padding: 6px 10px 6px 4px;
    color: var(--muted);
}

.fade-chip.selected {
    border-color: var(--accent);
    background: var(--accent);
    color: var(--accent-ink);
}

.fade-chip.selected button {
    color: var(--accent-ink);
}

.fade-chip.selected .chip-main {
    font-weight: 650;
}

.link {
    border: 0;
    background: none;
    padding: 4px 0;
    color: var(--accent);
}

.link:hover:not(:disabled) {
    text-decoration: underline;
}

.check {
    display: flex;
    align-items: center;
    gap: 8px;
    margin: 12px 0;
    color: var(--muted);
}

.check input {
    min-height: auto;
}

.panel-head {
    display: flex;
    justify-content: space-between;
    gap: 12px;
}

.step-heading.with-action {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    gap: 16px;
}

/* Groups step */

.groups-layout {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(0, 1.3fr);
    gap: 16px;
    align-items: start;
}

.groups-layout .panel {
    margin-bottom: 0;
}

.search {
    width: 100%;
    margin-bottom: 12px;
}

ol {
    list-style: none;
    padding: 0;
    margin: 0;
    display: grid;
    gap: 8px;
}

.group-row {
    display: flex;
    align-items: center;
    gap: 8px;
    background: var(--surface);
    border: 1px solid var(--line);
    border-radius: 8px;
    padding: 8px;
}

.group-row.dragging {
    opacity: .45;
}

.drag-handle {
    cursor: grab;
    color: var(--muted);
    font-size: 18px;
    line-height: 1;
    padding: 6px 2px;
    user-select: none;
}

.number {
    font-variant-numeric: tabular-nums;
    color: var(--muted);
    min-width: 18px;
}

.row-details {
    flex: 1;
    min-width: 70px;
}

.row-details input {
    width: 100%;
    min-width: 0;
    padding: 5px 7px;
    min-height: 32px;
}

.row-details small {
    display: block;
    font-size: 11px;
    color: var(--muted);
    margin-top: 3px;
}

.icon-button {
    padding: 4px 9px;
    min-height: 32px;
    background: none;
}

.empty {
    padding: 20px 10px;
    border: 1px dashed var(--line);
    border-radius: 8px;
    color: var(--muted);
}

/* Colors step */

.tabs-wrap {
    position: relative;
    margin-bottom: 16px;
    border-bottom: 1px solid var(--line);
}

.tabs {
    display: flex;
    flex-wrap: nowrap;
    gap: 4px;
    overflow-x: auto;
    scrollbar-width: none;
}

.tabs::-webkit-scrollbar {
    display: none;
}

.tab {
    flex: none;
    max-width: 260px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
    border: 0;
    border-bottom: 2px solid transparent;
    border-radius: 6px 6px 0 0;
    background: none;
    color: var(--muted);
}

.tab[aria-selected="true"] {
    border-bottom-color: var(--accent);
    color: var(--accent);
    font-weight: 600;
}

.tab-arrow {
    position: absolute;
    top: 0;
    bottom: 2px;
    z-index: 1;
    width: 36px;
    padding: 0;
    border: 0;
    border-radius: 0;
    font-size: 22px;
    line-height: 1;
    color: var(--ink);
}

.tab-arrow.before {
    left: 0;
    background: linear-gradient(to right, var(--bg) 55%, transparent);
}

.tab-arrow.after {
    right: 0;
    background: linear-gradient(to left, var(--bg) 55%, transparent);
}

.color-toolbar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin: 4px 0 12px;
}

.color-toolbar .caption {
    margin: 0;
}

.color-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
    gap: 12px;
    margin-bottom: 16px;
}

.color-card {
    position: relative;
    min-width: 0;
    border: 1px solid var(--line);
    border-radius: 8px;
    background: var(--panel);
}

.color-card[draggable="true"] {
    cursor: grab;
}

.color-card.selected {
    border-color: var(--accent);
    background: var(--accent-soft);
}

.color-card.dragging {
    opacity: .45;
}

.color-card.drop-target {
    border-color: var(--ink);
}

.color-card.off .color-card-assigned {
    color: var(--muted);
    font-style: italic;
}

.color-card-main {
    display: flex;
    align-items: center;
    gap: 10px;
    width: 100%;
    padding: 12px 34px 12px 12px;
    border: 0;
    background: none;
    text-align: left;
}

.color-card-text {
    display: grid;
    min-width: 0;
    line-height: 1.3;
}

.color-card-title {
    font-weight: 600;
    overflow-wrap: anywhere;
}

.color-card-assigned {
    font-size: 13px;
    overflow-wrap: anywhere;
}

.remove-color {
    position: absolute;
    top: 4px;
    right: 4px;
    padding: 0 8px;
    min-height: 26px;
    border: 0;
    background: none;
    color: var(--muted);
    font-size: 18px;
    line-height: 1;
}

.swatch {
    flex-shrink: 0;
    width: 28px;
    height: 28px;
    border-radius: 6px;
    border: 1px solid oklch(60% 0 0);
}

.swatch.large {
    width: 36px;
    height: 36px;
}

.side-panel {
    margin-top: 20px;
    padding: 16px;
    border: 1px solid var(--line);
    border-radius: 10px;
    background: var(--surface);
}

.inspector-head {
    display: flex;
    align-items: center;
    gap: 12px;
    margin-bottom: 14px;
}

.inspector-where {
    color: var(--muted);
    font-size: 14px;
}

.side-panel .field {
    margin-bottom: 14px;
}

.side-panel select, .side-panel input {
    width: 100%;
}

.side-panel .note {
    margin: 0 0 14px;
}

.inspector-actions {
    display: flex;
    gap: 8px;
}

/* Color editor dialog (picker.js drives the controls) */

.confirmation-dialog.color-dialog {
    width: min(560px, calc(100vw - 32px));
}

.color-dialog .field {
    max-width: 320px;
}

.dialog-error {
    min-height: 20px;
    margin: 0;
    color: var(--error);
    font-size: 14px;
}

.inline-picker {
    display: grid;
    grid-template-columns: minmax(200px, 1fr) 200px;
    gap: 16px;
    align-items: stretch;
    margin: 16px 0 8px;
}

.picker-surface {
    position: relative;
    min-width: 0;
    min-height: 0;
}

#color-plane {
    position: absolute;
    inset: 0 40px 0 0;
    border-radius: 6px;
    touch-action: none;
    cursor: crosshair;
    --picker-hue: 36;
    background: linear-gradient(to top, #000, transparent), linear-gradient(to right, #fff, transparent), hsl(var(--picker-hue) 100% 50%);
}

#color-point {
    position: absolute;
    left: 0;
    top: 0;
    width: 14px;
    height: 14px;
    border: 2px solid #fff;
    border-radius: 50%;
    box-shadow: 0 0 0 1px #000;
    pointer-events: none;
    will-change: transform;
}

.picker-fields {
    display: flex;
    flex-direction: column;
    justify-content: flex-start;
    gap: 12px;
    min-width: 0;
}

.picker-fields label {
    display: grid;
    gap: 6px;
}

#new-color-rgb {
    width: 100%;
    padding: 4px;
}

#color-hue {
    position: absolute;
    top: 0;
    right: 0;
    appearance: none;
    -webkit-appearance: none;
    writing-mode: vertical-lr;
    direction: ltr;
    width: 28px;
    height: 100%;
    min-height: 0;
    padding: 0;
    margin: 0;
    border: 0;
    border-radius: 4px;
    cursor: crosshair;
    background: linear-gradient(to bottom, #f00, #ff0, #0f0, #0ff, #00f, #f0f, #f00);
}

#color-hue::-webkit-slider-runnable-track {
    background: transparent;
    width: 28px;
    height: 100%;
}

#color-hue::-webkit-slider-thumb {
    -webkit-appearance: none;
    appearance: none;
    width: 32px;
    height: 9px;
    border: 2px solid #fff;
    background: transparent;
    border-radius: 2px;
    box-shadow: 0 0 0 1px #000;
}

#color-hue::-moz-range-track {
    background: transparent;
    width: 28px;
    height: 100%;
}

#color-hue::-moz-range-thumb {
    width: 30px;
    height: 7px;
    border: 2px solid #fff;
    background: transparent;
    border-radius: 2px;
    box-shadow: 0 0 0 1px #000;
}

#color-sample {
    height: 64px;
    min-height: 48px;
    border: 1px solid var(--line);
    border-radius: 4px;
}

.rgb-fields {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 8px;
    align-items: end;
}

.rgb-fields input {
    width: 100%;
    padding: 9px 7px;
}

/* Layout step */

.fade-add {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-top: 16px;
}

.fade-add input {
    width: 130px;
}

.fade-add .caption {
    margin: 0 0 0 auto;
}

.gap-row {
    display: grid;
    grid-template-columns: 130px minmax(0, 1fr) 90px;
    align-items: center;
    gap: 14px;
    margin-bottom: 12px;
}

.gap-row input[type="range"] {
    padding: 0;
    border: 0;
    background: none;
    accent-color: var(--accent);
    min-height: 24px;
}

/* Review step */

.summary-cards {
    display: grid;
    gap: 8px;
    margin-bottom: 16px;
}

.summary-card {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    padding: 12px 16px;
    border: 1px solid var(--line);
    border-radius: 10px;
    background: var(--panel);
}

.review > .summary-card {
    margin-bottom: 12px;
}

.summary-text {
    display: grid;
    min-width: 0;
}

.summary-text span {
    color: var(--muted);
    font-size: 14px;
    overflow-wrap: anywhere;
}

.validation-list {
    list-style: none;
    margin: 0;
    padding: 0;
    display: grid;
    gap: 8px;
}

.validation-list li {
    display: flex;
    align-items: baseline;
    gap: 10px;
}

.validation-list .mark {
    flex: none;
    width: 18px;
    text-align: center;
}

.validation-list .valid .mark {
    color: var(--ok);
}

.validation-list .invalid .mark, .validation-list .invalid {
    color: var(--error);
}

.validation-list .warning .mark {
    color: var(--warn);
}

.validation-list .link {
    margin-left: auto;
    white-space: nowrap;
}

.after-steps {
    display: block;
    margin: 0;
    padding-left: 20px;
    list-style: decimal;
    color: var(--muted);
}

.after-steps li {
    margin-bottom: 6px;
}

.warning-banner {
    margin-bottom: 16px;
    padding: 12px 16px;
    border: 1px solid var(--warn);
    border-radius: 10px;
    background: var(--warn-soft);
}

.warning-banner.delete {
    border-color: var(--error);
    background: var(--error-soft);
}

.notice {
    margin-bottom: 16px;
    padding: 12px 16px;
    border: 1px solid var(--accent-line);
    border-radius: 10px;
    background: var(--accent-soft);
}

.notice p {
    margin: 0;
    color: var(--ink);
}

.readonly-value {
    margin: 0;
    padding: 9px 12px;
    border: 1px solid var(--line);
    border-radius: 6px;
    color: var(--muted);
}

.row-name {
    flex: 1;
    font-weight: 600;
    overflow-wrap: anywhere;
}

.warning-banner p {
    margin: 0 0 6px;
    color: var(--ink);
}

.warning-banner p:last-child {
    margin-bottom: 0;
}

.danger-text {
    color: var(--error);
}

/* Dialogs */

.confirmation-dialog {
    width: min(420px, calc(100vw - 32px));
    padding: 24px;
    background: var(--surface);
    color: var(--ink);
    border: 1px solid var(--line);
    border-radius: 10px;
}

.confirmation-dialog::backdrop {
    background: rgb(0 0 0 / .65);
}

.confirmation-dialog h2 {
    margin-bottom: 12px;
}

.confirmation-dialog p {
    overflow-wrap: anywhere;
}

.dialog-actions {
    display: flex;
    justify-content: flex-end;
    gap: 12px;
    margin-top: 24px;
}

/* Review of changed objects: the wizard's columns make room for one list. */

.app.reviewing {
    grid-template-columns: minmax(0, 1fr);
    grid-template-areas:
        "header"
        "content"
        "footer";
}

.reviewing .steps, .reviewing .preview-column, .reviewing #back, .reviewing #step-count {
    display: none;
}

.reviewing .footer-nav {
    justify-content: flex-end;
}

.reviewing .step {
    max-width: 1080px;
    margin: 0 auto;
}

.review-kind {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    gap: 8px 16px;
}

.review-bulk {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
}

.review-objects {
    list-style: none;
    margin: 0;
    padding: 0;
}

.review-object {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(0, 1.2fr);
    gap: 12px 24px;
    padding: 16px 0;
}

.review-object + .review-object {
    border-top: 1px solid var(--line);
}

.review-object-text {
    display: grid;
    align-content: start;
    gap: 2px;
    overflow-wrap: anywhere;
}

.review-choices {
    display: grid;
    gap: 8px;
}

.review-choice {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    padding: 10px 12px;
    border: 1px solid var(--line);
    border-radius: 8px;
    cursor: pointer;
}

.review-choice:hover {
    border-color: var(--muted);
}

.review-choice:has(:checked) {
    border-color: var(--accent);
    background: var(--accent-soft);
}

.review-choice input {
    min-height: 0;
    margin: 4px 0 0;
    accent-color: var(--accent);
}

.review-choice > span {
    display: grid;
}

@media (prefers-reduced-motion: no-preference) {
    button {
        transition: background-color .15s, border-color .15s;
    }
}

/* Narrow windows: the page scrolls normally and the preview sits below the content. */

@media (max-width: 1000px) {
    .app {
        height: auto;
        min-height: 100vh;
        grid-template-columns: minmax(0, 1fr);
        grid-template-rows: auto auto auto auto auto;
        grid-template-areas:
            "header"
            "steps"
            "content"
            "preview"
            "footer";
    }

    .steps {
        border-right: 0;
        border-bottom: 1px solid var(--line);
        padding: 10px 16px;
        overflow: visible;
    }

    .steps-title, .steps-source {
        display: none;
    }

    #steps {
        display: flex;
        overflow-x: auto;
    }

    .step-item {
        width: auto;
        white-space: nowrap;
    }

    .content {
        overflow: visible;
        padding: 24px 20px;
    }

    .preview-column {
        border-left: 0;
        border-top: 1px solid var(--line);
        overflow: visible;
    }

    .app-footer {
        position: sticky;
        bottom: 0;
        z-index: 2;
        padding: 12px 20px;
    }
}

@media (max-width: 700px) {
    .mode-cards, .fields, .groups-layout, .review-object {
        grid-template-columns: 1fr;
    }

    .color-grid {
        grid-template-columns: repeat(2, minmax(0, 1fr));
    }

    .gap-row {
        grid-template-columns: 1fr 90px;
    }

    .gap-label {
        grid-column: 1 / -1;
    }

    .inline-picker {
        grid-template-columns: 1fr;
        max-width: 480px;
    }

    .picker-surface {
        height: 230px;
    }

    .picker-fields {
        display: grid;
        grid-template-columns: 1fr 1fr;
        align-items: end;
    }

    #color-sample {
        grid-column: 1 / -1;
        height: 48px;
    }
}

@media (max-width: 600px) {
    .app-header {
        padding: 14px 16px;
    }

    .badge {
        display: none;
    }

    .color-grid {
        grid-template-columns: 1fr;
    }

    .footer-notes {
        flex-direction: column;
        gap: 4px;
    }
}

/* Tooltip: any element with data-tip shows it on hover and keyboard focus. */

[data-tip] {
    position: relative;
}

[data-tip]::after {
    content: attr(data-tip);
    position: absolute;
    z-index: 30;
    bottom: calc(100% + 8px);
    left: 50%;
    transform: translateX(-50%);
    width: max-content;
    max-width: min(300px, 80vw);
    padding: 8px 10px;
    border: 1px solid var(--line-strong);
    border-radius: 6px;
    background: oklch(11% .01 260);
    color: var(--ink);
    font-size: 13px;
    font-weight: 400;
    line-height: 1.4;
    text-align: left;
    white-space: normal;
    pointer-events: none;
    /* display:none, not visibility: a hidden bubble would still widen the scroll area of its column. */
    display: none;
}

[data-tip]:hover::after, [data-tip]:focus-visible::after {
    display: block;
}

[data-tip-side="right"]::after {
    left: -8px;
    transform: none;
}

[data-tip-side="left"]::after {
    left: auto;
    right: -8px;
    transform: none;
}

[data-tip-pos="below"]::after {
    bottom: auto;
    top: calc(100% + 8px);
}

.info {
    display: inline-grid;
    place-items: center;
    width: 16px;
    height: 16px;
    margin-left: 6px;
    border: 1px solid var(--line-strong);
    border-radius: 50%;
    color: var(--muted);
    font: italic 700 11px/1 Georgia, serif;
    cursor: help;
    vertical-align: middle;
}

.info:hover, .info:focus-visible {
    border-color: var(--accent);
    color: var(--accent);
}

.label-row {
    display: flex;
    align-items: center;
    gap: 2px;
}

.label-row .info {
    margin-left: 4px;
}

.controls-row {
    display: flex;
    flex-wrap: wrap;
    align-items: flex-end;
    gap: 16px;
    margin-bottom: 16px;
}

.controls-row label {
    display: grid;
    gap: 6px;
    min-width: 220px;
}

.secondary {
    background: none;
    color: var(--ink);
}

.count {
    display: flex;
    align-items: center;
}

.count .info {
    margin-left: 6px;
}
</style>
<div class="app">
    <header class="app-header">
        <h1>The Picker Plugin <span class="title-sub">/ Setup</span></h1>
        <span class="badge">grandMA2 &middot; v1.1.0</span>
    </header>
    <nav class="steps" aria-label="Setup steps">
        <p class="steps-title">Configuration</p>
        <ol id="steps"></ol>
        <p class="steps-source"><a href="https://github.com/Locardium/the-picker-plugin" target="_blank" rel="noopener noreferrer">Source on GitHub</a></p>
    </nav>
    <main class="content" id="content">
        <section id="step" class="step" aria-live="off"></section>
    </main>
    <aside class="preview-column" aria-label="Layout preview">
        <h2><span id="preview-title">Layout preview</span> <span class="info" tabindex="0" role="note" data-tip="The final picker uses your original images. ALL changes supported rows only; unavailable colors leave the other rows unchanged." aria-label="The final picker uses your original images. ALL changes supported rows only; unavailable colors leave the other rows unchanged." data-tip-side="right" data-tip-pos="below">i</span></h2>
        <div id="preview" class="preview"><div class="preview-canvas"><div id="color-preview"></div><div id="time-preview" class="time-preview" aria-label="Fade buttons preview"></div></div></div>
        <p id="preview-empty" class="note" hidden>Nothing to preview for this operation.</p>
        <section id="side-panel" class="side-panel" hidden></section>
    </aside>
    <footer class="app-footer">
        <div class="footer-notes">
            <div id="status" class="status" role="status" aria-live="polite"></div>
            <div id="draft-status" class="caption" role="status" aria-live="polite"></div>
        </div>
        <div class="footer-nav">
            <button class="ghost" id="back" type="button">&larr; Back</button>
            <span id="step-count" class="step-count"></span>
            <button class="primary" id="next" type="button">Next</button>
        </div>
    </footer>
</div>
<dialog class="confirmation-dialog" id="delete-color-dialog" aria-labelledby="delete-color-title" aria-describedby="delete-color-message"><h2 id="delete-color-title">Delete color?</h2><p id="delete-color-message"></p><div class="dialog-actions"><button id="cancel-delete-color" type="button" autofocus>Cancel</button><button id="confirm-delete-color" class="danger" type="button">Delete</button></div></dialog>
<dialog class="confirmation-dialog color-dialog" id="color-dialog" aria-labelledby="color-dialog-title">
    <h2 id="color-dialog-title">Add color</h2>
    <label class="field">Color name<input id="new-color-name" maxlength="24" placeholder="Amber"></label>
    <div class="inline-picker">
        <div class="picker-surface">
            <div id="color-plane" tabindex="0" role="group" aria-label="Saturation and brightness. Use arrow keys; Shift changes faster."><span id="color-point"></span></div>
            <input id="color-hue" type="range" min="0" max="360" step="1" value="36" aria-label="Color spectrum" aria-orientation="vertical" orient="vertical">
        </div>
        <div class="picker-fields">
            <div id="color-sample" aria-label="Selected color"></div>
            <label>HEX<input id="new-color-rgb" type="text" value="#ff9900" maxlength="7" spellcheck="false"></label>
            <div class="rgb-fields">
                <label>R<input id="color-red" type="number" min="0" max="255" value="255"></label>
                <label>G<input id="color-green" type="number" min="0" max="255" value="153"></label>
                <label>B<input id="color-blue" type="number" min="0" max="255" value="0"></label>
            </div>
        </div>
    </div>
    <p id="color-dialog-error" class="dialog-error" role="alert"></p>
    <div class="dialog-actions"><button id="cancel-color" type="button">Cancel</button><button id="confirm-color" class="primary" type="button">Add column</button></div>
</dialog>
<dialog class="confirmation-dialog" id="confirm-dialog" aria-labelledby="confirm-title" aria-describedby="confirm-message"><h2 id="confirm-title"></h2><div id="confirm-message"></div><div class="dialog-actions"><button id="cancel-confirm" type="button" autofocus>Cancel</button><button id="accept-confirm" type="button"></button></div></dialog>
<dialog class="confirmation-dialog" id="ended-dialog" aria-labelledby="ended-title" aria-describedby="ended-message"><h2 id="ended-title">Session ended</h2><p id="ended-message">This setup page is no longer connected to grandMA2. Close this tab and run the plugin again to make changes.</p></dialog>
<dialog class="confirmation-dialog" id="saved-dialog" aria-labelledby="saved-title" aria-describedby="saved-message"><h2 id="saved-title">Configuration saved</h2><p id="saved-message">You can close this page. Return to grandMA2: it finds the file in a few seconds and shows the next step. If nothing happens, run the plugin again there.</p><div class="dialog-actions"><button id="close-saved" class="primary" type="button" autofocus>Close</button></div></dialog>
<dialog class="confirmation-dialog" id="carried-dialog" aria-labelledby="carried-title" aria-describedby="carried-message"><h2 id="carried-title">Use previous settings?</h2><p id="carried-message"></p><p>Pickers already in this show are kept either way.</p><div class="dialog-actions"><button id="discard-carried" type="button">Start from scratch</button><button id="keep-carried" class="primary" type="button" autofocus>Continue with them</button></div></dialog>
<dialog class="confirmation-dialog" id="draft-dialog" aria-labelledby="draft-title" aria-describedby="draft-message"><h2 id="draft-title">Resume draft?</h2><p id="draft-message"></p><div class="dialog-actions"><button id="discard-draft" type="button">Start fresh</button><button id="resume-draft" class="primary" type="button" autofocus>Resume draft</button></div></dialog>
<script id="session" type="application/json">__SESSION_DATA__</script>
<script>
'use strict';
// Settings remembered from another show, or from this one before Save As: keep them or start clean.
const carriedSettings = (() => {
    const defaultExecutor = '1.101';
    const storageKey = 'tppw-carried-answer';
    // MA2 only stores these settings when a picker is built, so the answer is remembered here until then.
    const question = () => JSON.stringify([session.showId, session.carriedFrom]);

    function savedAnswer() {
        try {
            const saved = JSON.parse(localStorage.getItem(storageKey));
            return saved?.question === question() ? saved.answer : null;
        } catch { return null; }
    }

    function remember(answer) {
        try { localStorage.setItem(storageKey, JSON.stringify({question: question(), answer})); } catch {}
    }

    function discard() {
        state.groups = [];
        state.rows = new Map();
        state.editGroup = null;
        state.executor = defaultExecutor;
        state.layoutId = session.layouts[0]?.id ?? 0;
        renderStep();
        refresh();
    }

    function ask() {
        // carriedFrom is only sent when the saved settings do not belong to the open show.
        if (typeof session.carriedFrom !== 'string') return;
        const answer = savedAnswer();
        if (answer === 'discard') discard();
        if (answer) return;
        const dialog = $('#carried-dialog');
        const source = session.carriedFrom ? `"${session.carriedFrom}"` : 'an earlier session';
        $('#carried-message').textContent = `The saved groups, row settings and executor come from ${source}, and the open show is "${session.showName}".`;
        $('#keep-carried').onclick = () => { remember('keep'); dialog.close(); };
        $('#discard-carried').onclick = () => { remember('discard'); discard(); dialog.close(); };
        dialog.oncancel = event => event.preventDefault();
        dialog.showModal();
    }

    return {ask};
})();

const columns = (() => {
    let draggingKey = null, pendingRemovalKey = null;

    const css = color => `rgb(${color.rgb.map(value => Math.round(value * 2.55)).join(',')})`;

    // The column the Colors step inspector is showing; falls back to the first one.
    function selected() {
        let color = state.colors.find(item => item.key === state.selectedColor);
        if (!color) {
            color = state.colors[0];
            state.selectedColor = color?.key ?? null;
        }
        return color;
    }

    function assignment(config, column) {
        if (!config) return {text: '—', off: true};
        if (config.source === 'rgb') return {text: 'RGB automatic', off: false};
        if (config.source === 'wheel') {
            const value = config.wheelValues[column];
            return value >= 0 ? {text: `${value}%`, off: false} : {text: 'Off', off: true};
        }
        const id = config.presets[column];
        if (!id) return {text: 'Off', off: true};
        const preset = session.presets.find(item => item.id === id);
        return {text: preset ? `4.${id} \xb7 ${preset.name}` : `Missing \xb7 4.${id}`, off: false};
    }

    function reorder(from, to) {
        if (state.mode === 'repair' || from === to || to < 0 || to >= state.colors.length) return;
        state.colors.splice(to, 0, state.colors.splice(from, 1)[0]);
        for (const row of state.rows.values()) {
            row.presets.splice(to, 0, row.presets.splice(from, 1)[0]);
            if (row.wheelValues) row.wheelValues.splice(to, 0, row.wheelValues.splice(from, 1)[0]);
        }
        changed({structure: true});
    }

    function remove(index) {
        if (state.mode === 'repair') return;
        if (state.colors.length === 1) { status('Keep at least one color.', true); return; }
        pendingRemovalKey = state.colors[index].key;
        $('#delete-color-message').textContent = `Delete "${state.colors[index].name}" from every group? This removes its picker buttons and row assignments.`;
        $('#delete-color-dialog').showModal();
    }

    function deleteColor(index) {
        state.colors.splice(index, 1);
        for (const row of state.rows.values()) { row.presets.splice(index, 1); row.wheelValues?.splice(index, 1); }
        changed({structure: true});
    }

    // The color editor is a dialog; picker.js drives the plane, hue slider and fields inside it.
    function edit(color) {
        if (state.mode === 'repair') return;
        const dialog = $('#color-dialog');
        state.editingColorKey = color?.key || null;
        $('#color-dialog-title').textContent = color ? `Edit ${color.name}` : 'Add color';
        $('#confirm-color').textContent = color ? 'Save color' : 'Add column';
        $('#new-color-name').value = color?.name || '';
        $('#color-dialog-error').textContent = '';
        if (!dialog.open) dialog.showModal();
        const rgb = color?.rgb || [100, 60, 0];
        picker.open('#' + rgb.map(value => Math.round(value * 2.55).toString(16).padStart(2, '0')).join(''));
        $('#new-color-name').focus();
    }

    function confirmEdit() {
        const fail = message => { $('#color-dialog-error').textContent = message; };
        if (state.mode === 'repair') return;
        if (!state.editingColorKey && state.colors.length >= 24) { fail('Use at most 24 colors.'); return; }
        const name = $('#new-color-name').value.trim();
        if (!name || new TextEncoder().encode(name).length > 32 || /[\x00-\x1f";{}\[\]]/.test(name)
            || state.colors.some(color => color.key !== state.editingColorKey && color.name.toLowerCase() === name.toLowerCase())) {
            fail('Choose a short, unique color name.'); return;
        }
        const hex = $('#new-color-rgb').value;
        if (!/^#[0-9a-f]{6}$/i.test(hex)) { fail('Enter a six-digit HEX color, for example #ff9900.'); return; }
        const rgb = [1, 3, 5].map(index => Math.round(parseInt(hex.slice(index, index + 2), 16) / 255 * 10000) / 100);
        if (state.editingColorKey) {
            const color = state.colors.find(color => color.key === state.editingColorKey);
            if (!color) { fail('This color was removed. Add it again.'); return; }
            color.name = name;
            color.rgb = rgb;
        } else {
            const key = 'custom-' + Date.now().toString(36) + '-' + state.colors.length;
            state.colors.push({key, name, rgb});
            state.selectedColor = key;
            for (const row of state.rows.values()) { row.presets.push(0); row.wheelValues?.push(-1); }
        }
        $('#color-dialog').close();
        changed({structure: true});
    }

    // Wired once: all three dialogs are part of the static shell.
    function initialize() {
        const removal = $('#delete-color-dialog');
        $('#cancel-delete-color').onclick = () => removal.close();
        removal.onclose = () => { pendingRemovalKey = null; };
        removal.oncancel = () => { pendingRemovalKey = null; };
        $('#confirm-delete-color').onclick = () => {
            const key = pendingRemovalKey;
            pendingRemovalKey = null;
            removal.close();
            const index = state.colors.findIndex(color => color.key === key);
            if (index < 0 || state.mode === 'repair' || state.colors.length === 1) return;
            deleteColor(index);
            $('#colors .color-card-main')?.focus();
        };
        const editor = $('#color-dialog');
        $('#cancel-color').onclick = () => editor.close();
        $('#confirm-color').onclick = confirmEdit;
        editor.onclose = () => { state.editingColorKey = null; };
        $('#new-color-name').oninput = () => draft.schedule();
    }

    function card(color, index, config, current) {
        const label = assignment(config, index);
        return h('article', {
            class: 'color-card' + (color === current ? ' selected' : '') + (label.off ? ' off' : ''),
            draggable: true,
            ondragstart: event => {
                draggingKey = color.key;
                event.dataTransfer.effectAllowed = 'move';
                event.dataTransfer.setData('text/plain', color.key);
                event.currentTarget.classList.add('dragging');
            },
            ondragend: () => {
                draggingKey = null;
                document.querySelectorAll('.color-card').forEach(node => node.classList.remove('dragging', 'drop-target'));
            },
            ondragover: event => {
                if (!draggingKey) return;
                event.preventDefault();
                event.dataTransfer.dropEffect = 'move';
                event.currentTarget.classList.add('drop-target');
            },
            ondragleave: event => {
                if (!event.currentTarget.contains(event.relatedTarget)) event.currentTarget.classList.remove('drop-target');
            },
            ondrop: event => {
                event.preventDefault();
                const from = state.colors.findIndex(item => item.key === draggingKey);
                draggingKey = null;
                if (from >= 0) reorder(from, index);
            },
        },
        h('button', {type: 'button', class: 'color-card-main', 'aria-pressed': String(color === current),
            onclick: () => { state.selectedColor = color.key; changed({structure: true}); }},
        h('span', {class: 'swatch', style: {background: css(color)}}),
        h('span', {class: 'color-card-text'},
            h('span', {class: 'color-card-title'}, color.name),
            h('span', {class: 'color-card-assigned'}, label.text))),
        h('button', {type: 'button', class: 'remove-color', 'aria-label': `Delete color: ${color.name}`,
            disabled: state.colors.length === 1, onclick: () => remove(index)}, '\xd7'));
    }

    function render(config) {
        const current = selected();
        $('#colors').replaceChildren(...state.colors.map((color, index) => card(color, index, config, current)));
    }

    return {initialize, render, edit, selected, css};
})();

// Delete and Check & fix both start from the picker's creation record.
const deletion = (() => {
    function canDelete(id) {
        return (session.deletableLayouts || []).includes(id) && session.layouts.some(layout => layout.id === id);
    }

    function packet() {
        const id = state.deleteId;
        if (!Number.isInteger(id) || !canDelete(id)) {
            throw Error('This picker has no creation ownership record, so it cannot be checked or deleted.');
        }
        return {version: 3, session: session.session, mode: state.mode, repairId: id};
    }

    // Modes that only choose a picker: MA2 does the rest, so there are no groups, colors or preview.
    const active = () => state.mode === 'delete' || state.mode === 'check';

    return {canDelete, packet, active};
})();

const $ = selector => document.querySelector(selector);

const svgNamespace = 'http://www.w3.org/2000/svg';
const svgTags = new Set(['svg', 'path', 'circle', 'rect', 'line', 'polyline', 'polygon', 'g']);

// h('button', {class: 'primary', onclick: save}, 'Save'): props with an "on" prefix are event
// properties; other props set the DOM property when it exists, else the attribute. `value` is
// applied after the children so it also works on <select>.
function h(tag, props, ...children) {
    const isSvg = svgTags.has(tag);
    const node = isSvg ? document.createElementNS(svgNamespace, tag) : document.createElement(tag);
    let value;
    for (const [key, prop] of Object.entries(props || {})) {
        if (prop === undefined || prop === null || prop === false) continue;
        if (key === 'value') value = prop;
        else if (key === 'class') node.setAttribute('class', prop);
        else if (key === 'style' && typeof prop === 'object') Object.assign(node.style, prop);
        else if (key === 'dataset') Object.assign(node.dataset, prop);
        else if (key.startsWith('on') && typeof prop === 'function') node[key] = prop;
        else if (!isSvg && !key.includes('-') && key in node && key !== 'list' && key !== 'form') node[key] = prop;
        else node.setAttribute(key, prop === true ? '' : String(prop));
    }
    const append = child => {
        if (Array.isArray(child)) child.forEach(append);
        else if (child !== undefined && child !== null && child !== false) node.append(child);
    };
    children.forEach(append);
    if (value !== undefined) node.value = value;
    return node;
}

// Small "i" badge whose text shows as a CSS-only tooltip (the [data-tip] rules in the stylesheet).
// It is focusable so keyboard users get the same text. side: which way the bubble extends;
// pos "below" is for badges near the top edge of a scrolling column.
function info(text, side = 'right', pos = 'above') {
    return h('span', {class: 'info', tabindex: 0, role: 'note', 'aria-label': text, 'data-tip': text, 'data-tip-side': side, 'data-tip-pos': pos}, 'i');
}

const draft = (() => {
    const storageKey = 'tppw-draft-v1';
    const activeKey = 'tppw-active-session';
    let storage = null, timer = 0, dirty = false, ready = false, pending = null;

    function message(text) { $('#draft-status').textContent = text; }

    function assertCurrent() {
        if (storage && storage.getItem(activeKey) !== session.session) {
            throw Error('A newer configuration is open. Continue in the newest plugin page.');
        }
    }

    function snapshot() {
        const rows = [...state.rows.values()].map(row => ({
            group: row.group, name: row.name, source: row.source, refresh: row.refresh || 0, timing: row.timing,
            presets: [...row.presets], wheelAttribute: row.wheelAttribute || 'Color1',
            wheelValues: row.wheelValues ? [...row.wheelValues] : state.colors.map(() => -1),
        }));
        return {
            groups: [...state.groups], rows, editGroup: state.editGroup, mode: state.mode,
            colors: state.colors.map(color => ({key: color.key, name: color.name, rgb: [...color.rgb]})),
            executor: state.executor, fade: state.fade, layout: String(state.layoutId || ''), layoutSettings: layoutSettings.snapshot(),
            editor: !$('#color-dialog').open ? null : {
                key: state.editingColorKey, name: $('#new-color-name').value, hex: $('#new-color-rgb').value,
            },
        };
    }

    function flush() {
        clearTimeout(timer); timer = 0;
        // Delete and Check have no draft; keep whatever draft the other modes saved.
        if (!ready || !storage || !dirty || pending || deletion.active()) return;
        try {
            assertCurrent();
            storage.setItem(storageKey, JSON.stringify({version: 1, showId: session.showId, data: snapshot()}));
            dirty = false;
            message('Draft saved in this browser. Save downloads the configuration and clears the draft.');
        } catch (error) {
            message(error.message || 'Draft could not be saved. Keep this page open until Save.');
        }
    }

    function schedule() {
        if (!ready || !storage || pending) return;
        dirty = true;
        clearTimeout(timer);
        timer = setTimeout(flush, 200);
    }

    function clear() {
        clearTimeout(timer); timer = 0; dirty = false;
        if (!storage) return;
        assertCurrent();
        storage.removeItem(storageKey);
        message('Draft cleared. Further changes will start a new draft.');
    }

    function validate(data) {
        const text = value => typeof value === 'string' && value.length <= 200;
        if (!data || !['create', 'edit', 'repair'].includes(data.mode) || !Array.isArray(data.groups)
            || data.groups.length > 8 || new Set(data.groups).size !== data.groups.length
            || !data.groups.every(id => Number.isInteger(id) && id > 0 && id <= 9999)
            || !Array.isArray(data.colors) || data.colors.length < 1 || data.colors.length > 24
            || !Array.isArray(data.rows) || data.rows.length > session.groups.length + 100
            || !text(data.executor) || !text(data.fade) || !text(data.layout)) throw Error('Invalid draft.');
        const keys = new Set();
        for (const color of data.colors) {
            if (!color || typeof color.key !== 'string' || !/^[\w-]{1,32}$/.test(color.key) || keys.has(color.key)
                || !text(color.name) || !Array.isArray(color.rgb) || color.rgb.length !== 3
                || !color.rgb.every(value => Number.isFinite(value) && value >= 0 && value <= 100)) throw Error('Invalid draft colors.');
            keys.add(color.key);
        }
        const ids = new Set();
        for (const row of data.rows) {
            if (!row || !Number.isInteger(row.group) || ids.has(row.group) || !text(row.name)
                || !['rgb', 'preset', 'wheel'].includes(row.source) || !Array.isArray(row.presets)
                || row.presets.length !== data.colors.length
                || !row.presets.every(id => Number.isInteger(id) && id >= 0 && id <= 9999)
                || !['Color1', 'Color2', 'Color3'].includes(row.wheelAttribute)
                || row.timing !== undefined && !['buttons', 'instant'].includes(row.timing)
                || !Array.isArray(row.wheelValues) || row.wheelValues.length !== data.colors.length
                || !row.wheelValues.every(Number.isFinite)) throw Error('Invalid draft rows.');
            ids.add(row.group);
        }
        if (!data.groups.every(id => ids.has(id))) throw Error('Draft row settings are missing.');
        if (data.editor && (!text(data.editor.name) || !text(data.editor.hex)
            || data.editor.key !== null && !keys.has(data.editor.key))) throw Error('Invalid draft color editor.');
        layoutSettings.validateSnapshot(data.layoutSettings);
        return data;
    }

    function resume() {
        assertCurrent();
        const data = pending;
        const available = new Set(session.groups.map(group => group.id));
        const removedGroups = data.groups.some(id => !available.has(id));
        state.groups = data.groups.filter(id => available.has(id));
        state.rows = new Map(data.rows.filter(row => available.has(row.group)).map(row => [row.group, {
            group: row.group, name: row.name, source: row.source, refresh: row.refresh === 1 ? 1 : 0, timing: row.timing,
            presets: [...row.presets], wheelAttribute: row.wheelAttribute, wheelValues: [...row.wheelValues],
        }]));
        state.colors = data.colors.map(color => ({key: color.key, name: color.name, rgb: [...color.rgb]}));
        state.editGroup = data.editGroup;
        state.mode = data.mode;
        const missingLayout = state.mode !== 'create' && (!session.layouts.some(layout => String(layout.id) === data.layout)
            || state.mode === 'edit' && !(session.definitions || []).some(layout => String(layout.id) === data.layout));
        if (missingLayout) state.mode = 'create';
        state.executor = data.executor;
        layoutSettings.restore(data.layoutSettings, data.fade);
        state.layoutId = Number(data.layout) || 0;
        pending = null;
        $('#draft-dialog').close();
        if (data.editor && state.mode !== 'repair') goTo('colors');
        else render();
        if (data.editor && state.mode !== 'repair') {
            columns.edit(data.editor.key ? state.colors.find(color => color.key === data.editor.key) : null);
            $('#new-color-name').value = data.editor.name;
            picker.setHex(data.editor.hex);
            $('#new-color-rgb').value = data.editor.hex;
        }
        schedule(); flush();
        status(removedGroups || missingLayout
            ? 'Draft resumed. Missing groups were removed or an unavailable layout was switched to Create new. Review the settings.'
            : 'Draft resumed with the current show inventory. Review any Missing presets, then Save.');
    }

    function initialize() {
        ready = true;
        try {
            storage = window.localStorage;
            storage.setItem(activeKey, session.session);
            const raw = storage.getItem(storageKey);
            if (raw) {
                if (raw.length > 150000) throw Error('Draft is too large.');
                const saved = JSON.parse(raw);
                if (saved.showId !== session.showId) {
                    storage.removeItem(storageKey);
                    message('Previous show draft discarded.');
                } else {
                    if (saved.version !== 1) throw Error('Unsupported draft version.');
                    pending = validate(saved.data);
                    $('#draft-message').textContent = `An unfinished configuration was found for ${session.showName || 'this show'}. Resume it or start fresh?`;
                    $('#draft-dialog').showModal();
                }
            }
        } catch {
            if (storage) {
                try { storage.removeItem(storageKey); message('The saved draft could not be read. Starting fresh.'); }
                catch { storage = null; }
            }
            if (!storage) message('Draft storage is unavailable in this browser. Keep the page open until Save.');
        }
        $('#resume-draft').onclick = () => {
            try { resume(); } catch (error) { message(error.message); }
        };
        $('#discard-draft').onclick = () => {
            try { clear(); pending = null; $('#draft-dialog').close(); carriedSettings.ask(); }
            catch (error) { message(error.message); }
        };
        $('#draft-dialog').oncancel = event => event.preventDefault();
        for (const eventName of ['input', 'change', 'click']) {
            document.addEventListener(eventName, event => {
                if (event.target.closest('#step') && event.target.id !== 'search') schedule();
            });
        }
        window.addEventListener('pagehide', flush);
        window.addEventListener('beforeunload', flush);
        document.addEventListener('visibilitychange', () => { if (document.hidden) flush(); });
        window.addEventListener('storage', event => {
            if (event.key === activeKey) {
                try { assertCurrent(); } catch (error) { message(error.message); }
            }
        });
    }

    return {initialize, schedule, clear, assertCurrent, isPending: () => pending !== null};
})();

const layoutSettings = (() => {
    const defaults = {columnGap: 0.15, rowGap: 0.45, allGap: 1.35};
    const defaultTimes = [0, 0.25, 0.5, 1, 5, 10];
    // colors: the buttons time only the picker's own Gotos. show: they drive the Exec Time master (SpecialMaster 2.3).
    const fadeScopes = ['colors', 'show'];

    // state.fade and state.spacing keep the typed text so drafts restore exactly what was entered.
    function load(options) {
        const times = [...(options.fadeTimes || defaultTimes)];
        const selected = Number(options.fade || 0);
        if (!times.includes(selected)) times.push(selected);
        state.fadeTimes = times.sort((a, b) => a - b);
        state.fade = String(selected);
        state.fadeScope = fadeScopes.includes(options.fadeScope) ? options.fadeScope : 'colors';
        state.spacing = Object.fromEntries(Object.keys(defaults).map(key => [key, String(options.spacing?.[key] ?? defaults[key])]));
    }

    function check() {
        const selected = Number(state.fade);
        if (!state.fade.trim() || !Number.isFinite(selected) || selected < 0 || selected > 60) return 'Fade must be between 0 and 60 seconds.';
        const times = state.fadeTimes.includes(selected) ? state.fadeTimes : [...state.fadeTimes, selected];
        if (times.length < 1 || times.length > 12 || new Set(times).size !== times.length
            || times.some(value => !Number.isFinite(value) || value < 0 || value > 60)) return 'Choose 1-12 unique fade times from 0 to 60 seconds.';
        for (const key of Object.keys(defaults)) {
            const text = state.spacing[key].trim(), value = Number(text);
            if (!text || !Number.isFinite(value) || value < 0 || value > 10) return 'Layout gaps must be between 0 and 10.';
        }
        return null;
    }

    function packet() {
        const message = check();
        if (message) throw Error(message);
        const selected = Number(state.fade);
        const times = state.fadeTimes.includes(selected) ? [...state.fadeTimes] : [...state.fadeTimes, selected];
        const spacing = {};
        for (const key of Object.keys(defaults)) spacing[key] = Number(state.spacing[key].trim());
        return {fadeTimes: times.sort((a, b) => a - b), spacing, fadeScope: state.fadeScope};
    }

    function gaps() {
        const result = {};
        for (const key of Object.keys(defaults)) {
            const value = Number(state.spacing[key]);
            result[key] = state.spacing[key].trim() !== '' && Number.isFinite(value) && value >= 0 && value <= 10 ? value : defaults[key];
        }
        return result;
    }

    function fitPreview() {
        const preview = $('#preview'), canvas = $('.preview-canvas');
        const style = getComputedStyle(preview);
        const available = preview.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
        canvas.style.zoom = '1';
        if (available > 0 && canvas.scrollWidth > 0) canvas.style.zoom = String(Math.min(1, available / canvas.scrollWidth));
    }

    // The fade chips shown next to the color rows in the preview column.
    function renderPreview() {
        // In show mode MA2 starts with no time button lit, because building never touches Exec Time.
        $('#time-preview').replaceChildren(...state.fadeTimes.map(time => h('span',
            {'aria-label': `Fade ${time} seconds`, 'aria-current': String(state.fadeScope === 'colors' && time === Number(state.fade))},
            h('small', {class: 'time-label'}, `${time} s`))));
        const spacing = gaps();
        $('#time-preview').style.marginLeft = `${(0.75 + spacing.columnGap) * 24}px`;
        $('#time-preview').style.columnGap = `${spacing.columnGap * 24}px`;
        $('#time-preview').style.rowGap = `${(Math.max(1 + spacing.rowGap, 1.6) - 1) * 24}px`;
        fitPreview();
    }

    // Actions used by the Layout step. addTime returns an error message or null.
    function addTime(text) {
        const value = Number(text.trim());
        if (state.mode === 'repair') return null;
        if (!text.trim() || !Number.isFinite(value) || value < 0 || value > 60 || state.fadeTimes.includes(value) || state.fadeTimes.length >= 12) {
            return 'Add a unique time from 0 to 60 seconds; at most 12 times.';
        }
        state.fadeTimes = [...state.fadeTimes, value].sort((a, b) => a - b);
        state.pendingFade = '';
        return null;
    }

    function removeTime(time) {
        if (state.mode === 'repair' || state.fadeTimes.length === 1) return;
        state.fadeTimes = state.fadeTimes.filter(value => value !== time);
        if (Number(state.fade) === time) state.fade = String(state.fadeTimes[0]);
    }

    function reset() {
        if (state.mode === 'repair') return;
        load({fade: 0});
        state.pendingFade = '';
    }

    function snapshot() {
        return {fadeTimes: [...state.fadeTimes], spacing: {...state.spacing}, pendingTime: state.pendingFade, fadeScope: state.fadeScope};
    }

    function setScope(scope) {
        if (state.mode === 'repair' || !fadeScopes.includes(scope)) return;
        state.fadeScope = scope;
    }

    function validateSnapshot(data) {
        if (!data) return;
        if (!Array.isArray(data.fadeTimes) || data.fadeTimes.length < 1 || data.fadeTimes.length > 12
            || new Set(data.fadeTimes).size !== data.fadeTimes.length
            || data.fadeTimes.some(value => !Number.isFinite(value) || value < 0 || value > 60)
            || !data.spacing || Object.keys(defaults).some(key => typeof data.spacing[key] !== 'string' || data.spacing[key].length > 100)
            || typeof data.pendingTime !== 'string' || data.pendingTime.length > 100
            || data.fadeScope !== undefined && !fadeScopes.includes(data.fadeScope)) throw Error('Invalid draft layout settings.');
    }

    function restore(data, fade) {
        validateSnapshot(data);
        load({fade: Number(fade), fadeTimes: data?.fadeTimes, fadeScope: data?.fadeScope});
        state.fade = fade;
        if (data) {
            state.spacing = {...data.spacing};
            state.pendingFade = data.pendingTime;
        }
    }

    // Once per page: refit the preview whenever its column changes size.
    function initialize() {
        if (typeof ResizeObserver !== 'undefined') new ResizeObserver(fitPreview).observe($('#preview'));
    }

    return {initialize, load, addTime, removeTime, reset, setScope, renderPreview, check, packet, gaps, snapshot, validateSnapshot, restore};
})();

// Page shown instead of the wizard when MA2 finds picker objects that differ from what the plugin created.
const objectReview = (() => {
    const kinds = {Layout: 'Layout', Executor: 'Executors', Sequence: 'Sequences', Macro: 'Macros', Image: 'Images'};
    const statuses = {changed: 'Changed', missing: 'Missing', unreadable: 'Unreadable'};
    const intros = {
        check: 'Nothing changes until you apply your choices.',
        edit: 'Settle these before MA2 applies your edit.',
        repair: 'Settle these before MA2 repairs the picker.',
        delete: 'Settle these before the picker is deleted. MA2 asks for a final confirmation afterwards.',
    };
    const choices = new Map();

    const kindOf = object => object.address.split(' ')[0];
    // Edit and Repair build these again every time, so a hand-made change to them does not last.
    const rebuilt = object => ['Layout', 'Macro', 'Image'].includes(kindOf(object));

    // What an action means depends on the object and on what MA2 does next, so the text says the outcome.
    function describeAction(object, action) {
        const deleting = session.review.context === 'delete';
        if (action === 'recreate') return ['Recreate', 'Put it back as the plugin made it. Your change is lost.'];
        if (action === 'release') {
            if (object.status === 'missing') return ['Forget it', 'It stays out of the show and the plugin stops looking for it.'];
            return ['Keep it apart', 'It stays in the show as it is. Delete will not remove it.'];
        }
        if (deleting) return ['Delete it anyway', 'It is deleted with the picker, including your change.'];
        if (rebuilt(object) && session.review.context !== 'check') return ['Replace it', 'MA2 rebuilds it now. Your change is lost.'];
        return ['Accept change', rebuilt(object) ? 'Your version stays until the next Edit or Repair, which rebuilds it.' : 'Your version becomes part of the picker.'];
    }

    function objectRow(object) {
        const name = `choice-${object.address}`;
        return h('li', {class: 'review-object'},
            h('div', {class: 'review-object-text'},
                h('strong', null, object.name || object.address),
                h('span', {class: 'caption'}, `${object.name ? `${object.address} \xb7 ` : ''}${statuses[object.status]}`),
                object.details.map(detail => h('span', null, detail))),
            h('div', {class: 'review-choices', role: 'radiogroup', 'aria-label': `What to do with ${object.address}`}, object.actions.map(action => {
                const [title, effect] = describeAction(object, action);
                return h('label', {class: 'review-choice'},
                    h('input', {type: 'radio', name, checked: choices.get(object.address) === action,
                        onchange: () => { choices.set(object.address, action); choose(); }}),
                    h('span', null, h('strong', null, title), h('span', {class: 'caption'}, effect)));
            })));
    }

    // One button per action every object of the group offers with the same meaning.
    function bulkButtons(objects) {
        if (objects.length < 2) return null;
        const titles = new Map();
        for (const object of objects) {
            for (const action of object.actions) {
                const [title] = describeAction(object, action);
                titles.set(title, [...(titles.get(title) || []), [object, action]]);
            }
        }
        const shared = [...titles].filter(([, entries]) => entries.length > 1);
        return h('div', {class: 'review-bulk'}, shared.map(([title, entries]) => h('button', {type: 'button', class: 'ghost', onclick: () => {
            for (const [object, action] of entries) choices.set(object.address, action);
            render();
        }}, `${title}: ${entries.length === objects.length ? 'all' : `${entries.length} of ${objects.length}`}`)));
    }

    function render() {
        const {layout, context, objects} = session.review;
        $('#step').replaceChildren(
            h('div', {class: 'step-heading'}, h('h2', null, `Layout ${layout}: ${objects.length} object${objects.length === 1 ? '' : 's'} to review`)),
            h('p', null, `${objects.length === 1 ? 'This object is' : 'These objects are'} different from what the plugin created. ${intros[context]}`),
            ...Object.entries(kinds).map(([kind, title]) => {
                const group = objects.filter(object => kindOf(object) === kind);
                return group.length ? h('section', {class: 'panel'},
                    h('div', {class: 'review-kind'}, h('h3', null, title), bulkButtons(group)),
                    h('ul', {class: 'review-objects'}, group.map(objectRow))) : '';
            }));
        choose();
    }

    function refresh() {
        const pending = session.review.objects.length - choices.size;
        $('#next').disabled = state.busy || state.ended || pending > 0;
    }

    // Choosing replaces whatever message was showing; refresh alone keeps the one from saving.
    function choose() {
        const pending = session.review.objects.length - choices.size;
        status(pending ? `${pending} left to choose.` : '');
        refresh();
    }

    function packet() {
        return {version: 3, session: session.session, mode: 'fix',
            decisions: session.review.objects.map(object => ({address: object.address, action: choices.get(object.address)}))};
    }

    function initialize() {
        $('.app').classList.add('reviewing');
        $('.title-sub').textContent = '/ Review objects';
        $('#next').textContent = 'Apply choices';
        $('#next').onclick = () => saveConfiguration(packet);
        // With a single possible outcome there is nothing to decide.
        for (const object of session.review.objects) if (object.actions.length === 1) choices.set(object.address, object.actions[0]);
        render();
    }

    return {initialize, refresh};
})();

const picker = (() => {
    const color = {h: 36, s: 1, v: 1};
    const clamp = value => Math.max(0, Math.min(1, value));
    let nodes, observer = null, frame = 0, dragging = false, bounds = null, width = 0, height = 0, paintedHue = null;
    const value = (node, next) => { if (node.value !== String(next)) node.value = String(next); };
    function bytes() {
        const chroma = color.v * color.s;
        const second = chroma * (1 - Math.abs(color.h / 60 % 2 - 1));
        const offset = color.v - chroma;
        const sectors = [[chroma, second, 0], [second, chroma, 0], [0, chroma, second],
            [0, second, chroma], [second, 0, chroma], [chroma, 0, second]];
        return sectors[Math.floor(color.h / 60) % 6].map(value => Math.round((value + offset) * 255));
    }
    function paint() {
        const rgb = bytes();
        const hex = '#' + rgb.map(value => value.toString(16).padStart(2, '0')).join('');
        value(nodes.hex, hex);
        nodes.hex.removeAttribute('aria-invalid');
        value(nodes.hue, Math.round(color.h));
        if (paintedHue !== color.h) {
            nodes.plane.style.setProperty('--picker-hue', color.h);
            paintedHue = color.h;
        }
        if (width && height) {
            const x = 7 + color.s * Math.max(0, width - 14);
            const y = 7 + (1 - color.v) * Math.max(0, height - 14);
            nodes.point.style.transform = `translate3d(${x}px,${y}px,0) translate(-50%,-50%)`;
        }
        nodes.plane.setAttribute('aria-label', `Saturation ${Math.round(color.s * 100)} percent, brightness ${Math.round(color.v * 100)} percent. Use arrow keys.`);
        nodes.sample.style.background = hex;
        rgb.forEach((channel, index) => value(nodes.rgb[index], channel));
        if ($('#color-dialog')?.open) draft.schedule();
    }
    function schedule() {
        if (!frame) frame = requestAnimationFrame(() => { frame = 0; paint(); });
    }
    function flush() {
        if (frame) cancelAnimationFrame(frame);
        frame = 0;
        paint();
    }
    function measure() {
        bounds = nodes.plane.getBoundingClientRect();
        width = bounds.width; height = bounds.height;
    }
    function setHex(hex) {
        if (!/^#[0-9a-f]{6}$/i.test(hex)) {
            nodes.hex.setAttribute('aria-invalid', 'true');
            return false;
        }
        const [red, green, blue] = [1, 3, 5].map(index => parseInt(hex.slice(index, index + 2), 16) / 255);
        const high = Math.max(red, green, blue), low = Math.min(red, green, blue), delta = high - low;
        color.v = high;
        color.s = high ? delta / high : 0;
        if (delta) {
            const sector = high === red ? (green - blue) / delta : high === green ? 2 + (blue - red) / delta : 4 + (red - green) / delta;
            color.h = ((sector * 60) % 360 + 360) % 360;
        }
        flush();
        return true;
    }
    function point(event) {
        if (!bounds) measure();
        if (!bounds.width || !bounds.height) return;
        color.s = clamp((event.clientX - bounds.left) / bounds.width);
        color.v = 1 - clamp((event.clientY - bounds.top) / bounds.height);
        schedule();
    }
    function initialize() {
        nodes = {plane: $('#color-plane'), point: $('#color-point'), hue: $('#color-hue'), hex: $('#new-color-rgb'),
            sample: $('#color-sample'), rgb: ['red', 'green', 'blue'].map(name => $('#color-' + name))};
        const plane = nodes.plane;
        plane.onpointerdown = event => {
            if (event.button !== 0) return;
            event.preventDefault();
            dragging = true;
            measure();
            plane.setPointerCapture?.(event.pointerId);
            point(event);
        };
        plane.onpointermove = event => { if (dragging && (event.buttons & 1)) point(event); };
        plane.onpointerup = event => {
            if (!dragging) return;
            point(event); dragging = false; flush(); bounds = null;
        };
        plane.onpointercancel = () => { dragging = false; flush(); bounds = null; };
        plane.onkeydown = event => {
            const step = event.shiftKey ? .1 : .01;
            if (event.key === 'ArrowLeft') color.s = clamp(color.s - step);
            else if (event.key === 'ArrowRight') color.s = clamp(color.s + step);
            else if (event.key === 'ArrowUp') color.v = clamp(color.v + step);
            else if (event.key === 'ArrowDown') color.v = clamp(color.v - step);
            else return;
            event.preventDefault();flush();
        };
        nodes.hue.oninput = () => { color.h = Math.max(0, Math.min(360, Number(nodes.hue.value)));schedule(); };
        nodes.hue.onchange = flush;
        $('#new-color-rgb').oninput = () => setHex($('#new-color-rgb').value);
        for (const name of ['red', 'green', 'blue']) {
            $('#color-' + name).oninput = () => {
                const values = ['red', 'green', 'blue'].map(channel => Number($('#color-' + channel).value));
                if (values.every(value => Number.isInteger(value) && value >= 0 && value <= 255)) {
                    setHex('#' + values.map(value => value.toString(16).padStart(2, '0')).join(''));
                }
            };
        }
        setHex($('#new-color-rgb').value);
        if (typeof ResizeObserver !== 'undefined') {
            observer = new ResizeObserver(entries => {
                const size = entries[0].contentRect;
                if (size.width && size.height) { width = size.width;height = size.height;bounds = null;schedule(); }
            }).observe(plane);
        }
    }
    function open(hex) { measure(); setHex(hex); }
    return {initialize, setHex, open};
})();

const rowCopy = (() => {
    function canCopy(config) {
        return state.mode !== 'repair' && state.groups.length >= 2 && ['preset', 'wheel'].includes(config?.source);
    }

    function copy() {
        if (state.mode === 'repair' || !state.groups.includes(state.editGroup) || state.groups.length < 2) return;
        const source = settings(state.editGroup);
        if (!['preset', 'wheel'].includes(source.source)) return;
        if (source.source === 'preset' && source.presets.some(id => id > 0 && !session.presets.some(preset => preset.id === id))) {
            status('Choose existing presets or Off before copying.', true);
            return;
        }
        if (source.source === 'wheel' && source.wheelValues.some(value => !Number.isFinite(value) || value !== -1 && (value < 0 || value > 100))) {
            status('Use wheel percentages from 0 to 100, or Off, before copying.', true);
            return;
        }
        for (const id of state.groups) {
            if (id === state.editGroup) continue;
            const target = settings(id);
            setSource(target, source.source);
            if (source.source === 'preset') target.presets = [...source.presets];
            else {
                target.wheelAttribute = source.wheelAttribute;
                target.wheelValues = [...source.wheelValues];
            }
        }
        changed({structure: true});
        status(`${source.source === 'wheel' ? 'Wheel attribute and percentages' : 'Color presets'} applied from ${source.name} to all selected groups, including Off colors.`);
    }

    return {canCopy, copy};
})();

// Detects that grandMA2 ended this session. The plugin writes a tiny image next to this page and deletes
// it when the session ends; the page cannot fetch (CSP), but it can load an image from the same folder.
const sessionWatch = (() => {
    const interval = 3000;
    let armed = false, failures = 0;

    function probe() {
        return new Promise(resolve => {
            const image = new Image();
            image.onload = () => resolve(true);
            image.onerror = () => resolve(false);
            // `session` is declared after the ui files load, so the name is built on first use.
            image.src = `the-picker-plugin-session-${session.session}.png?t=${Date.now()}`;
        });
    }

    function end() {
        if (state.ended) return;
        state.ended = true;
        armed = false;
        const dialog = $('#ended-dialog');
        dialog.oncancel = event => event.preventDefault();
        if (!dialog.open) dialog.showModal();
        if (session.review) objectReview.refresh();
        else refresh();
    }

    async function check() {
        if (!armed || document.hidden) return;
        failures = (await probe()) ? 0 : failures + 1;
        if (failures >= 2) end();
    }

    // Armed only after the first successful load: a preview or a browser that blocks file images never alarms.
    async function initialize() {
        if (!await probe()) return;
        armed = true;
        setInterval(check, interval);
        document.addEventListener('visibilitychange', check);
        window.addEventListener('focus', check);
    }

    return {initialize, end};
})();

// Registry of wizard steps. Each file in web/steps/ calls registerStep() while the script loads;
// configurator.js reads the sorted list once everything has been registered.
const steps = [];

function registerStep(step) {
    for (const key of ['name', 'title']) {
        if (typeof step[key] !== 'string' || !step[key]) throw Error(`Step needs a "${key}" string.`);
    }
    if (!Number.isInteger(step.order)) throw Error(`Step "${step.name}" needs an integer order.`);
    for (const key of ['available', 'render', 'errors']) {
        if (typeof step[key] !== 'function') throw Error(`Step "${step.name}" needs a "${key}" function.`);
    }
    if (steps.some(other => other.name === step.name)) throw Error(`Duplicate step name "${step.name}".`);
    if (steps.some(other => other.order === step.order)) throw Error(`Step "${step.name}" repeats order ${step.order}.`);
    steps.push(step);
    steps.sort((a, b) => a.order - b.order);
}

// Suggests wheel percentages from the color wheel of the fixtures in a group. Suggestions stay editable.
const wheelMatch = (() => {
    const maxDistance = 30;
    // Names a wheel slot may use for each default column, best first. The column's own name always comes first.
    const synonyms = {
        white: ['open', 'open white', 'no color'],
        orange: ['amber', 'dark orange'],
        yellow: ['light yellow'],
        green: ['dark green', 'deep green'],
        'sea green': ['turquoise', 'aquamarine', 'light green'],
        cyan: ['light blue', 'aqua', 'turquoise'],
        lavender: ['light blue', 'sky blue'],
        blue: ['dark blue', 'deep blue'],
        violet: ['purple', 'uv', 'congo blue', 'indigo'],
        pink: ['light pink', 'rose'],
    };

    // Temperature filters look like pale yellow or blue; only a column with the same name may use them.
    const isCorrection = name => /\bct[obp]?\b|\d{4} ?k\b/i.test(name);

    const normalize = name => name.toLowerCase().replace(/[_-]+/g, ' ').replace(/\s+/g, ' ').trim();

    function lab([red, green, blue]) {
        const [r, g, b] = [red, green, blue].map(value => value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4);
        const [x, y, z] = [(0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505, 0.2126 * r + 0.7152 * g + 0.0722 * b, (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089]
            .map(value => value > 0.008856 ? Math.cbrt(value) : 7.787 * value + 16 / 116);
        return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
    }

    const distance = (color, slot) => Math.hypot(...lab(color.rgb.map(value => value / 100)).map((value, index) => value - lab(slot.rgb.map(part => part / 255))[index]));

    // One slot per column: exact names, then the closest color, then other names for the same color.
    function match(colors, slots) {
        const values = colors.map(() => -1), used = new Set();
        const take = (column, slot) => { values[column] = slot.value; used.add(slot); };
        const free = () => slots.filter(slot => !used.has(slot));
        const byName = (column, names) => {
            const slot = names.map(name => free().find(item => normalize(item.name) === name)).find(Boolean);
            if (slot) take(column, slot);
        };
        colors.forEach((color, column) => byName(column, [normalize(color.name)]));
        const white = colors.findIndex(color => normalize(color.name) === 'white');
        if (white >= 0 && values[white] < 0) byName(white, synonyms.white);
        const pairs = colors.flatMap((color, column) => values[column] >= 0 ? [] : free().filter(slot => slot.rgb && !isCorrection(slot.name))
            .map(slot => ({column, slot, distance: distance(color, slot)}))).filter(pair => pair.distance <= maxDistance);
        for (const {column, slot} of pairs.sort((a, b) => a.distance - b.distance)) {
            if (values[column] < 0 && !used.has(slot)) take(column, slot);
        }
        colors.forEach((color, column) => { if (values[column] < 0) byName(column, synonyms[normalize(color.name)] || []); });
        return values;
    }

    // What is known about a group's fixtures: usable wheels, or the reason there is none.
    function inspect(id) {
        const ids = session.wheels?.groups.find(item => item.group === id)?.types || [];
        const types = ids.map(type => session.wheels.types.find(item => item.id === type)).filter(Boolean);
        const none = reason => ({wheels: [], mixes: false, reason});
        if (!types.length || types.some(type => !type.known)) return none('The fixture types of this group could not be read.');
        if (types.every(type => !type.wheels.length)) return none('The fixtures in this group have no color wheel.');
        // One percentage per color drives the whole row, so every fixture type must share the same wheel.
        const layout = type => JSON.stringify(type.wheels.map(wheel => [wheel.attribute, wheel.slots.map(slot => [normalize(slot.name), slot.value])]));
        if (types.some(type => layout(type) !== layout(types[0]))) return none('This group mixes fixture types with different color wheels. Use Color presets for it.');
        return {wheels: types[0].wheels, mixes: types.some(type => type.mixes), fixture: types[0].name, reason: null};
    }

    // The wheel that covers most columns, or null when no slot could be recognized.
    function suggest(id) {
        const options = inspect(id).wheels.map(wheel => ({attribute: wheel.attribute, values: match(state.colors, wheel.slots)}))
            .map(option => ({...option, count: option.values.filter(value => value >= 0).length}));
        const best = options.sort((a, b) => b.count - a.count)[0];
        return best?.count ? best : null;
    }

    function fill(row, suggestion) {
        setSource(row, 'wheel');
        row.wheelAttribute = suggestion.attribute;
        row.wheelValues = suggestion.values;
    }

    // New rows only. Fixtures that also mix colors keep RGB, which reaches every column; RGB does nothing
    // on a wheel-only fixture, so those become wheel rows even when no slot was recognized.
    function applyDefault(row) {
        const {wheels, mixes} = inspect(row.group);
        if (!wheels.length || mixes) return;
        fill(row, suggest(row.group) || {attribute: wheels[0].attribute, values: state.colors.map(() => -1)});
    }

    function slots(row) {
        return inspect(row.group).wheels.find(wheel => wheel.attribute === row.wheelAttribute)?.slots || [];
    }

    return {match, inspect, suggest, fill, applyDefault, slots};
})();

const executorMessage = 'Use fader executors 1-90 or buttons 101-190 on one page without crossing ranges, for example 100.1 or 100.101.';

// Shared with the Groups step: the executor range depends on how many groups are selected.
function executorError() {
    const match = /^(\d+)\.(\d+)$/.exec(state.executor.trim());
    const count = state.groups.length;
    const first = match && Number(match[2]);
    const fits = match && Number(match[1]) >= 1 && Number(match[1]) <= 9999
        && (first >= 1 && first + count - 1 <= 90 || first >= 101 && first + count - 1 <= 190);
    return fits ? null : executorMessage;
}

function hasDefinition(id) {
    return (session.definitions || []).some(definition => definition.id === id);
}

// What deleting the selected picker removes; shown on Destination and again on Review.
function deletionSummary() {
    const layout = session.layouts.find(item => item.id === state.deleteId);
    const definition = (session.definitions || []).find(item => item.id === state.deleteId);
    const heading = h('h3', null, 'This will be deleted');
    if (!definition) {
        return h('div', {class: 'panel delete-summary'}, heading,
            h('p', null, `Layout ${state.deleteId}${layout ? ` \xb7 ${layout.name}` : ''} and its registered plugin objects. No detailed list is available for it.`),
            h('p', null, 'Groups, fixtures, presets and pages are kept.'));
    }
    const [page, first] = definition.executor.split('.').map(Number);
    const last = first + definition.rows.length - 1;
    return h('div', {class: 'panel delete-summary'}, heading,
        h('dl', null,
            h('dt', null, 'Layout'), h('dd', null, `Layout ${definition.id}${layout ? ` \xb7 ${layout.name}` : ''}`),
            h('dt', null, 'Rows'), h('dd', null, `${definition.rows.length} group${definition.rows.length === 1 ? '' : 's'}: ${definition.rows.map(row => row.name).join(', ')}`),
            h('dt', null, 'Executors'), h('dd', null, definition.rows.length > 1 ? `${page}.${first} – ${page}.${last}` : `${page}.${first}`),
            h('dt', null, 'Columns'), h('dd', null, `${definition.colors.length} color column${definition.colors.length === 1 ? '' : 's'}`)),
        h('p', null, 'Groups, fixtures, presets and pages are kept.'));
}

(() => {
    const icon = path => h('svg', {viewBox: '0 0 24 24', width: 22, height: 22, fill: 'none', stroke: 'currentColor',
        'stroke-width': 1.8, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true'},
    h('path', {d: path}));

    const modes = [
        {id: 'create', title: 'Create new', subtitle: 'Build a separate picker', icon: 'M12 5v14M5 12h14'},
        {id: 'edit', title: 'Edit existing', subtitle: 'Change a saved picker', icon: 'M4 20h4L19 9l-4-4L4 16v4zM13.5 6.5l4 4'},
        {id: 'repair', title: 'Repair existing', subtitle: 'Rebuild links, keep cues',
            icon: 'M14.7 6.3a4 4 0 0 0-5.4 5.4L4 17v3h3l5.3-5.3a4 4 0 0 0 5.4-5.4l-2.4 2.4-2.1-.6-.6-2.1z'},
        {id: 'check', title: 'Check & fix', subtitle: 'Review objects changed by hand',
            icon: 'M9 11l3 3 8-8M20 12v7a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1h10'},
        {id: 'delete', title: 'Delete existing', subtitle: 'Remove a picker and its objects', destructive: true,
            icon: 'M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3'},
    ];

    // Why a mode cannot be chosen in this show, or null when it can.
    function unavailable(mode) {
        if (mode === 'edit' && !session.layouts.some(layout => hasDefinition(layout.id))) return 'No picker with a saved definition.';
        if (mode === 'repair' && !session.layouts.length) return 'No existing picker found.';
        if (mode === 'delete' && !session.layouts.some(layout => deletion.canDelete(layout.id))) return 'No picker has a creation record to delete.';
        if (mode === 'check' && !session.layouts.some(layout => deletion.canDelete(layout.id))) return 'No picker has a creation record to check.';
        return null;
    }

    function selectMode(mode) {
        if (state.mode === mode || unavailable(mode)) return;
        const previous = state.mode;
        state.mode = mode;
        // Leaving a loaded picker for Create must not carry its saved fade into the new one.
        if (mode === 'create' && (previous === 'edit' || previous === 'repair')) layoutSettings.load({fade: 0, fadeTimes: state.fadeTimes, spacing: state.spacing, fadeScope: state.fadeScope});
        if (mode === 'edit' && !hasDefinition(state.layoutId)) state.layoutId = session.layouts.find(layout => hasDefinition(layout.id)).id;
        if (mode === 'create') changed({structure: true});
        else if (deletion.active()) {
            if (!deletion.canDelete(state.deleteId)) state.deleteId = initialDeleteId();
            changed({structure: true});
        } else loadExisting();
    }

    const plainLabel = layout => `Layout ${layout.id} \xb7 ${layout.name}`;
    const statusLabel = layout => `${plainLabel(layout)} \xb7 ${hasDefinition(layout.id) ? 'Editable' : 'Repair only'}`;

    function layoutSelect(layouts, selected, onchange, label) {
        return h('select', {id: 'layout', value: String(selected), onchange: event => onchange(Number(event.target.value))},
            layouts.map(layout => h('option', {value: String(layout.id)}, label(layout))));
    }

    const labelRow = (target, text, tip) => h('div', {class: 'label-row'}, h('label', {for: target}, text), info(tip));

    function executorField(tip) {
        return h('div', {class: 'field'},
            labelRow('executor', 'First executor', tip),
            h('input', {id: 'executor', value: state.executor, inputMode: 'decimal', autocomplete: 'off',
                oninput: event => { state.executor = event.target.value; changed(); }}));
    }

    // Repair of a picker with a saved definition takes every value from it, so the executor is only shown.
    function fixedExecutor() {
        return h('div', {class: 'field'},
            h('div', {class: 'label-row'}, h('span', null, 'First executor'), info("Repair keeps the picker's original executors, so this cannot be changed.")),
            h('p', {class: 'readonly-value'}, state.executor));
    }

    function existingFields() {
        const repair = state.mode === 'repair';
        const legacy = repair && !hasDefinition(state.layoutId);
        const picker = session.layouts.length
            ? h('div', {class: 'field'}, labelRow('layout', 'Existing picker', repair
                ? 'Repair rebuilds the layout, macros, images and links and keeps the existing color cues, enabled colors and fade times.'
                : 'Loaded from the saved definition. Only changed assignments are recorded; "Refresh" reloads presets whose contents changed.'),
            layoutSelect(session.layouts, state.layoutId, id => { state.layoutId = id; loadExisting(); }, statusLabel))
            : h('p', {class: 'note'}, 'No Color Picker layouts were found in this show.');
        if (repair && !legacy) return h('div', {class: 'fields'}, picker, fixedExecutor());
        return h('div', {class: 'fields'}, picker, executorField(legacy
            ? "This picker has no saved definition: enter its original first executor, then select its original groups in their original order."
            : "Faders 1-90 or buttons 101-190, for example 100.1 or 100.101. All groups must fit in the same range. Change it to move this picker's executors."));
    }

    function checkFields() {
        const layouts = session.layouts.filter(layout => deletion.canDelete(layout.id));
        return [
            h('div', {class: 'fields'}, h('div', {class: 'field'},
                labelRow('layout', 'Picker to check', 'Compares every object with what the plugin created. If something is different, a new page lists it and you choose what to do with each one.'),
                layoutSelect(layouts, state.deleteId, id => { state.deleteId = id; changed({structure: true}); }, plainLabel))),
            h('p', {class: 'note'}, 'Checking changes nothing. If objects differ, you decide what happens to each one before anything is applied.'),
        ];
    }

    function deleteFields() {
        const layouts = session.layouts.filter(layout => deletion.canDelete(layout.id));
        if (!layouts.length) return h('p', {class: 'note'}, 'No picker in this show has a complete creation record, so none can be deleted.');
        return [
            h('div', {class: 'fields'}, h('div', {class: 'field'},
                labelRow('layout', 'Picker to delete', 'Only pickers with a complete creation ownership record can be deleted. MA2 verifies every object, lets you review the ones that changed and asks for confirmation.'),
                layoutSelect(layouts, state.deleteId, id => { state.deleteId = id; changed({structure: true}); }, plainLabel))),
            deletionSummary(),
            h('p', {class: 'note danger-text'}, "Can't be undone. Save your show first."),
        ];
    }

    // Pickers that a newer plugin made are left out of every list, so say why they are missing.
    function newerPickersNote() {
        const pickers = session.newerPickers || [];
        if (!pickers.length) return null;
        return h('p', {class: 'note', role: 'status'},
            pickers.map(picker => `Layout ${picker.id} needs The Picker Plugin v${picker.version} or newer.`).join(' ')
            + ' Update the plugin to edit, repair, check or delete it here.');
    }

    function render(container) {
        if (unavailable(state.mode)) state.mode = 'create';
        container.append(
            h('div', {class: 'step-heading'}, h('h2', null, 'Destination')),
            h('div', {class: 'mode-cards', role: 'radiogroup', 'aria-label': 'Picker operation'}, modes.map(mode => h('button', {
                type: 'button',
                role: 'radio',
                class: 'mode-card' + (mode.destructive ? ' destructive' : ''),
                'aria-checked': String(state.mode === mode.id),
                disabled: Boolean(unavailable(mode.id)),
                onclick: () => selectMode(mode.id),
            }, h('span', {class: 'mode-icon'}, icon(mode.icon)),
            h('span', {class: 'mode-text'}, h('span', {class: 'mode-title'}, mode.title),
                h('span', {class: 'mode-subtitle'}, unavailable(mode.id) || mode.subtitle)),
            h('span', {class: 'radio-dot'})))),
            newerPickersNote() || '',
            h('div', {class: 'panel'}, state.mode === 'create'
                ? h('div', {class: 'fields'}, executorField('One executor per group: faders 1-90 or buttons 101-190, for example 100.1 or 100.101. All groups must fit in the same range. Missing pages are created; existing pages are kept.'))
                : state.mode === 'delete' ? deleteFields() : state.mode === 'check' ? checkFields() : existingFields()));
    }

    function errors() {
        if (deletion.active()) {
            return deletion.canDelete(state.deleteId) ? [] : ['Choose a picker with a verified creation ownership record, or switch to another destination.'];
        }
        const messages = [executorError()].filter(Boolean);
        if (state.mode !== 'create') {
            if (!session.layouts.some(layout => layout.id === state.layoutId)) messages.push('Choose an existing Color Picker layout, or switch to Create new.');
            else if (state.mode === 'edit' && !hasDefinition(state.layoutId)) messages.push('This older picker has no editable definition. Use Repair to keep its cues, or Create new.');
        }
        return messages;
    }

    registerStep({
        name: 'destination',
        order: 1,
        title: 'Destination',
        available: () => true,
        render,
        errors,
        summary: () => {
            if (deletion.active()) {
                const layout = session.layouts.find(item => item.id === state.deleteId);
                return `${state.mode === 'delete' ? 'Delete' : 'Check'} ${layout ? plainLabel(layout) : `Layout ${state.deleteId}`}`;
            }
            const executor = `Executor ${state.executor.trim()}`;
            if (state.mode === 'create') return `Create new · ${executor}`;
            const layout = session.layouts.find(item => item.id === state.layoutId);
            return `${state.mode === 'edit' ? 'Edit' : 'Repair'} ${layout ? plainLabel(layout) : `Layout ${state.layoutId}`} · ${executor}`;
        },
    });
})();

(() => {
    const maxGroups = 8;
    let filter = '', draggingId = null;

    function toggleGroup(id) {
        if (state.groups.includes(id)) state.groups = state.groups.filter(group => group !== id);
        else {
            if (state.groups.length >= maxGroups) {
                status(`Choose at most ${maxGroups} groups.`, true);
                return;
            }
            state.groups.push(id);
            settings(id);
            state.editGroup = id;
        }
        changed({structure: true});
    }

    function moveGroup(index, direction) {
        const target = index + direction;
        if (target < 0 || target >= state.groups.length) return;
        [state.groups[index], state.groups[target]] = [state.groups[target], state.groups[index]];
        changed({structure: true});
    }

    function dropOn(targetId) {
        if (draggingId === null || draggingId === targetId) return;
        const from = state.groups.indexOf(draggingId), to = state.groups.indexOf(targetId);
        state.groups.splice(from, 1);
        state.groups.splice(to, 0, draggingId);
        draggingId = null;
        changed({structure: true});
    }

    const sourceLabel = {rgb: 'RGB', wheel: 'Wheel value', preset: 'Color presets'};

    function renderAvailable() {
        const term = filter.toLocaleLowerCase();
        const matches = session.groups.filter(group => `${group.id} ${group.name}`.toLocaleLowerCase().includes(term));
        $('#available').replaceChildren(...(matches.length
            ? matches.map(group => h('button', {
                type: 'button',
                class: 'chip',
                'aria-pressed': String(state.groups.includes(group.id)),
                onclick: () => toggleGroup(group.id),
            }, `${group.id} \xb7 ${group.name}`))
            : [h('p', {class: 'note'}, session.groups.length ? 'No matching groups.' : 'Create groups in MA2, then reopen the plugin.')]));
    }

    function groupRow(id, index) {
        const config = settings(id);
        const repair = state.mode === 'repair';
        const move = (text, label, direction) => h('button', {
            type: 'button',
            class: 'icon-button',
            'aria-label': `${label}: ${config.name}`,
            disabled: direction === -1 ? index === 0 : direction === 1 ? index === state.groups.length - 1 : false,
            onclick: () => direction ? moveGroup(index, direction) : toggleGroup(id),
        }, text);
        return h('li', {
            class: 'group-row',
            dataset: {id: String(id)},
            ondragover: event => { event.preventDefault(); event.dataTransfer.dropEffect = 'move'; },
            ondrop: event => { event.preventDefault(); dropOn(id); },
        },
        h('span', {
            class: 'drag-handle',
            draggable: true,
            title: 'Drag to reorder',
            'aria-hidden': 'true',
            ondragstart: event => {
                draggingId = id;
                event.dataTransfer.effectAllowed = 'move';
                event.dataTransfer.setData('text/plain', String(id));
                event.dataTransfer.setDragImage(event.target.closest('.group-row'), 12, 20);
                event.target.closest('.group-row').classList.add('dragging');
            },
            ondragend: event => { draggingId = null; event.target.closest('.group-row')?.classList.remove('dragging'); },
        }, '⠿'),
        h('span', {class: 'number'}, String(index + 1)),
        repair
            ? h('span', {class: 'row-name'}, config.name)
            : h('div', {class: 'row-details'},
                h('input', {value: config.name, maxLength: 32, 'aria-label': `Display name for Group ${id}`,
                    oninput: event => { config.name = event.target.value; changed(); }}),
                h('small', null, `Group ${id} \xb7 ${sourceLabel[config.source]}`)),
        move('↑', 'Move up', -1), move('↓', 'Move down', 1), move('\xd7', 'Remove', 0));
    }

    function render(container) {
        container.append(
            h('div', {class: 'step-heading'}, h('h2', null, 'Groups & row order', state.mode === 'repair' && info('Select the original groups of this picker, in their original order.'),
                state.mode === 'edit' && info('Executors are re-packed from the first executor in row order. Removing a group deletes its executor and sequence, and only works on pickers created with an ownership record.'))),
            h('div', {class: 'groups-layout'},
                h('div', {class: 'panel'},
                    h('label', {class: 'caption', for: 'search'}, 'Available groups'),
                    h('input', {id: 'search', class: 'search', type: 'search', placeholder: 'Find a group...', value: filter,
                        oninput: event => { filter = event.target.value; renderAvailable(); }}),
                    h('div', {id: 'available', class: 'chips'})),
                h('div', {class: 'panel'},
                    h('div', {class: 'panel-head'}, h('span', {class: 'caption'}, 'Selected rows'),
                        h('span', {class: 'caption'}, `${state.groups.length} / ${maxGroups}`)),
                    state.groups.length
                        ? h('ol', {class: 'group-rows'}, state.groups.map(groupRow))
                        : h('p', {class: 'empty'}, 'Choose a group on the left to add its row.'))));
        renderAvailable();
    }

    function errors() {
        if (!state.groups.length) return ['Choose at least one group.'];
        if (state.groups.length > maxGroups) return [`Choose at most ${maxGroups} groups.`];
        // Same safety rule as Delete: only pickers with an ownership record may lose rows.
        if (state.mode === 'edit' && !deletion.canDelete(state.layoutId) && originalGroups().some(id => !state.groups.includes(id))) {
            return ['Neither the show nor this computer has the ownership record of this picker, so its groups cannot be removed. Keep them, or create a new picker.'];
        }
        const names = state.groups.map(id => settings(id).name.trim());
        if (names.some(name => !name || new TextEncoder().encode(name).length > 64 || /[\x00-\x1f";{}\[\]]/.test(name))) {
            return ['Use short display names without quotes, brackets or semicolons.'];
        }
        if (new Set(names.map(name => name.toLocaleLowerCase())).size !== names.length) return ['Use a different display name for each row.'];
        const executor = executorError();
        return executor ? [executor] : [];
    }

    registerStep({
        name: 'groups',
        order: 2,
        title: 'Groups',
        // Repair with a saved definition reads its groups from it; only a picker without one asks for them.
        available: state => state.mode === 'create' || state.mode === 'edit' || state.mode === 'repair' && !hasDefinition(state.layoutId),
        render,
        errors,
        summary: () => {
            const names = state.groups.map(id => settings(id).name).join(' · ') || 'No groups selected';
            const original = originalGroups();
            if (state.mode !== 'edit') return names;
            const added = state.groups.filter(id => !original.includes(id)).map(id => settings(id).name);
            const removed = original.filter(id => !state.groups.includes(id)).map(groupName);
            const changes = [added.length && `added: ${added.join(', ')}`, removed.length && `removed: ${removed.join(', ')}`].filter(Boolean);
            return changes.length ? `${names} (${changes.join('; ')})` : names;
        },
    });
})();

(() => {
    const sourceHelp = {
        rgb: 'Automatic MA colors (ColorRGB1-3). Color wheels and amber/white channels are not touched.',
        wheel: 'Wheel percentage per color, 0-100. Empty is Off; zero is a valid value.',
        preset: 'Assign a Color Preset to each color, or Off to hide its button. For wheels, rings, RGBW/RGBA or several emitters use presets that contain only the intended attributes.',
    };

    const timingHelp = {
        buttons: 'This row uses the time chosen with the fade buttons.',
        instant: 'This row always changes at 0 s, whatever the fade buttons or Exec Time say. Use it for color wheels, which would otherwise cross every color in between.',
    };

    function presetSelect(config, column) {
        const pools = new Map();
        const options = [h('option', {value: '0'}, 'Off — no button')];
        if (config.presets[column] && !session.presets.some(preset => preset.id === config.presets[column])) {
            options.push(h('option', {value: String(config.presets[column])}, `Missing \xb7 4.${config.presets[column]}`));
        }
        for (const preset of [...session.presets].sort((a, b) => a.id - b.id)) {
            const first = Math.floor((preset.id - 1) / 16) * 16 + 1;
            if (!pools.has(first)) {
                pools.set(first, h('optgroup', {label: `Color pool \xb7 4.${first}–4.${first + 15}`}));
                options.push(pools.get(first));
            }
            pools.get(first).append(h('option', {value: String(preset.id)}, `4.${preset.id} \xb7 ${preset.name}`));
        }
        return h('select', {
            'aria-label': `${state.colors[column].name} preset for ${config.name}`,
            value: String(config.presets[column]),
            onchange: event => { config.presets[column] = Number(event.target.value); changed({structure: true}); },
        }, options);
    }

    // Slots read from the fixture, so a color the match missed can be picked by name.
    function slotSelect(config, column) {
        const slots = wheelMatch.slots(config);
        if (!slots.length) return null;
        const value = config.wheelValues[column];
        const current = slots.findIndex(slot => slot.value === value);
        return h('label', {class: 'field'}, 'Wheel slot', h('select', {
            'aria-label': `${state.colors[column].name} wheel slot for ${config.name}`,
            value: value < 0 ? 'off' : current < 0 ? 'custom' : String(current),
            onchange: event => {
                if (event.target.value === 'custom') return;
                config.wheelValues[column] = event.target.value === 'off' ? -1 : slots[Number(event.target.value)].value;
                changed({structure: true});
            },
        }, h('option', {value: 'off'}, 'Off — no button'), value >= 0 && current < 0 && h('option', {value: 'custom'}, `Custom \xb7 ${value}%`),
        slots.map((slot, index) => h('option', {value: String(index)}, `${slot.name} \xb7 ${slot.value}%`))));
    }

    // Fills the row from the fixture's own wheel; disabled with the reason when that is not possible.
    function detectButton(config) {
        const {reason} = wheelMatch.inspect(config.group);
        const suggestion = wheelMatch.suggest(config.group);
        return h('button', {type: 'button', class: 'secondary', disabled: !suggestion,
            'data-tip': reason || (suggestion ? 'Reads the color wheel of this group\u2019s fixtures and replaces every value in this row. Colors without a match are left Off.'
                : 'The wheel slots have no color names or colors. Choose Wheel value and pick a slot for each color.'), 'data-tip-side': 'left',
            onclick: () => {
                wheelMatch.fill(config, suggestion);
                changed({structure: true});
                status(`${suggestion.count} of ${state.colors.length} colors filled from ${suggestion.attribute}. Check them before saving.`);
            }}, 'Detect from fixture');
    }

    function wheelInput(config, column) {
        return h('label', {class: 'field'}, `${config.wheelAttribute} (%)`,
            h('input', {
                type: 'number', min: 0, max: 100, step: 'any', placeholder: 'Off',
                value: config.wheelValues[column] >= 0 ? String(config.wheelValues[column]) : '',
                'aria-label': `${state.colors[column].name} wheel percentage for ${config.name}`,
                oninput: event => {
                    config.wheelValues[column] = event.target.value.trim() === '' ? -1 : Number(event.target.value);
                    changed();
                },
            }));
    }

    // The right-column panel for the selected card: assignment plus the actions that touch one color.
    function renderInspector() {
        const color = columns.selected();
        const column = state.colors.indexOf(color);
        const config = state.editGroup === null ? null : settings(state.editGroup);
        const original = originalColors.get(color.key);
        const modified = original && (original.name !== color.name || original.rgb.some((value, index) => value !== color.rgb[index]));
        $('#side-panel').hidden = false;
        $('#side-panel').replaceChildren(
            h('h3', null, `Edit ${color.name}`),
            h('div', {class: 'inspector-head'}, h('span', {class: 'swatch large', style: {background: columns.css(color)}}),
                h('span', {class: 'inspector-where'}, config ? `${config.name} \xb7 Column ${column + 1}` : `Column ${column + 1}`)),
            !config ? h('p', {class: 'note'}, 'Select a group first.')
                : config.source === 'preset' ? h('div', {class: 'field'}, h('span', {class: 'caption'}, 'Assigned preset'), presetSelect(config, column))
                    : config.source === 'wheel' ? h('div', null, slotSelect(config, column), wheelInput(config, column))
                        : h('p', {class: 'note'}, 'Automatic RGB \u2013 nothing to assign.'),
            h('div', {class: 'inspector-actions'},
                h('button', {type: 'button', onclick: () => columns.edit(color)}, 'Edit color'),
                h('button', {type: 'button', disabled: !modified, title: 'Restore the original name and RGB color; keep row assignments',
                    onclick: () => { color.name = original.name; color.rgb = [...original.rgb]; changed({structure: true}); }}, 'Default')),
            );
    }

    // One scrolling row of group tabs; the arrows only exist while that side has hidden tabs.
    let tabObserver = null;

    function groupTabs() {
        const strip = h('div', {class: 'tabs', role: 'tablist', 'aria-label': 'Group'}, state.groups.map(id => h('button', {
            type: 'button', role: 'tab', class: 'tab', title: settings(id).name, 'aria-selected': String(id === state.editGroup),
            onclick: () => { state.editGroup = id; changed({structure: true}); },
        }, settings(id).name)));
        const arrow = (text, label, direction) => h('button', {type: 'button', class: 'tab-arrow ' + (direction < 0 ? 'before' : 'after'), 'aria-label': label, hidden: true,
            onclick: () => strip.scrollBy({left: direction * strip.clientWidth * 0.6, behavior: 'smooth'})}, text);
        const before = arrow('‹', 'Show previous groups', -1), after = arrow('›', 'Show next groups', 1);
        const update = () => {
            before.hidden = strip.scrollLeft <= 1;
            after.hidden = strip.scrollLeft + strip.clientWidth >= strip.scrollWidth - 1;
        };
        strip.onscroll = update;
        tabObserver?.disconnect();
        if (typeof ResizeObserver !== 'undefined') {
            tabObserver = new ResizeObserver(update);
            tabObserver.observe(strip);
        }
        // Keep the selected tab visible after a re-render or when a long name pushes it off screen.
        requestAnimationFrame(() => {
            strip.querySelector('[aria-selected="true"]')?.scrollIntoView({block: 'nearest', inline: 'nearest'});
            update();
        });
        return h('div', {class: 'tabs-wrap'}, before, strip, after);
    }

    function renderGrid() {
        const config = state.editGroup === null ? null : settings(state.editGroup);
        columns.render(config);
        $('#palette-count').textContent = `${state.colors.length} / 24 columns`;
    }

    function controls(config) {
        const sourceNote = sourceHelp[config.source];
        const option = (value, text) => h('option', {value}, text);
        return [
            h('div', {class: 'controls-row'},
                h('label', null, h('span', {class: 'label-row'}, 'Color source', info(sourceNote)), h('select', {
                    value: config.source,
                    onchange: event => { setSource(config, event.target.value); changed({structure: true}); },
                }, option('rgb', 'RGB – MA colors'), option('preset', 'Color presets – wheels / mixed'), option('wheel', 'Wheel value – percent'))),
                config.source === 'wheel' && h('label', null, 'Wheel attribute', h('select', {
                    value: config.wheelAttribute,
                    onchange: event => { config.wheelAttribute = event.target.value; changed({structure: true}); },
                }, option('Color1', 'Color1 \u2013 wheel 1'), option('Color2', 'Color2 \u2013 wheel 2'), option('Color3', 'Color3 \u2013 wheel 3'))),
                h('label', null, h('span', {class: 'label-row'}, 'Color change time', info(timingHelp[config.timing])), h('select', {
                    value: config.timing,
                    onchange: event => { config.timing = event.target.value; changed({structure: true}); },
                }, option('buttons', 'Follow fade buttons'), option('instant', 'Always instant'))),
                detectButton(config),
                h('button', {type: 'button', class: 'secondary', disabled: !rowCopy.canCopy(config), onclick: rowCopy.copy,
                    'data-tip': 'Copies this group\u2019s color source and all its assignments (including Off, and the wheel attribute) to every selected group.', 'data-tip-side': 'left'},
                'Apply to all groups')),
            state.mode === 'edit' && h('label', {class: 'check'},
                h('input', {type: 'checkbox', checked: config.refresh === 1, onchange: event => { config.refresh = event.target.checked ? 1 : 0; changed(); }}),
                'Refresh every enabled color in this row'),
        ];
    }

    function render(container) {
        if (!state.groups.includes(state.editGroup)) state.editGroup = state.groups[0] ?? null;
        const config = state.editGroup === null ? null : settings(state.editGroup);
        container.append(
            h('div', {class: 'step-heading'}, h('h2', null, 'Colors by group')),
            config
                ? groupTabs()
                : h('p', {class: 'empty'}, 'Choose at least one group in the previous step.'),
            ...(config ? controls(config).filter(Boolean) : []),
            h('div', {class: 'color-toolbar'},
                h('button', {type: 'button', class: 'link', disabled: state.colors.length >= 24, onclick: () => columns.edit(null)}, '+ Add color'),
                h('span', {class: 'count'}, h('span', {id: 'palette-count', class: 'caption'}), info('Drag cards to reorder the columns for every group.', 'left'))),
            h('div', {id: 'colors', class: 'color-grid'}));
        renderGrid();
        renderInspector();
    }

    function errors() {
        for (const id of state.groups) {
            const row = settings(id), name = row.name.trim();
            if (row.source === 'preset') {
                if (!row.presets.some(preset => preset > 0)) return [`Enable at least one color in ${name}.`];
                if (row.presets.some(preset => preset !== 0 && !session.presets.some(item => item.id === preset))) {
                    return [`Assign existing Color Presets or Off in ${name}.`];
                }
            }
            if (row.source === 'wheel') {
                if (!['Color1', 'Color2', 'Color3'].includes(row.wheelAttribute)) return ['Choose a valid wheel attribute.'];
                if (row.wheelValues.length !== state.colors.length || row.wheelValues.some(value => !Number.isFinite(value) || value !== -1 && (value < 0 || value > 100))) return [`Use wheel percentages from 0 to 100, or leave Off in ${name}.`];
                if (!row.wheelValues.some(value => value >= 0)) return [`Enable at least one wheel color in ${name}.`];
            }
        }
        return [];
    }

    registerStep({
        name: 'colors',
        order: 3,
        title: 'Colors',
        // Repair and Delete never edit colors; Repair takes them from the saved definition.
        available: state => state.mode === 'create' || state.mode === 'edit',
        render,
        // Value edits (wheel percent, name) only need the cards redrawn, not the inspector the user is typing in.
        refresh: renderGrid,
        errors,
        summary: () => {
            const instant = state.groups.map(settings).filter(row => row.timing === 'instant').map(row => row.name);
            return `${state.colors.length} columns · ${disabledAssignments().length} disabled assignments${instant.length ? ` · Instant: ${instant.join(', ')}` : ''}`;
        },
    });
})();

(() => {
    const maxTimes = 12;
    const gapFields = [['columnGap', 'Horizontal gap'], ['rowGap', 'Vertical gap'], ['allGap', 'ALL row gap']];

    const scopeHelp = {
        colors: 'Each button sets the fade of the next color changes only. The color macros run Goto Cue … Fade <time> on the picker’s executors, so positions, dimmer and every other executor keep their own timing. Groups set to Always instant in Colors ignore these buttons.',
        show: 'Each button runs On SpecialMaster 2.3 and SpecialMaster 2.3 At <time>: the Exec Time master, which overrides the cue timing of every executor in the show (colors, positions, sequences). Executors with Exec Time disabled in their options keep their own timing. Building the picker never touches Exec Time, so no button starts lit. Groups set to Always instant in Colors ignore Exec Time.',
    };

    function scopeRow() {
        const option = (value, text) => h('option', {value}, text);
        return h('div', {class: 'controls-row'},
            h('label', null, h('span', {class: 'label-row'}, 'Buttons control', info(scopeHelp[state.fadeScope])), h('select', {
                value: state.fadeScope,
                disabled: state.mode === 'repair',
                onchange: event => { layoutSettings.setScope(event.target.value); changed({structure: true}); },
            }, option('colors', 'Only colors – picker Goto fade'), option('show', 'Whole show – Exec Time master'))));
    }

    function fadeCard() {
        const add = () => {
            const message = layoutSettings.addTime($('#new-fade').value);
            if (message) { status(message, true); return; }
            changed({structure: true});
            $('#new-fade').focus();
        };
        return h('section', {class: 'panel'},
            h('h3', null, 'Fade buttons ', info(state.fadeScope === 'colors'
                ? 'The yellow chip is the starting fade. These buttons also appear in the MA2 layout and set the fade for the next color changes. Up to 12 times, 0-60 seconds.'
                : 'These buttons appear in the MA2 layout and set the Exec Time master. The yellow chip is only the fade stored in the color cues, used while Exec Time is off. Up to 12 times, 0-60 seconds.')),
            scopeRow(),
            h('p', {class: 'note'}, scopeHelp[state.fadeScope]),
            h('div', {class: 'chips', role: 'group', 'aria-label': 'Fade times'}, state.fadeTimes.map(time => h('span',
                {class: 'chip fade-chip' + (time === Number(state.fade) ? ' selected' : '')},
                h('button', {type: 'button', class: 'chip-main', 'aria-pressed': String(time === Number(state.fade)),
                    onclick: () => { state.fade = String(time); changed({structure: true}); }}, `${time} s`),
                h('button', {type: 'button', class: 'chip-remove', 'aria-label': `Remove fade time ${time} seconds`,
                    disabled: state.fadeTimes.length === 1,
                    onclick: () => { layoutSettings.removeTime(time); changed({structure: true}); }}, '\xd7')))),
            h('div', {class: 'fade-add'},
                h('input', {id: 'new-fade', type: 'number', min: 0, max: 60, step: '0.001', placeholder: 'Seconds', 'aria-label': 'New fade time',
                    value: state.pendingFade,
                    oninput: event => { state.pendingFade = event.target.value; },
                    onkeydown: event => { if (event.key === 'Enter') add(); }}),
                h('button', {type: 'button', disabled: state.fadeTimes.length >= maxTimes, onclick: add}, '+ Add time'),
                h('span', {class: 'caption'}, `${state.fadeTimes.length} / ${maxTimes}`)));
    }

    // Slider and number box edit the same state value; each updates the other in place so typing keeps focus.
    function gapRow([key, label]) {
        const typed = Number(state.spacing[key]);
        const range = h('input', {type: 'range', min: 0, max: 10, step: '0.05', 'aria-label': `${label} slider`,
            value: String(Number.isFinite(typed) ? Math.min(10, Math.max(0, typed)) : 0)});
        const number = h('input', {type: 'number', min: 0, max: 10, step: '0.05', 'aria-label': label, value: state.spacing[key]});
        range.oninput = () => { number.value = range.value; state.spacing[key] = range.value; changed(); };
        number.oninput = () => {
            state.spacing[key] = number.value;
            if (Number.isFinite(Number(number.value)) && number.value.trim() !== '') range.value = number.value;
            changed();
        };
        return h('div', {class: 'gap-row'}, h('span', {class: 'gap-label'}, label), range, number);
    }

    function render(container) {
        container.append(
            h('div', {class: 'step-heading with-action'},
                h('h2', null, 'Layout settings'),
                h('button', {type: 'button', onclick: () => { layoutSettings.reset(); changed({structure: true}); }}, 'Reset defaults')),
            fadeCard(),
            h('section', {class: 'panel'},
                h('h3', null, 'Button spacing ', info('Layout units: one button is 1 unit wide and high. Zero places the buttons edge to edge.')),
                gapFields.map(gapRow)));
    }

    registerStep({
        name: 'layout',
        order: 4,
        title: 'Layout',
        available: state => state.mode === 'create' || state.mode === 'edit',
        render,
        errors: () => [layoutSettings.check()].filter(Boolean),
        summary: () => `${state.fadeScope === 'show' ? 'Exec Time' : 'Color'} fade · ${state.fadeTimes.length} times · Default ${state.fade} s · gaps ${state.spacing.columnGap} / ${state.spacing.rowGap} / ${state.spacing.allGap}`,
    });
})();

(() => {
    const maxNamedColors = 3;

    // Every message the other steps would reject, once each, with the step that can fix it.
    function problems() {
        const seen = new Set(), list = [];
        for (const step of steps.filter(step => step.name !== 'review')) {
            for (const message of stepErrors(step)) {
                if (seen.has(message)) continue;
                seen.add(message);
                list.push({step, message});
            }
        }
        return list;
    }

    const sentence = names => names.length > 1 ? `${names.slice(0, -1).join(', ')} and ${names.at(-1)}` : names[0];

    // One warning per group, so eight rows never produce more than eight lines.
    function warnings() {
        if (state.mode === 'repair' || deletion.active()) return [];
        const byGroup = new Map();
        for (const {group, color} of disabledAssignments()) byGroup.set(group, [...(byGroup.get(group) || []), color]);
        return [...byGroup].map(([group, colors]) => {
            const extra = colors.length - maxNamedColors;
            const subject = extra > 0 ? `${colors.slice(0, maxNamedColors).join(', ')} and ${extra} more are` : `${sentence(colors)} ${colors.length > 1 ? 'are' : 'is'}`;
            return `${subject} disabled for ${group}`;
        });
    }

    const edit = (step, label) => h('button', {type: 'button', class: 'link', 'aria-label': `${label} ${step.title}`, onclick: () => goTo(step.name)}, `${label} ↗`);

    function validation(list) {
        const row = (kind, icon, text, step) => h('li', {class: kind}, h('span', {class: 'mark', 'aria-hidden': 'true'}, icon), h('span', null, text), step && edit(step, 'Fix'));
        return h('section', {class: 'panel'}, h('h3', null, 'Validation'), h('ul', {class: 'validation-list'},
            list.length ? list.map(({step, message}) => row('invalid', '✗', message, step))
                : row('valid', '✓', state.mode === 'delete' ? 'The picker can be deleted' : state.mode === 'check' ? 'The picker can be checked' : 'Groups and preset references validated'),
            warnings().map(text => row('warning', '⚠', text))));
    }

    function sidePanel() {
        const deleting = state.mode === 'delete';
        $('#side-panel').hidden = false;
        $('#side-panel').replaceChildren(h('h3', null, 'After saving'), h('ol', {class: 'after-steps'},
            h('li', null, 'Return to grandMA2.'),
            h('li', null, 'It finds the file in a few seconds. There is nothing to press.'),
            h('li', null, deleting ? 'MA2 verifies every object and shows the final confirmation. If some changed, you review them first.'
                : state.mode === 'check' ? 'MA2 compares every object. If some changed, a new page opens to review them.'
                : 'Confirm the summary, then verify the generated layout.')));
    }

    function render(container) {
        const deleting = state.mode === 'delete';
        const destination = stepByName('destination');
        const risk = riskSummary();
        container.append(h('div', {class: 'review'},
            h('div', {class: 'step-heading'}, h('h2', null, 'Review & Save')),
            risk && h('div', {class: `warning-banner ${risk.kind}`, role: 'alert'}, risk.lines.map(line => h('p', null, line))),
            state.mode === 'repair' && h('div', {class: 'notice'}, h('p', null, 'Repair rebuilds the layout, macros, images, links and labels. It keeps the existing color cues, enabled colors and fade times.')),
            deletion.active()
                ? [h('article', {class: 'summary-card'}, h('div', {class: 'summary-text'}, h('strong', null, destination.title), h('span', null, destination.summary(state))), edit(destination, 'Edit')),
                    deleting && deletionSummary()]
                : h('div', {class: 'summary-cards'}, steps.filter(step => step.name !== 'review' && step.available(state)).map(step => h('article', {class: 'summary-card'},
                    h('div', {class: 'summary-text'}, h('strong', null, step.title), h('span', null, step.summary(state))), edit(step, 'Edit')))),
            validation(problems())));
        sidePanel();
    }

    registerStep({
        name: 'review',
        order: 5,
        title: 'Review & Save',
        available: () => true,
        render,
        errors: () => problems().map(problem => problem.message),
    });
})();
const session = JSON.parse($('#session').textContent);
const images = ["iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAD5JREFUSEvtzbEJAEEMxED337Q/EleB3okGFjbT7IHb6MzoQ1FlKKoMRZWhqDIUVYaiylBUGYoqw3s/OojufqQvy3tgNH2AAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEtJREFUSEtjfCuj8p+BzoAJStMVwH0q/OQOWICWAGgXmB4Qn45aSlMwailNwailNAWjltIUjFpKUzBqKU3BqKU0BSPH0pHSrWBgAAB5Cwm8DwRmagAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEtJREFUSEtj/F+v/p+BzoAJStMVwH3K2HgTLEBLALQLTA+IT0ctpSkYtZSmYNRSmoJRS2kKRi2lKRi1lKZg1FKagpFj6UjpVjAwAAC1LAskJT4xSgAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEdJREFUSEvt17ENACAIBVFwAPef0wXQEOMGhwX/NYTqQonHsrBi485S71KfuaNOK325VFGUoihFUYqiFEUpilIU1Sfa5a0w2yiFCwhopt8TAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEtJREFUSEtjVNro85+BzoAJStMVwH16z38LWICWAGgXmB4Qn45aSlMwailNwailNAWjltIUjFpKUzBqKU3BqKU0BSPH0pHSrWBgAAAI0wmSgnfciwAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEVJREFUSEvt1zEKADAIBEHNxyUvNyCBvGBN4U1z5WKpW0Zas3W31bvUdw0qo+bLpYqiFEUpilIUpShKUZSiqDnRKW+F2QFojwmvTs6DeQAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAENJREFUSEvt17ENADAIA0GT/XcmUoTEBE8KfA3lyyWhzNSwU3dUL414B1WpL0sdRTmKchTlKMpRlKMoR1F7olveCukCc9ILLyYRfAsAAAAASUVORK5CYII=", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEVJREFUSEvt1zEOACAIBEHw48SXY6ImvmCx4Kah3FyJW2RasXFvqbd0+j6oOKkvSxVFKYpSFKUoSlGUoihFUX2iXd4KswVnDwmvumzpawAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEJJREFUSEvt17ENACAMxMCH/XcOSFCwgKHA1ySdlTItqcplfc+rjkvnilupJ5caRRlFGUUZRRlFGUUZRf0T/eWtSAYmsAcyOG9ShgAAAABJRU5ErkJggg==", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEdJREFUSEvt1zEKACAMBMHTj4svjxLEH6wWuWkCaZaUaUMReqyf+dS9dKrlgrRbOb9c6ijKUZSjKEdRjqIcRTmKqhOt8lZIC2mMCa8XElxgAAAAAElFTkSuQmCC", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAENJREFUSEvt1zEOACAIBMHD//8ZiTH+YLHghoJyQ0mkMtVs3d3qXRo1tGqd/eVSR1GOohxFOYpyFOUoylHUnOiUt0Lad88LL7kJMLMAAAAASUVORK5CYII=", "iVBORw0KGgoAAAANSUhEUgAAAB0AAAAdCAYAAABWk2cPAAAABGdBTUEAALGPC/xhBQAAAAlwSFlzAAAOxAAADsQBlSsOGwAAAEdJREFUSEvt1zEKACAMBMHTj4svjxLEH6wWuWkCaZaUaaEReqyf+dS9tGnmgrRbOb9c6ijKUZSjKEdRjqIcRTmKqhOt8lZIC2yMCa8Uk0OJAAAAAElFTkSuQmCC"];

// The layout the packet's repairId names by default: the requested target, else the first layout.
function initialLayoutId() {
    if (session.repairId) return session.layouts.some(layout => layout.id === session.repairId) ? session.repairId : 0;
    return session.layouts[0]?.id ?? 0;
}

function initialDeleteId() {
    const deletable = session.layouts.filter(layout => (session.deletableLayouts || []).includes(layout.id));
    return deletable.find(layout => layout.id === session.repairId)?.id ?? deletable[0]?.id ?? 0;
}

// Every value the user can change lives here; the DOM only displays it.
const state = {
    mode: 'create', // create | edit | repair | check | delete
    step: 'destination',
    visited: new Set(['destination']),
    groups: session.selected.filter(id => session.groups.some(group => group.id === id)),
    rows: new Map((session.rows || []).map(row => [row.group, row])),
    editGroup: null,
    selectedColor: null,
    colors: session.colors.map(color => ({...color, key: color.key || color.name.toLowerCase().replaceAll(' ', '-')})),
    executor: session.executor,
    layoutId: initialLayoutId(),
    deleteId: initialDeleteId(),
    fade: '0',
    fadeTimes: [],
    fadeScope: 'colors',
    spacing: {},
    pendingFade: '',
    busy: false,
    ended: false,
    revision: 0,
    editingColorKey: null,
};
// A new picker starts at 0 s; the fade Lua remembers from the last run is ignored (Edit/Repair load the picker's own).
layoutSettings.load({...session, fade: 0});
try { state.revision = Number(sessionStorage.getItem('tppw-revision-' + session.session) || 0); } catch {}
const originalColors = new Map(state.colors.map(color => [color.key, {...color, rgb: [...color.rgb]}]));
const originalImages = new Map(state.colors.map((color, index) => [color.key, images[index]]));
const imageCache = new Map();

function usesOriginalImage(color) {
    const original = originalColors.get(color.key);
    return original && original.rgb.every((value, index) => value === color.rgb[index]);
}

function colorImages(color) {
    if (usesOriginalImage(color)) return [originalImages.get(color.key), null];
    const key = color.key + ':' + color.rgb.join(',');
    if (!imageCache.has(key)) {
        const canvas = document.createElement('canvas');
        canvas.width = canvas.height = 29;
        const context = canvas.getContext('2d');
        const rgb = `rgb(${color.rgb.map(value => Math.round(value * 2.55)).join(',')})`;
        context.fillStyle = '#000'; context.fillRect(0, 0, 29, 29);
        context.fillStyle = rgb; context.fillRect(0, 0, 29, 29);
        context.fillStyle = '#000'; context.fillRect(3, 3, 23, 23);
        const empty = canvas.toDataURL('image/png').split(',')[1];
        context.fillStyle = rgb; context.fillRect(0, 0, 29, 29);
        imageCache.set(key, [empty, canvas.toDataURL('image/png').split(',')[1]]);
    }
    return imageCache.get(key);
}

function loadExisting() {
    state.editingColorKey = null;
    const definition = (session.definitions || []).find(item => item.id === state.layoutId);
    if (definition) {
        state.colors = definition.colors.map(color => ({...color}));
        state.groups = definition.rows.map(row => row.group);
        state.rows = new Map(definition.rows.map(row => [row.group, {...row, presets: [...row.presets], wheelValues: row.wheelValues ? [...row.wheelValues] : undefined, refresh: 0}]));
        state.editGroup = state.groups[0];
        state.executor = definition.executor;
        layoutSettings.load(definition);
    }
    changed({structure: true});
}

// Groups the picker being edited already has, from its saved definition; empty outside Edit.
function originalGroups() {
    if (state.mode !== 'edit') return [];
    return (session.definitions || []).find(item => item.id === state.layoutId)?.rows.map(row => row.group) ?? [];
}

// Actions that destroy objects get a banner on Review and a confirmation before the download:
// Delete, and Edit when groups are added or removed. Returns null for everything else.
function riskSummary() {
    if (state.mode === 'delete') {
        return {kind: 'delete', title: 'Delete picker?', action: 'Delete', lines: [
            `This permanently deletes Layout ${state.deleteId} and the picker's executors, sequences, macros and images. It can't be undone. Save your show first.`]};
    }
    if (state.mode !== 'edit') return null;
    const original = originalGroups();
    const added = state.groups.filter(id => !original.includes(id)).map(id => settings(id).name);
    const removed = original.filter(id => !state.groups.includes(id)).map(groupName);
    if (!added.length && !removed.length) return null;
    return {kind: 'edit', title: 'Change picker groups?', action: 'Apply changes', lines: [
        added.length && `Adding: ${added.join(', ')}`,
        removed.length && `Removing: ${removed.join(', ')} \u2014 its executor and sequence will be deleted.`,
        `Executors will be re-packed from ${state.executor.trim()}. Old macro and image ranges are replaced. Save your show first.`].filter(Boolean)};
}

function confirmRisk(risk) {
    return new Promise(resolve => {
        const dialog = $('#confirm-dialog');
        const accept = $('#accept-confirm');
        $('#confirm-title').textContent = risk.title;
        $('#confirm-message').replaceChildren(...risk.lines.map(line => h('p', null, line)));
        accept.textContent = risk.action;
        accept.className = risk.kind === 'delete' ? 'danger' : 'primary';
        const finish = result => { dialog.close(); resolve(result); };
        accept.onclick = () => finish(true);
        $('#cancel-confirm').onclick = () => finish(false);
        dialog.oncancel = () => resolve(false);
        dialog.showModal();
    });
}

function groupName(id) {
    return session.groups.find(group => group.id === id)?.name || `Group ${id}`;
}

function settings(id) {
    if (!state.rows.has(id)) {
        state.rows.set(id, {group: id, name: groupName(id), source: 'rgb', refresh: 0,
            presets: state.colors.map(() => 0)});
        wheelMatch.applyDefault(state.rows.get(id));
    }
    const row = state.rows.get(id);
    row.wheelAttribute ||= 'Color1';
    row.wheelValues ||= state.colors.map(() => -1);
    row.timing ||= defaultTiming(row.source);
    return row;
}

// A color wheel that fades slowly crosses every color in between, so wheel rows start as instant.
function defaultTiming(source) {
    return source === 'wheel' ? 'instant' : 'buttons';
}

// Only switching to or from the wheel resets the timing; other source changes keep the user's choice.
function setSource(row, source) {
    if ((row.source === 'wheel') !== (source === 'wheel')) row.timing = defaultTiming(source);
    row.source = source;
}

function enabled(id, column) {
    const row = settings(id);
    return row.source === 'rgb' || (row.source === 'wheel' ? row.wheelValues[column] >= 0 : row.presets[column] > 0);
}

// Every (group, color) pair that will have no button; Review turns these into warnings.
function disabledAssignments() {
    return state.groups.flatMap(id => {
        const row = settings(id);
        if (row.source === 'rgb') return [];
        return state.colors.filter((color, column) => !enabled(id, column)).map(color => ({group: row.name, color: color.name}));
    });
}

function status(message, error = false) {
    $('#status').textContent = message;
    $('#status').classList.toggle('error', error);
}

// Navigation

function stepByName(name) {
    return steps.find(step => step.name === name);
}

function availableSteps() {
    return steps.filter(step => step.available(state));
}

function stepErrors(step) {
    return step.available(state) ? step.errors(state) : [];
}

function goTo(name) {
    const target = stepByName(name);
    if (!target?.available(state)) return;
    state.step = name;
    state.visited.add(name);
    renderStep();
    refresh();
    $('#content').scrollTop = 0;
}

function goNext() {
    const list = availableSteps();
    const current = stepByName(state.step);
    if (stepErrors(current).length) { refresh(); return; }
    const target = list[list.indexOf(current) + 1];
    if (target) goTo(target.name);
}

function goBack() {
    const list = availableSteps();
    const target = list[list.indexOf(stepByName(state.step)) - 1];
    if (target) goTo(target.name);
}

// Rendering. structure=true rebuilds the current step (add/remove/reorder, source changes);
// otherwise only the preview, sidebar and footer refresh so typing keeps its focus.

function renderStep() {
    const container = $('#step');
    container.replaceChildren();
    // The side panel (Colors inspector, Review's "After saving") is filled by the step that needs it.
    $('#side-panel').hidden = true;
    $('#side-panel').replaceChildren();
    stepByName(state.step).render(container);
}

function changed({structure = false} = {}) {
    if (!stepByName(state.step).available(state)) goTo(availableSteps()[0].name);
    else {
        if (structure) renderStep();
        refresh();
    }
    draft.schedule();
}

function refresh() {
    stepByName(state.step).refresh?.();
    renderPreview();
    renderSidebar();
    renderFooter();
    renderStatus();
}

function renderSidebar() {
    $('#steps').replaceChildren(...steps.map((step, index) => {
        const available = step.available(state);
        const current = step.name === state.step;
        const visited = state.visited.has(step.name);
        const done = available && visited && !current && step.errors(state).length === 0;
        const classes = ['step-item', done && 'done', !available && 'unavailable', available && !visited && !current && 'locked'];
        return h('li', null, h('button', {
            type: 'button',
            class: classes.filter(Boolean).join(' '),
            disabled: !available || (!visited && !current),
            'aria-current': current ? 'step' : null,
            onclick: () => goTo(step.name),
        },
        h('span', {class: 'step-index'}, done ? '✓' : String(index + 1)),
        h('span', {class: 'step-title'}, step.title)));
    }));
}

function renderFooter() {
    const list = availableSteps();
    const current = stepByName(state.step);
    const next = list[list.indexOf(current) + 1];
    const deleting = state.mode === 'delete';
    $('#back').disabled = state.busy || state.ended || list.indexOf(current) <= 0;
    $('#step-count').textContent = `Step ${steps.indexOf(current) + 1} of ${steps.length}`;
    $('#next').textContent = next ? `Next: ${next.title} →` : deleting ? 'Prepare deletion' : state.mode === 'check' ? 'Check picker' : state.mode === 'repair' ? 'Repair picker' : 'Generate Color Picker';
    $('#next').classList.toggle('primary', !(deleting && !next));
    $('#next').classList.toggle('danger', deleting && !next);
    $('#next').disabled = state.busy || state.ended || stepErrors(current).length > 0;
}

function renderStatus() {
    const errors = stepErrors(stepByName(state.step));
    status(errors.join(' '), errors.length > 0);
}

function renderPreview() {
    const empty = deletion.active();
    $('#preview-title').textContent = state.step === 'review' && !empty ? 'Final layout' : 'Layout preview';
    $('#preview').hidden = empty;
    $('#preview-empty').hidden = !empty;
    if (empty) return;
    const spacing = layoutSettings.gaps();
    const rows = state.groups.length ? state.groups : [null];
    $('#color-preview').replaceChildren(...[...rows, 'ALL'].map(id => h('div', {
        class: 'preview-row' + (id === 'ALL' ? ' all' : ''),
        style: {
            gridTemplateColumns: `62px repeat(${state.colors.length}, 24px)`,
            columnGap: `${spacing.columnGap * 24}px`,
            marginBottom: `${spacing.rowGap * 24}px`,
            marginTop: id === 'ALL' ? `${spacing.allGap * 24}px` : '',
        },
    },
    h('span', {class: 'preview-name'}, id === 'ALL' ? 'ALL' : id === null ? 'Group' : settings(id).name),
    state.colors.map((color, column) => {
        const active = id === null || (id === 'ALL' ? state.groups.some(group => enabled(group, column)) : enabled(id, column));
        return active
            ? h('img', {src: 'data:image/png;base64,' + colorImages(color)[0], alt: color.name})
            : h('span', {class: 'missing-swatch', title: `${color.name} unavailable`}, '·');
    }))));
    layoutSettings.renderPreview();
}

// Saving. Each step validates its own part; packet() stops at the first message.

function packet() {
    for (const step of steps) {
        const [message] = stepErrors(step);
        if (message) throw Error(message);
    }
    const rows = state.groups.map(id => {
        const row = settings(id);
        const result = {group: id, name: row.name.trim(), source: row.source, refresh: row.refresh || 0, presets: [...row.presets], timing: row.timing};
        if (row.source === 'wheel') {
            result.wheelAttribute = row.wheelAttribute;
            result.wheelValues = [...row.wheelValues];
        }
        return result;
    });
    const colors = state.colors.map(color => {
        const value = {key: color.key, name: color.name, rgb: [...color.rgb]};
        if (!usesOriginalImage(color)) [value.empty, value.full] = colorImages(color);
        return value;
    });
    return {version: 3, session: session.session, mode: state.mode, groups: [...state.groups], rows, colors, executor: state.executor.trim(), fade: Number(state.fade), repairId: state.layoutId, ...layoutSettings.packet()};
}

// What the page tells the user after downloading each kind of request.
const savedMessages = {
    delete: ['Deletion request saved', 'Deletion request downloaded. MA2 verifies the objects and asks for a final confirmation.'],
    check: ['Check request saved', 'Check request downloaded. MA2 compares the objects now.'],
    fix: ['Choices saved', 'Choices downloaded. MA2 applies them now.'],
    default: ['Configuration saved', 'Download requested. MA2 finds it in a few seconds and asks for a final confirmation.'],
};

// createRequest builds and validates the packet; it throws the message to show.
async function saveConfiguration(createRequest) {
    if (state.busy || state.ended) return;
    state.busy = true;
    if (!session.review) renderFooter();
    try {
        draft.assertCurrent();
        const request = createRequest();
        if (state.revision >= 20) throw Error('This session has 20 downloads. Start a new plugin session to continue.');
        request.revision = ++state.revision;
        try { sessionStorage.setItem('tppw-revision-' + session.session, String(state.revision)); } catch {}
        const text = JSON.stringify(request, null, 2) + '\n';
        const url = URL.createObjectURL(new Blob([text], {type: 'application/json'}));
        const link = h('a', {href: url, download: session.filename.replace(/\.json$/, `-r${state.revision}.json`)});
        document.body.append(link);
        link.click();
        link.remove();
        draft.clear();
        setTimeout(() => URL.revokeObjectURL(url), 1000);
        const [title, message] = savedMessages[request.mode] || savedMessages.default;
        status(message);
        $('#saved-title').textContent = title;
        $('#saved-dialog').showModal();
        return true;
    } catch (error) {
        status(error.name === 'AbortError' ? 'Save cancelled. Your settings are still here.' : error.message || 'Save failed.', error.name !== 'AbortError');
    } finally {
        state.busy = false;
        if (session.review) objectReview.refresh();
        else renderFooter();
    }
}

$('#close-saved').onclick = () => $('#saved-dialog').close();
$('#back').onclick = goBack;
$('#next').onclick = () => {
    if (availableSteps().at(-1) !== stepByName(state.step)) goNext();
    else if (!stepErrors(stepByName(state.step)).length) {
        const risk = riskSummary();
        const save = () => saveConfiguration(deletion.active() ? deletion.packet : packet);
        if (risk) confirmRisk(risk).then(confirmed => { if (confirmed) save(); });
        else save();
    }
};
if (session.review) objectReview.initialize();
else {
    layoutSettings.initialize();
    columns.initialize();
    picker.initialize();
    renderStep();
    refresh();
    draft.initialize();
    // A draft belongs to this show, so it is offered first.
    if (!draft.isPending()) carriedSettings.ask();
}
sessionWatch.initialize();

</script>
</html>
]====]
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
end)
registerModule("showData", function()
-- Keeps each picker's ownership record inside the show, so it reaches any computer the show is opened on.
-- It lives in a macro because pool objects always load with the show; show variables can stay behind.
return {order=19,install=function(panel)
    local firstSlot=5000
    -- How much text MA2 keeps per macro line is not documented. Every size is read back before it is trusted.
    local pieceSizes={700,240}
    -- Reading one record happens several times per session and unpacking it is the slow part.
    local unpacked={}
    -- Slots holding picker data, found with one search per session because it takes about a second.
    local dataSlots

    local function parseHeader(slot,layout)
        local object=handle('Macro 1.'..slot)
        local info=object and gma.show.property.get(object,'Info')
        local id,checksum,owner=tostring(info or ''):match('^TPPWD L=(%d+) C=(%x+) O=([%d%-]+)$')
        if tonumber(id)~=layout then return nil end
        return {slot=slot,checksum=checksum,owner=owner,created=tonumber(owner:match('^%d+')) or 0}
    end

    -- The plugin stays loaded between sessions, while macros can be moved or another show opened.
    function panel.forgetShowData()
        dataSlots=nil
    end

    -- Newest first: an interrupted save can leave the previous macro next to the new one.
    local function findMacros(layout)
        if not dataSlots then
            dataSlots={}
            for slot=firstSlot,objectLimit do
                local object=handle('Macro 1.'..slot)
                if object and tostring(gma.show.property.get(object,'Info') or ''):match('^TPPWD ') then dataSlots[#dataSlots+1]=slot end
            end
        end
        local macros={}
        for _,slot in ipairs(dataSlots) do macros[#macros+1]=parseHeader(slot,layout) end
        table.sort(macros,function(a,b) return a.created>b.created end)
        return macros
    end

    local function readPacked(slot,checksum)
        local ok,macro=pcall(panel.snapshotOwnedObject,'Macro 1.'..slot)
        if not ok then return nil end
        local pieces={}
        for piece in macro.snapshot:gmatch('<info>([^<]*)</info>') do pieces[#pieces+1]=piece:gsub('%s+','') end
        local packed=table.concat(pieces)
        return compression.checksum(packed)==checksum and packed or nil
    end

    local function deleteMacro(slot)
        local address='Macro 1.'..slot
        if handle(address) then gma.cmd('Delete '..address..' /nc') end
        assert(not handle(address),'Could not delete '..address..'.')
    end

    -- The data goes in the line notes, so pressing the macro does nothing.
    local function importMacro(slot,layout,packed,pieceSize)
        local text={xmlHeader,'<Macro index="0" name="Picker '..layout..' data - keep">'}
        for first=1,#packed,pieceSize do
            text[#text+1]='<Macroline index="'..(#text-2)..'"><info>'..packed:sub(first,first+pieceSize-1)..'</info></Macroline>'
        end
        text[#text+1]='</Macro></MA>'
        importXml('the-picker-plugin-data-'..slot..'.xml',table.concat(text),'Macro 1.'..slot,false,'macros')
    end

    -- Identifier of the record the show carries, or nil.
    function panel.showDataOwner(layout)
        local header=findMacros(layout)[1]
        return header and header.owner
    end

    function panel.hasShowData(layout)
        local header=findMacros(layout)[1]
        return header~=nil and readPacked(header.slot,header.checksum)~=nil
    end

    -- Returns the record text, or nil and the reason.
    function panel.readShowData(layout)
        local header=findMacros(layout)[1]
        if not header then return nil,'The show has no copy of it.' end
        local key=header.owner..' '..header.checksum
        if unpacked.key~=key then
            local damaged='The copy in Macro 1.'..header.slot..' is incomplete or damaged.'
            local packed=readPacked(header.slot,header.checksum)
            if not packed then return nil,damaged end
            local bar=startProgress('The Picker Plugin - reading the picker data from the show',1)
            local ok,text=pcall(compression.unpack,packed)
            bar.stop()
            if not ok then return nil,damaged end
            unpacked={key=key,text=text}
        end
        return unpacked.text
    end

    -- The previous macro stays until the new one was written and read back.
    function panel.saveShowData(layout,owner,text)
        local bar=startProgress('The Picker Plugin - keeping the picker data in the show',1)
        local compressed,packed=pcall(compression.pack,text)
        bar.stop()
        if not compressed then error(packed,0) end
        local checksum=compression.checksum(packed)
        local previous=findMacros(layout)
        local slot=panel.findPickerRange('Macro',1)
        local address='Macro 1.'..slot
        assert(not handle(address),address..' is in use. Nothing was replaced.')
        local written,problem=pcall(function()
            local complete=false
            for _,pieceSize in ipairs(pieceSizes) do
                importMacro(slot,layout,packed,pieceSize)
                complete=readPacked(slot,checksum)==packed
                if complete then break end
                panel.log('ERROR','MA2 did not keep '..pieceSize..' characters per macro line in '..address..'.')
                deleteMacro(slot)
            end
            assert(complete,'MA2 did not keep the picker data in '..address..'.')
            gma.cmd('Assign '..address..' /info='..quote('TPPWD L='..layout..' C='..checksum..' O='..owner))
            assert(parseHeader(slot,layout),'MA2 did not keep the identification of '..address..'.')
        end)
        if not written then
            pcall(deleteMacro,slot)
            error(problem,0)
        end
        dataSlots[#dataSlots+1]=slot
        for _,header in ipairs(previous) do deleteMacro(header.slot) end
        return address
    end

    function panel.clearShowData(layout)
        for _,header in ipairs(findMacros(layout)) do deleteMacro(header.slot) end
    end
end}
end)
registerModule("state", function()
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
end)
registerModule("wheel", function()
-- Validation of rows that record a color wheel percentage.
return {order=18,install=function(panel)
    panel.wheelAttributes={Color1=true,Color2=true,Color3=true}
    function panel.validateWheel(row)
        assert(panel.wheelAttributes[row.wheelAttribute],'Choose Color1, Color2 or Color3 for the wheel.')
        assert(type(row.wheelValues)=='table' and #row.wheelValues==#palette,'Configure a wheel value for every color.')
        local total,active=0,0
        for column,value in pairs(row.wheelValues) do
            assert(type(column)=='number' and column%1==0 and column>=1 and column<=#palette,'Invalid wheel array.')
            assert(type(value)=='number' and (value==-1 or value>=0 and value<=100),'Use wheel percentages from 0 to 100, or Off.')
            total=total+1
            if value>=0 then active=active+1 end
        end
        assert(total==#palette and active>0,'Enable at least one wheel color.')
    end
end}
end)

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
