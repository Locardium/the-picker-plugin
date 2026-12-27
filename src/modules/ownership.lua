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

    function panel.readOwnership(layout)
        assert(type(layout)=='number' and layout%1==0 and layout>=1 and layout<=objectLimit,'Invalid picker layout.')
        local owner=gma.show.getvar('TPPW_DELETE_'..layout)
        assert(owner,'This picker has no creation ownership record. Automatic deletion is blocked.')
        local file=assert(io.open(ownerPath(owner),'rb'),'The ownership record is missing. Automatic deletion is blocked.')
        local data=file:read(maxBytes+1);file:close()
        assert(data and #data<=maxBytes and data:sub(1,7)=='TPPWO1\n','Invalid ownership record.')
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
        assert(read()==owner and read()==showIdentity() and read()==tostring(layout),'Ownership record belongs to another picker or show.')
        local count=tonumber(read())
        assert(count and count%1==0 and count>=1 and count<=1024,'Invalid ownership object count.')
        local records,seen={},{}
        for index=1,count do
            local record={address=read(),identity=read(),snapshot=read()}
            assert(validAddress(record.address) and not seen[record.address] and record.identity~='' and record.snapshot~='','Invalid owned object.')
            seen[record.address]=true;records[index]=record
        end
        assert(position==#data+1 and seen['Layout '..layout],'Incomplete ownership record.')
        return {layout=layout,owner=owner,records=records}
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
        return {address=address,identity=tostring(object),snapshot=body}
    end

    function panel.verifyOwnership(registry,progress)
        for index,record in ipairs(registry.records) do
            if progress then progress.step('Verifying ownership '..index..'/'..#registry.records) end
            local current=panel.snapshotOwnedObject(record.address)
            assert(current.identity==record.identity and current.snapshot==record.snapshot,
                record.address..' changed or was replaced. Nothing will be deleted.')
        end
        return registry
    end

    function panel.beginOwnership(config)
        local registry
        if config.allowExisting then
            local ok,result=pcall(function()
                local record=panel.readOwnership(config.layout)
                local bar=startProgress('The Picker Plugin',#record.records)
                local checked,verified=pcall(panel.verifyOwnership,record,bar)
                bar.stop()
                if not checked then error(verified,0) end
                return verified
            end)
            if not ok then
                gma.feedback('The Picker Plugin ownership: '..tostring(result))
                return -- Never adopt objects from an older or modified picker.
            end
            registry=result
        else registry={layout=config.layout,records={}} end
        -- Edit deletes and moves records, so "already registered" is read from the live list.
        config.registerOwned=function(address)
            assert(validAddress(address),'Invalid new picker object.')
            for _,record in ipairs(registry.records) do
                if record.address==address then return end
            end
            assert(not handle(address),'Refusing to register a pre-existing object: '..address)
            registry.records[#registry.records+1]={address=address}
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
                if previous and previous.address:match('^Sequence %d+$') then return previous.address end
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
            assert(current.identity==record.identity and current.snapshot==record.snapshot,address..' changed since it was verified. Deletion stopped.')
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
        local owner=token()
        local data={'TPPWO1\n',field(owner),field(showIdentity()),field(config.layout),field(#registry.records)}
        local bar=startProgress('The Picker Plugin',#registry.records)
        local read,problem=pcall(function()
            for index,record in ipairs(registry.records) do
                bar.step('Saving ownership record '..index..'/'..#registry.records)
                local current=panel.snapshotOwnedObject(record.address)
                assert(not record.identity or current.identity==record.identity,'Object was replaced during the build. Ownership was not refreshed.')
                data[#data+1]=field(current.address)..field(current.identity)..field(current.snapshot)
            end
        end)
        bar.stop()
        if not read then error(problem,0) end
        data=table.concat(data)
        assert(#data<=maxBytes,'Ownership record is too large. Automatic deletion remains unavailable.')
        local path=ownerPath(owner)
        local existing=io.open(path,'rb')
        if existing then existing:close();error('Ownership file already exists. No file was replaced.') end
        local file=assert(io.open(path,'wb'))
        local written,reason=file:write(data);file:close();assert(written,reason)
        gma.cmd('SetVar $TPPW_DELETE_'..config.layout..' = '..quote(owner))
        assert(gma.show.getvar('TPPW_DELETE_'..config.layout)==owner,'Could not save the ownership identifier.')
        return true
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
