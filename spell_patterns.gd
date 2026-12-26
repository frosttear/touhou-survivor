extends RefCounted

const Field = preload("res://addons/danmaku/field.gd")
# One phrase covers three bars. The drum pattern subdivides each beat in three.
const BEAT := 0.45
const STAY := 8 * BEAT
const CYCLE := 12 * BEAT
const STOPS := [Vector2.ZERO, Vector2(110, -18), Vector2(0, 14), Vector2(-110, -18)]
const CUES := [5 * BEAT / 3, 3 * BEAT, 16 * BEAT / 3, 7 * BEAT]


static func position(phase, elapsed):
	var center = Vector2(492, 275 if phase == 4 else 260)
	var index = floori(elapsed / CYCLE) % STOPS.size()
	var slide = smoothstep(STAY, CYCLE, fmod(elapsed, CYCLE))
	return center + STOPS[index].lerp(STOPS[(index + 1) % STOPS.size()], slide)


static func step(g):
	g.field.emitting = true
	emit_cues(g)
	g.field.emitting = false


static func emit_cues(g):
	g.boss.p = position(g.phase, g.phase_time)
	# Dispatch each cue once, including when the tick lands on a boundary.
	while true:
		var cycle = floori(float(g.pattern_cue) / CUES.size())
		var i = g.pattern_cue % CUES.size()
		var at = cycle * CYCLE + CUES[i]
		if g.phase_time + 1e-7 < at:
			return
		g.pattern_cue += 1
		var p = position(g.phase, at)
		var turn = -1 if cycle % 2 else 1
		var a = cycle * PI / 10
		if g.hard and i in [1, 3]:
			# Weave paired rays through the negative spaces between lobes.
			var arms = 5 if g.phase == 2 else 6
			for j in arms:
				var ray = a + (j + 0.5) * TAU / arms
				for side in [-1, 1]:
					g.field.shard(
						p, Vector2.from_angle(ray + side * 0.075) * 182, Field.ROSE, turn * 0.18
					)
		match g.phase:
			1:
				if i == 0:
					wheel(g.field, p, a, turn)
				elif i == 2:
					wheel(g.field, p, a + PI / 6, -turn)
			2:
				if i < 2:
					flower(g.field, p, a + i * PI / 5, turn if i == 0 else -turn, i == 1)
				else:
					buds(g.field, p, a + (i - 2) * PI / 5)
			4:
				if i == 0 or i == 2:
					snow(g.field, p, a + (PI / 6 if i == 2 else 0), turn if i == 0 else -turn)
				elif g.boss.hp < g.CORE_HP / 2:
					for j in 6:
						g.field.shard(p, Vector2.from_angle(a + j * PI / 3) * 170, Field.GOLD)


# Three broken concentric rings counter-rotate, leaving six open sectors.
static func wheel(field, p, angle, turn):
	for arm in 6:
		var base = angle + arm * TAU / 6
		for layer in 3:
			var n = 6 - 2 * layer
			var speed = 131 - layer * 31
			for j in n:
				var a = base + (j - (n - 1) * 0.5) * (0.13 + 0.045 * layer)
				var spin = (0.52 if layer != 1 else -0.52) * turn
				var ink = Field.GOLD if j == 0 else (Field.ICE if layer != 1 else Field.LILAC)
				field.shard(p, Vector2.from_angle(a) * speed, ink, spin)


# Mirror two lobes about each radius. A second flower unfolds between the first five petals.
static func flower(field, p, angle, turn, pink):
	for petal in 5:
		var d = Vector2.from_angle(angle + TAU * petal / 5)
		for j in range(1, 12):
			var u = j / 12.0
			var velocity = (
				d * (58 + 92 * pow(sin(PI * u), 1.6)) + d.orthogonal() * sin(TAU * u) * 28
			)
			var ink = Field.GOLD if j == 6 else (Field.ROSE if pink else Field.ICE)
			field.shard(p, velocity, ink, turn * 0.35)


static func buds(field, p, angle):
	for petal in 5:
		for side in [-1, 1]:
			var d = Vector2.from_angle(angle + TAU * petal / 5 + side * 0.10)
			field.shard(p, d * 143, Field.LILAC, side * 0.15)


# Six mirrored boughs. The paired branches refract in opposite directions.
static func snow(field, p, angle, turn):
	for arm in 6:
		var d = Vector2.from_angle(angle + arm * TAU / 6)
		for j in 6:
			field.shard(p, d * (64 + 21 * j), Field.GOLD if j == 5 else Field.ICE, 0, turn * 0.38)
		for joint in [106, 148]:
			for side in [-1, 1]:
				for k in [1, 2]:
					var velocity = d * (joint - k * 14) + d.orthogonal() * (side * k * 17)
					field.shard(
						p, velocity, Field.ROSE if side > 0 else Field.LILAC, 0, side * 0.72
					)
