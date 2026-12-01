-- Finds free Macro/Image/Sequence blocks in slots 5000-9999 so picker objects stay away from everyday programming.
return {order=11,install=function(panel)
    local firstSlot=5000

    function panel.findPickerRange(kind,count)
        assert(kind=='Macro' or kind=='Image' or kind=='Sequence','Unsupported picker storage pool.')
        assert(type(count)=='number' and count%1==0 and count>=1 and count<=objectLimit-firstSlot+1,'Invalid picker storage size.')
        local ok,result=pcall(findFreeRange,kind,count,firstSlot)
        assert(ok,'Cannot allocate '..count..' '..kind..' objects in slots '..firstSlot..'-'..objectLimit..'. Lower slots will not be used. '..tostring(result))
        return result
    end
end}
