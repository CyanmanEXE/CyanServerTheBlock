-- Static evidence from the same installed ZIPs used for sprite scaling.
local S=require("scripts/ezlibs-scripts/ezencounters/snapshot")
local M={}
local root="/server/assets/ezlibs-assets/ezencounters/"
M.standard=root.."ezencounters.zip"
M.runner=M.standard -- compatibility alias
local records={}
local function key(path)
    if type(path)~="string" then return end
    local file=path:match("([^/]+)$")
    if file and (path==root..file or path==file) then return file:lower() end
end
local function set(list)
    local t={}
    for _,v in ipairs(list) do t[v]=true end
    return t
end
local function inspect(name,z,entry,aliases)
    local members=z.members
    local record={aliases={},effects={},parsers={},verified=true}
    for alias in pairs(aliases or {}) do record.aliases[alias]=true end
    for alias in (entry:match("enemy_packages%s*=%s*(%b{})") or ""):gmatch("([%w_]+)%s*=%s*true") do
        record.aliases[alias]=true
    end
    local selected=entry:match("local%s+liberation_aliases%s*=%s*(%b{})")
    if selected and not entry:match("for%s+alias%s+in%s+pairs%(encounter_info%.enemy_packages%)%s+do%s+liberation_aliases%[alias%]%s*=%s*true") then
        local enabled={}
        for a in selected:gmatch("([%w_]+)%s*=%s*true") do
            assert(record.aliases[a],"unknown scoped alias "..a)
            enabled[a]=true
        end
        record.aliases=enabled
    end
    if members["parsers/registry.lua"] and members["core/battlefield.lua"] then
        for _,p in ipairs({"standard","liberation","random","endless_runner"}) do
            record.parsers[p]=members["parsers/"..p..".lua"]~=nil
        end
    end
    local fx=z:read("effects/registry.lua",262144) or ""
    local capable=members["effects/manager.lua"] and members["effects/universal-components.lua"]
        and entry:find("INVINCIBLE_FIRST_TURN",1,true) and fx:find("INVINCIBLE_FIRST_TURN",1,true)
    record.suppress_rewards=entry:find("no_battle_rewards",1,true)~=nil
    record.package_name=entry:match([[package_name%s*=%s*["']([^"']+)]])
    if capable then
        for _,suffix in ipairs({"REGEN","HP_BUG","INVINCIBLE_FIRST_TURN"}) do
            if fx:find('"'..suffix..'"',1,true) then
                for _,scope in ipairs({"PLAYER","ENEMY","ALL"}) do record.effects[scope.."_"..suffix]=true end
            end
        end
        for _,suffix in ipairs({"ATTACK_UP_","CHARGE_UP_"}) do
            if fx:find(suffix,1,true) then
                for n=1,4 do record.effects["PLAYER_"..suffix..n]=true end
            end
        end
        if fx:find("MOVE_SPEED_",1,true) then
            for _,speed in ipairs({"LOW","MEDIUM","HIGH"}) do record.effects["PLAYER_MOVE_SPEED_"..speed]=true end
        end
    end
    if members["encounter_manifest.json"] then
        local json=require("scripts/ezlibs-scripts/json")
        local m=json.decode(assert(z:read("encounter_manifest.json",65536)))
        assert(m.version==1 and m.filename==name and type(m.aliases)=="table","invalid encounter manifest")
        assert(m.package_id=="com.keristero.mob."..record.package_name,"package identity mismatch")
        local declared=set(m.aliases)
        for a in pairs(declared) do assert(record.aliases[a],"unknown alias "..a) end
        for a in pairs(record.aliases) do assert(declared[a],"undeclared alias "..a) end
        for _,p in ipairs(m.parsers) do assert(record.parsers[p],"missing parser "..p) end
        record.parsers=set(m.parsers)
        assert(capable or #m.effects==0,"missing effects implementation")
        for _,effect in ipairs(m.effects) do assert(record.effects[effect],"unknown effect "..effect) end
        record.effects=set(m.effects)
        assert(not m.suppress_rewards or record.suppress_rewards,"missing reward suppression")
        record.manifest=m
    end
    return record
end
function M.scan(name,z,entry,aliases)
    local ok,r=pcall(inspect,name,z,entry or "",aliases)
    records[name:lower()]=ok and r or {error=tostring(r),aliases={},effects={},parsers={}}
    return ok,records[name:lower()].error
end
local directory,read_aliases
local missing={}
function M.enable_file_lookup(path,reader)
    directory,read_aliases=path,reader
end
local function find(path)
    local name=key(path)
    if not name then return end
    if directory and not records[name] and not missing[name] and name:match("^ezencounters[%w_%-]*%.zip$") then
        local zip=require("scripts/ezlibs-scripts/ezencounters/zip_reader").open(directory.."/"..name)
        if not zip then missing[name]=true return end
        M.scan(name,zip,zip:read("entry.lua",1024*1024),read_aliases(zip))
    end
    return records[name]
end
function M.known(path) return find(path)~=nil end
function M.inspect(path) return S.copy(find(path)) end
function M.supports_effect(path,effect)
    local r=find(path)
    return r and r.effects[effect]==true or false
end
function M.runner_path(def)
    if def.path and def.path~=M.standard and def.path~=M.runner then return def.path end
    return M.standard
end
return M
