-- ============================================================================
-- FIXED POINT PYLON DEATH SAVE (encounters/rift_fixed_point.lua)
-- Deploy to: quests/global/encounters/rift_fixed_point.lua
--
-- Loaded by Rift_Pylon.lua (eq.load_encounter) the first time a Fixed Point pylon is used in a zone; it stays
-- loaded for that zone's life and does nothing for anyone the pylon didn't cover.
--
-- A player covered by the pylon (entity variable fixed_point_until in the future) who takes a killing blow does
-- not die: returning 1 from the player death event cancels it (Client::Death). They go back to where they stood
-- a few seconds earlier (fixed_point_trail, written each second by the pylon) at fixed_point_hp % HP. Once each:
-- the cover is used up.
-- ============================================================================

local ENCOUNTER = "rift_fixed_point"

local function on_death(e)
    local c = e.self
    if not c or not c.valid then return 0 end
    local untl = tonumber(c:GetEntityVariable("fixed_point_until") or "") or 0
    if untl < os.time() then return 0 end
    c:DeleteEntityVariable("fixed_point_until")

    local pct = tonumber(c:GetEntityVariable("fixed_point_hp") or "") or 50
    local trail = c:GetEntityVariable("fixed_point_trail") or ""
    c:DeleteEntityVariable("fixed_point_trail")
    local x, y, z, h = string.match(trail, "^([%-%d%.]+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)")

    local want = math.max(1, math.floor(c:GetMaxHP() * pct / 100))
    if want > c:GetHP() then c:HealDamage(want - math.max(0, c:GetHP())) end
    if x then c:GMMove(tonumber(x), tonumber(y), tonumber(z), tonumber(h)) end
    c:Message(15, "The Fixed Point holds: time snaps you back a few seconds, alive.")
    return 1
end

function event_encounter_load(e)
    eq.register_player_event(ENCOUNTER, Event.death, on_death)
end

function event_encounter_unload(e)
    eq.unregister_player_event(ENCOUNTER, Event.death)
end
