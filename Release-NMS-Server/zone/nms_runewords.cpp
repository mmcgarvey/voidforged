#include "../common/global_define.h"
#include "nms_runewords.h"

#include "../common/data_bucket.h"
#include "../common/emu_constants.h"
#include "../common/eq_constants.h"
#include "../common/eqemu_logsys.h"
#include "../common/item_data.h"
#include "../common/item_instance.h"
#include "../common/rulesys.h"
#include "../common/spdat.h"
#include "../common/strings.h"
#include "../common/timer.h"
#include "client.h"
#include "corpse.h"
#include "npc.h"
#include "zone.h"
#include "zonedb.h"

#include <fmt/format.h>
#include <algorithm>
#include <array>
#include <cctype>
#include <cmath>
#include <ctime>
#include <memory>
#include <unordered_map>
#include <unordered_set>
#include <vector>

extern ZoneDatabase database;
extern ZoneDatabase content_db;
extern Zone        *zone;

namespace {

constexpr int RUNE_COUNT      = 40;  // 1-20 A runes, 21-40 B runes
constexpr int ITEMS_PER_RUNE  = 4;   // Lesser loose, Lesser bound, Greater loose, Greater bound
constexpr int RING_SLOT_BITS  = (1 << 15) | (1 << 16);

enum : uint8 { TargetSelf = 0, TargetEnemy = 1 };
enum : uint8 { EffectSpell = 0, EffectSwarm = 1 };

// One row of nms_rune_words. For A runes lesser/greater are thresholds and *_extra a lockout in seconds
// (Desperation). For B runes lesser/greater are spell ids (effect 0) or npc_types ids (effect 1, swarm
// pet) and *_extra the swarm pet's seconds.
struct RuneRow {
	bool        valid = false;
	std::string name;
	uint8       trigger = RuneTrigger::None;
	int64       value[2] = {0, 0};
	int64       extra[2] = {0, 0};
	uint8       target = TargetSelf;
	uint8       effect = EffectSpell;
	int         cooldown = 0;
};

// nms_rune_drops (phase 4): which NPCs in which zone give runes. Matched by clean name, because the zone
// spawn generators renumber their NPCs. first_kill = once per character, straight to that character.
struct DropRow {
	std::string           name;
	double                chance = 0;
	std::vector<uint32>   items;
	bool                  first_kill = false;
};

struct Table {
	bool                         loaded = false;
	std::array<RuneRow, RUNE_COUNT + 1> rows;
	std::unordered_set<uint16>   effect_spells;  // damage from these never counts towards a trigger
	std::vector<DropRow>         drops;          // this zone's rows of nms_rune_drops
};

Table g_table;

struct Word {
	int16       slot = 0;
	std::string label;
	uint8       a = 0, b = 0;    // rune indexes 1-20 / 21-40
	uint8       aq = 1, bq = 1;  // 1 Lesser, 2 Greater
	uint8       trigger = RuneTrigger::None;
	double      threshold = 1;
	double      count = 0;
	int64       lockout = 0;
	time_t      lock_until = 0;
	time_t      charged_at = 0;  // 0 = no fire waiting
	std::string key;             // "<a>_<b>", cooldown key
};

struct State {
	Timer                      tick{1000};
	bool                       has_last = false;
	float                      last[3] = {0, 0, 0};
	std::string                signature = "-";
	std::vector<Word>          words;
	std::vector<std::string>   dark;   // "!runes" lines for words switched off by a duplicate rune
	std::unordered_map<std::string, time_t> ready;  // cooldown end per word key
	std::unordered_set<uint16> looted;
	bool                       firing = false;
};

std::unordered_map<const Client *, State> g_states;
thread_local NmsRuneWordsCastScope *g_cast = nullptr;

std::string g_excluded_rule = "\x01";
std::vector<std::pair<uint32, uint32>> g_excluded;

time_t Now() { return std::time(nullptr); }

bool RunesOn() { return RuleB(RuneWords, RuneEnabled); }

void LoadTable()
{
	if (g_table.loaded) {
		return;
	}
	g_table = Table{};
	g_table.loaded = true;

	auto results = content_db.QueryDatabase(
		"SELECT rune_index, name, trigger_type, lesser, greater, lesser_extra, greater_extra, target, effect, "
		"cooldown_seconds FROM nms_rune_words WHERE enabled = 1"
	);
	if (!results.Success()) {
		LogError("NmsRuneWords: nms_rune_words could not be read; rune words stay idle in this zone");
		return;
	}

	for (auto row : results) {
		const int idx = Strings::ToInt(row[0]);
		if (idx < 1 || idx > RUNE_COUNT) {
			continue;
		}
		auto &r = g_table.rows[idx];
		r.valid    = true;
		r.name     = row[1] ? row[1] : "";
		r.trigger  = static_cast<uint8>(Strings::ToInt(row[2]));
		r.value[0] = Strings::ToBigInt(row[3]);
		r.value[1] = Strings::ToBigInt(row[4]);
		r.extra[0] = Strings::ToBigInt(row[5]);
		r.extra[1] = Strings::ToBigInt(row[6]);
		r.target   = static_cast<uint8>(Strings::ToInt(row[7]));
		r.effect   = static_cast<uint8>(Strings::ToInt(row[8]));
		r.cooldown = Strings::ToInt(row[9]);

		if (idx <= 20 && (r.trigger == RuneTrigger::None || r.trigger >= RuneTrigger::Count)) {
			r.valid = false;
		}
		if (idx > 20 && r.effect == EffectSpell) {
			for (auto v : r.value) {
				if (IsValidSpell(static_cast<uint16>(v))) {
					g_table.effect_spells.insert(static_cast<uint16>(v));
				}
			}
		}
	}
	LogInfo("NmsRuneWords: loaded [{}] rune rows", results.RowCount());

	if (!zone) {
		return;
	}
	auto drops = content_db.QueryDatabase(fmt::format(
		"SELECT npc_name, chance, items, first_kill FROM nms_rune_drops WHERE zone = '{}' AND enabled = 1",
		Strings::Escape(zone->GetShortName())
	));
	if (!drops.Success()) {
		return;  // no table yet: no rune drops
	}
	for (auto row : drops) {
		DropRow d;
		d.name       = row[0] ? row[0] : "";
		d.chance     = Strings::ToFloat(row[1] ? row[1] : "0");
		d.first_kill = Strings::ToInt(row[3]) != 0;
		for (const auto &id : Strings::Split(row[2] ? row[2] : "", ',')) {
			const uint32 v = Strings::ToUnsignedInt(id);
			if (v && database.GetItem(v)) {
				d.items.push_back(v);
			}
		}
		if (!d.name.empty() && !d.items.empty()) {
			g_table.drops.push_back(std::move(d));
		}
	}
	LogInfo("NmsRuneWords: loaded [{}] rune drop rows for [{}]", g_table.drops.size(), zone->GetShortName());
}

bool DropsFor(Client *c)
{
	return RunesOn() && c && c->Admin() >= RuleI(RuneWords, RuneMinStatus);
}

uint32 Pick(const DropRow &d)
{
	return d.items[zone->random.Int(0, static_cast<int>(d.items.size()) - 1)];
}

bool Excluded(uint32 npc_type_id)
{
	const std::string rule = RuleS(RuneWords, RuneExcludedNPCs);
	if (rule != g_excluded_rule) {
		g_excluded_rule = rule;
		g_excluded.clear();
		for (auto part : Strings::Split(rule, ',')) {
			const auto range = Strings::Split(Strings::Trim(part), '-');
			if (range.empty() || range[0].empty()) {
				continue;
			}
			const uint32 lo = Strings::ToUnsignedInt(range[0]);
			const uint32 hi = range.size() > 1 ? Strings::ToUnsignedInt(range[1]) : lo;
			g_excluded.emplace_back(lo, hi);
		}
	}
	for (const auto &r : g_excluded) {
		if (npc_type_id >= r.first && npc_type_id <= r.second) {
			return true;
		}
	}
	return false;
}

bool PlayerSide(Mob *m)
{
	if (!m) {
		return false;
	}
	if (m->IsOfClientBotMerc()) {
		return true;
	}
	Mob *owner = m->GetOwner();
	return owner && owner->IsOfClientBotMerc();
}

// An NPC that is really fighting this character: not a player-side pet, not gray, not excluded, alive,
// and with the character on its hate list. Stops dummies and gray mobs from feeding runes.
bool Enemy(Client *c, Mob *m)
{
	if (!c || !m || !m->IsNPC() || m->IsCorpse() || m->GetHP() <= 0 || PlayerSide(m)) {
		return false;
	}
	if (Excluded(m->CastToNPC()->GetNPCTypeID())) {
		return false;
	}
	if (c->GetLevelCon(m->GetLevel()) == ConsiderColor::Gray) {
		return false;
	}
	return m->CheckAggro(c);
}

State *Active(Client *c)
{
	if (!c) {
		return nullptr;
	}
	auto it = g_states.find(c);
	if (it == g_states.end() || it->second.words.empty()) {
		return nullptr;
	}
	return &it->second;
}

// Item ids: FirstItemID + (rune - 1) * 4 + (quality - 1) * 2 + bound
bool Decode(uint32 item_id, bool bound, uint8 &rune, uint8 &quality)
{
	const int64 d = static_cast<int64>(item_id) - RuleI(RuneWords, RuneFirstItemID);
	if (item_id == 0 || d < 0 || d >= RUNE_COUNT * ITEMS_PER_RUNE || (d % 2) != (bound ? 1 : 0)) {
		return false;
	}
	rune    = static_cast<uint8>(d / ITEMS_PER_RUNE + 1);
	quality = static_cast<uint8>((d / 2) % 2 + 1);
	return true;
}

std::string WordName(const Word &w)
{
	return fmt::format("{}'s {}", g_table.rows[w.a].name, g_table.rows[w.b].name);
}

std::string CooldownBucket(const std::string &key) { return fmt::format("rw_cd_{}", key); }

void Tell(Client *c, const std::string &msg)
{
	c->Message(Chat::Yellow, fmt::format("[Runes] {}", msg).c_str());
}

std::string RingSignature(Client *c)
{
	std::string sig;
	for (int16 slot : {EQ::invslot::slotFinger1, EQ::invslot::slotFinger2}) {
		const auto *inst = c->GetInv().GetItem(slot);
		sig += fmt::format("{}:", inst ? inst->GetID() : 0);
		if (inst) {
			for (int s = EQ::invaug::SOCKET_BEGIN; s <= EQ::invaug::SOCKET_END; ++s) {
				sig += fmt::format("{},", inst->GetAugmentItemID(s));
			}
		}
		sig += "|";
	}
	return sig;
}

void Rebuild(Client *c, State &s)
{
	LoadTable();

	std::vector<Word> old;
	old.swap(s.words);
	s.dark.clear();

	const int type_a = RuleI(RuneWords, RuneAugTypeA);
	const int type_b = RuleI(RuneWords, RuneAugTypeB);
	std::unordered_map<uint8, std::string> used;  // rune index -> ring it is active in

	const std::pair<int16, const char *> rings[] = {
		{EQ::invslot::slotFinger1, "left ring"},
		{EQ::invslot::slotFinger2, "right ring"},
	};

	for (const auto &ring : rings) {
		const auto *inst = c->GetInv().GetItem(ring.first);
		if (!inst || !inst->GetItem()) {
			continue;
		}
		uint32 a_id = 0, b_id = 0;
		for (int s_ = EQ::invaug::SOCKET_BEGIN; s_ <= EQ::invaug::SOCKET_END; ++s_) {
			const int t = inst->GetItem()->AugSlotType[s_];
			if (t == type_a && !a_id) {
				a_id = inst->GetAugmentItemID(s_);
			} else if (t == type_b && !b_id) {
				b_id = inst->GetAugmentItemID(s_);
			}
		}

		Word w;
		if (!Decode(a_id, true, w.a, w.aq) || !Decode(b_id, true, w.b, w.bq) || w.a > 20 || w.b <= 20) {
			continue;
		}
		const auto &ra = g_table.rows[w.a];
		const auto &rb = g_table.rows[w.b];
		if (!ra.valid || !rb.valid) {
			continue;
		}

		// Lore equipped: the first ring's copy of a rune wins; a word holding a later copy stays dark.
		const uint8 dupe = used.count(w.a) ? w.a : (used.count(w.b) ? w.b : 0);
		if (dupe) {
			const std::string why = fmt::format("{} is already active in your {}", g_table.rows[dupe].name, used[dupe]);
			Tell(c, why + ".");
			s.dark.push_back(fmt::format("{}: {} (off: {})", ring.second, WordName(w), why));
			continue;
		}
		used[w.a] = ring.second;
		used[w.b] = ring.second;

		w.slot      = ring.first;
		w.label     = ring.second;
		w.trigger   = ra.trigger;
		w.threshold = std::max<double>(1, static_cast<double>(ra.value[w.aq - 1]));
		w.lockout   = ra.extra[w.aq - 1];
		w.key       = fmt::format("{}_{}", w.a, w.b);

		bool kept = false;
		for (const auto &o : old) {
			if (o.slot == w.slot && o.key == w.key && o.aq == w.aq && o.bq == w.bq) {
				s.words.push_back(o);
				kept = true;
				break;
			}
		}
		if (!kept) {
			if (!s.ready.count(w.key)) {
				s.ready[w.key] = static_cast<time_t>(Strings::ToBigInt(c->GetBucket(CooldownBucket(w.key))));
			}
			Tell(c, fmt::format("{} is active in your {}.", WordName(w), w.label));
			s.words.push_back(w);
		}
	}
}

void Count(Client *c, uint8 trigger, double amount)
{
	State *s = Active(c);
	if (!s || s->firing || amount <= 0) {
		return;
	}
	const time_t now = Now();
	for (auto &w : s->words) {
		if (w.trigger != trigger) {
			continue;
		}
		if (w.lockout > 0) {
			if (now < w.lock_until) {
				continue;
			}
			w.lock_until = now + w.lockout;
		}
		w.count += amount;
		if (w.count >= w.threshold) {
			w.count = std::fmod(w.count, w.threshold);
			if (!w.charged_at) {
				w.charged_at = now;  // one fire waits at most; extra fills are lost
			}
		}
	}
}

void Fire(Client *c, State &s, Word &w, Mob *enemy)
{
	const auto &rb = g_table.rows[w.b];
	const int64 value = rb.value[w.bq - 1];
	Mob *target = rb.target == TargetEnemy ? enemy : c;
	if (!target) {
		return;
	}

	s.firing = true;
	if (rb.effect == EffectSwarm) {
		const int64 seconds = rb.extra[w.bq - 1] > 0 ? rb.extra[w.bq - 1] : 30;
		if (value > 0 && enemy) {
			c->TypesTemporaryPets(static_cast<uint32>(value), enemy, nullptr, static_cast<uint32>(seconds), true, true);
		}
	} else if (IsValidSpell(static_cast<uint16>(value))) {
		// isproc = true: no cast time, no mana, and the rune's own spell never counts as a cast.
		c->SpellFinished(static_cast<uint16>(value), target, EQ::spells::CastingSlot::Item, 0, 0xFFFFFFFF, 0, true);
	}
	s.firing = false;

	if (RuleB(RuneWords, RuneDebug)) {
		Tell(c, fmt::format("{} fired.", WordName(w)));
	}
}

void Flush(Client *c, State &s, Mob *enemy)
{
	const time_t now = Now();
	for (auto &w : s.words) {
		if (!w.charged_at || now < s.ready[w.key]) {
			continue;
		}
		const auto &rb = g_table.rows[w.b];
		if (rb.target == TargetEnemy && !enemy) {
			const time_t since = std::max(w.charged_at, s.ready[w.key]);
			if (now - since >= RuleI(RuneWords, RuneHeldFireSeconds)) {
				w.charged_at = 0;
			}
			continue;
		}

		const int cd = rb.cooldown > 0 ? rb.cooldown : RuleI(RuneWords, RuneCooldownSeconds);
		s.ready[w.key] = now + cd;
		w.charged_at = 0;
		c->SetBucket(CooldownBucket(w.key), std::to_string(s.ready[w.key]), fmt::format("{}s", cd));
		Fire(c, s, w, enemy);
	}
}

} // namespace

void NmsRuneWordsProcess(Client *c)
{
	if (!c) {
		return;
	}
	if (!RunesOn()) {
		if (!g_states.empty()) {
			g_states.clear();
		}
		return;
	}

	auto &s = g_states[c];
	if (!s.tick.Check()) {
		return;
	}

	if (c->Admin() < RuleI(RuneWords, RuneMinStatus)) {
		s.words.clear();
		s.signature = "-";
		return;
	}

	const std::string sig = RingSignature(c);
	if (sig != s.signature) {
		s.signature = sig;
		Rebuild(c, s);
	}

	const float p[3] = {c->GetX(), c->GetY(), c->GetZ()};
	float moved = 0;
	if (s.has_last) {
		moved = std::sqrt(
			(p[0] - s.last[0]) * (p[0] - s.last[0]) +
			(p[1] - s.last[1]) * (p[1] - s.last[1]) +
			(p[2] - s.last[2]) * (p[2] - s.last[2])
		);
	}
	const bool had_last = s.has_last;
	std::copy(p, p + 3, s.last);
	s.has_last = true;

	if (s.words.empty() || c->IsDead() || c->GetHP() <= 0) {
		return;
	}

	if (had_last && moved <= RuleR(RuneWords, RuneMaxJumpUnits)) {
		Count(c, RuneTrigger::Wayfarer, moved / std::max(0.1f, static_cast<float>(RuleR(RuneWords, RuneUnitsPerStep))));
	}

	Mob *enemy = c->GetTarget();
	if (!Enemy(c, enemy)) {
		enemy = nullptr;
	}
	if (enemy) {
		Count(c, RuneTrigger::Survivor, 1);
		if (moved < 0.1f) {
			Count(c, RuneTrigger::Stillness, 1);
		}
	}
	if (c->sneaking || c->hidden || c->improved_hidden || c->invisible || c->invisible_undead || c->invisible_animals) {
		Count(c, RuneTrigger::Shadowstep, 1);
	}

	Flush(c, s, enemy);
}

void NmsRuneWordsOnClientDestroy(Client *c)
{
	g_states.erase(c);
}

bool NmsRuneWordsSay(Client *c, const char *message)
{
	if (!c || !message || !RunesOn()) {
		return false;
	}
	std::string msg = message;
	msg = Strings::ToLower(Strings::Trim(msg));
	if (msg != "!runes" && msg != "!runes reload" && msg != "!runes charge" && msg.rfind("!runes kit", 0) != 0) {
		return false;
	}

	// GM test kit (status 80+, user 2026-12-21): fill every active word now / hand out a zone's runes.
	if (msg == "!runes charge") {
		if (c->Admin() < AccountStatus::QuestTroupe) {
			return false;
		}
		State *s = Active(c);
		if (!s) {
			Tell(c, "No complete rune words in your rings.");
			return true;
		}
		const time_t now = Now();
		for (auto &w : s->words) {
			w.count      = 0;
			w.charged_at = now;
			s->ready[w.key] = 0;
			c->DeleteBucket(CooldownBucket(w.key));
		}
		Tell(c, fmt::format("Charged {} rune word{}; they fire on the next tick (enemy effects need an enemy target).",
			s->words.size(), s->words.size() == 1 ? "" : "s"));
		return true;
	}
	if (msg.rfind("!runes kit", 0) == 0) {
		if (c->Admin() < AccountStatus::QuestTroupe) {
			return false;
		}
		const auto parts = Strings::Split(msg, ' ');
		const std::string key     = parts.size() > 2 ? parts[2] : "";
		const std::string quality = parts.size() > 3 ? parts[3] : "lesser";
		const bool key_ok = !key.empty() && std::all_of(key.begin(), key.end(), [](char ch) { return std::isalnum(static_cast<unsigned char>(ch)); });
		if (!key_ok || (quality != "lesser" && quality != "greater")) {
			Tell(c, "Usage: !runes kit <silan|desert|verdant|wither|abyss> [lesser|greater]: that zone's 8 loose runes.");
			return true;
		}
		auto results = content_db.QueryDatabase(fmt::format(
			"SELECT items FROM nms_rune_drops WHERE note = '{} {}' LIMIT 1", key, quality
		));
		if (!results.Success() || results.RowCount() == 0) {
			Tell(c, fmt::format("No {} {} runes in nms_rune_drops.", key, quality));
			return true;
		}
		auto row = results.begin();
		int given = 0;
		for (const auto &id : Strings::Split(row[0] ? row[0] : "", ',')) {
			const uint32 v = Strings::ToUnsignedInt(id);
			if (v && database.GetItem(v) && c->SummonItem(v)) {
				++given;
			}
		}
		Tell(c, fmt::format("Gave {} {} {} runes.", given, key, quality));
		return true;
	}

	if (msg == "!runes reload") {
		if (c->Admin() < AccountStatus::QuestTroupe) {
			return false;
		}
		g_table.loaded = false;
		LoadTable();
		for (auto &it : g_states) {
			it.second.signature = "-";  // rebuild every wearer on their next tick
		}
		Tell(c, "Rune table reloaded for this zone.");
		return true;
	}

	if (c->Admin() < RuleI(RuneWords, RuneMinStatus)) {
		return false;
	}

	State *s = Active(c);
	if (!s) {
		Tell(c, "No complete rune words in your rings.");
		return true;
	}
	const time_t now = Now();
	for (const auto &w : s->words) {
		const time_t ready = s->ready[w.key];
		Tell(c, fmt::format(
			"{}: {} | {:.0f} / {:.0f}{}{}",
			w.label,
			WordName(w),
			std::floor(w.count),
			w.threshold,
			ready > now ? fmt::format(" | ready in {}s", ready - now) : "",
			w.charged_at ? " | charged" : ""
		));
	}
	for (const auto &line : s->dark) {
		Tell(c, line);
	}
	return true;
}

void NmsRuneWordsOnDamage(Mob *attacker, Mob *victim, int64 damage, uint16 spell_id, int skill, bool damage_shield, bool buff_tic)
{
	if (damage <= 0 || !attacker || !victim || !RunesOn()) {
		return;
	}
	if (g_table.effect_spells.count(spell_id)) {
		return;  // a rune's own effect never feeds another rune
	}

	if (attacker->IsClient()) {
		Client *c = attacker->CastToClient();
		if (Active(c) && Enemy(c, victim)) {
			Count(c, RuneTrigger::Ravager, static_cast<double>(damage));
			if (!damage_shield && !buff_tic && !IsValidSpell(spell_id)) {
				const bool ranged = skill == EQ::skills::SkillArchery || skill == EQ::skills::SkillThrowing;
				Count(c, ranged ? RuneTrigger::Deadeye : RuneTrigger::Bladesong, 1);
			}
		}
	}

	if (victim->IsClient() && attacker->IsNPC() && !PlayerSide(attacker)) {
		Client *c = victim->CastToClient();
		if (Active(c)) {
			Count(c, RuneTrigger::Ironhide, static_cast<double>(damage));
			if (!damage_shield && !buff_tic) {
				Count(c, RuneTrigger::Bloodied, 1);
			}
			const int64 low = c->GetMaxHP() * RuleI(RuneWords, RuneLowHealthPct) / 100;
			if (c->GetHP() >= low && c->GetHP() - damage < low) {
				Count(c, RuneTrigger::Desperation, 1);
			}
		}
	}
}

void NmsRuneWordsOnAvoid(Mob *attacker, Mob *victim, int64 damage)
{
	if (!attacker || !victim || !victim->IsClient() || !RunesOn()) {
		return;
	}
	if (damage != DMG_BLOCKED && damage != DMG_PARRIED && damage != DMG_RIPOSTED && damage != DMG_DODGED) {
		return;
	}
	Client *c = victim->CastToClient();
	if (Active(c) && attacker->IsNPC() && !PlayerSide(attacker)) {
		Count(c, RuneTrigger::Deflector, 1);
	}
}

void NmsRuneWordsOnCombatAbility(Client *c, Mob *target)
{
	if (RunesOn() && Active(c) && Enemy(c, target)) {
		Count(c, RuneTrigger::Brawler, 1);
	}
}

void NmsRuneWordsOnTaunt(Client *c, Mob *target)
{
	// Taunt is what puts you on the hate list, so it only needs a real NPC enemy, not existing hate.
	if (RunesOn() && Active(c) && target && target->IsNPC() && !PlayerSide(target) &&
		!Excluded(target->CastToNPC()->GetNPCTypeID()) && c->GetLevelCon(target->GetLevel()) != ConsiderColor::Gray) {
		Count(c, RuneTrigger::Provoker, 1);
	}
}

void NmsRuneWordsOnDeath(Client *credit, NPC *npc)
{
	if (!npc || !zone || !DropsFor(credit)) {
		return;
	}
	LoadTable();
	const std::string name = npc->GetCleanName();
	for (const auto &d : g_table.drops) {
		if (!d.first_kill && d.name == name && zone->random.Real(0, 100) < d.chance) {
			npc->AddItem(Pick(d), 1, false);
		}
	}
}

void FirstKill(Client *c, NPC *npc)
{
	if (!DropsFor(c) || !zone) {
		return;
	}
	LoadTable();
	const std::string name = npc->GetCleanName();
	for (const auto &d : g_table.drops) {
		if (!d.first_kill || d.name != name) {
			continue;
		}
		std::string key = fmt::format("rw_first_{}_{}", zone->GetShortName(), d.name);
		std::replace(key.begin(), key.end(), ' ', '_');
		if (!c->GetBucket(key).empty()) {
			continue;
		}
		const uint32 id = Pick(d);
		if (c->SummonItem(id)) {
			c->SetBucket(key, "1");
			const auto *item = database.GetItem(id);
			c->Message(Chat::Yellow, fmt::format("{} leaves you a rune: {}.", npc->GetCleanName(), item ? item->Name : "a rune").c_str());
		}
	}
}

void NmsRuneWordsOnKill(Client *c, NPC *npc)
{
	if (RunesOn() && c && npc && !PlayerSide(npc)) {
		FirstKill(c, npc);
	}
	if (!RunesOn() || !Active(c) || !npc || PlayerSide(npc) || Excluded(npc->GetNPCTypeID())) {
		return;
	}
	if (c->GetLevelCon(npc->GetLevel()) == ConsiderColor::Gray) {
		return;  // kills that give experience only
	}
	Count(c, RuneTrigger::Hunter, 1);

	// Riftbound: Greater Rift instances (gr_tier_<id>, rift_core.lua) and Hold the Line runs
	// (ls_run_<id>, laststand_core.lua).
	const uint32 instance = zone ? zone->GetInstanceID() : 0;
	if (instance > 0 &&
		(!DataBucket::GetData(fmt::format("gr_tier_{}", instance)).empty() ||
		 !DataBucket::GetData(fmt::format("ls_run_{}", instance)).empty())) {
		Count(c, RuneTrigger::Riftbound, 1);
	}
}

void NmsRuneWordsOnLoot(Client *c, Corpse *corpse)
{
	if (!RunesOn() || !corpse || !corpse->IsNPCCorpse()) {
		return;
	}
	State *s = Active(c);
	if (s && s->looted.insert(corpse->GetID()).second) {
		Count(c, RuneTrigger::Plunderer, 1);
	}
}

void NmsRuneWordsOnSpellLanded(Mob *caster, Mob *target, uint16 spell_id)
{
	NmsRuneWordsCastScope *f = g_cast;
	if (!f || f->caster != caster || f->spell_id != spell_id || !target || !caster->IsClient()) {
		return;
	}
	Client *c = caster->CastToClient();
	const bool good = IsBeneficialSpell(spell_id);

	if (!f->counted) {
		if (good) {
			f->counted = true;
			Count(c, RuneTrigger::Wellspring, 1);
		} else if (Enemy(c, target)) {
			f->counted = true;
			Count(c, RuneTrigger::Hexmark, 1);
			if (IsEffectInSpell(spell_id, SE_InstantHate) || IsEffectInSpell(spell_id, SE_Hate) ||
				IsEffectInSpell(spell_id, SE_Taunt)) {
				Count(c, RuneTrigger::Provoker, 1);
			}
		}
		if (f->counted && f->ability) {
			Count(c, RuneTrigger::Discipline, 1);
		}
	}

	if (good && !f->healed_other && target != caster && PlayerSide(target) &&
		(IsRegularSingleTargetHealSpell(spell_id) || IsRegularGroupHealSpell(spell_id) || IsCompleteHealSpell(spell_id) ||
		 IsHealOverTimeSpell(spell_id) || IsFastHealSpell(spell_id))) {
		f->healed_other = true;
		Count(c, RuneTrigger::Lifebinder, 1);
	}
}

bool NmsRuneWordsBind(Client *c, const EQ::ItemInstance *ring, uint32 loose_rune_id)
{
	if (!c || !ring || !ring->GetItem() || !RunesOn() || c->Admin() < RuleI(RuneWords, RuneMinStatus)) {
		return false;
	}
	const auto *base = ring->GetItem();
	if (!base->Slots || (base->Slots & RING_SLOT_BITS) != base->Slots) {
		return false;  // rings only
	}

	uint8 rune = 0, quality = 0;
	if (!Decode(loose_rune_id, false, rune, quality)) {
		return false;
	}
	const uint32 bound_id = loose_rune_id + 1;
	const auto *bound = database.GetItem(bound_id);
	const int   type = rune <= 20 ? RuleI(RuneWords, RuneAugTypeA) : RuleI(RuneWords, RuneAugTypeB);
	if (!bound || type < 1 || type > 30 || !(bound->AugType & (1u << (type - 1)))) {
		return false;
	}

	int socket = -1;
	for (int s = EQ::invaug::SOCKET_BEGIN; s <= EQ::invaug::SOCKET_END; ++s) {
		if (base->AugSlotType[s] == type) {
			socket = s;
			break;
		}
	}
	if (socket < 0) {
		return false;  // not a ring with rune sockets
	}

	// Clone keeps charges, custom data (dynamic rolls, attunement) and the other augments.
	std::unique_ptr<EQ::ItemInstance> copy(ring->Clone());
	if (!copy) {
		return false;
	}
	// Swap: a rune already in the socket comes back to the player as its bound copy.
	std::unique_ptr<EQ::ItemInstance> old(copy->GetAugmentItemID(socket) ? copy->RemoveAugment(static_cast<uint8>(socket)) : nullptr);
	copy->PutAugment(&database, static_cast<uint8>(socket), bound_id);
	if (copy->GetAugmentItemID(socket) != bound_id) {
		return false;
	}
	if (!c->PushItemOnCursor(*copy, true)) {
		LogError("NmsRuneWords: cursor delivery failed for [{}] ring [{}]", c->GetCleanName(), ring->GetID());
		return false;
	}
	if (old && !c->PushItemOnCursor(*old, true)) {
		LogError("NmsRuneWords: [{}] lost swapped rune [{}] (cursor delivery failed)", c->GetCleanName(), old->GetID());
	}
	return true;
}

int NmsRuneWordsUnbind(Client *c, const EQ::ItemInstance *ring)
{
	if (!c || !ring || !ring->GetItem() || !RunesOn() || c->Admin() < RuleI(RuneWords, RuneMinStatus)) {
		return -1;
	}
	const auto *base = ring->GetItem();
	if (!base->Slots || (base->Slots & RING_SLOT_BITS) != base->Slots) {
		return -1;
	}

	std::unique_ptr<EQ::ItemInstance> copy(ring->Clone());
	if (!copy) {
		return -1;
	}
	std::vector<std::unique_ptr<EQ::ItemInstance>> removed;
	for (int s = EQ::invaug::SOCKET_BEGIN; s <= EQ::invaug::SOCKET_END; ++s) {
		const int t = base->AugSlotType[s];
		if ((t == RuleI(RuneWords, RuneAugTypeA) || t == RuleI(RuneWords, RuneAugTypeB)) && copy->GetAugmentItemID(s)) {
			removed.emplace_back(copy->RemoveAugment(static_cast<uint8>(s)));
		}
	}
	if (removed.empty()) {
		return 0;
	}
	if (!c->PushItemOnCursor(*copy, true)) {
		LogError("NmsRuneWords: cursor delivery failed for [{}] ring [{}]", c->GetCleanName(), ring->GetID());
		return -1;
	}
	int given = 0;
	for (auto &rune : removed) {
		if (rune && c->PushItemOnCursor(*rune, true)) {
			++given;
		} else if (rune) {
			LogError("NmsRuneWords: [{}] lost unbound rune [{}] (cursor delivery failed)", c->GetCleanName(), rune->GetID());
		}
	}
	return given;
}

NmsRuneWordsCastScope::NmsRuneWordsCastScope(Mob *caster_, uint16 spell_id_, bool ability_, bool isproc, bool from_casted_spell)
{
	if (!caster_ || isproc || !(from_casted_spell || ability_) || !caster_->IsClient() || !RunesOn() ||
		!Active(caster_->CastToClient())) {
		return;
	}
	caster   = caster_;
	spell_id = spell_id_;
	ability  = ability_;
	parent   = g_cast;
	g_cast   = this;
	pushed   = true;
}

NmsRuneWordsCastScope::~NmsRuneWordsCastScope()
{
	if (pushed) {
		g_cast = parent;
	}
}
