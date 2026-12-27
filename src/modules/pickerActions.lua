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
