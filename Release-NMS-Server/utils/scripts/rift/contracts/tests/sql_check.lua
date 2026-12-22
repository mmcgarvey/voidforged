-- VF 2026-12-22: checks an event's content.lua output (install, commit and revert modes) without a database.
-- Called from an event's tests/run.lua: dofile("../contracts/tests/sql_check.lua")(expect)
--   expect = {npc={first,count}, item={first,count}, spell={first,count}, title={first,count}, zones={...}, version=n}
return function(expect)
    local i=-1
    while arg[i-1] do i=i-1 end
    local lua=arg[i] or "luajit"   -- the interpreter is the lowest negative arg (luajit -e ... puts options between)
    local function run(mode)
        local f=assert(io.popen('"'..lua..'" content.lua '..(mode or "")..' 2>&1'))
        local out=f:read("*a")
        f:close()
        return out
    end
    local function within(kind,id)
        local r=expect[kind]
        assert(id>=r[1] and id<=r[1]+r[2]-1,kind.." id "..id.." outside its reserved block")
    end
    local install=run()
    assert(install:match("^START TRANSACTION;"),install:sub(1,200))
    assert(install:match("ROLLBACK;%s*$"),"rehearsal must end in ROLLBACK")
    assert(not install:find("hp_regen,",1,true) and install:find("hp_regen_rate",1,true),"npc_types column is hp_regen_rate")
    assert(not install:find("NULL",1,true),"no NULL values (spell text NULLs crash shared_memory)")
    local seen={npc={},item={},spell={},title={}}
    for line in install:gmatch("[^\n]+") do
        local id
        local v=line:match("^VALUES %((%d+),'[%w_]+','',65,")
        if v then within("npc",tonumber(v)) seen.npc[tonumber(v)]=true end
        local it=line:match("^INSERT INTO items %(.-%) VALUES %((.-)%);")
        if it then
            local cols=line:match("^INSERT INTO items %((.-)%)")
            local i=0
            for c in cols:gmatch("`?([%w_]+)`?") do
                i=i+1
                if c=="id" then
                    local n=0
                    for val in (it..","):gmatch("(.-),") do n=n+1 if n==i then id=tonumber(val) end end
                end
            end
            within("item",id) seen.item[id]=true
        end
        local sp=line:match("^INSERT INTO spells_new %(.-%) VALUES %((%d+),")
        if sp then
            within("spell",tonumber(sp)) seen.spell[tonumber(sp)]=true
            for _,c in ipairs({"player_1","teleport_zone","you_cast","other_casts","cast_on_you","cast_on_other","spell_fades"}) do
                assert(line:find(c,1,true),"spell "..sp.." misses text column "..c)
            end
        end
        local ts=line:match("^VALUES %(%-1,%-1,%-1,%-1,%-1,%-1,%-1,%-1,%-1,%-1,'','.-',(%d+)%);")
        if ts then within("title",tonumber(ts)) seen.title[tonumber(ts)]=true end
    end
    for kind,set in pairs(seen) do
        local n=0
        for _ in pairs(set) do n=n+1 end
        assert(n==expect[kind][2],kind..": "..n.." rows, expected "..expect[kind][2])
    end
    for _,z in ipairs(expect.zones) do
        assert(install:find("FROM zone WHERE short_name='"..z.."' AND version=0;",1,true),"zone "..z.." not cloned")
        assert(install:find("version="..expect.version..",",1,true))
    end
    local commit=run("--commit")
    assert(commit:match("COMMIT;%s*$") and commit:gsub("COMMIT;%s*$","")==install:gsub("ROLLBACK;%s*$",""),"--commit differs from the rehearsal")
    local revert=run("--revert")
    assert(revert:match("COMMIT;%s*$"))
    for kind,t in pairs({npc="npc_types WHERE id",item="items WHERE id",spell="spells_new WHERE id",title="titles WHERE title_set"}) do
        local r=expect[kind]
        assert(revert:find(string.format("DELETE FROM %s BETWEEN %d AND %d;",t,r[1],r[1]+r[2]-1),1,true),"revert misses "..kind)
    end
    for _,z in ipairs(expect.zones) do
        assert(revert:find("DELETE FROM zone WHERE short_name='"..z.."' AND version="..expect.version..";",1,true),"revert misses zone "..z)
    end
    return true
end
