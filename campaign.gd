extends "res://expedition.gd"

const Duo = preload("res://duo.gd")
const Seasons = preload("res://seasons.gd")
const Manor = preload("res://manor.gd")
const Scarlet = preload("res://scarlet.gd")
const Incidents = preload("res://incidents.gd")
const AID_BY = [7, 17, 28, 38]
const AID_KILLS = [[5, 35, 80, 125], [23, 60, 105, 150], [23, 60, 105, 150]]
enum Proof { ECHO, FAKE, SOURCE }
const PROOFS = ["残响之证", "伪物之证", "异源之证"]
const GROUPS = [
	[1, 5, 6],
	[7, 8, 9],
	[10, 11, 12],
	[13, 14, 15],
	[16, 17, 18],
	[19, 20, 21],
	[22, 23, 24],
	[25, 26, 27]
]
const STYLES = [0, 1, 2, 3, 4, 0, 3, 1, 2, 0, 1, 3, 4, 0, 4, 1, 1, 2, 3, 0, 4, 2]
var roster = []
var approaching = false
var investigating = false
var inspecting = false
var evidence = []
const Mountain = preload("res://mountain.gd")
var mimics = []
var itinerary = []
var card = 0
var card_count = 0
var max_health = 0
var beat = 0
var duration = 0.0
var spell_label = ""
var page_guard = 0.0

var planner = preload("res://planner.gd").new()
var drill = null
var watch_scarlet = false


func start_run():
	planner = preload("res://planner.gd").new()
	card = 0
	drill = null
	watch_scarlet = false
	approaching = false
	super.start_run()
	roster = []
	for values in [levels, contrib, timers]:
		values.resize(6)
	itinerary = []
	enhanced = false
	investigating = false
	inspecting = false
	in_ex = false
	mimics = []
	evidence = []
	act = -1
	stage_origin = 0.0
	page_guard = 0.0


func plan():
	start_run()
	itinerary = range(Incidents.NAMES.size())
	itinerary.shuffle()
	itinerary.resize(3)
	investigating = book.cleared_route()
	act = 0
	for values in [levels, contrib, timers, stats.burst]:
		values.resize(ALLIES.size())
		values.fill(0)
	limits = []
	preview()


func preview():
	if act == 0:
		roster = [0, 2, 3, 4]
		for chapter in itinerary:
			roster.append_array(GROUPS[chapter])
		bond_enabled = book.begin_run()
		for i in BONDS.size():
			if BONDS[i][0] not in roster or BONDS[i][1] not in roster:
				bond_enabled[i] = false
	enhanced = false
	inspecting = false
	incident = itinerary[act]
	detour.roll(self)
	pact_choices = [Pact.MIST, Pact.NIGHT, Pact.SNOW]
	pact_choices.shuffle()
	pact_choices[2] = Pact.NONE
	mode = Mode.ROUTE
	page_guard = 0.4


func depart(index):
	if mode != Mode.ROUTE:
		return
	if act == 0 and treasures.held.is_empty():
		opening_pact = index
		begin_gift(true)
		return
	super_depart(index)
	approaching = false
	stage_origin = time
	hall_time = 0
	phase_time = 0
	phase = 0
	card = 0
	card_count = 2 + act
	beat = 0
	director.section = -1
	director.next = 0.0
	trial = Trial.SKIP
	trial_success = false
	reward_used = false
	reward_available = false
	bullet_speed = 1
	night_stop = false
	detour.depart(self)
	for threshold in AID_KILLS[act]:
		limits.append(kills + threshold)


func super_depart(index):
	mode = Mode.CONTRACT
	super.enter_hall(index)
	announce(Incidents.PLACES[incident] + "  ·  " + PACT_NAMES[pact])


func candidates():
	if act < 0:
		return super.candidates()
	# Keep the full roster for combat and old saves. Only draw enabled pairs.
	var eligible = []
	for i in BONDS.size():
		if not bond_enabled[i]:
			continue
		for id in [BONDS[i][0], BONDS[i][1]]:
			if id not in eligible:
				eligible.append(id)
	return roster.filter(func(id): return id in eligible and has_room(id))


const STYLE_MASTERY = ["追加交叉贯穿光束", "爆炸后追加大范围余震", "连击后回斩首个目标", "横扫追加纵向贯穿", "回灵翻倍并在身边爆发"]


func mastery_help(id):
	return MASTERY_HELP[id] if id < 6 else STYLE_MASTERY[STYLES[id - 6]]


# 每幕按未获得、一阶、二阶分配基础票数，待命也占阶数。
const DRAFT_WEIGHTS = [[5, 3, 2], [3, 9, 8], [2, 16, 30]]
const PARTNER_BONUS = [2, 14, 3]


func weight(id):
	var level = owned(id)
	if level >= MAX_AID_LEVEL:
		return 0
	var value = DRAFT_WEIGHTS[act][level]
	if id == Incidents.FAVORS[incident]:
		value += 2
	if not level:
		for i in BONDS.size():
			var pair = BONDS[i]
			if bond_enabled[i] and id in pair and owned(pair[1] if id == pair[0] else pair[0]):
				value += PARTNER_BONUS[act]
				break
	return value


func weighted_candidates(ids):
	var tickets = []
	for id in ids:
		for n in weight(id):
			tickets.append(id)
	return tickets


func draft():
	if act < 0:
		super.draft()
		return
	if offers or pending() == 0:
		return
	assist_flash = 1.5
	var tickets = weighted_candidates(candidates())
	tickets.shuffle()
	for id in tickets:
		if id not in offers:
			offers.append(id)
			if offers.size() == 3:
				break

	# Keep the original weighted roll unless every card misses a live opportunity.
	if offers and not offers.any(func(id): return not bond_changes(id).is_empty()):
		for id in tickets:
			if bond_changes(id):
				offers[randi_range(0, offers.size() - 1)] = id
				break

	var slot = planner.choice(self)
	if slot >= 0:
		planner.busy = true
		pick(slot)
		planner.busy = false


func blossom(pos, radius, power, link = -1):
	effect(pos, pos, HUES[7], radius, 0.32)
	for e in enemies:
		if e.hp > 0 and pos.distance_to(e.p) < radius + e.r:
			damage(e, power, 7, link)


func hurt(contact = false):
	if drill and drill.infinite:
		hp = 2
	super.hurt(contact)
	if drill and drill.infinite:
		hp = 1


func graze():
	var before = counters
	super.graze()
	if detour.active(self, detour.CLUE) and grazes - detour.start_grazes >= 12:
		detour.award(self, 5000)
	if counters > before and act >= 0 and not watch_scarlet:
		Duo.fire(self, 15, nearest(player))
	if counters > before and bond_enabled[8] and levels[7] and levels[3]:
		var target = nearest(player)
		reaction(8)
		if target:
			effect(player, target.p, HUES[7], 5, 0.24)
		blossom(target.p if target else player, 250, 60, 8)
		if awakened(8):
			trigger_awakening(8)
			for e in enemies:
				if e.hp > 0:
					effect(e.p - Vector2(38, 38), e.p + Vector2(38, 38), HUES[7], 10)
					damage(e, 45, 7, 8)


func spell():
	var cleared_before = cleaned
	var before = cast_count
	super.spell()
	if act >= 0 and cast_count > before and not watch_scarlet and not ceasefire:
		Duo.fire(self, 16, nearest(player), cleaned - cleared_before)


func attacks(dt):
	if ceasefire:
		# Continue countdowns without accumulating deferred attacks.
		for i in timers.size():
			timers[i] = maxf(0, timers[i] - dt)
		attack_cd = maxf(0, attack_cd - dt)
		thread_cd = maxf(0, thread_cd - dt)
		doll_fire_cd = maxf(0, doll_fire_cd - dt)
		pact_cd = maxf(0, pact_cd - dt)
		return
	if watch_scarlet:
		return
	super.attacks(dt)
	for id in roster:
		if id < 6 or not levels[id] or timers[id] > 0:
			continue
		var target = nearest(player)
		if not target:
			return
		var kind = STYLES[id - 6]
		var power = [42, 55, 23, 48, 28][kind] * mini(levels[id], 2)
		var master = levels[id] == MAX_AID_LEVEL
		var ink = HUES[id]
		timers[id] = [3, 4, 2, 4, 3][kind]
		if Duo.TIMED.has(id):
			Duo.fire(self, Duo.TIMED[id], target)
		match kind:
			0:
				beam(player, target, power, ink, id, 16)
				if master:
					beam(
						player + Vector2(145 if player.x < 492 else -145, 0),
						target,
						42,
						ink,
						id,
						16
					)
			1:
				if id == 7 and bond_enabled[7] and levels[1]:
					for pool in pools:
						if (
							not pool.spent
							and pool.t > 0
							and pool.p.distance_to(target.p) <= pool.r + target.r
						):
							reaction(7)
							if awakened(7):
								trigger_awakening(7)
							blossom(target.p, 280 if awakened(7) else 140, 70, 7)
							break
				if master:
					echoes.append({p = target.p, t = 0.35, left = 1, id = id, power = 55})
				effect(target.p, target.p, ink, 118)
				for e in enemies:
					if e.p.distance_to(target.p) < 118 + e.r:
						damage(e, power, id)
			2:
				var origin = player
				var victims = []
				for strike in 3:
					var next = null
					for e in enemies:
						if (
							e.hp > 0
							and e not in victims
							and (not next or e.p.distance_to(origin) < next.p.distance_to(origin))
						):
							next = e
					if not next:
						break
					victims.append(next)
					effect(origin, next.p, ink, 7)
					damage(next, power, id)
					origin = next.p
				if master and victims:
					effect(origin if victims.size() > 1 else player, victims[0].p, ink, 13)
					damage(victims[0], 23, id)
			3:
				beam(Vector2(0, target.p.y), target, power, ink, id, 44)
				if master:
					beam(Vector2(target.p.x, -30), target, 48, ink, id, 24)
			4:
				effect(player, target.p, ink, 8)
				damage(target, power, id)
				gain_sp(6 if master else 3)
				if master:
					blast_at(player, 150, 28, id)


func shade():
	return act >= 0 and incident in [0, 1, 2] and not in_ex and boss != null and not visiting()


func stage_names():
	return Scarlet.NAMES[card] if incident == 0 else Seasons.VERSES[incident - 1][card]


func stage_colors():
	return Scarlet.COLORS if incident == 0 else Seasons.COLORS[incident - 1]


func draw_shade(p, alpha = 1.0):
	if incident == 0:
		Manor.shadow(self, p, alpha)
	else:
		Seasons.shadow(self, p, alpha)


func visiting():
	return boss != null and boss.has("guest")


func advance_dialogue(skip = false):
	if visiting() and boss.get("leaving", false) and mode == Mode.DIALOGUE:
		line_index += 1
		if skip or line_index >= lines.size():
			director.Road.leave(self)
	else:
		super.advance_dialogue(skip)


func waves(dt):
	if act < 0:
		super.waves(dt)
		return
	hall_time += dt
	if boss:
		spell_wave()
		return
	var elapsed = time - stage_origin
	if approaching:
		director.Road.approach(self, elapsed, dt)
		return
	# Lower only outstanding thresholds. Earned offers stay queued across the duel.
	if not in_ex and limits.size() >= 4:
		for i in 4:
			if elapsed >= AID_BY[i]:
				var index = limits.size() - 4 + i
				limits[index] = mini(kills, limits[index])
	if elapsed >= BOSS_AT:
		prepare_retreat()
		begin_card()
		return
	if elapsed >= 40 and director.next <= 40:
		director.section = 3
		director.wave = 0
		director.next = 40.0
		director.Road.begin(self, 0)
		return
	director.dispatch(self, elapsed, false)
	if elapsed >= 8 + beat * 4 and (elapsed < 40 or elapsed > 48):
		if incident == 0 and elapsed >= 26 and elapsed < 40:
			Manor.knives(self, Vector2(492, 92), beat, 0.48)
		elif elapsed < 48:
			Incidents.motif(self, incident, Vector2(492, 126), beat, 0, true)
		beat += 1
	elif elapsed >= 40 and elapsed <= 48:
		beat = 11
	move_enemies(dt)


func spell_seconds():
	return 26 + act * 5


func begin_card():
	approaching = false
	clear_arena()
	phase = 4
	phase_time = 0
	perfect = true
	beat = 0
	if in_ex:
		Mountain.prepare(self)
		spawn_echo()
		return
	duration = spell_seconds()
	max_health = director.spell_hp(act, card)
	spell_label = Incidents.SIGNS[incident] + "符「" + Incidents.SPELLS[incident][card] + "」"
	spawn_echo()


func spawn_echo():
	boss = {p = Vector2(492, 162), hp = max_health, blink = 0.0, big = true, r = 36}
	enemies.append(boss)
	intro_elapsed = 0
	line_index = 0
	lines.clear()
	if in_ex:
		lines = Mountain.dialogue(self)
	elif incident == 0 and card == 0:
		lines = [[hero, "刚才还在馆里，怎么又有一个你？"], [3, "……停钟，翻页，张开翅膀……"], [hero, "连三个人的招式都混在一起了。你是残影！"]]
	elif incident in [1, 2] and card == 0:
		var text = Seasons.OPEN[incident - 1]
		lines = [[hero, text[0]], [3, text[1]], [hero, text[2]]]
	elif card == 0:
		lines = [
			[hero, Incidents.TRACE[incident]], [3, "……" + Incidents.STYLE[incident] + "……再演一遍。"]
		]
	mode = Mode.DECLARE if lines.is_empty() else Mode.DIALOGUE
	if departing:
		mode = Mode.RETREAT
	if mode == Mode.DECLARE:
		cue("declare")


func spell_remaining() -> float:
	return super.spell_remaining() if act < 0 else maxf(0, duration - phase_time)


func spell_wave():
	field.emitting = true
	boss.blink -= 1.0 / 60
	if visiting():
		director.Road.shoot(self)
	elif incident == 0 and not in_ex:
		Scarlet.wave(self)
	elif incident in [1, 2] and not in_ex:
		Seasons.wave(self)
	elif in_ex:
		Mountain.wave(self)
	else:
		var period = 1.34 - act * 0.12 - card * 0.08 - (0.1 if hard else 0.0)
		if phase_time >= 0.6 + beat * period:
			var p = boss.p
			Incidents.spell(self, incident, p, beat, card)
			if hard or act >= 1:
				field.fan(p, PI / 2 + sin(beat) * 0.6, 3 + act, 0.24, 138)
			beat += 1
	field.emitting = false
	if player.distance_to(boss.p) < boss.r + hit_radius():
		hurt(true)


func next_phase():
	if act < 0:
		super.next_phase()
		return
	if not finale:
		if not drill and not visiting() and not in_ex and card + 1 == card_count:
			if incident == 2 and levels[2]:
				book.advance(self, 6, book.AVAILABLE)
			if incident == 1 and levels[1]:
				book.advance(self, 7, book.AVAILABLE)
		super.next_phase()
		finale.short_form = true
		finale.duration = 0.92


func complete_phase():
	if act < 0:
		super.complete_phase()
		return
	finale = null
	if drill:
		drill.next(self)
		return
	if visiting():
		director.Road.finish(self)
		return
	book.chapter(self)
	if perfect:
		captures += 1
		rate(15, "完美收取")
	clear_arena()
	card += 1
	if card < card_count:
		begin_card()
		return
	if in_ex:
		show_ending()
		return
	limits = limits.filter(func(n): return n <= kills)
	draft()
	if act == 2:
		book.unlock_investigation()
	if investigating or act == 2:
		mode = Mode.FORK
	else:
		begin_gift()
	page_guard = 0.4


func pick_gift(index):
	if act < 0:
		super.pick_gift(index)
		return
	if mode != Mode.GIFT or index < 0 or index >= treasures.choices.size():
		return
	if inspecting and can_inspect():
		if not Treasures.COST.has(treasures.choices[index]):
			return
		evidence.append(Proof.FAKE)
		treasures.choices.clear()
		inspecting = false
	else:
		treasures.select(self, index)
	reward_available = false
	if opening:
		opening = false
		mode = Mode.ROUTE
		depart(opening_pact)
		return
	if act == 2:
		start_ex_battle()
	else:
		act += 1
		preview()


func route_name():
	if in_ex:
		return "EX  ·  无名山彦"
	return "第%d幕  ·  %s异变" % [act + 1, Incidents.NAMES[incident]]


func can_inspect():
	return (
		act < 2
		and mode == Mode.GIFT
		and not opening
		and investigating
		and Proof.FAKE not in evidence
	)


func evidence_text():
	if not investigating:
		return "三幕通关  ·  下局开放调查取证" if won else "首次通过三幕后，下局开放调查取证"
	var labels = []
	for i in PROOFS.size():
		labels.append(PROOFS[i] + (" 已得" if i in evidence else " 待查"))
	return "    /    ".join(labels)


func damage(e, amount, source = Origin.SHOT, link = -1):
	if watch_scarlet or (ceasefire and source not in [Origin.SKILL, Origin.SPELL]):
		return
	var was_alive = e.hp > 0
	super.damage(e, amount, source, link)
	if was_alive and e.hp <= 0 and e.get("detour", false) and detour.active(self, detour.ELITE):
		detour.award(self, 8000)
	if (
		investigating
		and enhanced
		and was_alive
		and e.hp <= 0
		and e.get("warden", false)
		and Proof.SOURCE not in evidence
	):
		evidence.append(Proof.SOURCE)
		announce("弹幕与本人不符  ·  获得异源之证")
		cue("capture")


func after_trial():
	if investigating and trial != Trial.SKIP and trial_success and Proof.ECHO not in evidence:
		evidence.append(Proof.ECHO)
		cue("capture")
	if act == 2:
		end_investigation()
	else:
		super.after_trial()


func end_investigation():
	reward_available = false
	inspecting = false
	if act == 2 and investigating and Proof.SOURCE in evidence and Proof.ECHO in evidence:
		mode = Mode.GATE
		page_guard = 0.65
	else:
		show_ending()


func final_destination():
	if not investigating or Proof.SOURCE not in evidence:
		return "普通结局"
	return "选择是否进入 EX" if Proof.FAKE in evidence else "可调查赝品进入 EX"


# Three loans before EX minus the one exchanged for the forgery proof.
# An older save at this gate may already have taken its last loan.
func can_borrow_for_ex():
	return Proof.FAKE in evidence and treasures.held.size() < 3


func show_ending():
	won = true
	mode = Mode.ENDING
	page_guard = 0.8
	book.finish(self)


func enter_ex():
	if (
		mode != Mode.GATE
		or act != 2
		or not investigating
		or Proof.SOURCE not in evidence
		or Proof.ECHO not in evidence
	):
		return
	if can_borrow_for_ex():
		var prior_choices = treasures.choices.duplicate()
		begin_gift()
		if prior_choices:
			treasures.choices = prior_choices
		return
	if Proof.FAKE not in evidence:
		evidence.append(Proof.FAKE)
	start_ex_battle()


func start_ex_battle():
	if act != 2 or not investigating or in_ex or evidence.size() != 3:
		return
	reward_available = false
	treasures.choices.clear()
	in_ex = true
	mimics = roster.filter(func(id): return levels[id] > 0)
	mimics.sort_custom(func(a, b): return contrib[a] > contrib[b])
	mimics = mimics.slice(0, 3)
	pact = Pact.NONE
	bullet_speed = 1
	night_stop = false
	treasures.ward_used = false
	player = Vector2(492, 490)
	inv = 2
	barrier_left = 0
	hp = mini(5, hp + 2)
	approaching = false
	stage_origin = time
	card = 0
	card_count = 6
	begin_card()
