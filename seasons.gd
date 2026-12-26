extends RefCounted
# Spring and night share a clock, with different geometry for every gesture.
const PLACES = [["雪野", "幽明石阶", "白玉楼庭院", "西行庭", "西行妖下"], ["竹林入口", "月影小径", "永远亭外", "月见廊", "虚假之月"]]
const VISITOR_CARDS = [
	[["剑符「雪上二刀」", "魂符「半灵追樱」"], ["式符「九尾回环」", "阵符「狐火结网」"], ["蝶符「幽庭双瓣」", "樱符「西行花葬」"]],
	[["幻符「错视月兔」", "波符「重叠瞳影」"], ["药符「银河银针」", "弓符「月下药雨」"], ["月符「竹取月轮」", "夜符「不尽之刻」"]]
]
const WORDS = [
	[
		["我斩断的是雪，落下来的却是花。", "树上那道剑痕，比我出剑还早。"],
		["我的式神在同一个地方，数出了两个春天。", "隔着结界，有人在倒着描我的阵。"],
		["西行妖还没醒，是谁先替它开了花？", "看花下。连我扇子上的蝶都被借走了。"]
	],
	[
		["我闭上眼睛，那轮月亮也跟着眨眼。", "竹林深处有人在学我的波长。"],
		["药碗里有两个月亮，只有一个随水摇晃。", "跟着不动的那个走。箭会给你指路。"],
		["我早已解开永夜之术。谁还不肯天亮？", "月亮里藏着我的影子。去问问它吧。"]
	]
]
const OPEN = [
	["这里的花怎么越落越多？", "……斩雪，结阵，再让它开一次……", "你学得了她们的招式，可春天没有回来。"],
	["地上的月亮已经落了，天上那轮还没动。", "……眼波，银箭，把这一夜留住……", "原来是你把三个人的影子缝在了一起。"]
]
const VERSES = [
	[["初樱", "飞雪", "花吹雪"], ["双扇", "回廊", "合瓣"], ["落霜", "剑痕", "雪庭"], ["枯枝", "蝶返", "满开"]],
	[["竹影", "弯月", "折光"], ["新月", "盈亏", "望月"], ["落潮", "镜海", "回潮"], ["更漏", "停刻", "破晓"]]
]
const COLORS = [
	[Color("ff9ccc"), Color("8ad7ff"), Color("fff1dc")],
	[Color("c496ff"), Color("ffdc82"), Color("7ee7e4")]
]
enum { FLOWER, CUT, VEIL, TWINS, CHAIN, CROWN }
# Each card develops through three phrases; combine different shapes in each.
const PHRASES = [
	[[FLOWER, VEIL, FLOWER], [VEIL, CUT, FLOWER], [FLOWER, TWINS, VEIL]],
	[[TWINS, CHAIN, TWINS], [CHAIN, VEIL, CUT], [TWINS, CROWN, CHAIN]],
	[[VEIL, TWINS, VEIL], [CUT, CHAIN, CUT], [VEIL, CROWN, CUT]],
	[[CHAIN, CUT, VEIL], [CROWN, TWINS, FLOWER], [CROWN, CUT, TWINS]]
]
const GUEST_PATTERNS = [
	[[CUT, VEIL, CUT, CHAIN], [CUT, TWINS, CUT, FLOWER]],
	[[CHAIN, TWINS, CHAIN, CROWN], [CHAIN, CUT, VEIL, TWINS]],
	[[TWINS, FLOWER, TWINS, VEIL], [CROWN, TWINS, CROWN, FLOWER]]
]


static func wave(g):
	var n = g.Scarlet.Timeline.next_action(g, g.Scarlet.CUES)
	if n < 0:
		return
	var verse = g.Scarlet.verse(g)
	var gesture = PHRASES[g.card][verse][n % 3]
	if verse == 2 and g.card == 3 and n in [1, 4, 7]:
		signature(g, n / 3, n)
		return
	fire(g, gesture, n, verse, false)


static func visitor(g, n):
	if n in [2, 6]:
		signature(g, g.act, n)
		return
	var part = g.boss.part
	var action = GUEST_PATTERNS[g.act][part][n % 4]
	if n >= 4 and n % 2:
		action = [TWINS, CHAIN, CROWN][g.act]
	fire(g, action, n, part, true)


static func fire(g, action, n, stage, road):
	var f = g.field
	var p = g.boss.p
	var night = g.incident == 2
	var side = 1 if n % 2 == 0 else -1
	var ink = COLORS[g.incident - 1][stage]
	var speed = (107 if road else 117) + stage * 9 + int(g.hard) * 9
	var turn = n * 0.23 + stage * 0.31 + g.card * 0.11 if not road else n * 0.19 + g.act * 0.28
	var count = 4 if road else 6 + stage
	match action:
		FLOWER:
			# Lobed velocity envelope or a crescent of nested arcs.
			for i in count * 5:
				var a = TAU * i / (count * 5)
				if night:
					var theta = PI / 2 + side * 0.48 + 0.34 * sin(turn) + (a - PI) * 0.55
					f.shard(
						p,
						Vector2.from_angle(theta) * (speed + 28 * sin(a / 2)),
						g.Field.GOLD,
						side * 0.44
					)
				else:
					f.shard(
						p,
						Vector2.from_angle(a + turn) * (speed + 40 * cos(5 * a)),
						ink,
						side * 0.38
					)
		CUT:
			for s in [-1, 1]:
				var q = p + Vector2(s * 190, -46)
				var a = PI / 2 - s * (0.46 + 0.18 * sin(turn))
				for j in range(-count, count + 1):
					var v = Vector2.from_angle(a + 0.075 * j) * (speed + 45 - abs(j) * 6)
					f.shard(q, v, ink if j % 2 else g.Field.ICE, 0.0, -s * 0.88 if night else 0.0)
		VEIL:
			var gap = 492 + 224 * sin(turn * 2.4)
			for j in 18:
				var x = 56 + 51 * j
				if abs(x - gap) < 88 or (road and j % 2):
					continue
				var q = Vector2(x, 78 + 22 * cos(j * 0.8 + turn))
				f.shard(
					q,
					Vector2(side * 26 if not night else 0, speed + 17 * sin(j)),
					g.Field.ICE,
					0.15 * side if not night else 0.0,
					side * 0.56 if night else 0.0
				)
		TWINS:
			for s in [-1, 1]:
				var q = p + Vector2(s * (148 + 45 * cos(turn)), 30 * sin(turn))
				for j in range(-count, count + 1):
					var a = j * 0.17
					var v = Vector2.from_angle(PI / 2 + s * (a - 0.32)) * (speed + 30 * cos(a * 3))
					f.shard(q, v, ink if s == 1 else g.Field.LILAC, s * (0.68 if night else 0.31))
		CHAIN:
			for j in 9:
				var axis = Vector2.from_angle(j * TAU / 9 + turn)
				var q = p + axis * 66
				for k in 2 if road else 3:
					f.shard(
						q,
						axis.rotated(side * k * 0.09) * (speed + 25 * k),
						ink if k == 0 else g.Field.GOLD,
						0 if night else side * 0.58,
						side * 1.18 if night else 0.0
					)
		CROWN:
			# Held spokes bloom in sequence; the plug-in stores delays in checkpoints.
			for j in count * 2:
				var a = TAU * j / (count * 2) + turn
				for s in [-1, 1]:
					var v = Vector2.from_angle(a + s * 0.09) * speed
					var before = f.bullets.size()
					f.shard(p, v, g.Field.GOLD if night else g.Field.ROSE, s * 0.35)
					if f.bullets.size() > before:
						f.bullets.back().hold = 0.52 if night else 0.12 * (j % 4)


static func backdrop(g):
	var night = g.incident == 2
	var t = maxf(g.time - g.stage_origin, 0)
	var rect = Rect2(0, 0, 984, 720)
	var ink = g.Incidents.INK[g.incident]
	var path = smoothstep(8, 14, t)
	var garden = smoothstep(21, 29, t)
	var hall = smoothstep(35, 43, t)
	var heart = smoothstep(58, 65, t)
	var dark = Color("0b0c23")
	g.Incidents.scene(g, g.incident, rect)
	g.draw_rect(rect, Color(dark, 0.19 + garden * 0.24))
	# Stone steps and the moonlit planks share a vanishing point.
	var vanishing = Vector2(492, 230 - 85 * hall)
	for i in 18:
		var depth = fposmod(i + t * 1.65, 18) / 18
		var span = 70 + 478 * depth * depth
		var y = vanishing.y + (720 - vanishing.y) * depth * depth
		g.draw_line(
			Vector2(492 - span, y),
			Vector2(492 + span, y),
			Color(ink, 0.16 * path * depth),
			1 + depth * 4
		)
	for s in [-1, 1]:
		g.draw_line(
			vanishing + Vector2(s * 68, 0), Vector2(492 + s * 515, 720), Color(ink, 0.24 * path), 6
		)
		if night:
			for j in 12:
				var q = Vector2(492 + s * (254 + j * 21 + 22 * sin(t * 0.34 + j)), 720)
				var offset = Vector2(s * (65 * cos(j) + 24 * sin(t * 0.42)), -742)
				var stalk = Color("163d4a", (.35 + j * 0.038) * (1 - hall))
				g.draw_line(q, q + offset, stalk, 8 + j)
				for k in 7:
					var node = q + offset * (0.12 + k * 0.14)
					g.draw_line(node - Vector2(10, 0), node + Vector2(10, 0), stalk, 3)
					g.draw_line(node, node + Vector2(s * 45 * cos(k * j + 1), -18), stalk, 4)
		else:
			for j in 6:
				var q = Vector2(492 + s * (416 - j * 48), 520 - j * 52)
				var lamp = Color("ffc99d", 0.45 * path * (1 - 0.8 * heart))
				g.draw_line(q, q + Vector2.DOWN * 60, Color(dark, path), 9)
				g.draw_rect(Rect2(q - Vector2(8, 12), Vector2(16, 24)), lamp)
				g.draw_line(q - Vector2(16, 14), q + Vector2(16, -14), Color(dark, path), 6)
		# Frames slide outwards as the veranda opens.
		var post = 492 + s * (204 + 176 * hall + 80 * heart)
		g.draw_line(Vector2(post, 0), Vector2(post, 720), Color(dark, 0.88 * garden), 30)
		for y in [74, 92, 650]:
			g.draw_line(Vector2(post, y), Vector2(492 + s * 505, y), Color(ink, 0.3 * garden), 5)
		for j in 6:
			var x = post + s * (25 + 32 * j)
			g.draw_line(Vector2(x, 95), Vector2(x, 650), Color(dark, 0.65 * hall), 9)
	g.draw_line(Vector2(0, 66), Vector2(984, 66), Color(dark, 0.84 * garden), 26)
	if night:
		var center = Vector2(492 + 106 * (1 - heart), 207 + 36 * heart)
		var radius = 74 + 143 * heart
		for j in 5:
			g.draw_circle(center, radius + j * 16, Color("b3cafa", 0.04 * hall))
		g.draw_circle(center, radius, Color("ffe9c0", 0.25 * hall))
		g.draw_circle(
			center + Vector2(42 * (1 - heart), -32), radius - 10, Color(dark, 0.74 * hall)
		)
		for j in 12:
			var d = Vector2.from_angle(TAU * j / 12 + t * 0.03)
			g.draw_line(
				center + d * (radius - 5), center + d * (radius + 12), Color(ink, 0.28 * heart), 4
			)
	else:
		for s in [-1, 1]:
			for j in 8:
				var base = Vector2(492 + s * 427, 510)
				var tip = Vector2(492 + s * (56 + j * 55), 63 + 115 * sin(j * 4))
				var joint = base.lerp(tip, 0.58) + Vector2(-s * 45, 50)
				g.draw_line(base, joint, Color("301c37", 0.62 * hall), 15)
				g.draw_line(joint, tip, Color("301c37", 0.64 * hall), 7)
				for k in 8:
					var c = tip + Vector2(61 * cos(k * 4 + j), 38 * sin(k * 7 + j))
					g.draw_circle(c, 17 + 9 * cos(k), Color(ink, (0.08 + 0.13 * heart) * hall))
	for i in 56:
		var p = Vector2(
			35 + fposmod(i * 159 + 36 * sin(t + i), 910),
			fposmod(i * 37 + t * (-31 if night else 43), 720)
		)
		g.draw_line(p, p + Vector2(4 * sin(t + i), 3), Color(ink, 0.27), 2)
	g.draw_rect(rect, Color(dark, 0.24))


static func actor(g, p, id, opacity = 1.0, shade = false):
	var ink = g.Incidents.INK[g.incident] if shade else g.HUES[id]
	var trail = Color(ink, opacity * 0.55)
	# Six silhouettes use the project's existing portrait textures.
	g.draw_set_transform(p, 0, Vector2.ONE)
	for side in [-1, 1]:
		var sway = sin(g.time * 3 + side) * 5
		match id:
			3, 11:
				var tip = Vector2(65 * side, -35 + sway)
				g.draw_line(Vector2(-30 * side, 32), tip, trail, 4, true)
				if id == 11:
					g.draw_arc(
						Vector2.ZERO,
						56,
						side * PI / 2 - 0.96,
						side * PI / 2 + 0.96,
						22,
						trail,
						3,
						true
					)
			9, 7:
				for i in 5:
					var offset = Vector2(side * 50, 0).rotated(side * (i - 2) * 0.45)
					g.draw_line(
						offset * 0.42,
						offset * 1.38 + Vector2(0, sway),
						trail,
						12 if id == 9 else 4,
						true
					)
					g.draw_circle(offset * 1.38 + Vector2(0, sway), 6, trail)
			12:
				g.draw_line(
					Vector2(11 * side, -17), Vector2(side * 27, -63 + sway), trail, 13, true
				)
			10:
				g.draw_arc(Vector2(side * 7, 0), 49, 0, TAU, 48, trail, 2, true)
		g.draw_line(
			Vector2(15 * side, 7),
			Vector2(36 * side, 37 + sway),
			Color(ink.darkened(0.25), opacity),
			14,
			true
		)
	g.draw_colored_polygon(
		PackedVector2Array(
			[Vector2(-15, 4), Vector2(15, 4), Vector2(31, 45), Vector2(0, 51), Vector2(-31, 45)]
		),
		Color(ink.darkened(0.46), opacity)
	)
	var points = PackedVector2Array()
	var uv = PackedVector2Array()
	for j in 40:
		var d = Vector2.from_angle(j * TAU / 40)
		points.append(d * 30 + Vector2.UP * 6)
		uv.append(Vector2(0.5, 0.47) + d * 0.44)
	g.draw_polygon(
		points, PackedColorArray([Color(ink if shade else Color.WHITE, opacity)]), uv, g.ALLY[id]
	)
	g.draw_arc(Vector2.UP * 6, 30, 0, TAU, 40, Color(ink, opacity), 2, true)
	g.draw_set_transform(Vector2.ZERO)


static func shadow(g, p, opacity = 1.0):
	var id = g.Incidents.FAVORS[g.incident]
	for s in [-1, 1]:
		actor(g, p + Vector2(s * (29 + 9 * sin(g.time * 2)), 4), id, opacity * 0.24, true)
	actor(g, p, id, opacity, true)


# One gesture per investigator. The final echo repeats them in order.
static func signature(g, act, n):
	var p = g.boss.p
	var f = g.field
	var side = 1 if n < 4 else -1
	match (g.incident - 1) * 3 + act:
		0:
			# Intersecting sword strokes of increasing speed.
			for s in [-1, 1]:
				for i in 14:
					var q = p + Vector2(s * (175 - i * 12), -20 + i * 5)
					f.shard(
						q,
						Vector2(-s * (65 + i * 4), 110 + i * 5),
						g.Field.ICE if s == side else g.Field.LILAC
					)
		1:
			for i in 9:
				var axis = Vector2.from_angle(i * TAU / 9 + side * 0.22)
				for j in 4:
					f.shard(
						p + axis * 46,
						axis.rotated(j * 0.075 * side) * (92 + 22 * j),
						g.Field.GOLD,
						0.42 * side
					)
		2:
			# Paired lobes form the upper and lower wings of a butterfly.
			for i in 44:
				var a = TAU * i / 44
				var v = Vector2.from_angle(a) * (86 + 87 * absf(sin(2 * a)) + 21 * cos(a - PI / 2))
				f.shard(
					p + Vector2.DOWN * 32, v, g.Field.ROSE if i % 2 else g.Field.LILAC, side * 0.16
				)
		3:
			for i in range(-7, 8):
				for s in [-1, 1]:
					f.shard(
						p + Vector2(s * 122, 16),
						Vector2(i * 14, 136 - 36 * cos(i * 0.73)),
						g.Field.ROSE if s > 0 else g.Field.LILAC,
						0,
						-s * 0.55
					)
		4:
			for j in range(-5, 6):
				var axis = Vector2.DOWN.rotated(j * 0.15)
				for i in 3:
					f.shard(
						p + axis * (86 + 18 * i),
						axis * (115 + 27 * i),
						g.Field.ICE if i else g.Field.GOLD
					)
		5:
			for i in 32:
				var axis = Vector2.from_angle(i * PI / 16)
				var before = f.bullets.size()
				f.shard(
					p + axis * 36,
					axis * (110 if i % 2 else 151),
					g.Field.GOLD if i % 2 else g.Field.LILAC,
					side * 0.46
				)
				if f.bullets.size() > before:
					f.bullets.back().hold = 0.22 if i % 2 else 0.8


static func formation(g, e):
	var night = g.incident == 2
	var f = g.field
	var side = e.side
	if e.role == g.director.FAN:
		var angle = PI / 2 + side * (0.42 if e.route == 1 else 0.0)
		for i in range(-4, 5):
			var v = Vector2.from_angle(angle + i * 0.172) * (134 + 16 * cos(i * 1.5))
			f.shard(
				e.p,
				v,
				g.Field.GOLD if night else g.Field.ROSE,
				0.0 if night else side * 0.24,
				-side * 0.46 if night else 0.0
			)
	else:
		for i in 16:
			var a = TAU * i / 16
			f.shard(
				e.p,
				Vector2.from_angle(a) * (123 + 25 * cos(a * (2 if night else 4))),
				g.Field.LILAC,
				side * 0.38
			)
