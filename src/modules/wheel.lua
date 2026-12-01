-- Validation of rows that record a color wheel percentage.
return {order=18,install=function(panel)
    panel.wheelAttributes={Color1=true,Color2=true,Color3=true}
    function panel.validateWheel(row)
        assert(panel.wheelAttributes[row.wheelAttribute],'Choose Color1, Color2 or Color3 for the wheel.')
        assert(type(row.wheelValues)=='table' and #row.wheelValues==#palette,'Configure a wheel value for every color.')
        local total,active=0,0
        for column,value in pairs(row.wheelValues) do
            assert(type(column)=='number' and column%1==0 and column>=1 and column<=#palette,'Invalid wheel array.')
            assert(type(value)=='number' and (value==-1 or value>=0 and value<=100),'Use wheel percentages from 0 to 100, or Off.')
            total=total+1
            if value>=0 then active=active+1 end
        end
        assert(total==#palette and active>0,'Enable at least one wheel color.')
    end
end}
