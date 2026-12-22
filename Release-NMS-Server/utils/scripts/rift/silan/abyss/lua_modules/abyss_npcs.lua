local C=require("abyss_config")
local Q=require("abyss_core")
local F=require("abyss_fight")
local N={}
local function warning(c)
    -- Witherings stores the current side. The sole switch follows delivery.
    local a=c:GetBucket("wither_allegiance")
    if a=="kami" or a=="karavan_switched" then return "The root spoke through this crack. 'Trust no familiar voice.'" end
    if a=="karavan" or a=="kami_switched" then return "My receiver carried your warning. 'Trust no familiar voice.'" end
    return "The watch heard a warning. 'Trust no familiar voice.'"
end
local function seli(c,n,k,t)
    if k=="accepted" then
        Q.mark(c,k)
        Q.say(n,warning(c).." Listen. That's me calling them up. Now watch my mouth.")
        n:Emote("presses her lips together. From the nest her voice calls, 'All clear. Come through.'")
        return "I gave that order at dawn. They went through the arch and came out under it. Take a [patrol lamp]."
    end
    if t=="patrol lamp" and k~="done" then
        Q.mark(c,"lamp")
        return "Here. Keep your thumb over the wick until you're ready. "..Q.hint(c)
    end
    if k=="roll" and t=="check the roll" then
        n:Emote("touches each shoulder as she reads the names. She unties the bell. Below, her voice is still calling them home.")
        Q.mark(c,k)
        return "Ren says, 'Let it call. We're all here.' Take the desert recording to the Karavan envoy at the Binding Gate."
    end
    if k=="report" then
        Q.mark(c,k)
        return "The seal held? Then Guilan should hear who made it back. Hail the watch relay lever."
    end
    if k=="severed_thread_flag" and t=="we still keep the gate" then
        Q.say(n,"Guilan answers, 'Aye. And now we can shut it. Last Watch, close your end.'")
        n:Emote("lowers the lever. The lens goes dark.")
        Q.say(n,"Guilan whispers, 'Who answered me?' A stranger's voice comes through the dead relay. 'We kept our end open.'")
        n:Emote("watches the Karavan lift the lens from its housing. The reply came through Guilan's end. Outside, Ren rings the watch bell.")
        Q.mark(c,k) -- TODO(rune)
        return "Take the Severed Thread Flag. Whatever answered him, it knows where he stands."
    end
    return Q.hint(c)
end
local function talk(role,e)
    local n,c,t=e.self,e.other,Q.text(e)
    if not C.enabled then return "The watch is still assembling." end
    if role=="guide" then
        if t~="the witherings" then return warning(c).." I can take you up to [the Witherings]." end
        if not Q.point(C.witherings,5) then return "The ascent rope is still being secured." end
        c:MovePC(unpack(C.witherings))
        return "Keep your eyes on the rope."
    end
    if not Q.eligible(c) then return "Ask Listener Nao about the Ichor Passage." end
    local k=Q.next(c)
    if role=="binder" then
        if t~="bind" then return "Shall I [bind] you here at the Last Watch?" end
        if not Q.valid(C.zone_id) or not Q.point(C.bind,4) then return "The root is still unsettled." end
        c:SetBindPoint(C.zone_id,0,unpack(C.bind))
        return "The watch will keep a light for you."
    elseif role=="seli" then return seli(c,n,k,t)
    elseif role=="ren" and k=="ren" then
        Q.mark(c,k)
        return "Every marked exit brings us closer to a chain being pulled. Ask both envoys what they see on the Borrowed Road and the Glass Walk."
    elseif role=="ren" and k=="findings" then
        Q.mark(c,k)
        return "Both roads lead into the Triune's binding. Remember the litter bearers in the Heights? Give me a road nobody has written down. Find a live root here."
    elseif role=="watch_ren" and k=="clear" then
        Q.mark(c,k)
        return "The hollow is clear. If it wants an all-clear, give it one from the empty end. Ask the Kami at the gate to [brace the arch]."
    elseif role=="kami" and Q.investigating(c) and not Q.has(c,"scar") then
        Q.mark(c,"kami")
        return "Lift the rope scar. Feel where the crew turned the line around the far post."
    elseif role=="karavan" and Q.investigating(c) and not Q.has(c,"glass") then
        Q.mark(c,"karavan")
        return "Turn the relay lens toward that house. Look for Rella's ink."
    elseif role=="gate_karavan" and Q.has(c,"roll") and t=="play the dispatch" then
        if k=="dispatch" then Q.mark(c,k) end
        return "The desert spool turns. 'Guilan. The road is open. Send the next company through.' "..Q.hint(c)
    elseif role=="gate_kami" and k=="brace_ready" and t=="brace the arch" then
        Q.mark(c,k)
        return "I'll hold the root. Watch for it to lift. Ask the Karavan to [turn the lens]."
    elseif role=="gate_karavan" and k=="lens_ready" and t=="turn the lens" then
        Q.mark(c,k)
        return "The lens faces the empty hollow. Gather at the Kami envoy. Your leader can now say [turn the road]."
    elseif role=="gate_kami" and k=="hand" and t=="turn the road" then
        return F.start(c,n,"hand")
    elseif role=="survivor" then
        return Q.has(c,"roll") and "You could hear us all the way up here? We never called out." or "Keep your lamp low. The bearer ahead can see it."
    end
    return Q.hint(c)
end
function N.say(role,e)
    Q.say(e.self,talk(role,e))
    Q.sync(e.other,e.self)
end
function N.trade(e) require("items").return_items(e.self,e.other,e.trade) end
return N
