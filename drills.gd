extends RefCounted
const ENTRY = Rect2(904, 599, 310, 68)
const BACK = Rect2(55, 607, 245, 68)
const START = Rect2(898, 607, 327, 68)
const AUTO = Rect2(64, 480, 540, 70)
const LIFE = Rect2(676, 480, 540, 70)
var preview_all = ProjectSettings.get_setting("game/preview_all_drills", true)
var opened = false
var incident = 0
var target = 3
var single = -1
var shooting = true
var infinite = false
var row = 0


func title(g, i):
	if i == 3:
		return "关底首领"
	return "道中 · " + g.ALLIES[g.director.Road.visitor(incident, i)]


func names(g):
	if target == 3:
		return g.Incidents.SPELLS[incident]
	return g.director.Road.names(g, incident, target)


func slot(g):
	return (
		"%d_%d_%d_%d_%d_%d_%d"
		% [incident, target, single, g.hero, int(g.hard), int(shooting), int(infinite)]
	)


func record(g):
	return g.book.file.get_value(
		"drills", slot(g), {tries = 0, best = 0.0, clears = 0, captures = 0}
	)


func resolve(g):
	var value = record(g)
	value.tries += 1
	value.silent = maxi(value.get("silent", 0), g.silent_count)
	value.best = maxf(value.best, g.time)
	value.clears += int(g.won)
	value.captures = maxi(value.captures, g.captures)
	g.book.file.set_value("drills", slot(g), value)
	g.book.flush()


func discover(g):
	if g.act < 0 or g.in_ex or g.spell_lab or g.checkpoint.fixture or g.boss.is_empty():
		return
	var road = g.boss.has("part")
	var id = "%d_%d_%d" % [g.incident, g.act if road else 3, g.boss.part if road else g.card]
	if not g.book.file.has_section_key("encounters", id):
		g.book.file.set_value("encounters", id, true)
		g.book.flush()


func available(g, index):
	if preview_all:
		return true
	for i in names(g).size():
		if (
			(index == -1 or i == index)
			and not g.book.file.has_section_key("encounters", "%d_%d_%d" % [incident, target, i])
		):
			return false
	return true


func start(g):
	if not available(g, single):
		return
	g.plan()
	g.drill = self
	g.spell_lab = true
	g.investigating = false
	g.incident = incident
	g.act = mini(2, target)
	g.itinerary[g.act] = incident
	g.offers.clear()
	g.limits.clear()
	g.hp = 1
	g.life = 0
	g.sp = 100
	g.set_ceasefire(not shooting)
	g.stage_origin = -65 if target == 3 else -40
	g.card_count = 4
	g.card = maxi(0, single)
	if target == 3:
		g.begin_card()
	else:
		g.director.Road.begin(g, g.card)
	if g.mode == g.Mode.DIALOGUE:
		g.advance_dialogue(true)
	g.clear_controls()


func next(g):
	if g.perfect and g.boss.hp <= 0:
		g.captures += 1
	if single < 0:
		if target < 3 and g.boss.part == 0:
			g.director.Road.begin(g, 1)
			return
		if target == 3 and g.card < 3:
			g.card += 1
			g.begin_card()
			return
	g.won = true
	g.mode = g.Mode.RESULT
	g.book.finish(g)


func result(g):
	var r = record(g)
	g.mid("异变练习 · " + g.Incidents.NAMES[incident], 640, 118, 36, g.GOLD, true)
	g.mid(title(g, target) + "   /   " + ("完整战斗" if single < 0 else names(g)[single]), 640, 192, 25)
	g.mid("通过" if g.won else "受击结束", 640, 294, 42, g.SKY if g.won else g.ROSE, true)
	g.mid(
		"生存 %.1f 秒    ·    收取 %d 张    ·    受击 %d 次" % [g.time, g.captures, g.stats.hits],
		640,
		369,
		23
	)
	g.mid("同设置最长生存 %.1f 秒    /    最多收取 %d 张" % [r.best, r.captures], 640, 426, 20, g.GOLD)
	g.mid("无射击收取 %d 张   /   同设置最多 %d 张" % [g.silent_count, r.get("silent", 0)], 640, 473, 19, g.SKY)
	g.mid("练习不发奖，不改变正式续玩进度", 640, 521, 18, g.MUTED)
	g.nav("重试练习")


func box(line, i):
	match line:
		0:
			return Rect2(62 + i * 145, 115, 136, 78)
		1:
			return Rect2(62 + i * 290, 239, 280, 72)
	return Rect2(62 + i * 232, 360, 223, 76)


func select(line, i):
	row = line
	if line == 0:
		incident = i
	if line == 1:
		target = i
	single = i - 1 if line == 2 else -1


func tap(g, pos):
	if BACK.has_point(pos):
		opened = false
	elif START.has_point(pos):
		start(g)
	elif AUTO.has_point(pos):
		shooting = not shooting
	elif LIFE.has_point(pos):
		infinite = not infinite
	else:
		for j in 3:
			for i in [8, 4, names(g).size() + 1][j]:
				if box(j, i).has_point(pos):
					select(j, i)
	return true


func key(g, k):
	if k == KEY_ESCAPE:
		opened = false
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		start(g)
	elif k == KEY_F:
		shooting = not shooting
	elif k == KEY_I:
		infinite = not infinite
	elif k in [KEY_UP, KEY_DOWN]:
		row = posmod(row + (1 if k == KEY_DOWN else -1), 3)
	elif k in [KEY_LEFT, KEY_RIGHT]:
		select(
			row,
			posmod(
				[incident, target, single + 1][row] + (1 if k == KEY_RIGHT else -1),
				[8, 4, names(g).size() + 1][row]
			)
		)
	return true


func draw(g):
	g.mid("异变符卡练习", 640, 51, 34, g.GOLD, true)
	g.mid(
		(
			"正关遇见符卡后开放，遇齐可练整战"
			if not preview_all
			else "试玩全部开放 · 单独记录练习成绩 · 不影响正关" if g.touch_ui else "上下换行，左右选择，回车开始 · 试玩全部开放"
		),
		640,
		86,
		18,
		g.SKY
	)
	for j in 3:
		var options = [
			g.Incidents.NAMES,
			[title(g, 0), title(g, 1), title(g, 2), title(g, 3)],
			["完整战斗"] + names(g)
		][j]
		for i in options.size():
			var rect = box(j, i)
			var chosen = [incident, target, single + 1][j] == i
			g.hud.draw_rect(rect, Color("603252") if chosen else g.DARK)
			g.trim(rect, g.GOLD if chosen else (g.SKY if rect.has_point(g.mouse) else g.RULE))
			g.mid(
				"尚未遇见" if j == 2 and not available(g, i - 1) else options[i],
				rect.get_center().x,
				rect.get_center().y + 7,
				19,
				g.GOLD if chosen else g.WHITE,
				true
			)
			if chosen and row == j and not g.touch_ui:
				g.diamond(rect.get_center().x, rect.end.y - 8, 5, g.GOLD)
	g.mid("道中每人两张，关底四张 · 无伤且不用大招击破可收取，撑过时限也算通过", 640, 465, 17, g.SKY)
	g.button(
		AUTO,
		("开场自动射击" if shooting else "开场停火 · 可用技能符卡") + ("" if g.touch_ui else "  [ F ]"),
		shooting
	)
	g.button(LIFE, ("无限生命" if infinite else "受击一次结束") + ("" if g.touch_ui else "  [ I ]"), infinite)
	var r = record(g)
	g.mid(
		(
			"同设置 · 通过 %d/%d    最长 %.1f 秒    最多击破收取 %d 张    无射击收取 %d 张"
			% [r.clears, r.tries, r.best, r.captures, r.get("silent", 0)]
		),
		640,
		585,
		19,
		g.GOLD
	)
	g.button(BACK, "返回短篇练习", false)
	g.button(START, "开始练习" if available(g, single) else "尚未开放", available(g, single))
