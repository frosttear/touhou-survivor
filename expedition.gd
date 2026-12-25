extends "res://battle.gd"

const Finale = preload("res://boss_finale.gd")
var finale: Finale

const TRIAL_SECONDS := 12.0
const HALL_SECONDS := 28.0
const CORE_HP := 2600
const TRIAL_NAMES = ["穿过薄冰", "冰隙穿行", "直接出发"]
const PACT_NAMES = ["红雾弥漫", "永夜回响", "春雪异变", "不签契约"]
const PACT_COST = ["小怪倒下时散射 3 发红弹", "敌弹周期性停顿后加速", "小怪倒下时留下减速雪地", "沿用原有的战场规则"]
const PACT_GAIN = ["每 3 秒追加火焰爆破", "主动技能冷却缩至 5 秒", "擦弹反击时消除近身弹", "不增加危险或额外收益"]
enum Trial { SAFE, BOLD, SKIP }
enum Pact { MIST, NIGHT, SNOW, NONE }

var lake_clear := false
var trial_active := false
var trial := Trial.SKIP
var trial_time := 0.0
var trial_hits := 0
var trial_grazes := 0
var trial_success := false
var trial_petals := []
var trial_pos := Vector2(492, 156)
var trial_wave := 0
var trial_watch := 0.0
var reward_available := false
var reward_used := false
var gift_id := -1
var pact := Pact.NONE
var pact_choices := []
var hall_time := 0.0
var pact_cd := 0.0
var pact_uses := 0
var snow := []
var night_stop := false
var saved := {}


func start_run():
	super.start_run()
	finale = null
	lake_clear = false
	trial_active = false
	trial_petals.clear()
	trial = Trial.SKIP
	trial_time = 0
	trial_hits = 0
	trial_grazes = 0
	trial_success = false
	reward_available = false
	reward_used = false
	gift_id = -1
	pact = Pact.NONE
	pact_choices.clear()
	hall_time = 0
	pact_cd = 0
	pact_uses = 0
	snow.clear()
	night_stop = false
	saved.clear()


func practice_spell(id):
	start_run()
	spell_lab = true
	phase = id
	lake_clear = id == 4
	hp = 1
	life = 0
	sp = 100
	boss = {
		p = Patterns.position(id, 0),
		hp = CORE_HP if id == 4 else int(MAX_BOSS),
		blink = 0.0,
		big = true,
		r = 36 if id == 4 else 31
	}
	enemies.append(boss)
	begin_intro()
	advance_dialogue(true)


func clear_arena():
	magic.clear()
	field.clear()
	boss = null
	enemies.clear()
	shots.clear()
	pools.clear()
	blades.clear()
	snow.clear()
	effects.clear()
	freeze = 0
	banner_t = 0
	flash = 0
	focus = false


func next_phase():
	if finale:
		return
	if not boss:
		complete_phase()
		return
	finale = Finale.new(self)
	finish_text = "撑过时限" if finale.timeout else ("完美收取" if perfect else "符卡击破")
	intro_elapsed = 0
	mode = Mode.FINALE
	# Preserve the impact point and a few bullet glints, never live hazards.
	field.clear()
	magic.clear()
	shots.clear()
	effects.clear()
	focus = false
	flash = 0
	if not finale.timeout:
		cue("breaks", 0.78)


func tick_intro(dt):
	if mode != Mode.FINALE:
		super.tick_intro(dt)
		return
	var before = intro_elapsed
	intro_elapsed += dt
	if before < Finale.BREAK_AT and intro_elapsed >= Finale.BREAK_AT:
		if not finale.timeout:
			cue("clear", 0.85 if phase == 4 else 1.0)
		if perfect:
			cue("capture")
	if intro_elapsed < finale.duration:
		return
	if finale.short_form:
		complete_phase()
	else:
		mode = Mode.DIALOGUE
		lines = finale.dialogue(self)
		line_index = 0
		intro_elapsed = 0


func advance_dialogue(skip = false):
	if not finale:
		super.advance_dialogue(skip)
	elif mode == Mode.DIALOGUE:
		line_index += 1
		if skip or line_index >= lines.size():
			complete_phase()


func complete_phase():
	finale = null
	lines.clear()
	intro_elapsed = 0
	if spell_lab or phase == 4:
		if perfect:
			captures += 1
			rate(15, "完美收取")
		clear_arena()
		won = true
		mode = Mode.RESULT
		return
	if phase < 2:
		super.next_phase()
		return
	if phase == 2:
		if perfect:
			captures += 1
			rate(15, "完美收取")
		phase = 3
		lake_clear = true
		clear_arena()
		# Retain any unspent levels. The lake clear always grants one extra pick.
		limits = limits.filter(func(n): return n <= kills)
		limits.append(kills)
		limits.append(kills + 22)
		draft()
		mode = Mode.FORK


func choose_trial(index):
	if mode != Mode.FORK:
		return
	trial = index
	if index == Trial.SKIP:
		mode = Mode.GIFT
		return
	# Only temporary defense and mobility values change during the exhibition.
	for key in [
		"player",
		"inv",
		"barrier_left",
		"skill_cd",
		"sp",
		"style",
		"peak",
		"reason",
		"reason_t",
		"rank_delta",
		"rank_trigger",
		"rank_flash"
	]:
		saved[key] = get(key)
	trial_active = true
	trial_wave = 0
	trial_pos = Vector2(492, 156)
	trial_watch = timers[2]
	player = Vector2(492, 492)
	inv = 0
	barrier_left = 0
	skill_cd = 0
	mode = Mode.PLAY


func finish_trial():
	if not trial_active:
		return
	trial_active = false
	trial_petals.clear()
	trial_success = (
		trial_time >= TRIAL_SECONDS
		and (trial_hits <= 1 if trial == Trial.SAFE else trial_hits == 0 and trial_grazes >= 8)
	)
	reward_available = trial_success
	clear_arena()
	for key in saved:
		set(key, saved[key])
	saved.clear()
	mode = Mode.GIFT


func activate():
	if skill_cd > 0:
		return
	if not trial_active:
		super.activate()
		if pact == Pact.NIGHT and skill_cd > 0:
			skill_cd = 5
			pact_uses += 1
		return
	skill_cd = 8
	cue("shield")
	if hero == 0:
		barrier_left = BARRIER_TIME
	inv = maxf(inv, BARRIER_TIME if hero == 0 else 0.85)
	erase(135 if hero == 0 else 90, false)
	effect(player, player, GOLD_EFFECT, 135)


const GOLD_EFFECT = Color("ffde91")


func spell():
	if not trial_active:
		super.spell()
	elif sp >= 100:
		sp = 0
		inv = maxf(inv, magic.SPELL_TIME)
		erase(1800, false)
		magic.start_spell(self)


func trial_bloom():
	trial_petals.clear()
	var turn = 1 if trial_wave % 2 == 0 else -1
	for i in 6:
		var d = Vector2.from_angle(i * TAU / 6 + trial_wave * PI / 12)
		var start = field.bullets.size()
		for j in 7:
			var a = j * TAU / 7
			var velocity = d * (128 + 53 * cos(a)) + d.orthogonal() * 30 * sin(a)
			field.shard(
				trial_pos,
				velocity,
				Field.GOLD if j == 0 else (Field.ICE if turn > 0 else Field.LILAC),
				turn * 0.26
			)
		if field.bullets.size() == start + 7:
			trial_petals.append(field.bullets.slice(start))
		if trial == Trial.BOLD and trial_wave % 2 == 1:
			for side in [-1, 1]:
				field.shard(
					trial_pos, d.rotated(PI / 6 + side * 0.09) * 156, Field.ROSE, -turn * 0.18
				)


func trial_step(dt, direction, slow):
	trial_time += dt
	magic.step(self, dt)
	move_player(dt, direction, slow)
	inv -= dt
	barrier_left = maxf(0, barrier_left - dt)
	skill_cd -= dt
	flash -= dt
	for fx in effects:
		fx.t -= dt
	effects = effects.filter(func(f): return f.t > 0)
	trial_pos.x = 492 + 128 * sin(trial_time * 0.68)
	if trial_time >= 0.5 + trial_wave * 1.85:
		trial_bloom()
		trial_wave += 1
	trial_watch -= dt
	if levels[2] and trial_watch <= 0:
		trial_watch = watch_period()
		var r = watch_radius()
		sp = minf(100, sp + 2 * erase(r, false, true))
		effect(player, player, HUES[2], r)
	field.advance(dt, AREA)
	for b in field.bullets:
		if not b.alive:
			continue
		var d = player.distance_to(b.pos)
		if d < 10:
			b.alive = false
			if inv <= 0:
				inv = 1.55
				impact()
				trial_hits += 1
				if trial_hits > (1 if trial == Trial.SAFE else 0):
					finish_trial()
					return
		elif d < 36 and not b.grazed and inv <= 0:
			b.grazed = true
			trial_grazes += 1
			cue("graze", 1.0 + 0.08 * (trial_grazes % 6))
			sp = minf(100, sp + 4)
			magic.near_miss(player, b.pos)
	if trial_time >= TRIAL_SECONDS:
		finish_trial()


func pick(index):
	if not trial_active:
		super.pick(index)


func reroll(index):
	if mode != Mode.GIFT or not reward_available or trial != Trial.SAFE:
		return
	var other = range(CARDS.size()).filter(func(i): return levels[i] < 2 and i not in offers)
	if other.is_empty():
		return
	offers[index] = other.pick_random()
	reward_available = false
	reward_used = true


func nominate(id):
	if mode != Mode.NOMINATE or not reward_available or trial != Trial.BOLD:
		return
	if levels[id] >= 2 or id in offers:
		return
	offers[2] = id
	reward_available = false
	reward_used = true
	mode = Mode.GIFT


func pick_gift(index):
	if mode != Mode.GIFT:
		return
	gift_id = offers[index]
	mode = Mode.PLAY
	pick(index)
	reward_available = false
	pact_choices = [Pact.MIST, Pact.NIGHT, Pact.SNOW]
	pact_choices.shuffle()
	pact_choices[2] = Pact.NONE
	mode = Mode.CONTRACT


func enter_hall(index):
	if mode != Mode.CONTRACT:
		return
	pact = pact_choices[index]
	mode = Mode.PLAY
	player = Vector2(492, 490)
	barrier_left = 0
	hp = mini(5, hp + 2)
	inv = 2
	pact_cd = 1.5
	announce("冰晶回廊  ·  " + PACT_NAMES[pact])


func damage(e, amount, source = -1):
	var alive = e.hp > 0
	super.damage(e, amount, source)
	if not alive or e.hp > 0 or e.big:
		return
	if pact == Pact.MIST:
		field.fan(e.p, 0, 3, TAU / 3, 94, true)
	elif pact == Pact.SNOW:
		snow.append({p = e.p, t = 3.0})


func graze():
	var before = stack
	super.graze()
	if pact == Pact.SNOW and stack == 0 and before > 0:
		var removed = erase(105, false)
		if removed > 0:
			pact_uses += 1
			effect(player, player, HUES[5], 105)


func attacks(dt):
	super.attacks(dt)
	if pact == Pact.MIST:
		pact_cd -= dt
		var target = nearest(player)
		if pact_cd <= 0 and target:
			pact_cd = 3
			pact_uses += 1
			effect(target.p, target.p, HUES[1], 128, 0.5)
			for e in enemies:
				if e.p.distance_to(target.p) <= 128:
					damage(e, 70)


func waves(dt):
	if phase < 3:
		super.waves(dt)
		return
	hall_time += dt
	if phase == 3:
		if hall_time < HALL_SECONDS:
			director.dispatch(self, hall_time, true)
			super.waves(dt)
			return
		prepare_retreat()
		clear_arena()
		phase = 4
		perfect = true
		boss = {p = Patterns.position(phase, 0), hp = CORE_HP, blink = 0.0, big = true, r = 36}
		enemies.append(boss)
		phase_time = 0
		begin_intro()
		return
	boss.blink -= dt
	Patterns.step(self)
	if boss.hp > 0 and boss.p.distance_to(player) < 40:
		hurt(true)


func step(dt, direction, slow):
	if mode != Mode.PLAY:
		return
	if trial_active:
		trial_step(dt, direction, slow)
		return
	for patch in snow:
		patch.t -= dt
	snow = snow.filter(func(p): return p.t > 0)
	if snow.any(func(p): return player.distance_to(p.p) < 70):
		direction *= 0.6
	if pact == Pact.NIGHT:
		var beat = fmod(hall_time, 5.0)
		night_stop = beat >= 3.2 and beat < 4
		bullet_speed = 0.0 if night_stop else (1.45 if beat >= 4.0 else 1.0)
	super.step(dt, direction, slow)
