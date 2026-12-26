extends RefCounted

# One world for both orientations. Only the HUD and input coordinate systems rotate.
const ENTRY = Rect2(1010, 622, 192, 48)
const ARENA = Rect2(237, 20, 510, 680)
var previous
var chapter = 0
var quick = false
var vertical = false
var frame := Rect2()
var center := Vector2()
var pads := []
var buttons := {}


func enter(g):
	previous = [g.book, g.checkpoint, g.hero]
	g.book = preload("res://chronicle.gd").new()
	g.checkpoint = preload("res://run_checkpoint.gd").new()
	g.AREA = ARENA
	g.hud.top_level = true
	g.get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.body.classList.add('vertical')")
	layout(g)


func leave(g):
	buttons.clear()
	g.start_run()
	g.mode = g.Mode.MENU
	g.book = previous[0]
	g.checkpoint = previous[1]
	g.hero = previous[2]
	g.AREA = g.STANDARD_AREA
	g.hud.transform = Transform2D.IDENTITY
	g.hud.top_level = false
	g.transform = Transform2D.IDENTITY
	g.get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.body.classList.remove('vertical')")
	g.tall = null


func start(g, skip):
	quick = skip
	g.plan()
	g.itinerary = [0, 0, 0]
	g.act = chapter
	g.preview()
	g.roster = range(7)
	g.bond_enabled = g.book.begin_run()
	for i in g.BONDS.size():
		if g.BONDS[i][0] not in g.roster or g.BONDS[i][1] not in g.roster:
			g.bond_enabled[i] = false
	g.detour.chosen = 0
	g.treasures.take(g, g.treasures.deck.find(g.Treasures.WATCH))
	g.depart(2)
	g.player = Vector2(492, 540)
	if quick:
		g.time = g.stage_origin + 40
		g.waves(0)


func layout(g):
	var size = g.get_viewport_rect().size
	vertical = size.y > size.x
	var design = Vector2(560, 1080) if vertical else Vector2(1120, 720)
	var unit = minf(size.x / design.x, size.y / design.y)
	var margin = (size - design * unit) / 2
	center = design / 2
	frame = Rect2(Vector2(25, 82) if vertical else Vector2(305, 20), ARENA.size)
	g.play_scale = 1
	g.hud.transform = Transform2D(0, Vector2.ONE * unit, 0, margin)
	g.transform = Transform2D(
		0, Vector2.ONE * unit, 0, margin + (frame.position - ARENA.position) * unit
	)
	pads = (
		[Vector2(140, 976), Vector2(420, 976)]
		if vertical
		else [Vector2(148, 556), Vector2(972, 556)]
	)


func input(g, event):
	if event is InputEventKey:
		if not event.pressed:
			return
		g.touch_ui = false
		var k = event.keycode
		if g.mode == g.Mode.MENU:
			if k == KEY_ESCAPE:
				leave(g)
			if k in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
				g.hero = 1 - g.hero
			if k >= KEY_1 and k <= KEY_3:
				chapter = k - KEY_1
			if k in [KEY_ENTER, KEY_B]:
				start(g, k == KEY_B)
		elif g.mode in [g.Mode.PAUSE, g.Mode.RESULT]:
			if k == KEY_ESCAPE and g.mode == g.Mode.PAUSE:
				g.mode = g.resume_mode
			elif k == KEY_R:
				start(g, quick)
			elif k == KEY_H or g.mode == g.Mode.RESULT and k == KEY_ENTER:
				g.mode = g.Mode.MENU
			elif k in [KEY_ENTER, KEY_P] and g.mode == g.Mode.PAUSE:
				g.mode = g.resume_mode
		elif g.mode != g.Mode.RETREAT:
			g.handle_input(event)
		return
	if not (
		event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse
	):
		return
	var p = g.hud.transform.affine_inverse() * event.position
	if event is InputEventMouseMotion:
		g.mouse = p
		return
	var touch = event is InputEventScreenTouch or event is InputEventScreenDrag
	var id = g.touch_id(event.index) if touch else -2
	if event is InputEventScreenDrag:
		if g.mode == g.Mode.PLAY and id == g.stick.slow_finger:
			g.aim_slide(p)
		g.stick.drag(id, p, g.mode == g.Mode.PLAY)
		return
	if not event.pressed or event.canceled:
		if id == g.stick.slow_finger:
			if (
				not event.canceled
				and g.mode == g.Mode.PLAY
				and p.distance_to(g.action_origin) >= 52
			):
				g.confirm_slide()
			g.reset_slide()
		g.stick.release(id)
		return
	g.touch_ui = touch
	if not touch and event.button_index != MOUSE_BUTTON_LEFT:
		return
	for box in buttons:
		var action = buttons[box]
		if action[0] == g.mode and box.has_point(p):
			action[1].call()
			return
	if g.mode == g.Mode.DIALOGUE:
		g.advance_dialogue()
	elif (
		touch
		and g.mode == g.Mode.PLAY
		and (p.y >= frame.end.y if vertical else not frame.has_point(p))
	):
		if p.x < center.x:
			g.stick.begin(id, p)
		elif not g.stick.concentrated():
			g.reset_slide()
			g.action_origin = p
			g.action_offset = Vector2.ZERO
			g.stick.press_slow(id)


func button(g, x, y, w, h, title, fn, on = false):
	var box = Rect2(x - w / 2.0, y - h / 2.0, w, h)
	g.button(box, title, on)
	buttons[box] = [g.mode, fn]


func draw(g):
	buttons.clear()
	var x = center.x
	var y = center.y
	var h = g.hud
	var bg = Color("080f23")
	if g.mode == g.Mode.MENU:
		h.draw_rect(Rect2(-3000, -3000, 6000, 6000), bg)
		h.draw_texture_rect(g.BG, Rect2(center - Vector2(640, 360), Vector2(1280, 720)), false)
		h.draw_rect(Rect2(center - Vector2(640, 360), Vector2(1280, 720)), Color("050c23a9"))
		g.mid("红雾异变", x, y - 273, 48, g.GOLD, true)
		g.mid("3 : 4  战场   ·   单幕试玩   ·   不写入存档", x, y - 226, 21, g.WHITE)
		for i in 2:
			var a = x - 122 + 244 * i
			g.portrait(g.ART[i], Rect2(a - 88, y - 198, 176, 176))
			button(g, a, y + 8, 216, 54, g.HERO[i], func(): g.hero = i, g.hero == i)
		for i in 3:
			button(
				g,
				x - 170 + i * 170,
				y + 81,
				160,
				56,
				["第一幕", "第二幕", "第三幕"][i],
				func(): chapter = i,
				chapter == i
			)
		g.mid("道中首领  ·  " + g.ALLIES[g.director.Road.visitor(0, chapter)], x, y + 139, 23, g.GOLD)
		g.mid("月读之镜  ·  反击时复现上次技能的残影", x, y + 167, 18, g.SKY)
		button(g, x - 126, y + 212, 242, 70, "从道中开始", func(): start(g, false), true)
		button(g, x + 126, y + 212, 242, 70, "直达道中首领", func(): start(g, true))
		button(g, x, y + 296, 260, 54, "返回原版菜单", func(): leave(g))
		return
	var l = frame.position.x
	var t = frame.position.y
	var r = frame.end.x
	var b = frame.end.y
	for rect in [
		Rect2(-3000, -3000, 6000, 3000 + t),
		Rect2(-3000, b, 6000, 3000),
		Rect2(-3000, t, 3000 + l, 680),
		Rect2(r, t, 3000, 680)
	]:
		h.draw_rect(rect, bg)
	g.trim(frame.grow(3), g.GOLD)
	if g.mode in [g.Mode.DIALOGUE, g.Mode.DECLARE]:
		intro(g)
		if g.mode == g.Mode.DECLARE:
			button(
				g,
				76,
				42 if vertical else 355,
				119,
				56,
				"开火" if g.ceasefire else "停火",
				g.toggle_fire
			)
		return
	if g.mode in [g.Mode.PAUSE, g.Mode.RESULT, g.Mode.CHOICE]:
		h.draw_rect(frame, Color("060c22dc"))
		if g.mode == g.Mode.CHOICE:
			y = frame.get_center().y
			g.mid("选择援护", x, y - 286, 34, g.GOLD, true)
			for i in g.offers.size():
				var id = g.offers[i]
				var a = y - 188 + i * 165
				button(g, x, a, 482, 154, "", func(): g.confirm_choice(i), g.card_select == i)
				g.portrait(id, Rect2(x - 222, a - 50, 86, 86))
				g.label(
					g.ALLIES[id] + "  ·  升至%d阶" % (g.levels[id] + 1), x - 120, a - 34, 22, g.WHITE
				)
				var help = g.aid_help(id)
				for j in ceili(help.length() / 19.0):
					g.label(help.substr(j * 19, 19), x - 120, a - 4 + j * 22, 18, g.WHITE)
				g.label(g.offer_link(id), x - 120, a + 45, 19, g.GOLD)
			button(g, x, y + 270, 270, 56, "稍后选择", func(): g.mode = g.choice_origin)
			return
		var paused = g.mode == g.Mode.PAUSE
		g.mid("暂停" if paused else ("调查完成" if g.won else "调查中断"), x, y - 212, 44, g.GOLD, true)
		g.mid(
			"击破 %d   ·   擦弹 %d   ·   收取 %d" % ([g.kills, g.grazes, g.captures]),
			x,
			y - 145,
			24,
			g.WHITE
		)
		if paused:
			button(g, x, y - 48, 320, 66, "继续战斗", func(): g.mode = g.resume_mode, true)
		button(g, x, y + 44, 320, 66, "重新开始", func(): start(g, quick))
		button(g, x, y + 136, 320, 66, "返回竖版菜单", func(): g.mode = g.Mode.MENU)
		return
	if g.mode == g.Mode.PLAY:
		combat(g)


func intro(g):
	var p = frame.get_center()
	var x = p.x
	var y = p.y
	var talking = g.mode == g.Mode.DIALOGUE
	var actor = g.lines[g.line_index][0] if talking else 3
	var guest = g.visiting()
	var name_text = g.HERO[actor] if actor < 2 else (g.ALLIES[g.boss.guest] if guest else "红雾残影")
	g.hud.draw_rect(frame, Color("060d25a8"))
	var portrait = g.ART[actor] if actor < 2 else g.boss.guest if guest else g.ALLY[6]
	g.portrait(portrait, Rect2(x - 104, y - 250, 208, 208))
	if actor >= 2 and not guest:
		g.hud.draw_rect(Rect2(x - 104, y - 250, 208, 208), Color("aa1b4444"))
	g.mid(name_text if talking else "符卡宣告", x, y + 19, 34, g.GOLD, true)
	var text = g.lines[g.line_index][1] if talking else g.spell_label
	for i in ceili(text.length() / 18.0):
		g.mid(text.substr(i * 18, 18), x, y + 89 + i * 43, 25, g.WHITE, true)
	g.mid("点击继续" if talking else "倒计时结束即可通过", x, y + 264, 21, g.SKY)


func combat(g):
	var x = center.x
	var a = x if vertical else 151
	var title = "红雾异变  ·  第%d幕" % (chapter + 1)
	if g.boss:
		title = g.spell_label
		g.bar(a - 123, 72 if vertical else 79, 246, 5, g.boss.hp / float(g.max_health), g.ROSE)
		g.mid("%d 秒" % ceili(g.spell_remaining()), a, 66, 21, g.GOLD)
	else:
		g.mid("击破 %d  ·  擦弹 %d" % [g.kills, g.grazes], a, 66, 19, g.SKY)
	g.mid(title, a, 34, mini(20, int(272.0 / title.length())), g.WHITE, true)
	button(g, 76, 42 if vertical else 355, 119, 56, "开火" if g.ceasefire else "停火", g.toggle_fire)
	button(g, 484 if vertical else 223, 42 if vertical else 355, 119, 56, "暂停", g.pause_game)
	if not vertical:
		g.portrait(g.ART[g.hero], Rect2(84, 94, 134, 134))
		g.mid(g.HERO[g.hero] + "  ·  生命 %d" % g.hp, a, 267, 23, g.WHITE)
		g.mid("战斗评级  " + g.RANKS[g.grade()], a, 305, 22, g.GOLD)
		g.mid("援护", 972, 43, 24, g.GOLD, true)
		var row = 0
		for i in g.roster:
			if g.levels[i]:
				g.portrait(i, Rect2(861, 53 + row * 38, 34, 34))
				g.label(g.ALLIES[i] + " · %d阶" % g.levels[i], 906, 79 + row * 38, 20, g.WHITE)
				row += 1
		if row == 0:
			g.mid("击破敌人获得援护", 972, 133, 21, g.MUTED)
	var u = 814 if vertical else 360
	a = x if vertical else 972
	var gap = 169 if vertical else 0
	button(
		g,
		a - gap,
		u if vertical else 245,
		155 if vertical else 242,
		60,
		"技能" if g.skill_ready() else "冷却 %d秒" % ceili(g.skill_cd),
		g.activate,
		g.skill_ready()
	)
	button(
		g,
		a + gap,
		u if vertical else 316,
		155 if vertical else 242,
		60,
		"符卡" if g.spell_ready() else "灵力 %d%%" % g.sp,
		g.spell,
		g.spell_ready()
	)
	button(
		g,
		a,
		u if vertical else 387,
		155 if vertical else 242,
		60,
		"选择援护" if g.offers else "暂无援护",
		func(): g.read_offers(),
		not g.offers.is_empty()
	)
	for i in 2:
		var pos = pads[i]
		var active = g.stick.finger != -1 if i == 0 else g.stick.concentrated()
		var c = g.GOLD if active else g.SKY
		g.hud.draw_circle(pos, 92, Color(c, .06))
		g.hud.draw_arc(pos, 92, 0, TAU, 80, Color(c, .46), 2, true)
		g.mid(
			("移动" if not i else "按住低速") if g.touch_ui else ("方向键" if not i else "Shift 低速"),
			pos.x,
			pos.y + 7,
			24,
			c
		)
		if active:
			var origin = g.stick.center if i == 0 else g.action_origin
			var delta = g.stick.offset if i == 0 else g.action_offset
			g.hud.draw_arc(origin, 58, 0, TAU, 48, c, 2, true)
			g.hud.draw_circle(origin + delta.limit_length(58), 23, Color(c, .66))
		elif i:
			g.mid("滑动选招" if g.touch_ui else "E  /  空格", pos.x, pos.y + 41, 18, g.MUTED)
