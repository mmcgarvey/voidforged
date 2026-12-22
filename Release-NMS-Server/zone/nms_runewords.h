#ifndef NMS_RUNEWORDS_H
#define NMS_RUNEWORDS_H

// Rune Words (The Severed Thread loot layer). An A rune counts something the wearer does, a B rune
// fires an effect each time the count fills. A word is an A + B pair bound into the same ring.
// Tuning lives in table nms_rune_words, switches in RuneWords:* rules. Off unless RuneWords:RuneEnabled.
// Design: Desktop "Rune Word augs design doc" (2026-12-12); ids in utils/scripts/rift/CUSTOM_REGISTRY.md.

#include "../common/types.h"
#include <string>

class Client;
class Corpse;
class Mob;
class NPC;
namespace EQ {
	class ItemInstance;
}

// Trigger numbers (nms_rune_words.trigger_type), same order as the design doc's A runes.
namespace RuneTrigger {
	enum : uint8 {
		None = 0,
		Wayfarer,     // steps walked
		Hexmark,      // detrimental spells landed on an enemy
		Wellspring,   // beneficial spells cast
		Lifebinder,   // heal spells landed on someone else (player, bot, merc or their pet)
		Brawler,      // combat abilities used on an enemy
		Provoker,     // taunts and hate spells
		Discipline,   // disciplines and activated AAs used
		Bladesong,    // melee hits landed
		Deadeye,      // archery or throwing hits landed
		Ravager,      // damage dealt
		Ironhide,     // damage taken
		Bloodied,     // times hit
		Deflector,    // attacks blocked, parried, riposted or dodged
		Desperation,  // dropping below RuneWords:LowHealthPct health (lockout per rune)
		Survivor,     // seconds in combat
		Stillness,    // seconds standing still in combat
		Hunter,       // kills that give experience
		Riftbound,    // kills inside a rift or Hold the Line instance
		Plunderer,    // NPC corpses looted
		Shadowstep,   // seconds sneaking, hidden or invisible
		Count
	};
}

void NmsRuneWordsProcess(Client *c);                 // Client::Process; throttles itself to once a second
void NmsRuneWordsOnClientDestroy(Client *c);
bool NmsRuneWordsSay(Client *c, const char *message); // true = "!runes" handled, swallow the message

void NmsRuneWordsOnDamage(Mob *attacker, Mob *victim, int64 damage, uint16 spell_id, int skill, bool damage_shield, bool buff_tic);
void NmsRuneWordsOnAvoid(Mob *attacker, Mob *victim, int64 damage);
void NmsRuneWordsOnCombatAbility(Client *c, Mob *target);
void NmsRuneWordsOnTaunt(Client *c, Mob *target);
// Phase 4: roll this zone's nms_rune_drops rows onto the NPC's loot just before its corpse is made.
// credit = the client credited with the kill (no client, a client below RuneMinStatus or runes off = nothing).
void NmsRuneWordsOnDeath(Client *credit, NPC *npc);
void NmsRuneWordsOnKill(Client *c, NPC *npc);
void NmsRuneWordsOnLoot(Client *c, Corpse *corpse);
void NmsRuneWordsOnSpellLanded(Mob *caster, Mob *target, uint16 spell_id);

// Runescribe: copy the ring, bind the no-trade twin of a loose rune into its matching socket and put the
// copy on the cursor; a rune already in that socket comes back as its bound copy (swap). False (nothing
// given) on any problem; the caller then returns the originals.
bool NmsRuneWordsBind(Client *c, const EQ::ItemInstance *ring, uint32 loose_rune_id);
// Runescribe: copy the ring without its runes and put it plus each bound rune on the cursor. Returns the
// runes given back, 0 when the ring holds none (nothing given), -1 on any problem (nothing given).
int NmsRuneWordsUnbind(Client *c, const EQ::ItemInstance *ring);

// One per synchronous SpellFinished: lets SpellOnTarget count a cast once, after resists, however many
// targets it hits. Nested casts (procs) push their own frame.
class NmsRuneWordsCastScope {
public:
	NmsRuneWordsCastScope(Mob *caster, uint16 spell_id, bool ability, bool isproc, bool from_casted_spell);
	~NmsRuneWordsCastScope();
	NmsRuneWordsCastScope(const NmsRuneWordsCastScope &) = delete;
	NmsRuneWordsCastScope &operator=(const NmsRuneWordsCastScope &) = delete;

	Mob                   *caster = nullptr;
	uint16                 spell_id = 0;
	bool                   ability = false;
	bool                   counted = false;
	bool                   healed_other = false;
	NmsRuneWordsCastScope *parent = nullptr;

private:
	bool pushed = false;
};

#endif
