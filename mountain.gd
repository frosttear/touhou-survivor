extends RefCounted

# The first three spells inherit the route. The last phrase is always the same.
const TITLES = ["合谣「三面回音壁」", "借声「隔山应答」", "初声「无人呼唤的山谷」"]
const PERIODS = [0.96, 0.92, 0.88, 0.74, 0.85, 0.53]


static func prepare(g):
	g.duration = 50 + 2 * g.card
	g.max_health = 6500 + 750 * g.card
	if g.card < 3:
		g.incident = g.itinerary[g.card]
		g.spell_label = "再演「" + g.Incidents.NAMES[g.incident] + "的余响」"
	else:
		g.spell_label = TITLES[g.card - 3]
		if g.card == 4 and g.mimics:
			g.spell_label = "借声「" + g.CARDS[g.mimics[0]] + "的回音」"


static func dialogue(g):
	match g.card:
		0:
			return [
				[3, "红雾也好，春雪也好，大家一听就知道是谁。"],
				[g.hero, "可今天这三件事，谁都没认领。"],
				[3, "你终于肯来问我了。再听一遍，这次可要记住呀。"]
			]
		4:
			var name = g.ALLIES[g.mimics[0]] if g.mimics else "你"
			return [[3, "连" + name + "的声音也传到山里来了。听！"]]
		5:
			return [[g.hero, "听来听去，怎么唯独没听见你自己的声音？"], [3, "可山彦得等别人先开口……"], [3, "……这次，就由我先来。"]]
	return []


static func wave(g):
	var n = g.beat
	if g.phase_time < 0.6 + n * PERIODS[g.card] * (0.9 if g.hard else 1.0):
		return
	var p = g.boss.p
	var f = g.field
	match g.card:
		0, 1, 2:
			g.Incidents.motif(g, g.incident, p, n, 2)
			var side = 1 if n % 2 else -1
			f.fan(
				p + Vector2(196 * side, 0), PI / 2 + 0.5 * side * cos(n * 0.37), 7, 0.165, 142, true
			)
			if n % 3 == 2:
				f.fan(p, p.angle_to_point(g.player), 3, 0.16, 176)
		3:
			# Three voices alternate on the rim of a rotating triangle.
			for voice in 3:
				var a = n * 0.16 + voice * TAU / 3
				var pos = p + Vector2.from_angle(a) * 106
				if n % 3 == voice:
					g.Incidents.motif(g, g.itinerary[voice], pos, n, 1, true)
				else:
					f.fan(pos, a, 6, 0.16, 134, voice == 1)
			if n % 4 == 0:
				f.ring(p, 22, n * 0.12, 115)
		4:
			imitate(g, p, n)
		5:
			first_voice(g, p, n)
	g.beat += 1


static func imitate(g, p, n):
	var id = g.mimics[(n / 4) % g.mimics.size()] if g.mimics else 0
	var kind = [0, 1, 5, 3, 2, 6][id] if id < 6 else g.STYLES[id - 6]
	var f = g.field
	if n % 4 == 0:
		g.announce("借声  ·  " + g.CARDS[id] if g.mimics else "借声  ·  回音")
	for side in [-1, 1]:
		var source = p + Vector2(168 * side, 20)
		var aim = source.angle_to_point(g.player)
		match kind:
			0:
				for i in 8:
					f.fan(source, aim, 1, 0, 110 + 19 * i, true)
			1:
				f.ring(source, 16, n * 0.19, 140)
			2:
				f.fan(source, PI / 2 + 0.46 * side * cos(n * 0.31), 9, 0.08, 163, true)
			3:
				for i in 10:
					f.shard(
						source,
						Vector2.from_angle(aim + side * (i - 5) * 0.15) * (182 - i * 6),
						g.Field.LILAC,
						side * 0.51
					)
			4:
				f.fan(source, aim, 9, 0.17, 153)
			5, 6:
				for i in 12:
					var a = i * TAU / 12 + n * 0.15
					f.shard(
						source,
						Vector2.from_angle(a) * 133,
						g.Field.GOLD if kind == 5 else g.Field.ICE,
						0,
						side * (0.86 if kind == 5 else -0.56)
					)
	f.ring(p, 12, n * 0.34, 105)


static func first_voice(g, p, n):
	# Paired lobes open like wings, then fold into a quiet central echo.
	var f = g.field
	var step = n % 16
	if step < 12:
		for side in [-1, 1]:
			var a = PI / 2 + side * (0.21 + step * 0.115)
			var wing = p + Vector2.from_angle(a) * 54
			for i in 11:
				var angle = a + side * (i - 5) * 0.123
				var speed = 110 + 56 * cos((i - 5) * 0.32)
				f.shard(
					wing,
					Vector2.from_angle(angle) * speed,
					g.Field.ICE if side < 0 else g.Field.ROSE,
					-side * 0.55
				)
	if step in [0, 4, 8, 12, 13, 14]:
		for i in 28:
			var a = TAU * i / 28 + 0.105 * (n / 16)
			f.shard(
				p,
				Vector2.from_angle(a) * (105 if step < 12 else 120 + 10 * (step - 12)),
				g.Field.GOLD,
				0.18 * sin(3 * a)
			)


# A lacquered, hollow bell mask with two crests, shared by dialogue and battle.
static func mask(g, p, t, blink):
	var c = g.canvas
	var gold = g.WHITE if blink else g.GOLD
	var face = Color("392344")
	for side in [-1, 1]:
		var ink = g.ROSE if side > 0 else g.SKY
		for j in 3:
			var radius = 40 + j * 9 + sin(t * 3 + j) * 3
			var a = PI if side < 0 else 0
			c.draw_arc(p, radius, a - 0.78, a + 0.78, 25, Color(ink, 0.86 - j * 0.17), 2, true)
		var stem = p + Vector2(25 * side, -5)
		var tip = p + Vector2(side * (42 + sin(t * 2) * 3), -52)
		c.draw_colored_polygon(PackedVector2Array([stem, p + Vector2(6 * side, -19), tip]), ink)
		c.draw_line(stem, tip, gold, 2, true)
		c.draw_line(stem, p + Vector2(side * 30, 34), gold, 2, true)
		g.diamond(p.x + side * 30, p.y + 37, 5, ink)
	c.draw_circle(p, 33, gold)
	c.draw_circle(p, 30, face)
	g.diamond(p.x, p.y - 13, 10, gold)
	g.diamond(p.x, p.y - 13, 6, face)
	for side in [-1, 1]:
		c.draw_line(p + Vector2(21 * side, -5), p + Vector2(7 * side, 6), g.WHITE, 4, true)
		c.draw_line(p + Vector2(14 * side, 6), p + Vector2(18 * side, 12), g.ROSE, 2, true)
	c.draw_arc(p + Vector2(0, 10), 9, 0.35, PI - 0.35, 18, gold, 2, true)
