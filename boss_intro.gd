extends RefCounted

const SKIP := Rect2(1042, 28, 190, 66)
const INK := Color("081430ef")
const ICE := Color("9bebff")
const VIOLET := Color("cdacff")


static func ice_wheel(v, p, r, ink):
	var h = v.hud
	for radius in [r, r - 9, r * 0.73]:
		h.draw_arc(p, radius, 0, TAU, 112, Color(ink, 0.46), 1.5, true)
	for i in 12:
		var a = v.intro_elapsed * 0.28 + i * PI / 6
		var d = Vector2.from_angle(a)
		h.draw_line(
			p + d * r, p + Vector2.from_angle(a + 2 * PI / 3) * r, Color(ink, 0.3), 1.5, true
		)
		var q = p + d * (r - 5)
		v.diamond(q.x, q.y, 6, ink)


# Clip the original portraits to slanting panels, keeping their aspect ratio.
static func panel(v, id, center, size, accent, active, tilt):
	var h = v.hud
	var side = size * 0.5
	var dx = tilt * side * 0.18
	var points = PackedVector2Array(
		[
			center + Vector2(-side + dx, -side),
			center + Vector2(side + dx, -side),
			center + Vector2(side - dx, side),
			center + Vector2(-side - dx, side)
		]
	)
	var uv = PackedVector2Array()
	for pt in points:
		uv.append((pt - center) / (size * 1.18) + Vector2(.5, .46))
	if id == 3 and v.visiting():
		h.draw_colored_polygon(points, Color.WHITE, uv, v.ALLY[v.boss.guest])
	elif id == 3 and v.shade():
		for i in [2, 1, 0]:
			var moved = PackedVector2Array()
			for pt in points:
				moved.append(pt + Vector2(9 * i, 0))
			h.draw_colored_polygon(
				moved,
				Color(v.Incidents.INK[v.incident], 0.74 if i == 0 else 0.23),
				uv,
				v.ALLY[v.Incidents.FAVORS[v.incident]]
			)
		ice_wheel(v, center, side * 0.95, v.Incidents.INK[v.incident])
	elif id == 3:
		h.draw_colored_polygon(points, Color("14204bdd"))
		ice_wheel(v, center, side * 0.86, accent)
		h.draw_set_transform(center, 0, Vector2.ONE * 2.1)
		v.crystal(Vector2.ZERO, v.intro_elapsed, false)
		h.draw_set_transform(Vector2.ZERO)
	else:
		h.draw_colored_polygon(points, Color.WHITE, uv, v.ART[id])
	if not active:
		h.draw_colored_polygon(points, Color("0a14358a"))
	points.append(points[0])
	h.draw_polyline(points, accent if active else Color(accent, 0.5), 3, true)
	for i in [1, 3]:
		var p = points[i]
		v.diamond(p.x, p.y, 8, accent)


static func render(v):
	var h = v.hud
	var t = v.intro_elapsed
	h.draw_rect(v.FULL, Color("030c22a8"))
	for i in 65:
		var p = Vector2(fposmod(223.1 * i - 42 * t, 1280), fposmod(i * 184.3 + 26 * t, 720))
		v.diamond(p.x, p.y, 1.5 + i % 4, Color(ICE, 0.2 + 0.12 * (i % 5)))
	if v.mode == v.Mode.DIALOGUE:
		dialogue(v)
	else:
		declaration(v)


static func dialogue(v):
	var h = v.hud
	var entry = v.lines[v.line_index]
	var speaking = entry[0]
	var rival = 2 if v.phase in [1, 2] or v.levels[5] else 3
	if v.act >= 0:
		rival = 3
	var hero_ink = v.ROSE if v.hero == 0 else v.GOLD
	var rival_ink = ICE if rival == 2 else VIOLET
	var accent = hero_ink if speaking == v.hero else rival_ink
	var slide = 85 * pow(1 - clampf(v.intro_elapsed / 0.26, 0, 1), 3)
	ice_wheel(v, Vector2(640, 302), 213, rival_ink)
	panel(
		v,
		v.hero,
		Vector2(341 - slide, 309),
		408 if speaking == v.hero else 376,
		hero_ink,
		speaking == v.hero,
		1
	)
	panel(
		v,
		rival,
		Vector2(939 + slide, 309),
		408 if speaking == rival else 376,
		rival_ink,
		speaking == rival,
		-1
	)
	var heading = "雾之湖    /    月下相逢" if v.phase == 1 else "冰晶回廊    /    回声"
	if v.finale:
		heading = "雾之湖    /    冰释" if v.phase == 2 else "冰晶回廊    /    月归湖心"
	if v.act >= 0:
		heading = v.route_name()
		if v.visiting():
			heading += " · 道中首领"
	v.mid(heading, 640, 73, 25, v.GOLD, true)
	if v.visiting():
		var outcome = "两张符卡  ·  击破第二张恢复两格生命" + ("并取得异源之证" if v.enhanced else "")
		if v.boss.get("leaving", false):
			outcome = "第二张击破 · 恢复两格生命" if v.boss.hp <= 0 else "已撑过第二张 · 继续前进"
			if v.enhanced:
				outcome += "  /  " + ("已取得异源之证" if v.Proof.SOURCE in v.evidence else "未取证，可继续通关")
		h.draw_rect(Rect2(300, 88, 680, 36), INK)
		v.mid(outcome, 640, 113, 18, v.GOLD)
	elif v.act >= 0 and not v.in_ex and v.enhanced and v.card == 0:
		var found = v.Proof.SOURCE in v.evidence
		var outcome = "已取得异源之证  ·  道中首领的招式与眼前的仿制品不同"
		if not found:
			outcome = "道中首领已撤退，未取得异源之证  ·  " + ("下一幕可重试" if v.act < 2 else "本局仍可达成普通结局")
		h.draw_rect(Rect2(300, 88, 680, 36), INK)
		v.mid(outcome, 640, 113, 18, v.SKY if found else v.GOLD)
	v.button(SKIP, "跳过对话" if v.touch_ui else "跳过  Esc", false)
	var box = Rect2(75, 473, 1130, 199)
	h.draw_rect(box, INK)
	v.trim(box, accent)
	var name = [v.HERO[0], v.HERO[1], "琪露诺", "冰晶的回声"][speaking]
	if speaking == 3 and v.act >= 0:
		name = v.ALLIES[v.boss.guest] if v.visiting() else ("无名山彦" if v.in_ex else "异变的回声")
	if speaking == 3 and v.shade():
		name = v.Incidents.NAMES[v.incident] + "残影"
	h.draw_rect(Rect2(116, 445, 238, 56), v.DARK)
	v.trim(Rect2(116, 445, 238, 56), accent)
	v.mid(name, 235, 483, 27, accent, true)
	v.label(entry[1], 128, 564, 32, v.WHITE, -1, 0, true)
	v.line(129, 600, 1151, 600, v.RULE)
	v.label("%02d    /    %02d" % [v.line_index + 1, v.lines.size()], 128, 644, 20, accent)
	var action = "继续"
	if v.line_index + 1 == v.lines.size():
		action = ("查看加赛" if v.phase == 2 else "查看战绩") if v.finale else "迎战"
	if v.visiting() and v.boss.get("leaving", false):
		action = "继续"
	v.label(("轻触" if v.touch_ui else "点击 / 回车  ") + action, 700, 644, 21, v.WHITE, 412, v.RIGHT)
	v.diamond(1134, 636 + 3 * sin(v.intro_elapsed * 5), 7, accent)


static func declaration(v):
	var h = v.hud
	var t = v.intro_elapsed
	var ink = {1: ICE, 2: VIOLET, 4: Color("ffb7ed")}[v.phase]
	if v.act >= 0:
		ink = v.Incidents.INK[v.incident]
	var slide = pow(1 - clampf(t / 0.28, 0, 1), 3) * 320
	ice_wheel(v, Vector2(341, 355), 306, ink)
	h.draw_colored_polygon(
		PackedVector2Array(
			[Vector2(0, 227), Vector2(1280, 158), Vector2(1280, 480), Vector2(0, 549)]
		),
		INK
	)
	for offset in [0, 322]:
		v.line(0, 227 + offset, 1280, 158 + offset, ink, 2)
		v.line(0, 219 + offset, 1280, 150 + offset, Color(ink, 0.5))
	panel(v, 3 if v.phase == 4 else 2, Vector2(332 - slide, 356), 445, ink, true, 1)
	var x = 889 + slide
	v.mid("符 卡 宣 告     /     S P E L L   C A R D", x, 263, 22, ink)
	v.mid(
		v.spell_label if v.act >= 0 else v.BOSS_SPELLS[v.phase],
		x,
		368,
		48 if v.act >= 0 else 62,
		v.WHITE,
		true
	)
	v.mid(
		(
			("道中首领 · " + v.ALLIES[v.boss.guest] + "  %d / 2" % (v.boss.part + 1))
			if v.visiting()
			else (
				v.route_name() + "  ·  %d / %d" % [v.card + 1, v.card_count]
				if v.act >= 0
				else "冰晶核心    ·    终幕" if v.phase == 4 else "琪露诺    ·    %02d / 02" % v.phase
			)
		),
		x,
		438,
		23,
		v.GOLD,
		true
	)
	v.line(614, 539, 1164, 539, v.RULE, 3)
	v.line(614, 539, 614 + 550 * (1 - t / v.DECLARE_TIME), 539, ink, 3)
	var instruction = "击破或撑过 %d 秒" % (v.duration if v.act >= 0 else v.SPELL_LIMITS[v.phase])
	if v.phase == 2 and 1 in v.survived_spells:
		instruction = "已撑过月下冰轮    /    " + instruction
	if v.visiting():
		if v.boss.part == 1:
			instruction += "  /  击破恢复两格生命" + ("并取证" if v.enhanced else "")
	elif v.shade():
		v.mid("三段变化  ·  " + " → ".join(v.stage_names()), 889, 467, 20, ink)
		v.mid("每过三分之一时限换招，倒计时结束即通过", 889, 630, 17, v.SKY)
	if v.drill:
		instruction = (
			"练习 · 击破或撑过 %d 秒" % v.duration if v.drill.shooting else "躲避练习 · 撑过 %d 秒" % v.duration
		)
	elif v.watch_scarlet:
		instruction = "无输出测试  ·  撑过 %d 秒" % v.duration
	v.mid(instruction, 889, 589, 21, v.WHITE)
