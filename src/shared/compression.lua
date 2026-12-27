-- order: 35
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
