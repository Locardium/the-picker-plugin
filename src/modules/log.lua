-- Keeps a text file with every session, decision and error, so a problem can be read after its message is closed.
return {order=2,install=function(panel)
    local maxBytes=1048576

    local function logPath(suffix)
        return tostring(gma.show.getvar('PATH'))..'/importexport/the-picker-plugin'..(suffix or '')..'.log'
    end

    -- A log that cannot be written must never stop the work it describes, so failures are ignored here.
    function panel.log(kind,text)
        pcall(function()
            local file=io.open(logPath(),'ab')
            if not file then return end
            local lines=tostring(text):gsub('\r',''):gsub('\n+$',''):gsub('\n+','\r\n    ')
            file:write(os.date('%Y-%m-%d %H:%M:%S')..' '..kind..': '..lines..'\r\n')
            file:close()
        end)
    end

    function panel.warn(text)
        panel.log('ERROR',text)
        gma.feedback('The Picker Plugin: '..text)
    end

    function panel.inform(kind,text)
        panel.log(kind,text)
        gma.gui.msgbox('The Picker Plugin',text)
    end

    -- One previous file is kept, so the log never takes more than about twice the limit.
    function panel.startLog()
        pcall(function()
            local file=io.open(logPath(),'rb')
            if not file then return end
            local size=file:seek('end');file:close()
            if size<maxBytes then return end
            os.remove(logPath('-old'))
            os.rename(logPath(),logPath('-old'))
        end)
        panel.log('SESSION','The Picker Plugin v'..panel.version..', MA2 '..tostring(gma.show.getvar('VERSION'))
            ..', show '..tostring(gma.show.getvar('SHOWFILE'))..', host '..tostring(gma.show.getvar('HOSTNAME')))
    end
end}
