extends RefCounted

# The save schema is independent of the Web asset revision. Never persist Nodes,
# scripts, input events or the profile itself. Bump FORMAT for incompatible changes.
const FORMAT = 1
const INTERVAL = 5.0
const MAX_BYTES = 2000000
const FILE = "user://current-run.dat"
const ACTION = Rect2(75, 422, 477, 164)
const CANCEL = Rect2(85, 510, 218, 62)
const REPLACE = Rect2(320, 510, 218, 62)

var state_keys = (
	(
		"hit_stop finish_text enhanced act in_ex incident stage_origin barrier_origin barrier_left "
		+ "departing lines line_index intro_elapsed counters counter_flash hero time player hp life "
		+ "sp inv skill_cd kills grazes stack graze_cd event_points style peak rank_flash "
		+ "rank_trigger rank_delta assist_flash reason reason_t banner banner_t cast_count cleaned "
		+ "limits levels contrib offers upgrades standby combos attack_cd hard timers bullet_speed "
		+ "freeze stop_left stop_origin echoes thread_cd doll_fire_cd bond_enabled changed_links "
		+ "entry_sparks entry_start entry_left entry_origin entry_tier triggers blades ice_damage "
		+ "link_damage link_until thaw_count reactions enemies shots effects pools phase phase_time "
		+ "pattern_cue perfect captures survived_spells won flash lake_clear trial_active trial "
		+ "trial_time trial_hits trial_grazes trial_success trial_pos trial_wave trial_intro "
		+ "trial_break reversed_ice reward_available reward_used opening opening_pact pact "
		+ "pact_choices hall_time pact_cd pact_uses snow night_stop saved roster investigating "
		+ "inspecting evidence mimics itinerary card card_count max_health beat duration spell_label "
		+ "skill_duration aid_time aid_feedback"
	)
	. split(" ")
)
var treasures_keys = (
	(
		"choices glow petals extra_ready cast_before held benefits uses deck message until "
		+ "ward_used lotus_kills elixir_kills"
	)
	. split(" ")
)
var run_stats_keys = (
	(
		"kill_chain graze_chain best_kills best_grazes last_kill last_graze clean best_clean "
		+ "next_clean close_calls direct burst_second burst_phase burst best_damage best_cancel "
		+ "highlight defense hits cause advice rank_time current_rank best_rank_time"
	)
	. split(" ")
)
var player_magic_keys = ("beams seal graze_time graze_count sparks").split(" ")
var stage_director_keys = ("section wave next").split(" ")
var boss_finale_keys = ("origin remnants timeout short_form duration").split(" ")

const FIXTURE_PATH = "res://fixtures/act3-wave3.save"
var fixture = false
var path = ""
var web
var pending = {}
var warning = ""
var active = false
var confirmation = ""
var last_mode = -1
var last_time = -1.0
var saved_trial = false


# A synchronous write also works on pagehide. Share one key across builds of
# this site but keep it separate from other games hosted on the same origin.
func open(g, location = FILE):
	path = location
	pending = {}
	warning = ""
	var raw = ""
	if OS.has_feature("web"):
		# Godot eval returns primitives only. Retrieve the object via get_interface.
		(
			JavaScriptBridge
			. eval(
				"""window.mistRunStore = (() => {
			const key = 'touhou-survivor:run:' + location.pathname.replace(/index[.]html$/, '');
			let last;
			return {
				read() { try { return last = localStorage.getItem(key) || ''; } catch { return null; } },
				write(value) {
					try {
						if ((localStorage.getItem(key) || '') !== last) return false;
						if (value) localStorage.setItem(key,value);
						else localStorage.removeItem(key);
						last = value;
						return true;
					} catch { return false; }
				}
			};
		})()""",
				true
			)
		)
		web = JavaScriptBridge.get_interface("mistRunStore")
		raw = web.read() if web else null
		if raw == null:
			warning = "浏览器无法保存本局，请勿刷新页面"
			return
	elif FileAccess.file_exists(path):
		raw = FileAccess.get_file_as_string(path)
	if raw:
		pending = decode(g, raw)
		if not pending:
			warning = "本局存档损坏或版本不兼容，局外记录保留"


func store(raw):
	if web:
		return web.write(raw)
	if OS.has_feature("web") or not path:
		return false
	if not raw:
		return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK
	var tmp = path + ".tmp"
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		return false
	var ok = f.store_string(raw)
	f.close()
	return ok and DirAccess.rename_absolute(tmp, path) == OK


func extract(obj, keys):
	var data = {}
	for key in keys:
		data[key] = obj.get(key)
	return data


func apply_values(obj, keys, data):
	for key in keys:
		obj.set(key, data[key])


func capture(g, mode):
	var bullets = []
	for b in g.field.bullets:
		bullets.append(
			[
				b.pos,
				b.velocity,
				b.sprite,
				b.grazed,
				b.close_pass,
				b.alive,
				b.ink,
				b.origin,
				b.age,
				b.spin,
				b.bend,
				b.direction,
				b.hold,
				b.cast
			]
		)
	return {
		format = FORMAT,
		approaching = g.approaching,
		ceasefire = g.ceasefire,
		silent_ok = g.silent_ok,
		silent_count = g.silent_count,
		detour = extract(g.detour, g.detour.KEYS),
		goals = g.planner.order,
		auto_aid = g.planner.automatic,
		duo_totals = g.duo_totals,
		link_saved = g.link_saved,
		link_sp = g.link_sp,
		gate_before_loan = true,
		mode = g.Mode.keys()[mode],
		state = extract(g, state_keys),
		boss = g.boss,
		bullets = bullets,
		highlights = g.book.highlights,
		treasures = extract(g.treasures, treasures_keys),
		rng_state = g.treasures.rng.state,
		stats = extract(g.stats, run_stats_keys),
		magic = extract(g.magic, player_magic_keys),
		director = extract(g.director, stage_director_keys),
		finale = extract(g.finale, boss_finale_keys) if g.finale else {}
	}


func encode(data):
	var bytes = var_to_bytes(data)
	if bytes.size() > MAX_BYTES:
		return ""
	return (
		str(bytes.size())
		+ "."
		+ Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_FASTLZ))
	)


func decode(g, raw):
	if raw.length() > MAX_BYTES * 2:
		return {}
	var parts = raw.split(".", true, 1)
	if parts.size() != 2 or not parts[0].is_valid_int():
		return {}
	var n = int(parts[0])
	if n < 16 or n > MAX_BYTES:
		return {}
	var bytes = Marshalls.base64_to_raw(parts[1]).decompress(n, FileAccess.COMPRESSION_FASTLZ)
	if bytes.size() != n:
		return {}
	var data = bytes_to_var(bytes)
	if not data is Dictionary or data.get("format") != FORMAT:
		return {}
	if (
		data.get("mode")
		not in [
			"PLAY",
			"ROUTE",
			"GATE",
			"FORK",
			"GIFT",
			"CONTRACT",
			"RETREAT",
			"DIALOGUE",
			"FINALE",
			"DECLARE"
		]
	):
		return {}
	for pair in [
		["state", state_keys],
		["treasures", treasures_keys],
		["stats", run_stats_keys],
		["magic", player_magic_keys],
		["director", stage_director_keys]
	]:
		var section = data.get(pair[0])
		if not section is Dictionary or not section.has_all(pair[1]):
			return {}
	if not data.get("bullets") is Array or data.bullets.size() > g.Field.LIMIT:
		return {}
	for b in data.bullets:
		if not b is Array or b.size() not in [12, 13, 14]:
			return {}
	if not data.has_all(["boss", "highlights", "rng_state", "finale"]):
		return {}
	if not data.finale is Dictionary or not data.highlights is Dictionary:
		return {}
	if data.boss != null and not data.boss is Dictionary:
		return {}
	if data.finale and (not data.boss or not data.finale.has_all(boss_finale_keys)):
		return {}
	if data.mode == "FINALE" and not data.finale:
		return {}
	if not data.get("goals", []) is Array or not data.get("auto_aid", false) is bool:
		return {}
	for i in data.get("goals", []):
		if not i is int or i not in range(g.BONDS.size()):
			return {}
	if data.has("detour"):
		var d = data.detour
		if not d is Dictionary or not d.has_all(g.detour.KEYS):
			return {}
		for k in g.detour.KEYS:
			if typeof(d[k]) != typeof(g.detour.get(k)):
				return {}
		if d.story not in range(2, 6) or d.chosen not in [0, 1, d.story]:
			return {}
		if (
			d.story == g.detour.TRADE
			and (
				d.old not in range(g.Treasures.NAMES.size())
				or d.gift not in range(g.Treasures.NAMES.size())
			)
		):
			return {}
		if (
			d.story == g.detour.PARTNER
			and (not data.state.levels is Array or d.partner not in range(data.state.levels.size()))
		):
			return {}
	if (
		not data.get("approaching", false) is bool
		or not data.get("ceasefire", false) is bool
		or not data.get("silent_ok", false) is bool
		or not data.get("silent_count", 0) is int
	):
		return {}
	if data.has("duo_totals"):
		if not data.duo_totals is Dictionary:
			return {}
		for k in ["moon", "saved", "lotus"]:
			if typeof(data.duo_totals.get(k)) not in [TYPE_INT, TYPE_FLOAT]:
				return {}
	var s = data.state
	if s.hero not in [0, 1] or s.act not in [-1, 0, 1, 2] or s.hp <= 0:
		return {}
	if not s.itinerary is Array or not s.enemies is Array or not s.evidence is Array:
		return {}
	for id in s.itinerary:
		if id not in range(g.Incidents.NAMES.size()):
			return {}
	var count = 6 if s.act < 0 else g.ALLIES.size()
	if (
		s.act >= 0
		and (s.itinerary.size() != 3 or s.incident not in range(g.Incidents.NAMES.size()))
	):
		return {}
	for values in [s.levels, s.timers, s.contrib, data.stats.burst]:
		if not values is Array or values.size() != count:
			return {}
	# Preserve the original nine slots. Remaining pairs are eligible only on this route.
	for key in ["bond_enabled", "reactions", "triggers", "link_damage", "link_until"]:
		if not s[key] is Array or s[key].size() not in [9, g.BONDS.size()]:
			return {}
		for i in range(s[key].size(), g.BONDS.size()):
			var pair = g.BONDS[i]
			var enabled = s.act >= 0 and pair[0] in s.roster and pair[1] in s.roster
			s[key].append(enabled if key == "bond_enabled" else 0)
	for ids in [data.treasures.choices, data.treasures.held, data.treasures.deck]:
		if not ids is Array:
			return {}
	if data.mode == "GIFT" and data.treasures.choices.size() != 3:
		return {}
	for id in data.treasures.choices + data.treasures.held + data.treasures.deck:
		if id not in range(g.Treasures.NAMES.size()):
			return {}
	return data


func combat_mode(g):
	var mode = g.mode
	if mode == g.Mode.CHOICE:
		mode = g.choice_origin
	if mode == g.Mode.PAUSE:
		mode = g.resume_mode
	if mode == g.Mode.NOMINATE:
		mode = g.Mode.GIFT
	return mode


func begin(g):
	active = true
	saved_trial = false
	save(g, true)


func finish():
	if not active:
		return
	active = false
	pending = {}
	warning = "" if store("") else "无法清除本局存档，请检查其他游戏页面和存储空间"


func save(g, force = false):
	if not active or g.practice or g.spell_lab:
		return
	if g.mode in [g.Mode.RESULT, g.Mode.ENDING]:
		finish()
		return
	var mode = combat_mode(g)
	if mode == g.Mode.MENU:
		active = false
		return
	# The trial owns extra references to offscreen rings. Retry its 12 seconds
	# from the declaration instead of saving an incomplete set of hazards.
	if g.trial_active and saved_trial:
		return
	if (
		not force
		and mode == last_mode
		and g.time - last_time < INTERVAL
		and saved_trial == g.trial_active
	):
		return
	var data = capture(g, mode)
	var raw = encode(data)
	last_mode = mode
	last_time = g.time
	saved_trial = g.trial_active
	if raw and store(raw):
		pending = data.duplicate(true)
		warning = ""
	else:
		warning = "本局保存失败，请检查其他游戏页面和存储空间"


# Serialization copies dictionaries. Reconnect references before enemies move,
# so a homing shot follows its live target and piercing cannot hit it twice.
func target(g, enemy):
	if not enemy:
		return null
	var index = g.enemies.find(enemy)
	return g.enemies[index] if index >= 0 else enemy


func link_targets(g, targets):
	for i in targets.size():
		targets[i] = target(g, targets[i])


# Test runs have neither a writable profile nor an autosave location.
func load_fixture(g, boosted = false, scarlet = false, watch = false, manor = false):
	pending = decode(g, FileAccess.get_file_as_string(FIXTURE_PATH))
	if not pending:
		warning = "测试存档版本不兼容，请重新生成"
		return
	# Configure only this in-memory snapshot, so reset restores the same challenge.
	if scarlet or manor:
		pending.scarlet = scarlet
		pending.watch = watch
		pending.manor = manor
		pending.state.itinerary.reverse()
		pending.state.incident = 0
	elif boosted:
		pending.state.evidence.erase(g.Proof.SOURCE)
		pending.state.enhanced = true
	fixture = true
	resume(g)


func resume(g):
	if not pending:
		return
	var data = pending.duplicate(true)
	if fixture:
		# The fixture starts after two chapters, with an isolated in-memory profile.
		g.book = preload("res://chronicle.gd").new()
		g.book.unlock_investigation()
		for i in data.highlights:
			g.book.file.set_value("bonds", g.book.IDS[i], data.highlights[i])
	g.start_run()
	apply_values(g, state_keys, data.state)
	g.approaching = data.get("approaching", false)
	g.ceasefire = data.get("ceasefire", false)
	g.silent_ok = data.get("silent_ok", false)
	g.silent_count = data.get("silent_count", 0)
	if data.has("detour"):
		apply_values(g.detour, g.detour.KEYS, data.detour)
	elif data.mode == "ROUTE":
		g.detour.roll(g)
	g.planner.order = data.get("goals", [])
	g.planner.automatic = data.get("auto_aid", false)
	g.duo_totals = data.get("duo_totals", g.duo_totals)
	g.link_saved = data.get("link_saved", 0.0)
	g.link_sp = data.get("link_sp", 0.0)
	apply_values(g.treasures, treasures_keys, data.treasures)
	g.treasures.rng.state = data.rng_state
	apply_values(g.stats, run_stats_keys, data.stats)
	apply_values(g.magic, player_magic_keys, data.magic)
	apply_values(g.director, stage_director_keys, data.director)
	g.book.highlights = data.highlights
	g.boss = target(g, data.boss)
	if data.finale:
		g.finale = g.Finale.new(g)
		apply_values(g.finale, boss_finale_keys, data.finale)
	for shot in g.shots:
		shot.lock = target(g, shot.lock)
		link_targets(g, shot.hits)
		if shot.cross_hits:
			link_targets(g, shot.cross_hits)
	for blade in g.blades:
		link_targets(g, blade.hits)
	for beam in g.magic.beams:
		link_targets(g, beam.blast_hits)
	if g.magic.seal:
		link_targets(g, g.magic.seal.targets)
	for row in data.bullets:
		var b = g.Field.Bullet.new()
		b.pos = row[0]
		b.velocity = row[1]
		b.sprite = row[2]
		b.grazed = row[3]
		b.close_pass = row[4]
		b.alive = row[5]
		b.ink = row[6]
		b.origin = row[7]
		b.age = row[8]
		b.spin = row[9]
		b.bend = row[10]
		b.direction = row[11]
		b.cast = row.size() > 13 and row[13] == true
		b.hold = row[12] if row.size() > 12 else 0.0
		g.field.bullets.append(b)
	g.field.queue_redraw()
	g.mode = g.Mode[data.mode]
	active = not fixture
	last_mode = g.mode
	last_time = g.time
	saved_trial = g.trial_active
	# Older builds offered a final loan before asking whether to enter EX.
	if g.act == 2 and g.mode == g.Mode.GIFT and not data.get("gate_before_loan", false):
		g.end_investigation()
		save(g, true)
	if fixture and data.get("scarlet", false):
		g.watch_scarlet = data.get("watch", false)
		g.set_ceasefire(g.watch_scarlet)
		g.aid_time = 0
		g.time = g.stage_origin + g.BOSS_AT
		g.hall_time = g.BOSS_AT
		g.limits = g.limits.filter(func(k): return k <= g.kills)
		g.begin_card()
	elif g.mode == g.Mode.PLAY:
		g.resume_mode = g.mode
		g.mode = g.Mode.PAUSE
	elif g.mode in [g.Mode.ROUTE, g.Mode.GATE]:
		g.page_guard = 0.45
	elif g.intermission():
		g.fork_guard = 0.45
		g.card_select = 2 if g.inspecting else 0
	g.clear_controls()


func location_text(g):
	var s = pending.state
	if s.trial_active:
		return "耐久挑战 · 从宣告重试"
	var area = (
		"冰晶回廊"
		if (
			s.lake_clear
			and pending.mode in ["PLAY", "RETREAT", "DIALOGUE", "DECLARE", "FINALE", "CONTRACT"]
		)
		else "雾之湖"
	)
	if s.act >= 0:
		area = "隐藏关 EX" if s.in_ex else "第 %d 幕 · %s异变" % [s.act + 1, g.Incidents.NAMES[s.incident]]
	var stage = (
		{"ROUTE": "选择契约", "FORK": "选择挑战", "GIFT": "借宝", "GATE": "选择结局", "CONTRACT": "选择契约"}
		. get(pending.mode, "")
	)
	if not stage:
		stage = (
			("符卡 %d" % (s.card + 1 if s.act >= 0 else (1 if s.phase == 4 else s.phase)))
			if pending.boss
			else "道中"
		)
	return area + "  /  " + stage


func draw(g):
	var x = ACTION.get_center().x
	g.draw_rect(ACTION, g.DARK)
	g.trim(ACTION, g.GOLD)
	if confirmation:
		g.mid("开始新的一局？", x, 458, 25, g.GOLD, true)
		g.mid("借取开局珍宝后，将替换原来的进度", x, 491, 19, g.WHITE)
		g.button(CANCEL, "取消" if g.touch_ui else "取消  [ Esc ]", false)
		g.button(REPLACE, "开始新局" if g.touch_ui else "开始新局  [ Enter ]")
		return
	g.mid("继续调查" + ("" if g.touch_ui else "  [ R ]"), x, 460, 28, g.GOLD, true)
	g.mid(location_text(g), x, 496, 22, g.WHITE)
	var s = pending.state
	g.mid(
		(
			"%s   /   %s   /   生命 %d   /   残机 %d"
			% [g.HERO[s.hero], "困难" if s.hard else "普通", s.hp, s.life]
		),
		x,
		532,
		18,
		g.SKY
	)
	var summary = (
		"援护 %d 人   ·   珍宝 %d 件"
		% [s.levels.size() - s.levels.count(0), pending.treasures.held.size()]
	)
	if s.investigating:
		summary += "   ·   证据 %d / 3" % s.evidence.size()
	else:
		summary += "   ·   战斗 %02d:%02d" % [int(s.time) / 60, int(s.time) % 60]
	g.mid(summary, x, 563, 17, g.MUTED)
