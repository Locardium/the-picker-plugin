-- Small strict JSON codec. Configuration is data and is never executed as Lua.
return {order=1,install=function(panel)
    local escapes={['"']='\\"',['\\']='\\\\',['\b']='\\b',['\f']='\\f',['\n']='\\n',['\r']='\\r',['\t']='\\t'}
    function panel.jsonString(value)
        return '"'..tostring(value):gsub('[%z\1-\31\\"]',function(c)
            return escapes[c] or string.format('\\u%04x',c:byte())
        end)..'"'
    end
    function panel.decodeJson(source)
        assert(type(source)=='string' and #source<=131072,'Configuration file is too large.')
        local position,depth=1,0
        local parse
        local function whitespace()
            local _,last=source:find('^[ \n\r\t]*',position)
            position=(last or position-1)+1
        end
        local function readString()
            assert(source:sub(position,position)=='"','Expected JSON string.')
            position=position+1
            local out={}
            while position<=#source do
                local c=source:sub(position,position);position=position+1
                if c=='"' then return table.concat(out) end
                if c=='\\' then
                    local e=source:sub(position,position);position=position+1
                    local mapped={['"']='"',['\\']='\\',['/']='/',b='\b',f='\f',n='\n',r='\r',t='\t'}
                    if e=='u' then
                        local hex=source:sub(position,position+3)
                        assert(hex:match('^%x%x%x%x$'),'Invalid Unicode escape.')
                        local code=tonumber(hex,16);position=position+4
                        assert(code<128,'Configuration identifiers must use ASCII.')
                        out[#out+1]=string.char(code)
                    else assert(mapped[e],'Invalid JSON escape.');out[#out+1]=mapped[e] end
                else assert(c:byte()>=32,'Invalid JSON string.');out[#out+1]=c end
            end
            error('Unfinished JSON string.')
        end
        parse=function()
            whitespace();depth=depth+1;assert(depth<=8,'JSON is nested too deeply.')
            local c=source:sub(position,position)
            local value
            if c=='"' then value=readString()
            elseif c=='{' or c=='[' then
                local object=c=='{';local ending=object and '}' or ']'
                position=position+1;whitespace();value={}
                if source:sub(position,position)~=ending then
                    while true do
                        whitespace()
                        local key
                        if object then
                            key=readString();whitespace()
                            assert(source:sub(position,position)==':','Expected JSON colon.');position=position+1
                            assert(value[key]==nil,'Duplicate JSON key.')
                        else key=#value+1 end
                        value[key]=parse();whitespace()
                        c=source:sub(position,position)
                        if c==ending then break end
                        assert(c==',','Expected JSON comma.');position=position+1
                    end
                end
                position=position+1
            else
                local token=source:sub(position):match('^-?%d+%.?%d*[eE]?[+-]?%d*')
                assert(token and tonumber(token),'Expected JSON value.')
                assert(not token:match('^-?0%d'),'Invalid JSON number.')
                assert(token:match('^-?%d+$') or token:match('^-?%d+%.%d+$'),'Unsupported JSON number.')
                value=tonumber(token);position=position+#token
            end
            depth=depth-1;return value
        end
        local result=parse();whitespace();assert(position>#source,'Unexpected data after JSON.')
        return result
    end
end}
