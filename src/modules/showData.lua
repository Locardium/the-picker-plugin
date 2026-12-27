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
