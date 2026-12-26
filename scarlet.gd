extends RefCounted

const NAMES = [["交叉", "彩窗", "移窗"], ["斜雨", "钟摆", "报时"], ["穿梭", "对织", "展翼"], ["结茧", "回卷", "破茧"]]
const COLORS = [Color("ff9eab"), Color("83dafa"), Color("ffc872")]
const Timeline = preload("res://spell_timeline.gd")
const LEAD = Timeline.LEAD
# Time fractions within a verse. Entries are actions, never looped.
const CUES = [
	[0.0, 0.09, 0.19, 0.36, 0.53, 0.62, 0.79],
	[0.0, 0.15, 0.23, 0.32, 0.51, 0.65, 0.72, 0.84],
	[0.0, 0.07, 0.19, 0.31, 0.42, 0.58, 0.67, 0.74, 0.86]
]
# Each line is a scored phrase. Paired gestures alternate their handedness.
enum {
	CROSS,
	ARCH,
	GLASS,
	SEAM,
	LACE,
	RAIN,
	PENDULUM,
	DIAL,
	HAND,
	THREAD,
	LOOM,
	WING,
	COCOON,
	CURL,
	BLOOM
}
const SCORE = [
	[
		[CROSS, ARCH, CROSS, SEAM, ARCH, LACE, CROSS],
		[GLASS, ARCH, SEAM, ARCH, GLASS, LACE, CROSS, SEAM],
		[SEAM, CROSS, ARCH, GLASS, SEAM, LACE, ARCH, CROSS, GLASS]
	],
	[
		[RAIN, RAIN, ARCH, PENDULUM, RAIN, HAND, DIAL],
		[PENDULUM, HAND, PENDULUM, RAIN, DIAL, HAND, ARCH, PENDULUM],
		[DIAL, HAND, HAND, RAIN, PENDULUM, DIAL, RAIN, HAND, DIAL]
	],
	[
		[THREAD, THREAD, CROSS, LOOM, THREAD, ARCH, WING],
		[LOOM, CROSS, THREAD, LOOM, WING, THREAD, CROSS, LACE],
		[WING, THREAD, THREAD, LOOM, CROSS, WING, ARCH, LOOM, WING]
	],
	[
		[COCOON, THREAD, LACE, COCOON, CURL, ARCH, BLOOM],
		[CURL, COCOON, THREAD, CURL, BLOOM, LACE, THREAD, CURL],
		[BLOOM, ARCH, WING, CURL, LOOM, BLOOM, CROSS, WING, BLOOM]
	]
]


static func verse(g):
	return Timeline.section(g, CUES.size())


static func wave(g):
	var n = Timeline.next_action(g, CUES)
	if n < 0:
		return
	var stage = verse(g)
	var origin = g.boss.p
	if g.card == 3 and stage == 2:
		match n:
			1:
				g.Manor.knives(g, origin, n, 0.72)
			3:
				fire(g, origin, GLASS, stage, n)
			7:
				fire(g, origin, WING, stage, n)
			_:
				fire(g, origin, SCORE[g.card][stage][n], stage, n)
	else:
		fire(g, origin, SCORE[g.card][stage][n], stage, n)


static func seam(g, n, road):
	var gap = 492 + 176 * sin(n * PI / 6)
	for i in 21:
		var x = 62 + i * 43
		if abs(x - gap) > (100 if road else 72) and (not road or i % 2 == 0):
			g.field.shard(Vector2(g.lane(x), 80), Vector2(0, 110 if road else 131), g.Field.ICE)


# Sample outlines in velocity space. The entire silhouette opens in flight.
static func fire(g, p, action, stage, n):
	var f = g.field
	var side = 1 if n % 2 == 0 else -1
	var turn = n * PI / 12 + stage * 0.19
	var drift = sin(turn * 2) * 132
	var center = p + Vector2(drift, 0)
	var speed = 1.08 if g.hard else 1.0
	match action:
		CROSS:
			g.Incidents.motif(g, 0, p, n + stage, stage)
		SEAM:
			seam(g, n, false)
		ARCH:
			for s in [-1, 1]:
				for j in 10:
					var u = j / 9.0
					var v = Vector2(s * (16 + 92 * u), 85 + 98 * u * u)
					f.shard(center, v * speed, f.GOLD if j % 3 == 0 else f.ROSE, s * side * 0.18)
		GLASS, LACE, BLOOM:
			var petals = 4 if action == GLASS else (6 if action == LACE else 7)
			var count = petals * 7
			for j in count:
				var a = j * TAU / count
				var r = 78 + 87 * pow(absf(cos(a * petals / 2)), 1.6)
				var v = Vector2.from_angle(a + turn) * r
				var ink = f.ROSE if j % 7 in [0, 1, 6] else (f.LILAC if action == LACE else f.GOLD)
				if action == BLOOM:
					f.shard(center, v * speed, ink, 0, side * 0.94)
				else:
					f.shard(center, v * speed, ink, side * (0.48 if action == LACE else 0.1))
		RAIN:
			for j in 16:
				var x = 64 + j * 56
				var v = Vector2(side * (38 + 12 * stage), 132 + 24 * sin(j * PI / 4))
				f.shard(
					Vector2(g.lane(x), 70 + 26 * cos(j * PI / 4 + turn)),
					v * speed,
					f.ICE if j % 4 else f.GOLD
				)
		PENDULUM:
			var tilt = 0.78 * cos(turn * 1.7)
			for j in range(-10, 11):
				var a = PI / 2 + tilt + j * 0.058
				f.shard(
					p,
					Vector2.from_angle(a) * (182 - abs(j) * 6) * speed,
					f.ROSE if j % 2 else f.GOLD,
					-tilt * 0.63
				)
		DIAL:
			for j in 12:
				var d = Vector2.from_angle(j * TAU / 12)
				for r in [61, 73, 85]:
					f.shard(
						center, (Vector2(0, 126) + d * r) * speed, f.ROSE if j % 3 == 0 else f.GOLD
					)
		HAND:
			for s in [-1, 1]:
				var d = Vector2.from_angle(PI / 2 + s * (0.33 + 0.07 * n))
				for j in 9:
					f.shard(center, d * (70 + 15 * j) * speed, f.GOLD if s > 0 else f.ICE, s * 0.25)
		THREAD, LOOM:
			for s in [-1, 1]:
				if action == THREAD and s != side:
					continue
				var q = p + Vector2(s * g.AREA.size.x / 944 * (270 + 44 * sin(turn)), 0)
				for j in 15:
					var a = PI / 2 + s * (0.1 + j * 0.07)
					var r = 129 + 31 * sin(j * PI / 7 + turn)
					f.shard(
						q,
						Vector2.from_angle(a) * r * speed,
						f.ROSE if s > 0 else f.ICE,
						s * side * 0.38
					)
		WING:
			for s in [-1, 1]:
				for j in 14:
					var u = j / 13.0
					var x = 13 + u * 136
					var edge = 131 - 70 * sin(u * PI / 2)
					f.shard(p, Vector2(s * x, edge) * speed, f.LILAC, s * 0.12 * side)
					if j < 13:
						var scallop = 28 * absf(sin(3 * PI * u))
						f.shard(
							p,
							Vector2(s * x, edge + scallop + 54 * (1 - u)) * speed,
							f.ROSE,
							s * 0.12 * side
						)
		COCOON, CURL:
			for s in [-1, 1]:
				var q = p + Vector2(s * (186 + 48 * sin(turn)), 0)
				for j in 18:
					var a = TAU * j / 18
					var v = Vector2.from_angle(a + s * turn) * (120 + 24 * cos(3 * a))
					if action == COCOON:
						f.shard(q, v * speed, f.LILAC, s * 0.47)
					else:
						f.shard(q, v * speed, f.ICE, 0, s * side * 1.28)


static func indicator(g):
	var stage = verse(g)
	var ink = g.stage_colors()[stage]
	var age = g.phase_time - stage * g.duration / 3.0
	g.label("第%d段 · %s" % [stage + 1, g.stage_names()[stage]], 596, 44, 17, ink, 128, g.RIGHT)
	var remaining = (stage + 1) * g.duration / 3.0 - g.phase_time
	if stage < 2 and remaining < 1.1:
		g.hud.draw_arc(
			g.boss.p, 66, 0, TAU * (1 - remaining / 1.1), 56, g.stage_colors()[stage + 1], 2, true
		)
	if stage and age < LEAD:
		var radius = 48 + age / LEAD * 60
		g.hud.draw_arc(g.boss.p, radius, 0, TAU, 64, Color(ink, 1 - age / LEAD), 3, true)
