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
	if g.incident in [1, 2] and e.has("guest"):
		g.Seasons.actor(g, p, id)
		return
	if g.incident == 0 and e.has("guest"):
		g.Manor.aura(g, e)
		g.Manor.actor(g, p, id)
		return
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
	if k == 0 and e.get("route", 0) in [1, 2, 3, 5]:
		g.Manor.maid(g, p, size, flutter)
		if e.fairy:
			g.diamond(p.x, p.y - 24 * size, 4, g.director.COLORS[e.role])
		return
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


const RED_NAMES = [["刻符「银针校时」", "钟符「十二刻回廊」"], ["书符「彩页翻飞」", "晶符「七曜书架」"], ["翼符「黄昏剪影」", "蔷薇「绯月花园」"]]
const Dialogue = preload("res://road_dialogue.gd")
const SIGNS = [
	[],
	["樱符「幽庭双瓣」", "雪符「寒枝回廊」"],
	["月符「竹影」", "夜符「双月回潮」"],
	["花符「朝露」", "映符「万花镜」"],
	["焰符「地底星火」", "火符「双泉」"],
	["舟符「浮灯」", "星符「逆风航线」"],
	["镜符「倒影」", "逆符「翻转楼阁」"],
	["季符「风叶」", "门符「四时轮转」"]
]


static func names(g, id, act):
	if id == 0:
		return RED_NAMES[act]
	if id in [1, 2]:
		return g.Seasons.VISITOR_CARDS[id - 1][act]
	return SIGNS[id]


static func begin(g, index):
	if index == 0:
		g.prepare_retreat()
	g.clear_arena()
	g.phase = 4
	g.phase_time = 0
	g.beat = 0
	g.intro_elapsed = 0
	g.line_index = 0
	g.perfect = true
	g.duration = g.spell_seconds()
	g.max_health = g.director.spell_hp(g.act, index, g.enhanced)
	g.spell_label = names(g, g.incident, g.act)[index]
	g.boss = {
		p = Vector2(492, 162),
		hp = g.max_health,
		blink = 0.0,
		big = true,
		r = 32,
		guest = visitor(g.incident, g.act),
		part = index,
		warden = g.enhanced and index == 1
	}
	g.enemies.append(g.boss)
	if index == 0:
		g.lines = Dialogue.opening(g)
		g.mode = g.Mode.RETREAT if g.departing else g.Mode.DIALOGUE
	else:
		g.lines.clear()
		g.mode = g.Mode.DECLARE
		g.cue("declare")


static func finish(g):
	if g.boss.part == 0:
		begin(g, 1)
		return
	var won = g.boss.hp <= 0
	if won:
		g.hp = mini(5, g.hp + 2)
		g.kills += 1
		g.treasures.on_kill(g)
		g.stats.on_kill(g)
	g.boss.leaving = true
	g.lines = Dialogue.closing(g, won)
	g.line_index = 0
	g.intro_elapsed = 0
	g.mode = g.Mode.DIALOGUE


const APPROACH_SECONDS = 30
const ROAD_END = 40 + APPROACH_SECONDS


static func scenery_time(g):
	var elapsed = maxf(0, g.time - g.stage_origin)
	if g.visiting():
		return minf(elapsed, 48)
	if g.approaching:
		return lerpf(48, g.BOSS_AT, clampf((elapsed - 40) / APPROACH_SECONDS, 0, 1))
	return elapsed


static func leave(g):
	g.clear_arena()
	g.lines.clear()
	g.phase = 0
	g.phase_time = 0
	g.beat = 0
	g.stage_origin = g.time - 40.0
	g.approaching = true
	g.director.section = 1
	g.director.wave = 0
	g.director.next = 43.0
	g.mode = g.Mode.PLAY
	g.inv = maxf(g.inv, 1.0)


# Each row gives the wave start and formation. Use nonzero wave numbers
# so the detour elite from the initial approach cannot respawn.
const RETURN_WAVES = [
	[43, 1],
	[45, 1],
	[47, 1],
	[49, 1],
	[52, 2],
	[54, 2],
	[56, 2],
	[58, 2],
	[61, 5],
	[62.5, 5],
	[64, 5],
	[65.5, 5],
	[67, 5]
]


static func approach(g, elapsed, dt):
	var d = g.director
	if elapsed >= ROAD_END - 0.00001:
		g.prepare_retreat()
		g.begin_card()
		return
	while g.beat < RETURN_WAVES.size() and elapsed >= d.next:
		d.section = RETURN_WAVES[g.beat][1]
		d.wave = g.beat + 1
		d.lake_wave(g)
		g.beat += 1
		d.next = RETURN_WAVES[g.beat][0] if g.beat < RETURN_WAVES.size() else ROAD_END
	g.move_enemies(dt)


static func shoot(g):
	var e = g.boss
	var cues = [[0.0, 0.12, 0.21, 0.36, 0.48, 0.60, 0.74, 0.87]]
	if g.duration > 13:
		cues.append([0.0, 0.09, 0.22, 0.32, 0.46, 0.56, 0.70, 0.84])
	var n = g.Scarlet.Timeline.next_action(g, cues)
	if n < 0:
		return
	if e.get("verse", 0) == 1:
		n = [4, 1, 6, 0, 5, 2, 3, 7][n]
	if g.incident == 0:
		var s = g.Scarlet
		var actions = [
			[
				[s.RAIN, s.HAND, s.CROSS, s.PENDULUM, s.RAIN, s.ARCH, s.HAND, s.DIAL],
				[s.DIAL, s.HAND, s.PENDULUM, s.RAIN, s.HAND, s.HAND, s.CROSS, s.DIAL]
			],
			[
				[s.THREAD, s.ARCH, s.LOOM, s.LACE, s.ARCH, s.CROSS, s.THREAD, s.GLASS],
				[s.GLASS, s.CROSS, s.SEAM, s.LACE, s.LOOM, s.ARCH, s.CURL, s.GLASS]
			],
			[
				[s.WING, s.CROSS, s.THREAD, s.COCOON, s.WING, s.LACE, s.CURL, s.WING],
				[s.BLOOM, s.ARCH, s.CURL, s.WING, s.COCOON, s.THREAD, s.LACE, s.BLOOM]
			]
		][g.act][e.part]
		if n in [2, 5]:
			g.Manor.signature(g, n)
		else:
			s.fire(g, e.p, actions[n], e.part, n)
	elif g.incident in [1, 2]:
		g.Seasons.visitor(g, n)
	else:
		g.Incidents.motif(g, g.incident, e.p, n, e.part, true)
		if e.part:
			g.field.ring(e.p, 12 + g.act * 4, n * 0.24, 115)
	if g.enhanced:
		g.field.fan(e.p, e.p.angle_to_point(g.player), 7, 0.22, 161, true)
