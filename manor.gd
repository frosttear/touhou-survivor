extends RefCounted

const STOPS = [0, 12, 26, 40, 65]
const PLACES = ["红雾湖畔", "洋馆外庭", "彩窗长廊", "红魔馆大厅", "钟楼"]
const VOICE = [["时间，停在这里。", "听，钟声又响了。"], ["水与火，换位。", "七曜，依次展开。"], ["跟得上我的翅膀吗？", "月光会指出枪尖的方向。"]]
const NIGHT = Color("0a0a21")
const BRASS = Color("c38b5e")
const WINE = Color("671938")


static func location(t):
	for i in range(4, 0, -1):
		if t >= STOPS[i]:
			return i
	return 0


static func ring(g, p, r, angle, ink):
	g.draw_arc(p, r, 0, TAU, 72, ink, 2, true)
	g.draw_arc(p, r * 0.88, 0, TAU, 72, ink, 1, true)
	for i in 12:
		var v = Vector2.from_angle(i * PI / 6 + angle)
		g.draw_line(p + v * r * .72, p + v * r * .94, ink, 3 if i % 3 == 0 else 1.4, true)
	for a in [angle, angle * 0.12 + 2.0]:
		g.draw_line(p, p + Vector2.from_angle(a) * r * .69, ink, 3, true)


static func backdrop(g):
	var t = g.director.Road.scenery_time(g)
	var r = Rect2(0, 0, 984, 720)
	var garden = smoothstep(9, 14, t)
	var inside = smoothstep(22, 28, t)
	var hall = smoothstep(36, 41, t)
	var tower = smoothstep(59, 65, t)
	g.draw_texture_rect(g.BG, r, false)
	g.draw_rect(r, Color(WINE, 0.24))
	g.draw_set_transform(
		Vector2(492, 285), 0, Vector2.ONE * (0.79 + 0.21 * garden + 0.006 * minf(t, 26))
	)
	var tex = g.Incidents.ATLAS[0]
	g.draw_texture_rect_region(
		tex,
		Rect2(-492, -285, 984, 720),
		Rect2(Vector2(3, 3), tex.get_size() * 0.5 - Vector2(6, 6)),
		Color(1, 1, 1, garden)
	)
	g.draw_set_transform(Vector2.ZERO)
	if inside < 1:
		for i in 36:
			var x = i * 30 - 40
			var y = 586 + 26 * garden + 4 * sin(i + t)
			g.draw_line(
				Vector2(x, y),
				Vector2(x, y - 44 - 18 * cos(i * .6)),
				Color(NIGHT, garden * (1 - inside)),
				5
			)
			g.diamond(x, y - 45 - 18 * cos(i * .6), 4, Color(BRASS, garden * (1 - inside)))
		for i in 3:
			var p = Vector2(fposmod(t * 22 + i * 365, 1350) - 180, 515 + i * 61)
			g.draw_set_transform(p, 0, Vector2(3.7, 0.5))
			g.draw_circle(Vector2.ZERO, 134, Color(WINE, 0.17))
			g.draw_set_transform(Vector2.ZERO)
	if inside > 0:
		g.draw_rect(r, Color(NIGHT, inside * 0.93))
		for i in range(-2, 3):
			var x = 492 + i * (204 + 48 * hall)
			var y = 218 + 35 * hall + sin(t * .23) * 18
			var c = Color(BRASS, inside * (1 - tower) * 0.37)
			g.draw_rect(Rect2(x - 77, y, 154, 296), Color(WINE, inside * (1 - tower) * .58))
			g.draw_arc(Vector2(x, y), 77, PI, TAU, 32, c, 3, true)
			for j in range(-2, 3):
				var k = x + j * 38
				g.draw_line(Vector2(k, y - sqrt(5929 - 1444 * j * j)), Vector2(k, 514), c, 2, true)
			for j in 3:
				var cy = y + 42 + j * 95
				g.diamond(x, cy, 45, c)
				g.diamond(x, cy, 40, Color(NIGHT, inside * (1 - tower) * .85))
				g.diamond(x, cy, 25, Color(g.ROSE, c.a * .75))
		for i in range(-6, 7):
			g.draw_line(
				Vector2(492 + i * 80, 522),
				Vector2(492 + i * 232, 720),
				Color(BRASS, inside * .22),
				1.5
			)
		for i in 6:
			var y = 522 + pow(fposmod(i + t * .36, 6) / 6, 2) * 198
			g.draw_line(Vector2(0, y), Vector2(984, y), Color(BRASS, inside * .16))
		for side in [-1, 1]:
			var x = 492 + side * (312 + 105 * hall)
			g.draw_rect(Rect2(x - 32, 0, 64, 527), Color(WINE, .86 * inside))
			for j in [-30, 30]:
				g.draw_line(Vector2(x + j, 0), Vector2(x + j, 528), Color(BRASS, .52 * inside), 4)
			g.draw_line(Vector2(x, 0), Vector2(x, 278), Color(BRASS, inside), 2)
			g.diamond(x, 280, 20, Color(g.GOLD, .7 * inside))
		if tower > 0:
			var center = Vector2(492, 275)
			g.draw_circle(center, 235, Color(WINE, tower * .6))
			ring(g, center, 230, t * .15, Color(BRASS, tower * .7))
			for s in [-1, 1]:
				ring(g, center + Vector2(273 * s, 180), 93, -t * .3, Color(BRASS, tower * .32))
	g.draw_rect(r, Color(NIGHT, 0.36))


static func maid(g, p, size, flutter):
	g.draw_set_transform(p, 0, Vector2.ONE * size)
	for s in [-1, 1]:
		var tip = Vector2(s * 24, -9 + flutter * 5)
		g.draw_colored_polygon(
			PackedVector2Array([Vector2.ZERO, tip, Vector2(s * 16, 10)]), Color("87d3ea")
		)
	g.draw_colored_polygon(
		PackedVector2Array([Vector2(0, -11), Vector2(-15, 15), Vector2(15, 15)]), Color("524884")
	)
	g.diamond(0, 8, 9, g.WHITE)
	g.draw_circle(Vector2(0, -5), 10, Color("ffe2cc"))
	g.draw_arc(Vector2(0, -5), 9, PI * .92, PI * 2.08, 18, Color("adbed9"), 6)
	for j in range(-2, 3):
		g.draw_circle(Vector2(j * 4, -16 + j * j), 3.2, g.WHITE)
	for s in [-1, 1]:
		g.draw_circle(Vector2(s * 4, -4), 1.7, NIGHT)
	g.draw_set_transform(Vector2.ZERO)


static func actor(g, p, id, alpha = 1.0, shade = false):
	var ink = g.HUES[id] if not shade else Color("ff426e")
	var cloth = Color(ink.darkened(.48), alpha)
	var light = Color(ink, alpha)
	var trim = Color(g.WHITE if not shade else g.ROSE, alpha)
	var sway = sin(g.time * 4)
	g.draw_set_transform(p, 0, Vector2.ONE)
	for side in [-1, 1]:
		if id == 6:
			var wing = PackedVector2Array(
				[
					Vector2(9, 0),
					Vector2(37, -27),
					Vector2(67, -33 + sway * 10),
					Vector2(56, -4),
					Vector2(38, -9),
					Vector2(32, 10)
				]
			)
			for i in wing.size():
				wing[i].x *= side
			g.draw_colored_polygon(wing, Color("581641", alpha))
			g.draw_polyline(wing, light, 2, true)
		elif id == 1:
			g.draw_rect(Rect2(side * 46 - 9, -4 + sway * 6, 18, 25), cloth)
			g.draw_rect(Rect2(side * 46 - 9, -4 + sway * 6, 18, 25), Color(BRASS, alpha), false, 2)
		else:
			for i in 3:
				g.draw_line(
					Vector2(side * (28 + i * 7), -10 + i * 6),
					Vector2(side * (46 + i * 7), 4 + i * 6),
					trim,
					3,
					true
				)
		g.draw_line(Vector2(side * 9, 12), Vector2(side * 12, 40), cloth, 7, true)
		g.draw_line(Vector2(side * 11, 4), Vector2(side * 29, 11 + side * 3 * sway), trim, 8, true)
	var skirt = PackedVector2Array(
		[Vector2(-11, -7), Vector2(11, -7), Vector2(30, 28), Vector2(0, 33), Vector2(-30, 28)]
	)
	g.draw_colored_polygon(skirt, cloth)
	g.draw_polyline(skirt, trim, 2, true)
	g.diamond(0, 14, 12, trim)
	var points = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in 36:
		var d = Vector2.from_angle(i * TAU / 36)
		points.append(Vector2(0, -15) + d * 23)
		uv.append(Vector2(.5, .45) + d * .36)
	g.draw_polygon(
		points,
		PackedColorArray([Color(1, .37, .53, alpha) if shade else Color(1, 1, 1, alpha)]),
		uv,
		g.ALLY[id]
	)
	g.draw_arc(Vector2(0, -15), 23, 0, TAU, 36, light, 2, true)
	g.draw_set_transform(Vector2.ZERO)


static func knives(g, p, n, delay):
	for i in range(-5, 6):
		var v = Vector2.from_angle(PI / 2 + i * 0.15 + 0.28 * sin(n)) * 170
		var f = g.field
		if f.bullets.size() >= g.Field.LIMIT:
			break
		f.shard(p + Vector2(i * 24, 0), v, f.ICE)
		f.bullets.back().hold = maxf(f.bullets.back().hold, delay + abs(i) * 0.045)


static func signature(g, n):
	var e = g.boss
	if n == 2 or n == 5:
		g.announce(g.ALLIES[e.guest] + "  ·  " + VOICE[g.act][e.part])
	match g.act:
		0:
			knives(g, e.p, n, 0.94)
		1:
			for s in [-1, 1]:
				for i in 9:
					var d = Vector2.from_angle(TAU * i / 9 + n * 0.47)
					g.field.shard(
						e.p + Vector2(135 * s, 0),
						d * 119,
						g.Field.ROSE if s > 0 else g.Field.ICE,
						s * .5
					)
		2:
			var d = e.p.direction_to(g.player)
			for j in 12:
				g.field.shard(e.p, d * (102 + j * 13), g.Field.ROSE)
			for s in [-1, 1]:
				for j in 5:
					g.field.shard(e.p, d.rotated(s * j * .075) * (245 - j * 23), g.Field.GOLD)


static func aura(g, e):
	var p = e.p
	var ink = g.HUES[e.guest]
	if g.act == 0:
		ring(g, p, 74, g.phase_time, Color(ink, .74))
	elif g.act == 1:
		for s in [-1, 1]:
			var q = p + Vector2(s * 135, 0)
			g.sigil(q, 38, g.ROSE if s > 0 else g.SKY)
	else:
		g.draw_circle(p, 68, Color(.94, .04, .13, .36))
		g.draw_arc(p, 68, 0, TAU, 60, Color(g.ROSE, .8), 2, true)
	if g.phase_time < .68:
		g.draw_arc(
			p,
			65 + (1 - g.phase_time / .68) * 94,
			0,
			TAU,
			60,
			Color(ink, 1 - g.phase_time / .68),
			3,
			true
		)


static func shadow(g, p, opacity = 1.0):
	for s in [-1, 1]:
		actor(g, p + Vector2(s * (22 + 12 * sin(g.phase_time * 2)), 6), 6, 0.23 * opacity, true)
	actor(g, p, 6, 0.9 * opacity, true)
	g.draw_arc(p, 54, g.time, g.time + PI * 1.6, 36, Color(g.ROSE, .8 * opacity), 2, true)
