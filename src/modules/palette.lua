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
