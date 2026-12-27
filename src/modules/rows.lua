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
