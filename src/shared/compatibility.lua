-- order: 48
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
