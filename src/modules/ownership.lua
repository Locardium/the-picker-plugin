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
