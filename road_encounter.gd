extends RefCounted

# Rows follow Incidents.NAMES. Columns are the three acts.
const VISITORS = [
	[2, 1, 6],
	[3, 9, 7],
	[12, 11, 10],
	[14, 13, 15],
	[17, 18, 16],
	[20, 20, 20],
	[23, 23, 22],
	[26, 27, 25]
]
const CLUES = [
	"这雾不听红魔馆的号令。",
	"落樱沾了雪，却没有半点寒意。",
	"天上只有一轮月，竹影却有两道。",
	"这些花连凋谢都在同一刻。",
	"地底的火焰，怎么可能是冷的？",
	"船都停了，天上的航迹却还在走。",
	"倒过来的只有影子。",
	"四季都在同一扇门后重演。"
]


static func visitor(id, act):
	return VISITORS[id][act]


static func is_visitor(g, e):
	return g.act >= 0 and e.get("route", -1) == 5 and e.get("role", -1) == g.director.ELITE


static func volley(g, e):
	g.Incidents.motif(g, g.incident, e.p, e.rounds, g.act, true)
	# A moving gap changes sides each volley. Leave room for aimed challenge shots.
	var n = 12 + 4 * g.act
	var offset = PI * (0.5 + 0.16 * (1 if e.rounds % 2 else -1))
	for i in range(1, n):
		var a = offset + i * TAU / n
		g.field.shard(e.p, Vector2.from_angle(a) * 113, g.Field.ICE if i % 2 else g.Field.LILAC)


static func draw_visitor(g, e, p):
	var id = visitor(g.incident, g.act)
	var ink = g.HUES[id]
	var points = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in 32:
		var d = Vector2.from_angle(TAU * i / 32)
		points.append(p + d * 32)
		uv.append(Vector2(0.5, 0.5) + d * 0.49)
	g.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, g.ALLY[id])
	g.draw_arc(p, 32, 0, TAU, 48, ink, 2, true)
	if e.blink > 0:
		g.draw_circle(p, 32, Color(1, 1, 1, 0.33))


# Local silhouettes share a dark body and bright eyes. The role marker
# above shooters keeps the same color as the original warning lines.
static func draw_spirit(g, e, p):
	var k = g.incident
	var ink = g.Incidents.INK[k]
	var glow = ink.lightened(0.42)
	var dark = ink.darkened(0.72)
	var size = 1.0 if e.fairy else 0.78
	if e.role == g.director.ELITE:
		size = 1.55
	var flutter = sin((g.time - e.born) * 7)
	g.draw_set_transform(p, 0, Vector2.ONE * size)
	var o = Vector2.ZERO
	g.draw_circle(o, 16, Color(ink, 0.16))
	match k:
		0:  # bats
			for side in [-1, 1]:
				var wing = PackedVector2Array(
					[
						Vector2(4, 0),
						Vector2(15, -10),
						Vector2(26, -14 + flutter * 5),
						Vector2(21, 4),
						Vector2(14, 2),
						Vector2(11, 8)
					]
				)
				for i in wing.size():
					wing[i].x *= side
				g.draw_colored_polygon(wing, ink.darkened(0.28))
				g.draw_line(wing[0], wing[2], glow, 1.5)
				g.draw_line(Vector2(5 * side, 0), Vector2(9 * side, -13), ink, 5)
		1:  # drifting ghost flames
			for j in 5:
				g.draw_circle(Vector2(sin(j * 0.7 + flutter) * j * 1.8, -j * 4), 11 - j * 1.7, ink)
			g.draw_arc(o, 15, -0.7, 3.9, 18, glow, 1.6, true)
		2:  # moon rabbits
			for side in [-1, 1]:
				var tip = Vector2(side * (7 + 2 * flutter), -20)
				g.draw_line(Vector2(side * 4, 0), tip, glow, 7, true)
				g.draw_line(Vector2(side * 4, -7), tip, ink.darkened(0.22), 3, true)
			g.draw_arc(o, 14, 0.1, PI - 0.1, 14, g.GOLD, 3, true)
		3:  # sunflower seeds
			for j in 9:
				g.draw_circle(Vector2.from_angle(TAU * j / 9 + flutter * 0.12) * 13, 5, ink)
		4:  # embers
			for j in [-1, 0, 1]:
				var a = Vector2(j * 9, 0)
				g.draw_colored_polygon(
					PackedVector2Array(
						[
							a + Vector2(-7, 4),
							a + Vector2(3 * flutter, -24 + 9 * abs(j)),
							a + Vector2(7, 4)
						]
					),
					Color("ff6747")
				)
			g.draw_circle(o, 13, ink)
		5:  # flying treasure ship
			g.draw_colored_polygon(
				PackedVector2Array(
					[Vector2(-23, 0), Vector2(23, 0), Vector2(13, 12), Vector2(-13, 12)]
				),
				ink
			)
			g.draw_colored_polygon(
				PackedVector2Array([Vector2(-5, -20), Vector2(16, -5), Vector2(-5, -5)]), glow
			)
			g.draw_line(Vector2(-6, -20), o, g.GOLD, 2)
		6:  # inverted mirror
			g.diamond(0, 0, 21, ink)
			g.diamond(0, 0, 16, dark)
			g.draw_line(Vector2(-19, 0), Vector2(19, 0), glow, 2)
		7:  # four leaves
			for j in 4:
				var d = Vector2.from_angle(j * PI / 2 + 0.75 + flutter * 0.28)
				g.diamond(d.x * 13, d.y * 13, 8, [g.ROSE, ink, g.GOLD, g.SKY][j])
	g.draw_circle(o, 10, glow if e.blink > 0 else dark)
	for side in [-1, 1]:
		g.draw_circle(Vector2(4 * side, 1), 2.2, g.WHITE)
	g.draw_set_transform(Vector2.ZERO)
	if e.fairy:
		g.diamond(p.x, p.y - 26 * size, 4, g.director.COLORS[e.role])
