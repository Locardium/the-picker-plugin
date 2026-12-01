-- Lists the places where the browser may have saved the configuration JSON.
return {order=5,install=function(panel)
    function panel.configurationPaths(session)
        local paths,seen={},{}
        local function add(directory)
            if not directory or directory=='' then return end
            local path=directory:gsub('\\','/'):gsub('/+$','')..'/'..session.filename
            if not seen[path] then
                paths[#paths+1]=path;seen[path]=true
                for revision=1,20 do paths[#paths+1]=path:gsub('%.json$','-r'..revision..'.json') end
            end
        end
        local custom=gma.user.getvar('TPPW_DOWNLOADS')
        add(custom)
        local profile=os.getenv('USERPROFILE')
        if profile then add(profile..'/Downloads') end
        add(session.directory)
        return paths
    end
end}
