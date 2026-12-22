local C=require("abyss_config")
local J=require("abyss_journal")
local S=require("silan_core")
local Q={}
function Q.valid(v) return type(v)=="number" and v>0 and v%1==0 end
function Q.point(p,n)
    if type(p)~="table" or #p~=n then return false end
    for i=1,n do if type(p[i])~="number" then return false end end
    return n~=5 or Q.valid(p[1])
end
function Q.eligible(c)
    if not C.enabled then return false end
    if c:Admin() >= 80 then return true end -- GMs test without the flag chain
    if c:GetLevel()<65 or c:GetBucket("nms_hailstone")~="1" or c:GetBucket("wither_ichor_passage_flag")~="1" then return false end
    return require("rift_core").get_deepest(c:CharacterID())>=500
end
function Q.has(c,k) return c:GetBucket("abyss_"..k)=="1" end
function Q.progress(c,k) return Q.has(c,k) and 1 or 0 end
function Q.next(c)
    if Q.has(c,"severed_thread_flag") then return "done" end
    if not Q.has(c,"accepted") then return "accepted" end
    for i=0,#J.rows do
        local k=J.rows[i][1]
        if not Q.has(c,k) then return k end
    end
end
function Q.sync(c,n)
    if Q.eligible(c) then J.sync(Q,c,n) end
end
function Q.mark(c,k)
    if not Q.has(c,k) then c:SetBucket("abyss_"..k,"1") end
end
function Q.hint(c)
    local key=Q.next(c)
    if key=="accepted" then return "Find Keeper Seli by the muffled bell." end
    for i=0,#J.rows do
        if J.rows[i][1]==key then return J.rows[i][6] end
    end
    return "The patrol is home. The ascent guide knows the way to the Witherings."
end
function Q.say(n,text) S.say(n,{line=text},"line") end
function Q.text(e) return (e.message or ""):lower():match("^%s*(.-)%s*$") end
function Q.hail(t) return t=="hail" or t:match("^hail[, ]") end
function Q.investigating(c) return Q.has(c,"ren") and not Q.has(c,"findings") end

local scenes={
    bell="Cloth winds tight around the clapper. From below, the bell rings. Look through the floor crack.",
    floor="You cover the lamp and lift your thumb. The light below slides sideways and stops under claw marks on the Resin Shelf.",
    stone="A crooked repair nail from the desert runs through the milestone. Even the buried end has a head. Wet resin sticks to your sleeve.",
    trail="Fresh tracks run up the wall and over the door. Gather your party at the blocked latch.",
    latch="A slab of resin comes loose. On the far side Ren lowers his spear an inch at a time.",
    scar="The Kami traces the turn of the rope. 'I held this root at the Cut. How did it grow a scar beneath the world?' Sap flows into a stone wall.",
    glass="You turn the lens. The hook of Rella's spilled ink sharpens on the doorstep of the resin house.",
    house="The Karavan traces a signal through the ink. 'Our own call. Someone built the receiving end inside a prison.' The line ends at the same wall as the root.",
    root="Fresh Sap beads on the upper side. The Kami lifts the root and the Karavan shutters the relay. No dispatch this time. Signal at the sheltered bend.",
    bend="A litter bearer sees your light and uncovers hers. Below you, shapes in patrol coats file into the empty arch. Pass the light at the shelf bend.",
    shelf="You hold the lamp low as the litter turns. Ren's light comes last. Check the evacuation exit above.",
    exit="Ren pulls the last bearer onto the ledge. The light under the floor goes out. Have Seli check the roll.",
    thread="You draw a loose thread from the return lens. The Kami closes living wood around the chain. Inspect the sealed gate.",
    relay="Seli reads the roll into the relay. Through the brass comes Guilan's voice. 'Ren? Say his name again, lass.'"
}
local function inspect(e,site,t)
    local c,n=e.other,e.self
    local k=Q.next(c)
    if site=="dispatch" and k=="spoken" then
        if t~="guilan. the road is open. send the next company through." then return Q.hint(c) end
        Q.mark(c,k)
        n:Emote("waits for your last word. Your voice comes back. 'Guilan. The road is open. Send the next company through.'")
        return "A chain draws tight. 'I am bound. I hear you still.' Ask the sealed gate [whose hand]."
    end
    if site=="gate" and k=="reveal" then
        if t~="whose hand" then return Q.hint(c) end
        n:Emote("shudders. The Kami lays a palm against the wood. 'His chains are taut. The voice is on OUR side.'")
        Q.say(n,"Zebuxoruk's. When the Triune drew the Loom tight, I caught the recoil and tore Silan loose. A little of his will came through with it. Enough to learn.")
        Q.say(n,"I let the Goo eat your road. I sent the brood after your wounded. Each time you showed me how to open a way through. Now send the next company.")
        Q.mark(c,k)
        return "The next traveler would start inside the prison. Turn the crossing back on the Hand. Check with Ren at the Last Watch first."
    end
    if not Q.hail(t) then return end
    if site=="gate" and k=="sealed" then
        Q.mark(c,k)
        return "The chain holds. No voice follows your breath. Report the sealed crossing to Seli."
    end
    if site=="latch" and k=="mason" then return require("abyss_fight").start(c,n,"mason") end
    if site=="brace" or site=="signal" or site=="anchor" or site=="chain" or (site=="lens" and k=="hand") then
        return require("abyss_fight").use(c,n,site)
    end
    if site=="lens" then site="thread" end
    local parallel=Q.investigating(c) and ((site=="glass" and Q.has(c,"karavan"))
        or (site=="house" and Q.has(c,"glass")))
    if scenes[site] and (site==k or parallel) and not Q.has(c,site) then
        Q.mark(c,site)
        if site=="relay" then
            n:Emote(scenes.relay)
            return "Guilan asks, 'What word did I send my Burning Spear?' Tell Seli [we still keep the gate]."
        end
        if site=="scar" or site=="house" or site=="latch" or site=="stone" or site=="floor" then
            return scenes[site].." "..Q.hint(c)
        end
        return scenes[site]
    end
    return Q.hint(c)
end
function Q.marker(e,site)
    local n,c=e.self,e.other
    if not Q.eligible(c) or c:IsDead() or not Q.valid(C.marker_range)
        or c:CalculateDistance(n:GetX(),n:GetY(),n:GetZ())>C.marker_range then return end
    local line=inspect(e,site,Q.text(e))
    if line then Q.say(n,line) end
    Q.sync(c,n)
end
return Q
