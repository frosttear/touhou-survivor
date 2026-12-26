extends RefCounted

const SKILL_TIME := 1.2
const SPELL_TIME := 1.8
const PULSE := 0.12
const SEAL_LAUNCH := 0.46
const SEAL_HIT := 1.14
const GRAZE_TIME := 0.46
const ORBS := 8

var beams := []
var seal := {}
var graze_time := 0.0
var graze_count := 0
var sparks := []


func clear():
	beams.clear()
	seal.clear()
	sparks.clear()
	graze_time = 0.0
	graze_count = 0


func fire(g, ultimate, echo = false):
	var target = g.nearest(g.player)
	if not target and not ultimate:
		return false
	var direction = g.player.direction_to(target.p) if target else Vector2.UP
	# Lock the heading once. Moving the ship moves the entire hit area.
	g.cue("cannon", 1.0 if ultimate else 1.5)
	beams.append(
		{
			axis = Vector2.UP if direction.is_zero_approx() else direction,
			wide = ultimate,
			echo = echo,
			blast_hits = [],
			radius = 91.0 if ultimate else 52.0,
			duration = 0.48 if echo else (SPELL_TIME if ultimate else SKILL_TIME),
			age = 0.0,
			pulses = 0,
			rated = false
		}
	)
	return true


func start_spell(g):
	if g.hero == 0:
		g.cue("shield", 1.25)
		seal = {age = 0.0, targets = [], origin = g.player, hits = []}
	else:
		fire(g, true)
	# Both spells have an immediate field-wide blast before their follow-up.
	for e in g.enemies:
		g.damage(e, 50, g.Origin.SPELL)


func pulse(g, b):
	var end = g.player + b.axis * 1400
	if not b.echo and not b.wide and not g.pools.is_empty():
		g.sweep_fire(b, end)
	var count = 0
	for e in g.enemies:
		if e.hp <= 0 or (e.p - g.player).dot(b.axis) < -e.r:
			continue
		var contact = Geometry2D.get_closest_point_to_segment(e.p, g.player, end)
		if contact.distance_to(e.p) < b.radius + e.r:
			g.damage(
				e,
				16 if b.wide else 19,
				g.Origin.ECHO if b.echo else (g.Origin.SPELL if b.wide else g.Origin.SKILL)
			)
			count += 1
	if count >= 3 and not b.rated:
		b.rated = true
		g.rate(5, "贯穿  ×  %d" % count)


func advance_beams(g, dt):
	for b in beams:
		b.age += dt
		# Count elapsed pulses rather than rendered frames. Catch up on long steps.
		var due = floori((minf(b.age, b.duration) + 1e-7) / PULSE)
		while b.pulses < due:
			pulse(g, b)
			b.pulses += 1
	beams = beams.filter(func(b): return b.age + 1e-7 < b.duration)


func seal_destination(i):
	if not seal.hits.is_empty():
		return seal.hits[i]
	if not seal.targets.is_empty():
		return seal.targets[i % seal.targets.size()].p
	return seal.origin + Vector2.from_angle(i * TAU / ORBS) * 270


func advance_seal(g, dt):
	var before = seal.age
	seal.age += dt
	if before < SEAL_LAUNCH and seal.age >= SEAL_LAUNCH:
		seal.origin = g.player
		seal.targets = g.enemies.filter(func(e): return e.hp > 0).slice(0, ORBS)
	if before < SEAL_HIT and seal.age >= SEAL_HIT:
		g.cue("seal")
		# Each enemy is sealed once, even when all eight orbs converge on one boss.
		var destinations = []
		for i in ORBS:
			destinations.append(seal_destination(i))
		seal.hits = destinations
		seal.targets.clear()
		for e in g.enemies:
			if e.hp > 0:
				g.effect(e.p, e.p, Color("ffb2ca"), 72, 0.46)
				g.damage(e, 190, g.Origin.SPELL)
	if seal.age + 1e-7 >= SPELL_TIME:
		seal.clear()


func near_miss(player, pos):
	graze_count = graze_count + 1 if graze_time > 0.16 else 1
	graze_time = GRAZE_TIME
	if sparks.size() >= 12:
		sparks.pop_front()
	sparks.append({pos = pos, angle = player.angle_to_point(pos), age = 0.0})


func step(g, dt):
	graze_time = maxf(0, graze_time - dt)
	if not sparks.is_empty():
		for spark in sparks:
			spark.age += dt
		sparks = sparks.filter(func(s): return s.age < 0.27)
	if not beams.is_empty():
		advance_beams(g, dt)
	if not seal.is_empty():
		advance_seal(g, dt)
