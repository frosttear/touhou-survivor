extends "res://battle.gd"

const Finale = preload("res://boss_finale.gd")
var finale: Finale

const TRIAL_SECONDS := 12.0
const TRIAL_HITS := 1
const TRIAL_GRAZES := 8
const HALL_SECONDS := 28.0
const CORE_HP := 2600
const TRIAL_OBJECTIVES = ["受击不超过 1 次", "无伤擦过 8 颗不同的弹"]
const TRIAL_RULE = "仅可移动、低速和擦弹  ·  射击、援助、羁绊、珍宝、技能与符卡封印"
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
const TRIAL_INTRO = 2.2
const TRIAL_BREAK = 0.85
const RING_CENTER = Vector2(492, 360)
var trial_intro := 0.0
var trial_break := 0.0
var trial_rings := []
var trial_ice := PackedVector2Array()
var reversed_ice := false
var reward_available := false
var reward_used := false
var opening = false
var opening_pact = 2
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
	trial_rings.clear()
	trial_ice.clear()
	trial = Trial.SKIP
	trial_time = 0
	trial_hits = 0
	trial_grazes = 0
	trial_success = false
	reward_available = false
	reward_used = false
	opening = false
	pact = Pact.NONE
	pact_choices.clear()
	hall_time = 0
	pact_cd = 0
	pact_uses = 0
	snow.clear()
	night_stop = false
	saved.clear()


func practice_trial(path):
	start_run()
	spell_lab = true
	phase = 3
	mode = Mode.FORK
	choose_trial(path)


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
	clear_mastery()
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
	if finale.timeout and silent_ok and ceasefire:
		silent_count += 1
		finish_text = "无射击收取"
		cue("capture")
	silent_ok = false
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
		# Keep earned road offers independent of the treasure draw.
		limits = limits.filter(func(n): return n <= kills)
		limits.append(kills + 22)
		draft()
		mode = Mode.FORK


func choose_trial(index):
	if mode != Mode.FORK:
		return
	trial = index
	if index == Trial.SKIP:
		after_trial()
		return
	# Keep the expedition untouched while the exhibition runs.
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
	trial_intro = TRIAL_INTRO
	trial_break = 0
	trial_time = 0
	trial_grazes = 0
	trial_hits = 0
	trial_rings.clear()
	trial_ice.clear()
	reversed_ice = false
	cue("declare")
	player = Vector2(492, 492)
	inv = 0
	barrier_left = 0
	mode = Mode.PLAY


func finish_trial():
	if not trial_active:
		return
	trial_active = false
	trial_petals.clear()
	trial_rings.clear()
	trial_ice.clear()
	trial_success = (
		trial_time >= TRIAL_SECONDS
		and (
			trial_hits <= TRIAL_HITS
			if trial == Trial.SAFE
			else trial_hits == 0 and trial_grazes >= TRIAL_GRAZES
		)
	)
	reward_available = trial_success and not spell_lab
	clear_arena()
	for key in saved:
		set(key, saved[key])
	saved.clear()
	if spell_lab:
		won = trial_success
		mode = Mode.RESULT
	else:
		after_trial()


const FINAL_REWARDS = [1500, 3500, 0]


func final_trial_bonus():
	return FINAL_REWARDS[trial] if act == 2 and trial_success else 0


func after_trial():
	begin_gift()


func skill_period():
	return super.skill_period() * (0.625 if pact == Pact.NIGHT else 1.0)


func activate():
	if trial_active or not skill_ready() or (hero == 1 and not nearest(player)):
		return
	super.activate()
	if pact == Pact.NIGHT and skill_cd > 0:
		pact_uses += 1


func spell():
	if not trial_active:
		super.spell()


func trial_grade():
	if not trial_success:
		return "未达成"
	if trial_hits > 0:
		return "B"
	return "S" if trial_grazes >= TRIAL_GRAZES else "A"


func trial_stage():
	if trial_time < 4:
		return "六瓣冰花"
	if trial_time < 4.65:
		return "冻结"
	if trial_time < 8:
		return "逆流"
	return "冰环收束"


func reverse_shards():
	reversed_ice = true
	trial_petals.clear()
	for b in field.bullets:
		b.velocity = -b.direction * b.velocity.length() * 1.15
		b.cast = false
		b.origin = b.pos - b.velocity * 0.28
		b.spin = 0
		b.age = 0
		b.ink = Field.LILAC
		b.sprite = 4


func close_rings():
	# Keep the gaps aligned between rings, including the leading gold edges.
	var elapsed = trial_time - 8.0
	if not trial_rings:
		field.clear()
		var stride = 16 if trial == Trial.BOLD else 14
		for wave in 5:
			for i in 6 * stride:
				if i % stride < 4:
					continue
				var edge = i % stride == 4 or i % stride == stride - 1
				var ink = Field.GOLD if edge else (Field.ICE if wave % 2 == 0 else Field.LILAC)
				field.shard(RING_CENTER, Vector2.RIGHT, ink)
				var b = field.bullets.back()
				trial_rings.append(
					{
						bullet = b,
						radius = 600.0 + 125.0 * wave,
						angle = TAU * (i - 1.5) / (6 * stride)
					}
				)
	field.bullets.clear()
	for shard in trial_rings:
		var b = shard.bullet
		if not b.alive:
			continue
		var radius = shard.radius - elapsed * 192.0
		if radius < 0:
			continue
		var d = Vector2.from_angle(shard.angle + elapsed * 0.46)
		b.pos = RING_CENTER + d * radius
		b.direction = -d
		# Predict the rim crossing without shifting the rotating gaps.
		if not b.cast:
			var future = elapsed + Field.WARMUP
			var entry = (
				RING_CENTER
				+ Vector2.from_angle(shard.angle + future * .46) * (shard.radius - future * 192)
			)
			if not AREA.has_point(entry) and not AREA.has_point(b.pos):
				continue
			b.origin = entry if not AREA.has_point(b.pos) else b.pos
			b.cast = true
			shard.first = future if not AREA.has_point(b.pos) else elapsed
		b.hold = maxf(0, shard.first - elapsed)
		b.age = maxf(0, elapsed - shard.first)
		if b.hold > 0:
			b.pos = b.origin
		if AREA.has_point(b.pos):
			field.bullets.append(b)
	field.queue_redraw()


func break_ice():
	trial_break = TRIAL_BREAK
	focus = false
	trial_rings.clear()
	trial_ice.clear()
	for b in field.bullets:
		if b.alive:
			trial_ice.append(b.pos)
	field.clear()
	trial_petals.clear()
	cue("capture" if trial_time >= TRIAL_SECONDS else "breaks")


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
	if trial_intro > 0:
		trial_intro = maxf(0, trial_intro - dt)
		return
	if trial_break > 0:
		trial_break = maxf(0, trial_break - dt)
		if trial_break <= 0:
			finish_trial()
		return
	trial_time = minf(TRIAL_SECONDS, trial_time + dt)
	if trial_time >= TRIAL_SECONDS:
		break_ice()
		return
	magic.step(self, dt)
	move_player(dt, direction, slow)
	inv = maxf(0, inv - dt)
	flash -= dt
	for fx in effects:
		fx.t -= dt
	effects = effects.filter(func(f): return f.t > 0)
	trial_pos.x = 492 + 98 * sin(minf(trial_time, 4) * PI / 4)
	if trial_time < 4:
		if trial_time >= 0.12 + trial_wave * 1.15:
			field.emitting = true
			trial_bloom()
			field.emitting = false
			trial_wave += 1
		field.advance(dt, AREA)
	elif trial_time >= 8:
		close_rings()
	elif trial_time >= 4.65:
		if not reversed_ice:
			reverse_shards()
		field.advance(dt, AREA)
	for b in field.bullets:
		if not b.alive or (b.cast and b.hold > 0):
			continue
		var d = player.distance_to(b.pos)
		if d < bullet_contact():
			b.alive = false
			if inv <= 0:
				inv = 1.55
				impact()
				trial_hits += 1
				if trial_hits > (TRIAL_HITS if trial == Trial.SAFE else 0):
					break_ice()
					return
		elif d < 36 and not b.grazed and inv <= 0:
			b.grazed = true
			trial_grazes += 1
			cue("graze", 1.0 + 0.08 * (trial_grazes % 6))
			magic.near_miss(player, b.pos)


func pick(index):
	if not trial_active:
		super.pick(index)


func begin_gift(first = false):
	opening = first
	treasures.deal()
	mode = Mode.GIFT


func start_classic():
	start_run()
	begin_gift(true)


func reroll(index):
	if mode == Mode.GIFT and reward_available and trial == Trial.SAFE and treasures.reroll(index):
		reward_available = false
		reward_used = true


func nominate(id):
	if mode == Mode.NOMINATE and reward_available and trial == Trial.BOLD and treasures.swap_in(id):
		reward_available = false
		reward_used = true
		mode = Mode.GIFT


func deploy_gift(index):
	if trial_active or practice or spell_lab or index < 0 or index >= standby.size():
		return
	if mode != Mode.PLAY and mode != Mode.CHOICE:
		return
	apply_aid(standby.pop_at(index))
	if mode == Mode.CHOICE:
		mode = choice_origin


func pick_gift(index):
	if mode != Mode.GIFT or index < 0 or index >= treasures.choices.size():
		return
	treasures.select(self, index)
	reward_available = false
	if opening:
		opening = false
		mode = Mode.PLAY
		return
	pact_choices = [Pact.MIST, Pact.NIGHT, Pact.SNOW]
	pact_choices.shuffle()
	pact_choices[2] = Pact.NONE
	mode = Mode.CONTRACT


func enter_hall(index):
	if mode != Mode.CONTRACT:
		return
	treasures.ward_used = false
	pact = pact_choices[index]
	mode = Mode.PLAY
	player = Vector2(492, 490)
	entry_origin = player
	barrier_left = 0
	hp = mini(5, hp + 2)
	inv = 2
	pact_cd = 1.5
	announce("冰晶回廊  ·  " + PACT_NAMES[pact])


func damage(e, amount, source = Origin.SHOT, link = -1):
	var alive = e.hp > 0
	super.damage(e, amount, source, link)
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
					damage(e, 70, Origin.PACT)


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
	var previous = boss.p
	Patterns.step(self)
	boss.motion = (boss.p - previous) / maxf(dt, 0.0001)
	if boss.hp > 0 and boss.p.distance_to(player) < boss.r + hit_radius():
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


func trial_summary():
	if trial == Trial.SKIP:
		return "跳过试炼"
	return TRIAL_NAMES[trial] + " · " + ("评级 " if trial_success else "") + trial_grade()
