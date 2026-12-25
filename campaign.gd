extends "res://expedition.gd"

const Incidents = preload("res://incidents.gd")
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


func start_run():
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
	pact_choices = [Pact.MIST, Pact.NIGHT, Pact.SNOW]
	pact_choices.shuffle()
	pact_choices[2] = Pact.NONE
	mode = Mode.ROUTE
	page_guard = 0.4


func depart(index):
	if mode != Mode.ROUTE:
		return
	super_depart(index)
	stage_origin = time
	hall_time = 0
	phase_time = 0
	phase = 0
	card = 0
	card_count = 2 + act
	beat = 0
	director.section = -1
	trial = Trial.SKIP
	trial_success = false
	reward_used = false
	reward_available = false
	bullet_speed = 1
	night_stop = false
	if act == 0:
		treasures.take(self)
	for threshold in [5, 30, 85] if act == 0 else [23, 80]:
		limits.append(kills + threshold)


func super_depart(index):
	mode = Mode.CONTRACT
	super.enter_hall(index)
	announce(Incidents.PLACES[incident] + "  ·  " + PACT_NAMES[pact])


func candidates():
	return roster if act >= 0 else super.candidates()


func weight(id):
	var weight_value = 4 if id == Incidents.FAVORS[incident] else 2
	for i in BONDS.size():
		var pair = BONDS[i]
		if bond_enabled[i] and id in pair and levels[pair[1] if id == pair[0] else pair[0]]:
			return weight_value + (1 if levels[id] else 2)
	return weight_value


func draft():
	if act < 0:
		super.draft()
		return
	if offers or pending() == 0:
		return
	assist_flash = 1.5
	var tickets = []
	for id in roster:
		if levels[id] < 2:
			for n in weight(id):
				tickets.append(id)
	tickets.shuffle()
	for id in tickets:
		if id not in offers:
			offers.append(id)
			if offers.size() == 3:
				break


func blossom(pos, radius, power, link = -1):
	effect(pos, pos, HUES[7], radius, 0.32)
	for e in enemies:
		if e.hp > 0 and pos.distance_to(e.p) < radius + e.r:
			linked_hit(e, power, 7, link)


func graze():
	var before = counters
	super.graze()
	if counters > before and bond_enabled[8] and levels[7] and levels[3]:
		reaction(8)
		blossom(player, 250, 60, 8)
		if awakened(8):
			trigger_awakening(8)
			for e in enemies:
				if e.hp > 0:
					effect(e.p - Vector2(38, 38), e.p + Vector2(38, 38), HUES[7], 10)
					linked_hit(e, 45, 7, 8)


func attacks(dt):
	super.attacks(dt)
	for id in roster:
		if id < 6 or not levels[id] or timers[id] > 0:
			continue
		var target = nearest(player)
		if not target:
			return
		var kind = STYLES[id - 6]
		var power = [42, 55, 23, 48, 28][kind] * levels[id]
		var ink = HUES[id]
		timers[id] = [3, 4, 2, 4, 3][kind]
		match kind:
			0:
				beam(player, target, power, ink, id, 16)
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
			3:
				beam(Vector2(0, target.p.y), target, power, ink, id, 44)
			4:
				effect(player, target.p, ink, 8)
				damage(target, power, id)
				sp = minf(100, sp + 3)


func waves(dt):
	if act < 0:
		super.waves(dt)
		return
	hall_time += dt
	if boss:
		spell_wave()
		return
	var elapsed = time - stage_origin
	if elapsed >= BOSS_AT:
		prepare_retreat()
		begin_card()
		return
	director.dispatch(self, elapsed, false)
	if elapsed >= 8 + beat * 4 and (elapsed < 40 or elapsed > 48):
		Incidents.motif(self, incident, Vector2(492, 126), beat, 0, true)
		beat += 1
	elif elapsed >= 40 and elapsed <= 48:
		beat = 11
	move_enemies(dt)


func begin_card():
	clear_arena()
	phase = 4
	phase_time = 0
	perfect = true
	beat = 0
	if in_ex:
		Mountain.prepare(self)
		spawn_echo()
		return
	duration = 26 + act * 5
	max_health = 1700 + act * 900 + card * 220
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
	boss.blink -= 1.0 / 60
	if in_ex:
		Mountain.wave(self)
		if player.distance_to(boss.p) < boss.r + hit_radius():
			hurt(true)
		return
	var period = 1.34 - act * 0.12 - card * 0.08 - (0.1 if hard else 0.0)
	if phase_time >= 0.6 + beat * period:
		var p = boss.p
		Incidents.motif(self, incident, p, beat, card)
		if card >= 1:
			field.fan(p + Vector2(180 * (-1 if beat % 2 else 1), 0), PI / 2, 5, 0.29, 130, true)
		if card >= 2:
			field.ring(p, 14, beat * 0.19, 92)
		if card >= 3:
			field.fan(p, p.angle_to_point(player), 3, 0.17, 156, true)
		if hard or act >= 1:
			field.fan(p, PI / 2 + sin(beat) * 0.6, 3 + act, 0.24, 138)
		beat += 1
	if player.distance_to(boss.p) < boss.r + hit_radius():
		hurt(true)


func next_phase():
	if act < 0:
		super.next_phase()
		return
	if not finale:
		if not in_ex and card + 1 == card_count:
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
	limits.append(kills)
	draft()
	if act == 2:
		book.unlock_investigation()
	mode = Mode.FORK if investigating else Mode.GIFT
	page_guard = 0.4


func pick_gift(index):
	if act < 0:
		super.pick_gift(index)
		return
	if mode != Mode.GIFT:
		return
	if inspecting and can_inspect():
		evidence.append(Proof.FAKE)
		gift_id = offers[index]
		mode = Mode.PLAY
		pick(index)
		reward_available = false
		inspecting = false
	else:
		super.pick_gift(index)
	if act == 2:
		end_investigation()
	else:
		act += 1
		preview()


func route_name():
	if in_ex:
		return "EX  ·  无名山彦"
	return "第%d幕  ·  %s异变" % [act + 1, Incidents.NAMES[incident]]


func can_inspect():
	return mode == Mode.GIFT and investigating and Proof.FAKE not in evidence


func evidence_text():
	if not investigating:
		return "三幕通关  ·  下局开放调查取证" if won else "首次通过三幕后，下局开放调查取证"
	var labels = []
	for i in PROOFS.size():
		labels.append(PROOFS[i] + (" 已得" if i in evidence else " 待查"))
	return "    /    ".join(labels)


func damage(e, amount, source = -1):
	var was_alive = e.hp > 0
	super.damage(e, amount, source)
	if (
		investigating
		and enhanced
		and was_alive
		and e.hp <= 0
		and e.get("warden", false)
		and Proof.SOURCE not in evidence
	):
		evidence.append(Proof.SOURCE)
		announce("击破强化精英  ·  获得异源之证")
		cue("capture")


func finish_trial():
	var qualifying = trial_active and investigating
	super.finish_trial()
	if qualifying and trial_success and Proof.ECHO not in evidence:
		evidence.append(Proof.ECHO)
		cue("capture")


func end_investigation():
	if investigating and evidence.size() == 3:
		mode = Mode.GATE
		page_guard = 0.65
	else:
		show_ending()


func show_ending():
	won = true
	mode = Mode.ENDING
	page_guard = 0.8
	book.finish(self)


func enter_ex():
	if mode != Mode.GATE or not investigating or evidence.size() != 3:
		return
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
	trial = Trial.SKIP
	stage_origin = time
	card = 0
	card_count = 6
	begin_card()
