extends "res://expedition.gd"

const Incidents = preload("res://incidents.gd")
enum Proof { ECHO, FAKE, SOURCE }
const PROOFS = ["残响之证", "伪物之证", "异源之证"]
var investigating = false
var inspecting = false
var evidence = []
var in_ex = false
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
	itinerary = []
	enhanced = false
	investigating = false
	inspecting = false
	in_ex = false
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
	limits = []
	preview()


func preview():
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


func draft():
	var empty = offers.is_empty()
	super.draft()
	if act < 0 or not empty or offers.is_empty():
		return
	var preferred = Incidents.FAVORS[incident]
	if preferred not in offers and levels[preferred] < 2 and randf() < 0.65:
		offers[2] = preferred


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
	if card == 0:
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
		super.next_phase()
		finale.short_form = true
		finale.duration = 0.92


func complete_phase():
	if act < 0:
		super.complete_phase()
		return
	finale = null
	if perfect:
		captures += 1
		rate(15, "完美收取")
	clear_arena()
	card += 1
	if card < card_count:
		begin_card()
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
		ordinary_end()


func ordinary_end():
	won = true
	mode = Mode.RESULT


func enter_ex():
	if mode != Mode.GATE or not investigating or evidence.size() != 3:
		return
	in_ex = true
	ordinary_end()
