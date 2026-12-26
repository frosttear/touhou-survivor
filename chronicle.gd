extends RefCounted
# Only the live scene opens a file. Headless simulations stay in memory.
var file := ConfigFile.new()
var path := ""
var failed := false
var pages := [1, 2, 4]
var selected := 0
var resolved := false
const HISTORY_LIMIT = 30
var last_result: Dictionary = {}


func open(g, location = "user://mist-v1.cfg"):
	path = location
	if FileAccess.file_exists(path) and file.load(path) != OK:
		failed = true
		return
	g.music_enabled = file.get_value("options", "music", true)
	g.music.volume = clampf(file.get_value("options", "bgm", 1.0), 0, 1)
	g.sounds.volume = clampf(file.get_value("options", "sfx", 1.0), 0, 1)
	g.shake_enabled = file.get_value("options", "shake", true)
	var fallback = (
		g.Wheel.PLAYER if file.get_value("options", "fixed_wheel", true) else g.Wheel.FLOATING
	)
	g.wheel_mode = clampi(file.get_value("options", "wheel_mode", fallback), 0, g.Wheel.size() - 1)
	g.thumb_space = clampi(
		file.get_value("options", "thumb_space", g.ThumbSpace.AUTO), 0, g.ThumbSpace.size() - 1
	)
	g.full_effects = file.get_value("options", "effects", true)
	g.hard = file.get_value("options", "hard", false)


func flush():
	if not failed and path != "":
		failed = file.save(path) != OK


func settings(g):
	if not g.music or not g.sounds:
		return
	var value = {
		"music": g.music_enabled,
		"bgm": g.music.volume,
		"sfx": g.sounds.volume,
		"shake": g.shake_enabled,
		"effects": g.full_effects,
		"wheel_mode": g.wheel_mode,
		"thumb_space": g.thumb_space,
		"hard": g.hard
	}
	for key in value:
		file.set_value("options", key, value[key])
	flush()


func seen(id):
	return file.get_value("seen", str(id), false)


func discover(id):
	if seen(id):
		return
	file.set_value("seen", str(id), true)
	flush()


func cleared_route():
	return file.get_value("progress", "three_acts", false)


func unlock_investigation():
	if not cleared_route():
		file.set_value("progress", "three_acts", true)
		flush()


func reached_hall():
	# Older saves only recorded the encounter with the ice core.
	return seen(4) or file.get_value("progress", "hall", false)


func track(g):
	if g.practice or g.spell_lab:
		return
	if g.lake_clear and not reached_hall():
		file.set_value("progress", "hall", true)
		flush()
	if (
		g.act < 0
		and g.mode in [g.Mode.DECLARE, g.Mode.DIALOGUE, g.Mode.RETREAT, g.Mode.PLAY]
		and g.boss
	):
		discover(g.phase)
	if g.mode in [g.Mode.PLAY, g.Mode.PAUSE, g.Mode.CHOICE, g.Mode.CONTRACT, g.Mode.RESULT]:
		for i in g.levels.size():
			if g.levels[i]:
				discover(10 + i)


func key(g, phase):
	return (
		("route_" if phase == 0 and g.act >= 0 else "") + "%d_%d_%d" % [int(g.hard), g.hero, phase]
	)


func record(g, phase):
	return file.get_value(
		"practice", key(g, phase), {tries = 0, clears = 0, captures = 0, best = 0.0}
	)


func practice_id(g):
	return 5 + g.trial if g.spell_lab and g.trial != g.Trial.SKIP else g.phase


func attempt(g):
	var r = record(g, practice_id(g))
	r.tries += 1
	file.set_value("practice", key(g, practice_id(g)), r)
	flush()


func best(g, route = null):
	if route == null:
		route = g.act >= 0
	var id = ("route_" if route else "") + "%d_%d_0" % [int(g.hard), g.hero]
	return file.get_value("best", id, 0)


func history():
	return file.get_value("history", "runs", [])


# Preserve the original nine fields. Older records have no combat details.
func report(row):
	var data = {
		hero = row[0],
		hard = row[1],
		won = row[2],
		score = row[3],
		peak = row[4],
		title = row[5],
		levels = row[6],
		captures = row[7],
		kind = row[8] if row.size() > 8 else "",
		legacy = row.size() < 10
	}
	if not data.legacy:
		data.merge(row[9])
	return data


func snapshot(g):
	var s = g.stats
	var details = {
		date = Time.get_datetime_string_from_system(false, true).left(16),
		time = int(g.time),
		kills = g.kills,
		grazes = g.grazes,
		survived = g.survived_spells.size(),
		silent_count = g.silent_count,
		act = g.act,
		in_ex = g.in_ex,
		lake_clear = g.lake_clear,
		core = 4 in g.survived_spells,
		route = g.route_name() if g.act >= 0 else "",
		itinerary = g.itinerary if g.act >= 0 else [],
		note = g.evidence_text() if g.act >= 0 else "",
		treasures = g.treasures.uses,
		benefits = g.treasures.benefits,
		findings = highlights,
		totals = s.breakdown(g),
		direct = s.direct,
		aids = s.damage_order(g),
		links = [],
		link_damage = g.link_damage,
		reactions = g.reactions,
		triggers = g.triggers,
		combos = g.combos,
		cleaned = g.cleaned,
		counters = g.counters,
		thaw_count = g.thaw_count,
		detour_points = g.detour.points,
		duo_totals = g.duo_totals,
		link_saved = g.link_saved,
		link_sp = g.link_sp,
		contrib = g.contrib,
		best_kills = s.best_kills,
		best_grazes = s.best_grazes,
		close_calls = s.close_calls,
		best_clean = s.best_clean,
		best_rank_time = s.best_rank_time,
		hits = s.hits,
		cause = s.cause,
		advice = s.advice,
		best = maxi(best(g), s.score(g)),
		lead = s.lead(g),
		highlight = s.defense if s.best_cancel >= 20 or not s.highlight else s.highlight
	}
	if g.act == 2 and g.final_trial_bonus():
		details.note += "    /    耐久挑战 +%d 分" % g.final_trial_bonus()
	if g.act < 0 and g.lake_clear:
		details.note = g.trial_summary() + "    /    " + g.PACT_NAMES[g.pact]
		if g.pact != g.Pact.NONE:
			details.note += " × %d" % g.pact_uses
	for i in g.BONDS.size():
		if g.reactions[i] or g.triggers[i] or g.link_damage[i] or g.bond_stage(i) != g.Link.MISSING:
			details.links.append(i)
	details.links.sort_custom(func(a, b): return g.link_damage[a] > g.link_damage[b])
	var kind = ("真结局" if g.won else "EX 止步") if g.in_ex else ("三幕" if g.act >= 0 else "短篇")
	return (
		[g.hero, g.hard, g.won, s.score(g), g.peak, s.title(g), g.levels, g.captures, kind, details]
		. duplicate(true)
	)


const ENDURANCE = ["首次通过", "稳妥无伤", "冒险通过"]


func endurance_marks():
	return int(file.get_value("challenge", "endurance", 0))


func earn_endurance(g):
	var names = []
	if g.act != 2 or not g.final_trial_bonus() or g.practice or g.spell_lab:
		return names
	var marks = endurance_marks()
	var earned = 1
	if g.trial == g.Trial.BOLD:
		earned |= 4
	elif g.trial_hits == 0:
		earned |= 2
	for i in ENDURANCE.size():
		if (earned & ~marks) & (1 << i):
			names.append(ENDURANCE[i])
	file.set_value("challenge", "endurance", marks | earned)
	return names


func finish(g):
	if resolved or g.practice or g.mode not in [g.Mode.RESULT, g.Mode.ENDING]:
		return
	resolved = true
	if g.get("drill"):
		g.drill.resolve(g)
		return
	if g.spell_lab:
		var r = record(g, practice_id(g))
		if g.won:
			r.clears += 1
			r.captures += g.captures
			r.silent = r.get("silent", 0) + g.silent_count
			if g.captures and (r.best <= 0 or g.phase_time < r.best):
				r.best = g.phase_time
		file.set_value("practice", key(g, practice_id(g)), r)
	else:
		var score = g.stats.score(g)
		file.set_value("best", key(g, 0), maxi(best(g), score))
		var runs = history()
		var entry = snapshot(g)
		entry[9].endurance = earn_endurance(g)
		last_result = report(entry)
		runs.push_front(entry)
		while runs.size() > HISTORY_LIMIT:
			runs.pop_back()
		file.set_value("history", "runs", runs)
	flush()


# Achievement states are monotonic. Keep IDs stable across display-name changes.
enum { LOCKED, AVAILABLE, FOUND, MASTERED }
const IDS = [
	"rift_fire",
	"time_slash",
	"doll_fire",
	"thaw",
	"rift_blade",
	"silver_thread",
	"moon_time",
	"ghost_flame",
	"ghost_blade",
	"clock_lance",
	"fox_hunt",
	"moon_arrow",
	"doll_garden",
	"river_judge",
	"hell_furnace",
	"mind_counter",
	"lotus_light",
	"cloud_doll",
	"reverse_mallet",
	"rift_storm",
	"back_gate",
	"dance_duet",
	"moon_medicine"
]
const BASE = 4
var highlights := {}


func state(i):
	return file.get_value("bonds", IDS[i], AVAILABLE if i < BASE or i >= 8 else LOCKED)


func count_at_least(target):
	var count = 0
	for i in IDS.size():
		if state(i) >= target:
			count += 1
	return count


func begin_run():
	resolved = false
	last_result = {}
	highlights.clear()
	var active = []
	for i in IDS.size():
		active.append(state(i) >= AVAILABLE)
	return active


func advance(g, i, target):
	if g.practice or g.spell_lab or g.trial_active or g.mode != g.Mode.PLAY or target <= state(i):
		return
	if target > AVAILABLE and not g.bond_enabled[i]:
		return
	file.set_value("bonds", IDS[i], target)
	highlights[i] = target
	flush()
	if target == AVAILABLE:
		g.announce("下局解锁  ·  " + g.BONDS[i][2])
		g.cue("capture")


# One stamp per incident and one bit per distinct spell. Repeat clears never
# inflate the collection. Incomplete runs retain already earned stamps.
func stamps():
	return file.get_value("investigation", "clears", 0)


func captures_for(id):
	return file.get_value("investigation", "cards_" + str(id), 0)


func earned(id):
	var mask = captures_for(id)
	var total = 0
	for i in 6 if id == 8 else 4:
		total += int(bool(mask & (1 << i)))
	return total


func ex_wins():
	return file.get_value("investigation", "ex_wins", 0)


func chapter(g):
	if g.practice or g.spell_lab or g.trial_active or g.act < 0:
		return
	var id = 8 if g.in_ex else g.incident
	if g.perfect:
		file.set_value("investigation", "cards_" + str(id), captures_for(id) | (1 << g.card))
	if g.card + 1 == g.card_count:
		if g.in_ex:
			file.set_value("investigation", "ex_wins", ex_wins() + 1)
		else:
			file.set_value("investigation", "clears", stamps() | (1 << id))
	flush()
