-- order: 30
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
