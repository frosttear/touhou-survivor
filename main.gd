extends "res://battle.gd"

const BG = preload("res://assets/lake.png")
const ACTORS = preload("res://assets/actors.png")
const ART = [
	preload("res://assets/reimu.jpg"),
	preload("res://assets/marisa.jpg"),
	preload("res://assets/cirno.jpg")
]
const ALLY = [
	preload("res://assets/yukari.jpg"),
	preload("res://assets/patchouli.jpg"),
	preload("res://assets/sakuya.jpg"),
	preload("res://assets/youmu.jpg"),
	preload("res://assets/alice.jpg")
]
const SANS = preload("res://assets/Sans.otf")
const SERIF = preload("res://assets/Serif.otf")
const GOLD = Color("ffdf9e")
const WHITE = Color("fff9ef")
const MUTED = Color("b5c9e5")
const SKY = Color("8ee9ff")
const ROSE = Color("ff7995")
const DARK = Color("0c1530f6")
const RULE = Color("708bb481")
const FULL = Rect2(0, 0, 1280, 720)
const START = Rect2(646, 544, 526, 64)
const GUIDE = Rect2(810, 622, 198, 40)
const BACK = Rect2(493, 570, 294, 54)
const AGAIN = Rect2(648, 567, 233, 55)
const HOME = Rect2(399, 567, 233, 55)
const DETAIL = Rect2(997, 466, 264, 42)
const GRADE_COLORS = [MUTED, SKY, Color("cfa7ff"), GOLD, ROSE, Color("fff4bd")]
const TOUCH_PAUSE = Rect2(1186, 12, 78, 72)
const TOUCH_SKILL = Rect2(998, 503, 129, 92)
const TOUCH_SPELL = Rect2(1135, 503, 129, 92)
const TOUCH_SLOW = Rect2(998, 606, 266, 92)
const TOUCH_DETAIL = Rect2(998, 222, 266, 64)
const TOUCH_BACK = Rect2(489, 612, 302, 84)
const PAUSE = Rect2(1197, 38, 44, 40)
const CENTER = HORIZONTAL_ALIGNMENT_CENTER
const RIGHT = HORIZONTAL_ALIGNMENT_RIGHT
var stick = preload("res://touch_stick.gd").new()
var touch_ui := false
var clock := 0.0
var mouse := Vector2.ZERO
var card_select := 0
var hud := Node2D.new()
var canvas: Node2D


func start_run():
	stick.clear()
	stick.locked = false
	focus = false
	super.start_run()


func _ready():
	touch_ui = DisplayServer.is_touchscreen_available()
	get_viewport().size_changed.connect(stick.clear)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(field)
	add_child(hud)
	hud.draw.connect(render_hud)
	canvas = self


func hero_box(i):
	return Rect2(646 + 273 * i, 151, 253, 360)


func choice_box(i):
	return Rect2(164 + i * 324, 168, 304, 393)


func quick_box(i):
	if touch_ui:
		return Rect2(998, 292 + 69 * i, 266, 64)
	return Rect2(998, 510 + 59 * i, 264, 54)


func read_offers():
	if offers.is_empty():
		return
	stick.clear()
	card_select = 0
	mode = Mode.CHOICE


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAY:
		stick.clear()
		mode = Mode.PAUSE


func tap(point: Vector2):
	mouse = point
	match mode:
		Mode.MENU:
			for i in 2:
				if hero_box(i).has_point(mouse):
					hero = i
			if START.has_point(mouse):
				start_run()
			elif GUIDE.has_point(mouse):
				mode = Mode.GUIDE
		Mode.GUIDE:
			if BACK.has_point(mouse):
				mode = Mode.MENU
		Mode.PLAY:
			if (TOUCH_PAUSE if touch_ui else PAUSE).has_point(mouse):
				stick.clear()
				mode = Mode.PAUSE
			elif touch_ui and TOUCH_SLOW.has_point(mouse):
				stick.locked = not stick.locked
			elif touch_ui and TOUCH_SKILL.has_point(mouse):
				activate()
			elif touch_ui and TOUCH_SPELL.has_point(mouse):
				spell()
			elif not offers.is_empty():
				if (TOUCH_DETAIL if touch_ui else DETAIL).has_point(mouse):
					read_offers()
				else:
					for i in 3:
						if quick_box(i).has_point(mouse):
							pick(i)
							break
		Mode.CHOICE:
			if touch_ui and TOUCH_BACK.has_point(mouse):
				mode = Mode.PLAY
				return
			for i in 3:
				if choice_box(i).has_point(mouse):
					pick(i)
		Mode.PAUSE, Mode.RESULT:
			if HOME.has_point(mouse):
				mode = Mode.MENU
			elif AGAIN.has_point(mouse):
				if mode == Mode.PAUSE:
					mode = Mode.PLAY
				else:
					start_run()


func _input(event):
	if event is InputEventScreenTouch:
		touch_ui = true
		if not event.pressed or event.canceled:
			stick.release(event.index)
			stick.release_mode(event.index, Time.get_ticks_msec(), event.canceled)
		elif mode == Mode.PLAY and TOUCH_SLOW.has_point(event.position):
			stick.press_mode(event.index, Time.get_ticks_msec())
		elif mode != Mode.PLAY or not stick.begin(event.index, event.position):
			tap(event.position)
		return
	if event is InputEventScreenDrag:
		stick.drag(event.index, event.position)
		return
	if event is InputEventMouseMotion:
		mouse = event.position
		if mode == Mode.CHOICE:
			for i in 3:
				if choice_box(i).has_point(mouse):
					card_select = i
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap(event.position)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var k = event.keycode
	var enter = k in [KEY_ENTER, KEY_KP_ENTER]
	match mode:
		Mode.MENU:
			if k in [KEY_LEFT, KEY_A, KEY_1]:
				hero = 0
			if k in [KEY_RIGHT, KEY_D, KEY_2]:
				hero = 1
			if k == KEY_H:
				mode = Mode.GUIDE
			if enter:
				start_run()
		Mode.GUIDE:
			if enter or k in [KEY_ESCAPE, KEY_H]:
				mode = Mode.MENU
		Mode.PLAY:
			if k == KEY_Q:
				read_offers()
			if k in [KEY_1, KEY_2, KEY_3]:
				pick(k - KEY_1)
			if k in [KEY_P, KEY_ESCAPE]:
				stick.clear()
				mode = Mode.PAUSE
			if k == KEY_SPACE:
				spell()
			if k == KEY_E:
				activate()
		Mode.PAUSE:
			if enter or k in [KEY_P, KEY_ESCAPE]:
				mode = Mode.PLAY
			if k == KEY_Q:
				mode = Mode.MENU
		Mode.CHOICE:
			if k in [KEY_Q, KEY_ESCAPE]:
				mode = Mode.PLAY
			if k in [KEY_LEFT, KEY_A]:
				card_select = (card_select + 2) % 3
			if k in [KEY_RIGHT, KEY_D]:
				card_select = (card_select + 1) % 3
			if k in [KEY_1, KEY_2, KEY_3]:
				pick(k - KEY_1)
			if enter:
				pick(card_select)
		Mode.RESULT:
			if enter or k == KEY_R:
				start_run()
			if k == KEY_ESCAPE:
				mode = Mode.MENU


func _physics_process(dt):
	if mode != Mode.PLAY:
		return
	var axis = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	axis += Vector2(
		int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	)
	var slow = Input.is_key_pressed(KEY_SHIFT) or stick.concentrated()
	if stick.finger != -1:
		axis = stick.axis()
	# Analog travel already scales speed. Only the lock or Shift caps full
	# deflection. Also show the graze ring for light pushes.
	step(dt, axis, slow)


func _process(dt):
	clock += dt
	field.visible = mode in [Mode.PLAY, Mode.CHOICE, Mode.PAUSE]
	var hand = false
	match mode:
		Mode.MENU:
			hand = (
				hero_box(0).has_point(mouse)
				or hero_box(1).has_point(mouse)
				or START.has_point(mouse)
				or GUIDE.has_point(mouse)
			)
		Mode.PLAY:
			hand = (TOUCH_PAUSE if touch_ui else PAUSE).has_point(mouse)
			if not offers.is_empty():
				hand = hand or (TOUCH_DETAIL if touch_ui else DETAIL).has_point(mouse)
				for i in 3:
					hand = hand or quick_box(i).has_point(mouse)
		Mode.CHOICE:
			for i in 3:
				hand = hand or choice_box(i).has_point(mouse)
		Mode.GUIDE:
			hand = BACK.has_point(mouse)
		_:
			hand = AGAIN.has_point(mouse) or HOME.has_point(mouse)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	queue_redraw()
	hud.queue_redraw()


func label(s, x, y, size, c = WHITE, width = -1, align = HORIZONTAL_ALIGNMENT_LEFT, title = false):
	var font = SERIF if title else SANS
	canvas.draw_string(font, Vector2(x + 1, y + 2), s, align, width, size, Color("030a1aab"))
	canvas.draw_string(font, Vector2(x, y), s, align, width, size, c)


func mid(s, x, y, size, c = WHITE, title = false):
	label(s, x - 340, y, size, c, 680, CENTER, title)


func line(x, y, x2, y2, c = RULE, w = 1.0):
	canvas.draw_line(Vector2(x, y), Vector2(x2, y2), c, w, true)


func diamond(x, y, r, c):
	canvas.draw_colored_polygon(
		PackedVector2Array(
			[Vector2(x - r, y), Vector2(x, y - r), Vector2(x + r, y), Vector2(x, y + r)]
		),
		c
	)


func trim(r, c = GOLD):
	canvas.draw_rect(r, c, false, 1.2)
	for x in [r.position.x, r.end.x]:
		for y in [r.position.y, r.end.y]:
			var dx = signf(r.get_center().x - x)
			var dy = signf(r.get_center().y - y)
			line(x + dx * 17, y, x, y + dy * 17, c, 1.5)
			diamond(x, y, 4, c)


func button(r, s, primary = true):
	var hover = r.has_point(mouse)
	var c = Color("e64263") if hover else Color("b7284c")
	if not primary:
		c = Color("2a4269") if hover else DARK
	canvas.draw_rect(r, c)
	trim(r.grow(-4), GOLD if primary or hover else MUTED)
	mid(s, r.get_center().x, r.get_center().y + 8, 23, WHITE, true)


func bar(x, y, w, h, value, c):
	canvas.draw_rect(Rect2(x, y, w, h), Color("34405d"))
	canvas.draw_rect(Rect2(x, y, w * clampf(value, 0, 1), h), c)


func portrait(tex, r):
	canvas.draw_texture_rect(tex, r, false)
	canvas.draw_rect(r, Color("f4ddb488"), false, 1)


func yin(p, r, c):
	canvas.draw_circle(p, r, c, true, -1, true)
	canvas.draw_arc(p, r / 2, 0, PI, 32, DARK, r, true)
	for i in [-1, 1]:
		var center = p + Vector2(i * r / 2, 0)
		canvas.draw_circle(center, r / 2, c if i == 1 else DARK, true, -1, true)
		canvas.draw_circle(center, r / 7, DARK if i == 1 else c, true, -1, true)
	canvas.draw_arc(p, r + 3, 0, TAU, 64, c, 1, true)


func _draw():
	canvas = self
	draw_texture_rect(BG, FULL, false)
	if mode in [Mode.MENU, Mode.GUIDE, Mode.RESULT]:
		for i in 90:
			var opacity = 0.70 * pow(i / 90.0, 2)
			draw_rect(Rect2(0, i * 8, 1280, 8), Color(0.01, 0.03, 0.11, opacity))
		for i in 52:
			var p = Vector2(
				fposmod(i * 267.2 + clock * 24 + sin(i + clock) * 16, 1300) - 10,
				fposmod(i * 97.45 + clock * (12 + i % 17), 740) - 10
			)
			draw_set_transform(p, i + clock, Vector2(1, 0.46))
			draw_circle(Vector2.ZERO, 2.5 + i % 4, Color("ffb5daaa"), true, -1, true)
		draw_set_transform(Vector2.ZERO)
		if mode != Mode.RESULT:
			menu()
	else:
		draw_rect(FULL, Color("050c24a8"))
		# Draw before actors and hostile bullets so the badge cannot hide a threat.
		rank_badge()
		if touch_ui and mode == Mode.PLAY:
			draw_stick()
		for pool in pools:
			draw_circle(pool.p, pool.r, Color(HUES[1], 0.12))
			sigil(pool.p, pool.r, HUES[1])
		for e in enemies:
			if e.big:
				sigil(e.p, 63, SKY)
				actor(2, e.p, 105, e.blink > 0)
			else:
				mob(e)
		for s in shots:
			if s.laser:
				var tail = s.p - s.heading * 52
				draw_line(tail, s.p, Color("ffad4666"), 13, true)
				draw_line(tail, s.p, GOLD, 6, true)
				draw_line(tail, s.p, WHITE, 2, true)
			elif s.kind == 0:
				draw_set_transform(s.p, s.v.angle())
				draw_rect(Rect2(-11, -4, 22, 8), Color("ff697f"))
				draw_rect(Rect2(-8, -3, 13, 6), WHITE)
				draw_set_transform(Vector2.ZERO)
			else:
				diamond(s.p.x, s.p.y, 9, GOLD)
				diamond(s.p.x, s.p.y, 5, WHITE)
		for fx in effects:
			var a = fx.t / fx.d
			if fx.a == fx.b:
				draw_arc(fx.a, fx.w * (1 - a * a), 0, TAU, 64, Color(fx.c, a), 4, true)
			else:
				draw_line(fx.a, fx.b, Color(fx.c, a * 0.65), fx.w * a, true)
				draw_line(fx.a, fx.b, Color(WHITE, a), fx.w * a * 0.25, true)
		for i in levels[4]:
			var p = doll(i)
			draw_circle(p, 10, DARK)
			diamond(p.x, p.y, 9, GOLD)
			draw_circle(p, 4, WHITE)
		if inv > 0:
			sigil(player, 41, GOLD)
		actor(hero, player, 68, inv > 0 and sin(time * 28) > 0)
		if focus or stick.precise():
			draw_arc(player, 36, 0, TAU, 48, SKY if focus else Color("ffffff88"), 1.6, true)
		if focus:
			for side in [-1, 1]:
				diamond(player.x + side * 36, player.y, 4, SKY)
		if flash > 0:
			draw_rect(AREA, Color(1, 0.1, 0.2, flash * 0.6))


func sigil(p, r, c):
	draw_arc(p, r, 0, TAU, 72, Color(c, 0.66), 1.8, true)
	draw_arc(p, r * 0.89, 0, TAU, 72, Color(c, 0.6), 1, true)
	for i in 6:
		var a = time + i * PI / 3
		draw_line(
			p + Vector2.from_angle(a) * r,
			p + Vector2.from_angle(a + 2 * PI / 3) * r,
			Color(c, 0.48),
			1.2,
			true
		)


func actor(id, p, w, blink):
	draw_texture_rect_region(
		ACTORS,
		Rect2(p - Vector2.ONE * w / 2, Vector2.ONE * w),
		Rect2(724 * id, 0, 724, 724),
		Color(1.45, 1.45, 1.45, 0.85) if blink else Color.WHITE
	)


func mob(e):
	var p = e.p
	var c = Color("c098ff") if e.fairy else Color("76c1ff")
	for j in [-1, 1]:
		var v = Vector2(j * 17, sin(time * 13 + p.x * 0.01) * 6 - 5)
		draw_circle(p + v, 8, Color(c, 0.6))
		draw_circle(p + v * 1.17, 4, WHITE)
	for i in 8:
		draw_circle(p + Vector2.from_angle(i * PI / 4 + time) * 10, 7, c)
	draw_circle(p, 12, DARK if e.blink <= 0 else WHITE)
	for j in [-1, 1]:
		draw_circle(p + Vector2(j * 4, -1), 2.6, WHITE)
	if e.fairy:
		diamond(p.x, p.y - 16, 6, ROSE)


func menu():
	yin(Vector2(92, 438), 18, GOLD)
	label("第 一 幕    /    M I S T Y   L A K E", 128, 445, 17, GOLD)
	line(404, 438, 500, 438, GOLD)
	diamond(502, 438, 4, GOLD)
	label("雾之湖", 65, 568, 106, WHITE, -1, 0, true)
	draw_rect(Rect2(413, 482, 41, 84), Color("ab2144"))
	draw_rect(Rect2(416, 485, 35, 78), GOLD, false)
	for i in 2:
		mid("异变"[i], 434, 516 + i * 35, 25, WHITE, true)
	label("穿过湖上冰雾，击破琪露诺的两张符卡。", 76, 620, 21)
	label("道中  65 秒     /     首领  2 阶段", 77, 659, 17, MUTED)
	line(646, 101, 799, 101, GOLD)
	diamond(800, 101, 5, GOLD)
	line(1019, 101, 1172, 101, GOLD)
	diamond(1018, 101, 5, GOLD)
	mid("选择自机", 909, 112, 34, WHITE, true)
	for i in 2:
		var r = hero_box(i)
		var selected = i == hero
		var c = ROSE if i == 0 else GOLD
		var x = r.get_center().x
		if selected:
			draw_rect(r.grow(5), Color(GOLD, 0.18))
		draw_rect(r, DARK)
		portrait(ART[i], Rect2(r.position + Vector2(6, 6), Vector2(241, 241)))
		line(r.position.x + 6, 399, r.end.x - 6, 399, c, 2)
		mid(HERO[i], x, 446, 29, WHITE, true)
		mid(["追踪灵符   ·   结界护身", "贯穿星弹   ·   魔炮爆发"][i], x, 481, 17, c)
		if not selected:
			draw_rect(r, Color("08112b32"))
		trim(r, GOLD if selected else (WHITE if r.has_point(mouse) else RULE))
		if selected:
			draw_rect(r.grow(-3), GOLD, false, 1)
			diamond(x, 399, 17, GOLD)
			diamond(x, 399, 13, DARK)
			line(x - 6, 399, x - 1, 404, GOLD, 2)
			line(x - 1, 404, x + 6, 394, GOLD, 2)
	button(START, "出 发    ›")
	mid(
		"触控说明" if touch_ui else "操作说明   [ H ]",
		909,
		650,
		18,
		GOLD if GUIDE.has_point(mouse) else MUTED
	)


func render_hud():
	canvas = hud
	match mode:
		Mode.MENU:
			return
		Mode.RESULT:
			result_screen()
		Mode.GUIDE:
			guide_screen()
		_:
			status()
			if mode == Mode.CHOICE:
				choice_screen()
			if mode == Mode.PAUSE:
				hud.draw_rect(FULL, Color("040920d8"))
				mid("暂时休息", 640, 273, 52, GOLD, true)
				mid(
					(
						"左手拖动，右手轻点切换，长按临时切换"
						if touch_ui
						else "WASD 移动    /    Shift 低速    /    E 技能    /    空格 符卡"
					),
					640,
					353,
					21
				)
				mid("擦弹可回复灵力，攒满后释放符卡清屏。", 640, 406, 19, MUTED)
				nav("继续战斗")


func nav(action):
	button(HOME, "返回选角", false)
	button(AGAIN, action)


func guide_screen():
	hud.draw_rect(FULL, Color("040920cc"))
	hud.draw_rect(Rect2(250, 61, 780, 600), DARK)
	trim(Rect2(259, 70, 762, 582))
	mid("操作说明", 640, 140, 36, GOLD, true)
	var keys = ["WASD / 方向键", "Shift", "E", "空格", "1 / 2 / 3", "Esc / P"]
	var desc = [
		"移动，自动攻击最近的敌人",
		"低速集中火力，松开恢复高速散射",
		["博丽结界，消除附近弹幕并短暂无敌", "星光炮，向最近的敌人发射贯穿激光"][hero],
		"灵力满时释放符卡，清屏并攻击全场",
		"战斗中快选援助，按 Q 暂停查看或收起",
		"暂停或继续"
	]
	if touch_ui:
		keys = ["左侧拖动", "右下模式键", "技能", "符卡", "援助", "右上角"]
		desc[0] = "横屏操作，轻推微调，推远加速，松手停下"
		desc[1] = "轻点切换散射与集中，长按临时切换，松开还原"
		desc[4] = "点卡快选，点待选栏暂停查看或暂存"
	for i in keys.size():
		label(keys[i], 332, 206 + i * 46, 19, SKY)
		label(desc[i], 522, 206 + i * 46, 19)
	line(325, 469, 955, 469)
	mid("贴近敌弹而不被击中即可擦弹，回复灵力并积累反击。", 640, 507, 18, MUTED)
	mid("连续击破、擦弹和消弹可提升评级，受击降级。", 640, 539, 18, MUTED)
	button(BACK, "返回选角")


func progress(x, y, w):
	var prev = 0 if upgrades == 0 else LIMITS[upgrades - 1]
	var done = upgrades == LIMITS.size()
	label("援助  Lv. %d" % upgrades, x, y, 17, GOLD)
	label(
		"MAX" if done else "%d / %d 击破" % [kills - prev, LIMITS[upgrades] - prev],
		x,
		y,
		16,
		MUTED,
		w,
		RIGHT
	)
	bar(x, y + 12, w, 4, 1 if done else float(kills - prev) / (LIMITS[upgrades] - prev), GOLD)


func rank_badge():
	if player.x < 306 and player.y < 205:
		return
	var g = grade()
	var ink = GRADE_COLORS[g]
	var p = Vector2(89, 91)
	var pulse = clampf((rank_flash - 0.9) / 0.45, 0, 1)
	var r = 40 + pulse * 9
	draw_circle(p, r + 4, Color("081630d7"), true, -1, true)
	draw_arc(p, r, 0, TAU, 56, Color(ink, 0.42), 1.5, true)
	var progress_value = 1.0 if g == 5 else fmod(style, 20) / 20
	if progress_value > 0:
		draw_arc(p, r, -PI / 2, TAU * progress_value - PI / 2, 64, ink, 3.5, true)
	for i in 4:
		var tip = p + Vector2.from_angle(PI / 2 * i + time * 0.34) * (r + 6)
		diamond(tip.x, tip.y, 3 + pulse * 3, ink)
	mid(RANKS[g], p.x, p.y + 14, (32 if g == 5 else 42) + int(pulse * 10), ink, true)
	if rank_flash > 0:
		var t = 1.35 - rank_flash
		draw_arc(
			p, r + 5 + 28 * minf(1, t * 2), 0, TAU, 64, Color(ink, maxf(0, 1 - t * 2)), 2.5, true
		)
		label("评价提升", 149, 87, 21, ink, -1, 0, true)
		label(rank_trigger, 149, 114, 16)
	elif reason_t > 0:
		label(reason, 144, 88, 17, ROSE if rank_delta < 0 else WHITE)
		if rank_delta:
			label("%+d" % rank_delta, 144, 113, 19, ROSE if rank_delta < 0 else ink)


func quick_offers():
	var highlight = 0.25 + 0.25 * sin(clock * 7) if assist_flash > 0 else 0.12
	hud.draw_rect(DETAIL, Color(GOLD, 0.25 if DETAIL.has_point(mouse) else highlight))
	label("待选援助  × %d" % pending(), 1007, 493, 17, GOLD)
	label("[Q] 暂停细看", 1146, 493, 16)
	for i in 3:
		var r = quick_box(i)
		var y = r.position.y
		var id = offers[i]
		var c = HUES[id]
		hud.draw_rect(r, Color(c, 0.27 if r.has_point(mouse) else 0.09))
		line(r.position.x, y, r.position.x, r.end.y, c, 2)
		portrait(ALLY[id], Rect2(1006, y + 6, 42, 42))
		label("[%d]  %s" % ([i + 1, CARDS[id]]), 1058, y + 21, 17, c)
		label("强化" if levels[id] else "新", 1217, y + 21, 14, GOLD)
		label(HELP[id][levels[id]], 1058, y + 44, 14, WHITE)


func status():
	hud.draw_circle(player, 8, Color("130e28"))
	hud.draw_circle(player, 6, WHITE)
	hud.draw_circle(player, 4, Color("ff0949"))
	trim(AREA, Color("b9d9fe9a"))
	hud.draw_rect(Rect2(980, 0, 300, 720), DARK)
	line(981, 0, 981, 720, GOLD)
	if touch_ui:
		touch_panel()
	else:
		desktop_panel()
	stage_status()


func desktop_panel():
	label("雾之湖", 1006, 68, 28, WHITE, -1, 0, true)
	label("%02d:%02d" % [int(time) / 60, int(time) % 60], 1112, 66, 22, GOLD)
	hud.draw_rect(PAUSE, Color("314870") if PAUSE.has_point(mouse) else Color("23314c"))
	for i in 2:
		line(1214 + i * 10, 50, 1214 + i * 10, 66, WHITE, 4)
	line(1006, 90, 1254, 90)
	portrait(ART[hero], Rect2(1006, 109, 66, 66))
	label(HERO[hero], 1087, 135, 21, WHITE, -1, 0, true)
	label("残机  ×  %d" % life, 1087, 166, 16, MUTED)
	for i in 5:
		hud.draw_rect(Rect2(1006 + i * 50, 193, 46, 10), ROSE if i < hp else Color("3c3853"))
	label("灵力  %d%%" % sp, 1006, 236, 17, SKY)
	label("[空格]  " + SPELL[hero], 1100, 236, 16, GOLD if sp >= 100 else MUTED, 150, RIGHT)
	bar(1006, 247, 246, 6, sp / 100, SKY)
	label("[ E ]   " + SKILL[hero], 1006, 286, 17)
	label("%.1f s" % skill_cd if skill_cd > 0 else "就绪", 1151, 286, 16, GOLD, 100, RIGHT)
	line(1006, 307, 1254, 307)
	var g = grade()
	var c = GRADE_COLORS[g]
	mid(RANKS[g], 1066, 380, 48, c, true)
	label("战斗评价", 1138, 341, 17, MUTED)
	label(reason if reason_t > 0 else "最高  " + RANKS[peak], 1138, 370, 16, c)
	var next = "最高档" if g == 5 else "距 %s 还差 %d" % [RANKS[g + 1], 20 - int(style) % 20]
	label(next, 1138, 394, 14, MUTED)
	bar(1006, 405, 246, 5, 1 if g == 5 else fmod(style, 20) / 20, c)
	label("击破  %d" % kills, 1006, 444, 17)
	label("擦弹  %d" % grazes, 1138, 444, 17, SKY if graze_cd > 0 else WHITE)
	for i in 3 if levels[3] == 2 else 5:
		diamond(1143 + i * 16, 457, 4, SKY if i < stack else RULE)
	if not offers.is_empty():
		quick_offers()
	else:
		progress(1006, 488, 246)
		var n = 0
		for i in levels.size():
			if levels[i] == 0:
				continue
			portrait(ALLY[i], Rect2(1006, 517 + n * 33, 28, 28))
			label(CARDS[i], 1047, 538 + n * 33, 16, HUES[i])
			label(["初鸣", "共鸣"][levels[i] - 1], 1212, 538 + n * 33, 15, MUTED)
			n += 1
		if not n:
			label("击破 5 只敌人后选择援助", 1006, 551, 17, MUTED)
	label(
		("低速集中" if focus else "高速散射") + "   ·   Shift 切换   ·   P 暂停",
		1006,
		702,
		15,
		SKY if focus else MUTED
	)


func stage_status():
	if phase and (player.y > 95 or player.x < 206 or player.x > 775):
		hud.draw_rect(Rect2(241, 20, 502, 45), DARK)
		portrait(ART[2], Rect2(245, 23, 38, 38))
		label("琪露诺    /    " + ["月下冰轮", "交错霜华"][phase - 1], 294, 45, 17)
		label("%d / 2" % phase, 671, 45, 16, SKY)
		bar(294, 53, 431, 5, boss.hp / MAX_BOSS, SKY)
	elif phase == 0 and player.y > 95:
		mid("首领降临    %02d 秒" % ceili(BOSS_AT - time), 492, 53, 17, MUTED)
	if banner_t > 0 and player.y > 137:
		hud.draw_rect(Rect2(293, 74, 398, 43), Color("07132cce"))
		mid(banner, 492, 103, 20, GOLD, true)


func choice_screen():
	hud.draw_rect(FULL, Color("030a20e1"))
	mid("选择援助", 640, 91, 42, WHITE, true)
	mid("战斗已暂停    /    还有 %d 次援助可选" % pending(), 640, 132, 18, GOLD)
	for i in 3:
		var id = offers[i]
		var r = choice_box(i)
		var x = r.get_center().x
		var c = HUES[id]
		hud.draw_rect(r, Color("233353") if card_select == i else DARK)
		trim(r, GOLD if card_select == i else RULE)
		portrait(ALLY[id], Rect2(x - 85, 195, 170, 170))
		mid(ALLIES[id] + "  ·  " + ["初鸣", "共鸣"][levels[id]], x, 398, 17, c)
		mid(CARDS[id], x, 441, 29, WHITE, true)
		mid(HELP[id][levels[id]], x, 486, 17, WHITE)
		mid(HELP[id][2], x, 523, 15, MUTED)
		mid("[ %d ]" % (i + 1), x, 608, 21, GOLD)
	if touch_ui:
		button(TOUCH_BACK, "暂存并返回", false)
	else:
		mid("数字键或点击选择    /    Q 或 Esc 暂存返回", 640, 672, 17, MUTED)


func result_screen():
	hud.draw_rect(FULL, Color("060d26b5"))
	hud.draw_rect(Rect2(249, 45, 782, 630), DARK)
	trim(Rect2(258, 54, 764, 612))
	mid("异变解决" if won else "未能突破", 640, 131, 47, GOLD if won else WHITE, true)
	mid(
		"雾之湖   /   %s   /   %02d:%02d" % [HERO[hero], int(time) / 60, int(time) % 60],
		640,
		174,
		19,
		MUTED
	)
	for i in 4:
		var x = 385 + 170 * i
		mid(["最高评价", "击破", "擦弹", "完美收取"][i], x, 230, 17, MUTED)
		mid(
			[RANKS[peak], str(kills), str(grazes), str(captures) + " / 2"][i],
			x,
			276,
			34,
			GOLD,
			true
		)
	line(331, 300, 949, 300)
	label("援助贡献", 336, 342, 23, WHITE, -1, 0, true)
	label("符卡消弹 %d    /    隙间引燃 %d 次" % [cleaned, combos], 516, 341, 17, MUTED, 426, RIGHT)
	var row = 0
	for id in levels.size():
		if not levels[id]:
			continue
		var y = 382 + row * 34
		portrait(ALLY[id], Rect2(336, y - 23, 28, 28))
		label(CARDS[id] + "   Lv. %d" % levels[id], 380, y, 17, HUES[id])
		label(("消弹 %d 发" if id == 2 else "伤害 %d") % contrib[id], 635, y, 17, WHITE, 306, RIGHT)
		row += 1
	if not row:
		mid("击破五只敌人即可获得首次援助", 640, 437, 19, MUTED)
	nav("再来一局")


func draw_stick():
	var active = stick.finger != -1
	var p = stick.center
	var ink = SKY if focus or stick.precise() else WHITE
	var bright = 0.68 if active else 0.32
	draw_circle(p, stick.RADIUS, Color(DARK, 0.32 if active else 0.2))
	draw_arc(p, stick.RADIUS, 0, TAU, 64, Color(ink, bright), 2.5, true)
	if not stick.concentrated():
		draw_arc(p, stick.PRECISION, 0, TAU, 48, Color(SKY, bright * 0.7), 2, true)
	for i in 4:
		var tip = p + Vector2.from_angle(i * PI / 2) * 85
		diamond(tip.x, tip.y, 7, Color(ink, bright))
	draw_circle(p + stick.offset, 35, Color(ink, bright * 0.63), true, -1, true)
	draw_arc(p + stick.offset, 35, 0, TAU, 40, Color(ink, bright), 2, true)


func touch_action(rect, title, hint, ink, ready):
	var p = rect.get_center()
	var edge = ink if ready else RULE
	hud.draw_rect(rect, Color(ink, 0.2 if ready else 0.05))
	trim(rect.grow(-3), edge)
	mid(title, p.x, p.y - 3, 24, WHITE if ready else MUTED, true)
	mid(hint, p.x, p.y + 26, 18, ink if ready else MUTED)


func touch_panel():
	portrait(ART[hero], Rect2(998, 18, 60, 60))
	label("%02d:%02d" % [int(time) / 60, int(time) % 60], 1070, 43, 23, WHITE)
	label("残机 × %d" % life, 1070, 72, 20, GOLD)
	hud.draw_rect(TOUCH_PAUSE, Color("233550"))
	for i in 2:
		line(1217 + i * 16, 35, 1217 + i * 16, 61, WHITE, 5)
	for i in 5:
		hud.draw_rect(Rect2(998 + i * 54, 96, 50, 12), ROSE if i < hp else Color("3c3853"))
	label("灵力", 998, 143, 18, SKY)
	bar(1052, 131, 212, 10, sp / 100, SKY)
	label(RANKS[grade()], 998, 188, 31, GRADE_COLORS[grade()], -1, 0, true)
	label("击破 %d" % kills, 1072, 184, 19)
	label("擦弹 %d" % grazes, 1179, 184, 19)
	bar(998, 200, 266, 5, 1 if grade() == 5 else fmod(style, 20) / 20, GRADE_COLORS[grade()])
	if offers.is_empty():
		progress(998, 245, 266)
		var row = 0
		for i in levels.size():
			if levels[i]:
				var y = 273 + row * 44
				portrait(ALLY[i], Rect2(998, y, 38, 38))
				label(CARDS[i], 1051, y + 27, 20, HUES[i])
				label("Lv. %d" % levels[i], 1208, y + 27, 18, MUTED)
				row += 1
		if row == 0:
			mid("左侧拖动移动", 1131, 339, 23, WHITE, true)
			mid("轻推微调，推远加速", 1131, 380, 20, SKY)
			mid("右下轻点切换，长按临时切换", 1131, 419, 19, MUTED)
	else:
		hud.draw_rect(TOUCH_DETAIL, Color(GOLD, 0.14 + maxf(0, assist_flash) * 0.15))
		label("援助 × %d" % pending(), 1007, 262, 21, GOLD)
		label("暂停查看  ›", 1151, 262, 20)
		for i in 3:
			var r = quick_box(i)
			var y = r.position.y
			var id = offers[i]
			var c = HUES[id]
			hud.draw_rect(r, Color(c, 0.12))
			portrait(ALLY[id], Rect2(1005, y + 7, 50, 50))
			label(CARDS[id], 1065, y + 26, 21, c)
			label("强化" if levels[id] else "新", 1216, y + 25, 17, GOLD)
			label(HELP[id][levels[id]], 1065, y + 52, 15, WHITE)
	touch_action(
		TOUCH_SKILL,
		"技能",
		SKILL[hero] if skill_cd <= 0 else "%.1f s" % skill_cd,
		GOLD,
		skill_cd <= 0
	)
	touch_action(TOUCH_SPELL, "符卡", SPELL[hero] if sp >= 100 else "%d%%" % sp, ROSE, sp >= 100)
	var center = TOUCH_SLOW.get_center()
	var slow = stick.concentrated()
	var ink = SKY if slow else MUTED
	hud.draw_rect(TOUCH_SLOW, Color("115773") if slow else Color("203450"))
	trim(TOUCH_SLOW.grow(-3), ink)
	var icon = center + Vector2(-84, 0)
	for i in [-1, 0, 1]:
		var tip = icon + Vector2(i * (6 if slow else 18), -15)
		hud.draw_line(icon + Vector2(i * 6, 14), tip, ink, 3, true)
		diamond(tip.x, tip.y, 4, ink)
	var title = "低速集中" if slow else "高速散射"
	var hint = "松开还原" if stick.held() else ("轻点解锁" if slow else "轻点锁定低速")
	mid(title, center.x + 22, center.y - 3, 25, ink, true)
	mid(hint, center.x + 22, center.y + 27, 17, WHITE)
