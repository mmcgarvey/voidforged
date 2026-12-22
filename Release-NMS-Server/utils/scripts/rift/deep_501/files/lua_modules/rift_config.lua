-- ============================================================================
-- GREATER RIFT SETTINGS (rift_config.lua)
-- Deploy to: lua_modules/rift_config.lua
--
-- Every server-specific value the rift scripts use, in one place. rift_core.lua, champion_affixes.lua
-- and Rift_Guardian.lua read this; edit here, then #reloadquest (open rift instances keep what they
-- loaded when they booted). Values below are this server's (NMS).
-- ============================================================================

return {
    -- Where players return when a rift ends (the rift portal), and where the rift NPCs stand
    hub = { zone_id = 459, x = 25.33, y = 78.03, z = 1.21, h = 241.75 },  -- The Void (thevoida), same spot as its map waypoint

    -- spawn2/doors/zone version that holds the rift copy of each zone (gen_rift_zones.py)
    instance_version = 1,

    time_limit     = 900,     -- seconds to kill the Guardian
    guardian_min_time = 300,  -- the Guardian always gets at least this long (clock topped up when it spawns)
    instance_grace = 180,     -- extra instance life so players can walk out after a fail
    max_tier       = 700,     -- hard cap; below it each player's own progression is the ceiling (500 -> 700, Severed Thread)
    -- Rifts past gate.tier need level gate.level AND character bucket gate.bucket = "1" (the Severed Thread Flag from
    -- the Abyss quest). User 2026-12-20. GMs (status 80+) pass. nil = no gate.
    expansion_gate = { tier = 500, level = 70, bucket = "abyss_severed_thread_flag" },
    announce_every = 25,      -- a new deepest clear at a multiple of this is announced to the whole server

    -- Character data bucket holding the deepest clear; tier gear vendor items are hidden until it reaches
    -- their unlock tier (merchantlist bucket_name / bucket_value, comparison 2 = >=)
    gear_unlock_bucket = "rift_deepest",

    -- Progress to a full rift (10000 = 100.00%) and what each kill is worth
    target_progress = 10000,
    progress        = { trash = 100, elite = 400 },                -- 1% / 4%
    progress_step   = 5,                                            -- announce every 5%
    pylon_at        = { 25, 50, 75 },                               -- % progress that spawns a pylon
    time_warnings   = { 720, 540, 360, 180, 60 },                   -- seconds left that get a warning

    -- Clear reward, paid in alternate currency: base + per_tier * tier, +speed_bonus% under speed_seconds
    reward = {
        currency_id   = 2,
        currency_name = "Chronal Shards",
        base          = 5,
        per_tier      = 2,
        speed_seconds = 600,
        speed_bonus   = 25,
        platinum_per_tier = 1000,  -- also paid on a clear: tier x this, to each player (no speed bonus)
        -- Chronal Fortune tribute: +pct_per_tier% shards per tribute tier (never platinum). The zone writes
        -- the character's active Chronal Tributes to the "chronal_tributes" bucket (zone/nms_chronal_tribute.cpp).
        fortune_tribute_id = 63,
        fortune_pct_per_tier = 5,
    },

    -- Rift NPC types (npc_types ids)
    npc = {
        controller = 1200000,     -- invisible, untargetable zone controller
        guardian   = 1200001,
        pylon      = 1200005,
        portal     = 1200009,
        vendor     = 1200010,     -- token vendor in the hub
        keeper     = 459000,      -- who opens rifts (here: Zebuxoruk; his script is quests/thevoida/459000.lua)
        melee      = 1200020,
        caster     = 1200021,
        disrupt    = 1200022,
        elite      = 1200023,
        defender   = 1200024,
    },

    -- Spell penetration: every rift NPC's spells are this much harder to resist (NPC special ability 43,
    -- Casting Resist Difficulty). The resist roll is 0-200 against resist + modifiers, so without this,
    -- players past ~200 resist shrug off everything. -(base + per_tier * tier), never past max.
    spell_penetration = { base = 500, per_tier = 5, max = 3000 },  -- 2026-12-05: T3-geared players have 1800-2000+ resist (was 400 / 2.8 / 1200)

    -- Melee penetration for every rift NPC, also from tier 1 (base + per_tier * tier, never past max):
    --   heroic_strikethrough: each point cancels 25 of the player's heroic DEX (riposte/parry/block) and
    --                         heroic AGI (dodge) from gear, i.e. 1% off each of those avoid rolls
    --   counter_avoid:        % cut to the player's whole riposte/parry/block/dodge chance (special ability 44)
    heroic_strikethrough = { base = 0, per_tier = 0.125, max = 62 },  -- +25% 2026-12-05 (was 0.1/50; 2026-11-30 was 0.05/25)
    counter_avoid        = { base = 0, per_tier = 0.125, max = 62 },  -- +25% 2026-12-05 (was 0.1/50; 2026-11-30 was 20)

    -- The mobs' own resists: a flat amount added per tier (AC still grows 3% per tier). Multiplying them
    -- made players' spells unlandable past ~tier 50; this adds +25 by tier 100, +100 at most (tier 400)
    resist_scaling       = { base = 0, per_tier = 0.25, max = 100 },

    -- Pylons (one picked at random per spawn). Existing spells only, so no client spell file change.
    --   nuke:   point-blank AoE cast by the activator, centred on them each pulse
    --   splash: applied to every group member each pulse (heal + cure)
    --   buff:   each group member casts it on themselves
    -- pulses/interval_ms: how many times it fires and how far apart; stops if the activator dies or leaves
    pylons = {
        { name = "Conduit Pylon",   kind = "nuke",   spell_id = 35779, pulses = 6, interval_ms = 3000,   -- Circle of Flame Rk. III: 5493 fire, radius 35
          emote = "surges with chronal fire, scorching every foe around them!" },
        { name = "Cleansing Pylon", kind = "splash", spell_id = 34412, pulses = 5, interval_ms = 6000,   -- Splash of Cleansing Rk. III: 2276 heal, cures poison/disease/curse
          emote = "washes over the group, mending wounds and purging afflictions!" },
        { name = "Shielding Pylon", kind = "buff",   spell_id = 38306,                                   -- Elemental Shield: absorbs 100% up to 40000, +2000 HP
          emote = "wraps the group in a shimmering elemental ward!" },
        { name = "Speed Pylon",     kind = "buff",   spell_id = 39243,                                   -- Expedited Delivery: +125 overhaste, +300 run, 25% faster casts
          emote = "accelerates time around the group to blinding speeds!" },
    },

    -- Tiers from_tier and up (Severed Thread, user 2026-12-22): only these pylons spawn there, the four above stay
    -- below. Same walk-in/hail activation. "Trash" = rift archetypes (not the Guardian or a Nemesis).
    pylons_deep = {
        from_tier = 501,
        { name = "Stopped Time Pylon", kind = "stopped_time",
          radius = 80, freeze_ms = 6000,    -- trash within radius of the pylon is stunned (stun immunity ignored)
          payback_pct = 20,                 -- then takes this % of the damage it took while frozen once more
          spell_id = 4026,                  -- Time warp: only names the payback in chat
          emote = "stops time around the pylon! Everything near it hangs frozen!" },
        { name = "Fixed Point Pylon", kind = "fixed_point",
          window_s = 60, lookback_s = 5,    -- for window_s, the first killing blow on each group member is undone:
          return_hp_pct = 50,               -- back where they stood lookback_s ago at this % HP (once each)
          emote = "fixes the group to this moment: the next killing blow will not take!" },
        { name = "Gravity Well Pylon", kind = "gravity_well",
          radius = 60, duration_ms = 15000, -- trash within radius is pulled to the pylon and snared ...
          snare_pct = 50, bonus_pct = 15,   -- ... and takes bonus_pct% more damage while within bonus_radius of it
          bonus_radius = 20,                -- (a Nemesis is snared and takes the bonus but is not moved)
          emote = "collapses into a gravity well, dragging every foe toward it!" },
        { name = "Mirror Shard Pylon", kind = "mirror_shard",
          spell_id = 4552,                  -- Doppelganger (1 copy; needs the stock pets row SwarmPetDG3)
          duration_ms = 25000, find_range = 100,  -- each member's copy attacks their target (or the nearest foe)
          hp_pct = 50,                      -- copy HP: this % of its player's max HP
          hit_pct = 25,                     -- copy max hit: this % of its target's max hit (so it scales with tier)
          emote = "splinters, and a mirror image steps out beside each of you!" },
        { name = "Anchor Ward Pylon", kind = "anchor_ward",
          spell_id = 38306,                 -- Elemental Shield: each member's rune (absorbs up to 40000, +2000 HP)
          radius = 80, quiet_ms = 20000,    -- champions within radius of the pylon lose all affix effects this long
          emote = "anchors the moment: the group is warded and nearby champions fall quiet!" },
    },

    -- Champion affixes on rift trash
    champion = {
        chance   = 15,            -- percent of rift trash that becomes a champion
        pulse_ms = 4000,
        spells   = {
            molten_pulse = 1659,  -- Scintillation: fire PBAoE, 342 dmg
            molten_death = 733,   -- Supernova: fire PBAoE, 854 dmg
            arcane_bolts = 1653,  -- Jyll's Static Pulse: magic PBAoE, 495 dmg
        },
        -- 2026-12-07 trim: Molten/Arcane killed ~1 in 5 rifts at 18-23k a hit every 4s; now every 2nd pulse (~8s)
        molten_every = 2,
        arcane_every = 2,
        -- 2026-12-07: Supernova (Molten death) bursts from an invisible ember this long after the kill
        molten_death_delay_ms = 4500,   -- 3000 -> 4500 2026-12-13 (HTL report: melee ate Supernova)
        burst_max = 2, burst_window = 2,  -- zone-wide: max Molten/Arcane pulses per window (seconds)
        -- 2026-12-07: lasting nimbus per affix so players can spot the dangerous ones
        affix_nimbus = {
            Molten = 460,   -- Nimbus of the Molten Pyrilen
            Storm  = 448,   -- Nimbus of the Storm Lord (chain lightning)
        },
        npc_ember = 1200025,      -- Rift_Ember: invisible, untargetable (copy of the rift controller)
        vortex   = {
            every_pulses  = 3,    -- pulls once every 3rd pulse (~12s)
            min_distance  = 30,   -- only players farther than this get pulled, never the one in melee
            land_distance = 10,   -- pulled players land this far in front of the champion
        },
        warded   = {
            every_pulses = 5,     -- a new ward every 5th pulse (~20s), replacing any ward left
            absorb_pct   = 10,    -- each ward absorbs this percent of the champion's max HP
            off_from_tier = 0,    -- never rolled at this tier and up: 0 = Warded is off everywhere (user 2026-12-12; was 400)
        },
        summoner = {
            every_pulses = 5,     -- calls adds every 5th pulse (~20s)
            adds         = 2,     -- per call
            max_alive    = 4,     -- no new call while this many of its adds are still up
        },
        splitter = {
            at_pct = 50,          -- splits into two at this HP percent, sharing what is left
        },
        thorns   = {
            return_pct  = 10,     -- each melee hit on it deals this percent of the hit back to the attacker
            max_hp_pct  = 3,      -- capped per hit at this percent of the attacker's max HP
            spell       = 12720,  -- Thorns: only names the damage in chat
        },
        reflective = {
            chance      = 25,     -- percent of direct spell hits (not DoT ticks) it turns back on the caster
            max_hp_pct  = 15,     -- a reflected hit is capped at this percent of the caster's max HP
        },
        juggernaut = {
            hp_mult     = 1.25,   -- extra HP on top of the champion bonus
        },                        -- and immune to stun, snare, slow, mez, charm and fear
        blinker  = {
            every_pulses = 4,     -- teleports to the farthest player on its hate list every 4th pulse (~16s)
            min_distance = 30,    -- only if that player is farther than this
        },
        nullifier = {
            every_pulses = 4,     -- suppresses one beneficial buff on a random player on its hate list (~16s)
        },
        vampiric = {
            heal_pct    = 30,     -- heals itself for this percent of the damage it deals
            max_hp_pct  = 2,      -- capped per hit at this percent of its own max HP
        },
        phasing  = {
            every_pulses = 4,     -- fades every 4th pulse (~16s): a warning emote, then immune to damage
            warn_ms      = 2000,  -- time between the warning and the phase
            phase_ms     = 3000,  -- how long it is immune
        },
        enraged  = {
            at_pct       = 30,    -- enrages at this HP percent
            damage_mult  = 1.5,   -- min and max hit times this
            delay_mult   = 0.7,   -- attack delay times this (faster attacks)
        },
        storm    = {
            every_pulses = 3,     -- chain lightning every 3rd pulse (~12s)
            warn_ms      = 2500,  -- time between the warning emote and the strike
            damage_mult  = 2,     -- the first hit is this times its own max melee hit
            jumps        = 4,     -- extra players or pets it jumps to
            jump_range   = 40,
            falloff_pct  = 80,    -- each jump hits for this percent of the last
            spell        = 1045,  -- Chain Lightning: only names the damage in chat
        },
        per_tiers = 100,          -- one more affix every 100 tiers: 1-99 one, 100-199 two, 200-299 three
        max_count = 6,            -- never more than this (2026-12-22: what tier 500 gives; 600/700 would give 7/8).
                                  -- Hold the Line (3-4) and the Guardian (3) keep their own lower caps

        -- Tiers 501-700 (Severed Thread, user 2026-12-22): champions in a real rift at from_tier and up roll from
        -- this pool instead of the 15 above. Hold the Line and raid portals never do (no gr_tier bucket there).
        -- Nemesis takes it too at these tiers (nemesis_config.deep_exclude). Set deep = nil to switch it all off.
        deep = {
            from_tier   = 501,
            affix_pool  = { "Rewind", "Twinned", "Riftwake", "Stasis", "Quickening", "Riftmark", "Withering", "Chronodrag",
                            "Molten", "Storm", "Vortex", "Juggernaut" },
            guardian_exclude = { Twinned = true, Riftwake = true },  -- on top of guardian.affix_exclude
        },
        -- The eight new affixes (champion_affixes_deep.lua). Pulses are pulse_ms (4 s) apart.
        deep_affixes = {
            rewind     = {                -- under trigger_pct HP it casts; a finished cast puts its HP back
                trigger_pct = 50, lookback_pulses = 2,   -- to what it had 2 pulses (~8 s) ago
                cast_ms = 3000, recast_pulses = 8, max_uses = 2,   -- ~32 s between casts, twice per mob
                spell = 3844,             -- Chronoburn: harmless self buff, only gives the cast bar (stun/silence stop it)
            },
            twinned    = {                -- ties itself to the nearest rift mob; one dies and the other still stands
                pair_range = 60,          -- window_ms later = the dead one comes back at return_hp_pct (once)
                window_ms = 10000, return_hp_pct = 50,
            },
            riftwake   = {                -- drops a tear (Rift_Ember, tear mode) at its feet
                every_pulses = 2, max_tears = 3, lifetime_ms = 20000, tick_ms = 2000, radius = 8,
                damage_mult = 0.5,        -- each tick: this times the champion's max melee hit ...
                max_hp_pct  = 8,          -- ... never more than this % of the player's max HP
                spell = 4026,             -- Time warp: only names the damage in chat
                nimbus = 460,             -- shows where the tear is (Nimbus of the Molten Pyrilen); 0 = none
            },
            stasis     = {                -- a cast; finished = every player within radius stunned stun_ms
                every_pulses = 5, cast_ms = 2500, radius = 25, stun_ms = 4000,
                spell = 3846,             -- Chrononostrum: harmless self buff, only gives the cast bar
            },
            quickening = {                -- every 2nd pulse in combat: +dmg_pct% damage, +speed_pct% attack speed
                every_pulses = 2, dmg_pct = 6, speed_pct = 4, max_stacks = 10,   -- back to normal out of combat
            },
            riftmark   = {                -- marks a player; warn_ms later a burst hits every player within radius of them
                every_pulses = 4, warn_ms = 5000, radius = 15,
                damage_mult = 1.5,        -- times its max melee hit (same 15%-of-max-HP-per-second cap as Storm)
                spell = 4026,             -- only names the damage in chat
            },
            withering  = {                -- players within radius: heals on them land weaker (SPA 120)
                every_pulses = 1, radius = 30, ticks = 2,
                spell = 11303,            -- Hand of Decay: -25% healing received (no stock -30% exists; a custom spell
                                          -- needs a client spell file patch)
            },
            chronodrag = {                -- each hit adds a stack of attack slow on that player (one per min_gap_s)
                ladder = { 7190, 7191, 7192, 2948, 3840 },  -- Tide of Sloth I-III, Vas Ren Slow, Paralyzing Neurotoxin:
                                                             -- 10/15/20/25/30% slower attacks at 1-5 stacks
                min_gap_s = 1, reset_s = 12, ticks = 2,      -- stacks fall off 12 s after the last; debuff 2 ticks
            },
        },
    },

    -- Extra HP over the top tiers (2026-12-10, too easy: tier 401-500 solo clears in 5 min, Guardian in 9 s).
    -- Multiplies the normal tier HP: 1.0 at from_tier, rising evenly to max_mult at to_tier and above.
    high_tier_hp = {
        trash    = { from_tier = 300, to_tier = 500, max_mult = 1.4 },  -- 1.8 -> 1.4 (increase halved 2026-12-12)
        guardian = { from_tier = 200, to_tier = 450, max_mult = 2.5 },  -- 8.0 -> 4.5 -> 2.5 (2026-12-12: less HP, more bite)
    },
    -- Extra damage (melee and spells) for high-tier Guardians, same ramp shape (2026-12-12)
    high_tier_dmg = {
        guardian = { from_tier = 200, to_tier = 450, max_mult = 1.3 },
    },

    -- Rift Guardian (boss)
    guardian = {
        enrage_ms       = 180000, -- 2 -> 3 min 2026-12-11 (fights now last about a minute)
        pulse_ms        = 8000,
        energy_wave_ms  = 12000,  -- mechanic 1's pulse (8 -> 12 s 2026-12-11)
        affix_count     = 3,      -- at most this many champion affixes (6 at tier 500 -> 2 on 12-11 -> 3 on 12-12)
        hate_wipe_every = 3,      -- the phase-shift mechanic wipes hate every Nth pulse
        affix_chance    = 50,     -- percent of Guardians that also roll a champion affix (no extra HP)
        affix_exclude   = { Splitter = true, Warded = true, Nullifier = true, Reflective = true },  -- a split Guardian would end the rift on the copy's death;
                                  -- Warded out 2026-12-11: with high-tier Guardian HP x8 its 10% ward (~10M) could not be broken
        -- mechanic 4, burns feed the boss: each discipline or activated AA buff fired by a player it is
        -- fighting gives it a damage stack; each stack fades on its own after stack_ms
        burn            = {
            scan_ms     = 2000,   -- how often the boss checks for new burns
            range       = 200,    -- players on its hate list within this range feed it
            stack_pct   = 8,      -- extra melee damage per stack, percent of its damage at the time
            max_stacks  = 5,      -- 10 -> 5 2026-12-11
            stack_ms    = 15000,  -- 30 -> 15 s 2026-12-11
        },
        spells          = {
            enrage      = 3761,   -- Blind Rage: self, +65% haste, +250 ATK, -600 AC
            energy_wave = 3473,   -- Catastrophe: magic PBAoE, 850 dmg
        },
    },

    -- Defender archetype: heals hurt allies and /shields them (the real shield ability: the ally takes
    -- shield_mitigation% less melee damage and the Defender takes the rest of that cut itself)
    defender = {
        heal_ms           = 8000,   -- how often it looks for an ally to heal while fighting
        heal_below        = 70,     -- allies (or itself) under this % HP get healed, the most hurt first
        heal_pct          = 15,     -- heal size, % of the target's max HP (so it scales with tier)
        heal_range        = 60,
        heal_spell        = 9,      -- Superior Healing: the cast bar and particles; stun or kill it to stop the heal
        heal_cast_ms      = 3000,
        shield_ms         = 20000,  -- how often it shields an ally
        shield_range      = 40,     -- shield starts within this range and breaks past it
        shield_duration   = 12000,
        shield_mitigation = 50,     -- % less melee damage the shielded ally takes
        shielder_mitigation = 50,   -- % of that redirected damage the Defender shrugs off
    },

    -- Event zones (by short name): season = the only dates (month-day, Central server clock, can wrap the
    -- new year) it can be picked for a new rift; reward_mult = shards and platinum multiplier for clears there;
    -- weight = how many times it counts in the random zone pick (default 1)
    zone_events = {
        vfyule = { season = { from = "12-01", to = "01-05" }, reward_mult = 3, weight = 10 },
    },
}
