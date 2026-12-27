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
