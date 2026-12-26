extends RefCounted

const T = preload("res://treasures.gd")
const MARKS = ["镜", "枝", "樱", "龙", "铃", "钵", "贝", "火", "衣", "珠", "药"]
const INKS = [
	"a4caff",
	"d5ffad",
	"ffa7c7",
	"ffbf71",
	"ffe09a",
	"96f7cd",
	"93e7ff",
	"ff9475",
	"d9b5ff",
	"9de7fd",
	"e6ff98"
]


static func emblem(g, id, p, r):
	var ink = Color(INKS[id])
	var h = g.hud
	h.draw_circle(p, r, g.DARK)
	h.draw_circle(p, r, Color(ink, 0.11))
	h.draw_arc(p, r, 0, TAU, 56, g.ROSE if T.COST.has(id) else ink, 1.6, true)
	if r < 25:
		g.mid(MARKS[id], p.x, p.y + 6, 16, ink, true)
		return
	for i in 8:
		var v = Vector2.from_angle(i * TAU / 8)
		var q = p + v * r * 0.9
		g.diamond(q.x, q.y, r * 0.045, ink)
		h.draw_arc(
			p, r * 0.8, i * PI / 4 + 0.08, (i + 1) * PI / 4 - 0.08, 14, Color(ink, 0.6), 1.6, true
		)
	var u = r / 60.0
	h.draw_set_transform(p, 0, Vector2.ONE * u)
	match id:
		T.WATCH, T.PEARL, T.COMET:
			h.draw_circle(Vector2.ZERO, 29, Color(ink, 0.25))
			h.draw_arc(Vector2.ZERO, 29, 0, TAU, 48, ink, 3, true)
			if id == T.WATCH:
				h.draw_line(Vector2(0, 29), Vector2(0, 43), ink, 8, true)
				g.diamond(0, 0, 14, g.WHITE)
			elif id == T.COMET:
				for i in 3:
					h.draw_arc(Vector2.ZERO, 36, i * TAU / 3, i * TAU / 3 + 1.6, 24, ink, 3, true)
				g.diamond(0, 0, 19, ink)
			else:
				for y in [3, 11]:
					h.draw_polyline(
						PackedVector2Array(
							[
								Vector2(-25, y),
								Vector2(-12, y - 6),
								Vector2(10, y + 2),
								Vector2(25, y - 4)
							]
						),
						ink,
						3,
						true
					)
			h.draw_circle(Vector2(-11, -13), 6, g.WHITE)
		T.MIRROR, T.PETAL:
			h.draw_line(Vector2(-16, 35), Vector2(15, -33), ink, 4, true)
			for i in 5:
				var v = Vector2(-12 + i * 6, 24 - i * 11)
				var q = v + Vector2(20 if i % 2 == 0 else -20, -13)
				h.draw_line(v, q, ink, 2, true)
				if id == T.PETAL:
					for j in 5:
						h.draw_circle(q + Vector2.from_angle(j * TAU / 5) * 6, 4, ink)
				else:
					g.diamond(q.x, q.y, 9, ink)
				h.draw_circle(q, 3, g.WHITE)
		T.BELL, T.FAN:
			var sign_y = 1 if id == T.FAN else -1
			h.draw_arc(Vector2.ZERO, 30, 0, PI * sign_y, 40, ink, 5, true)
			h.draw_line(Vector2(-36, 0), Vector2(36, 0), ink, 5, true)
			h.draw_line(Vector2(-14, 31 * sign_y), Vector2(14, 31 * sign_y), ink, 4, true)
			g.diamond(0, -13 * sign_y, 9, g.GOLD)
		T.ELIXIR:
			h.draw_circle(Vector2(0, 9), 26, Color(ink, 0.28))
			h.draw_arc(Vector2(0, 9), 26, 0, TAU, 44, ink, 3, true)
			h.draw_rect(Rect2(-10, -34, 20, 18), ink)
			h.draw_rect(Rect2(-16, -32, 32, 6), g.GOLD)
			g.diamond(0, 9, 12, g.WHITE)
		T.DEW:
			for i in 9:
				h.draw_line(
					Vector2(0, 24),
					Vector2(0, 24) + Vector2.UP.rotated((i - 4) * 0.21) * 52,
					ink,
					3,
					true
				)
			g.diamond(0, 24, 10, g.WHITE)
		_:
			for i in [-1, 1]:
				h.draw_polyline(
					PackedVector2Array(
						[
							Vector2(0, -9),
							Vector2(i * 14, -31),
							Vector2(i * 39, -13),
							Vector2(i * 29, 5),
							Vector2(i * 19, 0),
							Vector2(i * 21, 29),
							Vector2(0, 33)
						]
					),
					ink,
					3,
					true
				)
			h.draw_line(Vector2(-17, 8), Vector2(17, 8), g.GOLD, 5)
	if T.COST.has(id):
		h.draw_polyline(
			PackedVector2Array(
				[Vector2(35, -42), Vector2(18, -14), Vector2(26, -15), Vector2(10, 13)]
			),
			g.ROSE,
			2,
			true
		)
	h.draw_set_transform(Vector2.ZERO)


static func strip(g):
	var t = g.treasures
	for i in t.held.size():
		var id = t.held[i]
		var p = Vector2(1131 + (i - (t.held.size() - 1) * 0.5) * 58, 222 if g.touch_ui else 19)
		var active = t.glow.get(id, 0) > g.time
		if active:
			g.hud.draw_circle(p, 18, Color(g.GOLD, 0.55))
		emblem(g, id, p, 13)
		var progress = 0.0
		match id:
			T.LOTUS:
				progress = t.lotus_kills / 12.0
			T.ELIXIR:
				progress = (t.elixir_kills % 35) / 35.0
			T.PETAL:
				progress = t.petals * 0.5
			T.FAN:
				progress = 0 if t.ward_used else 1
			T.WATCH:
				progress = 1 if t.cast_before else 0
			T.DEW:
				progress = g.sp / 200.0
			T.MIRROR:
				progress = clampf(1 - g.skill_cd / g.skill_period(), 0, 1)
		if progress > 0:
			g.hud.draw_arc(p, 15, -PI / 2, -PI / 2 + TAU * progress, 44, g.GOLD, 2.4, true)
		if id in [T.MIRROR, T.DEW]:
			var count = (
				int(g.sp / 100) if id == T.DEW else int(t.extra_ready) + int(g.skill_cd <= 0)
			)
			g.mid(str(count), p.x + 22, p.y + 6, 16, g.GOLD)
		elif active:
			g.mid("×%d" % t.uses[id], p.x + 23, p.y + 5, 12, g.GOLD)


static func pause_list(g):
	var t = g.treasures
	for i in t.held.size():
		var id = t.held[i]
		var x = 355 + 570 * (i % 2)
		var y = 43 + 65 * (i / 2)
		g.hud.draw_rect(Rect2(x - 276, y - 32, 552, 61), g.DARK)
		emblem(g, id, Vector2(x - 248, y - 1), 19)
		g.mid("%s ×%d   ·   %s" % [T.title(id), t.uses[id], T.HELP[id]], x + 20, y - 5, 16, g.GOLD)
		g.mid(
			T.COST.get(id, T.GUIDE[id]), x + 20, y + 18, 15, g.ROSE if T.COST.has(id) else g.MUTED
		)


static func draw(g):
	var t = g.treasures
	if g.mode == g.Mode.NOMINATE:
		g.mid("指定珍宝", 640, 56, 34, g.GOLD, true)
		g.mid("替换同类候选，回到三选一后再决定是否借取", 640, 89, 18)
		for id in T.NAMES.size():
			var box = g.ally_box(id)
			var x = box.get_center().x
			var y = box.position.y
			var disabled = id not in t.deck or id in t.choices
			var ink = g.ROSE if T.COST.has(id) else g.GOLD
			g.hud.draw_rect(box, g.DARK)
			g.trim(box, g.RULE if disabled else ink)
			emblem(g, id, Vector2(x - 109, y + 34), 18)
			g.mid(T.title(id), x + 18, y + 39, 19, ink, true)
			g.mid(T.HELP[id], x, y + 74, 15)
			var hint = (
				"已持有"
				if id in t.held
				else (
					"已在候选"
					if disabled
					else ("指定" if g.touch_ui else "指定  [ " + "123456789QW"[id] + " ]")
				)
			)
			g.mid(hint, x, y + 106, 16, g.MUTED if disabled else ink)
			if disabled:
				g.hud.draw_rect(box, Color(g.DARK, 0.5))
		g.button(g.RETURN_BUTTON, "返回候选", false)
		return
	var heading = "辉夜的借物" if g.opening else "幕间借宝"
	if g.act == 2:
		heading = "出发前借宝  ·  隐藏关 EX"
	if g.inspecting:
		heading = "调查赝品"
	g.mid(heading, 640, 53, 36, g.GOLD, true)
	if g.opening:
		g.button(g.RouteUI.BACK, "返回", false)
	if g.can_inspect():
		g.button(
			g.RouteUI.FAKE,
			("取消调查" if g.inspecting else "调查赝品") + ("" if g.touch_ui else "  [ X ]"),
			g.inspecting
		)
	var note = "辉夜借出的珍宝里，混入了妖怪仿制的赝品"
	if not g.opening:
		note = (
			g.evidence_text()
			if g.investigating
			else ("选择一件珍宝，立即生效" if g.act >= 0 else g.trial_summary())
		)
	if g.inspecting:
		note = "仅可调查右侧赝品。本次不借取珍宝，获得伪物之证"
	g.mid(note, 640, 86, 18, g.WHITE)
	if g.opening:
		g.mid("正品只提供增益    /    赝品拥有特殊能力，也附带代价", 640, 149, 20, g.SKY)
	else:
		g.draw_lineup(96)
	for i in t.choices.size():
		var id = t.choices[i]
		var fake = T.COST.has(id)
		var ink = g.ROSE if fake else g.GOLD
		var box = g.offer_box(i)
		var x = box.get_center().x
		var selected = g.card_select == i and not g.touch_ui and not g.fork_guard
		g.hud.draw_rect(box, g.DARK)
		g.hud.draw_rect(box, Color(ink, 0.13 if selected else 0.035))
		g.trim(box, ink if selected or fake else g.RULE)
		if selected:
			g.trim(box.grow(-6), ink)
		g.mid("赝 品" if fake else "正 品", x, 229, 18, ink)
		if not g.touch_ui:
			g.label(str(i + 1), x - 134, 230, 18, g.MUTED)
		emblem(g, id, Vector2(x, 302), 58)
		g.mid(T.NAMES[id], x, 399, 29, ink, true)
		g.mid("「" + T.SUBTITLES[id] + "」", x, 429, 16, g.MUTED)
		g.mid(T.HELP[id], x, 465, 17, g.WHITE)
		g.mid(T.COST.get(id, T.GUIDE[id]), x, 498, 16, ink if fake else g.SKY)
		if fake and not g.inspecting:
			g.mid(T.GUIDE[id], x, 526, 15, g.SKY)
		if g.inspecting:
			if fake:
				g.mid("调查此件，放弃借取", x, 526, 16, g.GOLD)
			else:
				g.hud.draw_rect(box, Color(g.DARK, 0.78))
		elif g.reward_available and g.trial == g.Trial.SAFE and t.alternatives(i):
			g.button(g.reroll_box(i), "重抽此件", false)
	if g.reward_available and g.trial == g.Trial.BOLD and not g.inspecting:
		g.button(g.NOMINATE_BUTTON, "指定珍宝")
	var tip = "选择一件珍宝" if g.touch_ui else "方向键预览，回车或数字键 1 至 3 选择"
	if g.reward_available:
		tip = (
			("挑战成功  ·  可重抽一件同类珍宝" if g.trial == g.Trial.SAFE else "挑战成功  ·  可指定一件珍宝进入候选")
			+ ("" if g.touch_ui else "  [ R ]")
		)
	if g.reward_used:
		tip = "奖励已使用  ·  请选择一件珍宝"
	if g.can_inspect() and not g.reward_available:
		tip = "借取赝品会承担代价，选择调查可放弃本次借宝换取伪物之证"
	if g.act == 2 and not g.reward_available:
		tip = "选择一件珍宝后，立即进入隐藏关 EX"
	if g.inspecting:
		tip = ("点击右侧赝品" if g.touch_ui else "按 3 或回车调查右侧赝品") + "  ·  放弃能力与代价，集齐三证通关可进入隐藏关 EX"
	if g.fork_guard > 0:
		g.bar(142, 176, 996, 4, 1 - g.fork_guard / 0.4, g.SKY)
		tip = "请稍候，松开后再选择"
	g.mid(tip, 640, 678, 19, g.MUTED)
