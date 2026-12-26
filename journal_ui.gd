extends RefCounted

const SETTINGS = Rect2(295, 40, 208, 60)
const ARCHIVE = Rect2(295, 114, 208, 60)
const TRAIN = Rect2(322, 614, 230, 72)
const RETURN = Rect2(488, 601, 304, 65)
var row := 0
var lab = preload("res://drills.gd").new()

const BOND_BUTTON = Rect2(75, 186, 428, 58)
const RESULT_HISTORY = Rect2(1048, 616, 212, 76)
const FINDINGS = Rect2(20, 616, 212, 76)
const TAB = Rect2(899, 601, 275, 65)
var bonds := false
var bond_page = 0
const MORE = Rect2(106, 601, 275, 65)
const HISTORY_FINDINGS = Rect2(29, 516, 194, 57)
const UNLOCK_HINTS = ["携带妖梦完成一次擦弹反击", "让咲夜的怀表消除至少一发敌弹", "携带咲夜通过永夜异变", "携带帕秋莉通过春雪异变"]
var findings = {}
var from_results := false
const NEWER = Rect2(20, 24, 212, 64)
const OLDER = Rect2(1048, 24, 212, 64)
var gallery = false
var history_index = 0
var history_tab = -1
var entry = {}


func turn_page(g, index):
	var runs = g.book.history()
	history_index = clampi(index, 0, maxi(0, runs.size() - 1))
	entry = g.book.report(runs[history_index]) if runs else {}


func history_hit(g, pos):
	if gallery:
		return -1
	if history_index > 0 and NEWER.has_point(pos):
		return 4
	if history_index + 1 < g.book.history().size() and OLDER.has_point(pos):
		return 5
	if entry and not entry.legacy:
		for i in 4:
			if g.damage_box(i).has_point(pos):
				return i
	return -1


func show_archive(g, show_bonds):
	from_results = g.mode == g.Mode.RESULT
	bonds = show_bonds
	findings = g.book.highlights if from_results and bonds else {}
	bond_page = 0
	gallery = false
	history_tab = g.current_damage_tab() if from_results else -1
	turn_page(g, 0)
	g.mode = g.Mode.ARCHIVE


func close_archive(g):
	findings = {}
	g.mode = g.Mode.RESULT if from_results and g.mode == g.Mode.ARCHIVE else g.Mode.MENU
	from_results = false
	bonds = false


func discoveries(g):
	var found = g.book.count_at_least(g.book.FOUND)
	var master = g.book.count_at_least(g.book.MASTERED)
	var total = g.BONDS.size()
	g.mid("羁绊图鉴", 640, 64, 38, g.GOLD, true)
	g.mid(
		(
			"已开放 %d / %d      ·      已触发 %d / %d      ·      已觉醒 %d / %d"
			% [g.book.count_at_least(g.book.AVAILABLE), total, found, total, master, total]
		),
		640,
		103,
		20,
		g.WHITE
	)
	g.button(
		MORE,
		(
			["异变与挑战", "羁绊 第3页", "羁绊 第4页", "羁绊 第5页", "返回基础羁绊"][bond_page]
			+ ("" if g.touch_ui else "  [ P ]")
		),
		false
	)
	var first = [0, 6, 9, 15, 21][bond_page]
	for i in range(first, mini(total, first + (3 if bond_page == 1 else 6))):
		var pair = g.BONDS[i]
		var state = g.book.state(i)
		var locked = state == g.book.LOCKED
		var fresh = i in g.book.highlights
		var x = 58 + i % 3 * 394
		var y = 126 + ((i - first) / 3) * 216
		var r = Rect2(x, y, 376, 199)
		var ink = [g.MUTED, g.WHITE, g.SKY, g.GOLD][state]
		g.hud.draw_rect(r, g.DARK)
		g.hud.draw_rect(Rect2(x, y, 376, 4), g.RULE if locked else g.HUES[pair[1]])
		g.trim(r, g.GOLD if fresh else g.RULE)
		for side in 2:
			var box = Rect2(x + 16 + side * 59, y + 21, 55, 55)
			g.portrait(pair[side], box)
			if locked:
				g.hud.draw_rect(box, Color("06112875"))
		g.label(pair[2], x + 144, y + 45, 24, ink, -1, 0, true)
		var tag = ["未解锁", "待触发", "已触发", "已觉醒"][state]
		if fresh:
			tag = ["", "下局开放", "首次触发", "首次觉醒"][state]
		g.label(tag, x + 267, y + 44, 17, g.GOLD if fresh else ink, 94, g.RIGHT)
		g.label(g.ALLIES[pair[0]] + " × " + g.ALLIES[pair[1]], x + 144, y + 73, 16, g.MUTED)
		g.line(x + 16, y + 91, x + 360, y + 91, g.RULE)
		g.label("联动  ·  " + pair[3], x + 18, y + 119, 18, g.WHITE)
		if locked:
			var hint = UNLOCK_HINTS[i - 4]
			g.label("解锁线索", x + 18, y + 149, 16, g.GOLD)
			g.label(hint, x + 18, y + 177, 18, g.GOLD)
		else:
			g.label(
				"觉醒  ·  " + g.AWAKEN[i],
				x + 18,
				y + 149,
				17,
				g.GOLD if state == g.book.MASTERED else g.SKY
			)
			g.label(g.AWAKEN_HELP[i], x + 18, y + 177, 17, g.MUTED)
	if bond_page == 1:
		collection(g)
	var note = "搭档到齐即成型，任一方达到二阶即觉醒。三阶只强化个人。实际触发后点亮图鉴。"
	if g.book.failed:
		note = "无法写入存档，本次进度仅在当前页面有效"
	elif from_results:
		note = "本局调查  ·  金框标记新进展，特殊羁绊从下局开放" if g.book.highlights else "本局没有新记录，试试尚未触发的组合"
	g.mid(note, 640, 578, 18, g.ROSE if g.book.failed else g.MUTED)


func result_link(g):
	g.button(RESULT_HISTORY, "历史战绩" if g.touch_ui else "历史战绩  [ J ]", false)
	var r = FINDINGS
	var n = g.book.highlights.size()
	g.hud.draw_rect(r, Color("442137") if n else g.DARK)
	g.trim(r, g.GOLD if n or r.has_point(g.mouse) else g.RULE)
	g.mid("羁绊进展  %d 组" % n if n else "羁绊图鉴", 126, 646, 22, g.GOLD, true)
	var tip = "查看本局明细" if n else "查看全部羁绊"
	g.mid(tip + ("  ›" if g.touch_ui else "  [ B ]"), 126, 676, 16, g.WHITE)


func history_findings():
	return not gallery and not bonds and not entry.get("findings", {}).is_empty()


func leave_findings(g):
	findings = {}
	if bonds:
		close_archive(g)


func draw_findings(g):
	g.mid("本局羁绊进展", 640, 65, 38, g.GOLD, true)
	var note = "同一组只记录本局达到的最高阶段"
	if g.checkpoint.fixture:
		note += "    /    测试记录不写入正式存档"
	g.mid("共 %d 组    ·    " % findings.size() + note, 640, 104, 18, g.MUTED)
	var rows = ceili(findings.size() / 2.0)
	var pitch = mini(155, 455 / rows)
	var height = mini(140, pitch - 8)
	var top = 350 - (rows * pitch) / 2
	var ids = findings.keys()
	ids.sort()
	for n in ids.size():
		var i = ids[n]
		var state = findings[i]
		var pair = g.BONDS[i]
		var x = 345 if n == ids.size() - 1 and n % 2 == 0 else 38 + (n % 2) * 612
		var y = top + (n / 2) * pitch
		var box = Rect2(x, y, 590, height)
		var ink = [g.MUTED, g.GOLD, g.SKY, g.ROSE][state]
		var tag = ["", "新解锁", "首次触发", "首次觉醒"][state]
		var detail = pair[3]
		if state == g.book.AVAILABLE:
			detail = UNLOCK_HINTS[i - 4]
		elif state == g.book.MASTERED:
			detail = g.AWAKEN[i] + "  ·  " + g.AWAKEN_HELP[i]
		g.hud.draw_rect(box, g.DARK)
		g.trim(box, g.RULE)
		g.hud.draw_rect(Rect2(x, y, 4, height), ink)
		var compact = height < 112
		var size = 48 if compact else 56
		g.pair_portraits(i, x + 18, y + (height - size) / 2, size)
		var tx = x + 150
		var cy = y + height / 2
		g.label(pair[2], tx, cy - 6 if compact else cy - 22, 23, g.WHITE, -1, 0, true)
		g.label(tag, x + 463, cy - 6 if compact else cy - 22, 19, ink, 106, g.RIGHT)
		if not compact:
			g.label(g.ALLIES[pair[0]] + " × " + g.ALLIES[pair[1]], tx, cy + 8, 18, g.MUTED)
		g.label(detail, tx, cy + 25 if compact else cy + 40, 16 if compact else 18, ink)
	var back = "返回结算" if bonds else "返回战绩"
	g.button(RETURN, back if g.touch_ui else back + "  [ Esc ]", false)
	g.button(TAB, "羁绊图鉴" if g.touch_ui else "羁绊图鉴  [ Tab ]", false)


func menu(g):
	var shortcut = "" if g.touch_ui else "    [ B ]"
	g.button(
		BOND_BUTTON,
		"羁绊图鉴    已触发 %d / %d" % [g.book.count_at_least(g.book.FOUND), g.BONDS.size()] + shortcut,
		false
	)
	g.button(SETTINGS, "设置" if g.touch_ui else "设置   [ O ]", false)
	g.button(ARCHIVE, "历史战绩" if g.touch_ui else "历史战绩  [ J ]", false)
	g.button(TRAIN, "符卡练习" if g.touch_ui else "符卡练习  [ L ]", false)
	draw_endurance(g, true)
	if g.book.failed:
		g.label("无法保存，本次记录仅在当前页面有效", 72, 604, 17, g.ROSE)


const OPTION_COUNT = 6


func option(i, side):
	return Rect2(617 + side * 270, 115 + i * 70, 86, 60)


func training(i):
	return Rect2(147 + i * 338, 116, 310, 235)


func endurance_box(i, menu_screen):
	if menu_screen:
		return Rect2(75 + 247 * i, 317, 230, 80)
	return Rect2(147 + 500 * i, 478, 486, 98)


func draw_endurance(g, menu_screen):
	if menu_screen:
		g.canvas.draw_rect(Rect2(74, 259, 479, 53), g.DARK)
		g.mid("耐久练习  ·  绝对零度的十二秒", 314, 282, 21, g.SKY, true)
		g.mid("仅可移动与擦弹  ·  不发放奖励", 314, 305, 17, g.WHITE)
	else:
		g.mid("耐久练习  /  琪露诺「绝对零度的十二秒」", 640, 406, 26, g.SKY, true)
		g.mid(g.TRIAL_RULE + "  ·  不发放奖励", 640, 447, 19, g.WHITE)
	for i in 2:
		var r = endurance_box(i, menu_screen)
		var x = r.get_center().x
		var y = r.position.y
		var ink = g.SKY if i == 0 else g.GOLD
		g.canvas.draw_rect(r, g.DARK)
		g.trim(r.grow(-3), ink if not r.has_point(g.mouse) else g.WHITE)
		var title = g.TRIAL_NAMES[i] + ("" if g.touch_ui else "  [ %d ]" % (4 + i))
		g.mid(title, x, y + 32, 23, ink, true)
		g.mid(g.TRIAL_OBJECTIVES[i], x, y + 60, 18, g.WHITE)
		if not menu_screen:
			var record = g.book.record(g, 5 + i)
			g.mid("尝试 %d   /   通过 %d" % [record.tries, record.clears], x, y + 84, 16, g.MUTED)


func select(g, i):
	if i >= 3:
		g.book.selected = i
		g.practice_trial(i - 3)
		g.book.attempt(g)
		return
	var id = g.book.pages[i]
	if not g.book.seen(id):
		return
	g.book.selected = i
	g.practice_spell(id)
	g.book.attempt(g)


func change(g, i, side):
	var delta = 0.2 if side else -0.2
	match i:
		0:
			g.music.volume = clampf(snappedf(g.music.volume + delta, 0.2), 0, 1)
			g.music_enabled = g.music.volume > 0
		1:
			g.sounds.volume = clampf(snappedf(g.sounds.volume + delta, 0.2), 0, 1)
			g.sounds.silence()
			g.cue("graze")
		2:
			g.shake_enabled = not g.shake_enabled
		3:
			g.full_effects = not g.full_effects
		4:
			g.wheel_mode = posmod(g.wheel_mode + (1 if side else -1), g.Wheel.size())
		5:
			g.thumb_space = posmod(g.thumb_space + (1 if side else -1), g.ThumbSpace.size())
	g.book.settings(g)


func tap(g, pos):
	if g.mode == g.Mode.TRAINING:
		if lab.opened:
			return lab.tap(g, pos)
		if lab.ENTRY.has_point(pos):
			lab.opened = true
			return true
	if (
		g.mode == g.Mode.RESULT
		and not g.spell_lab
		and (FINDINGS.has_point(pos) or RESULT_HISTORY.has_point(pos))
	):
		g.book.finish(g)
		show_archive(g, FINDINGS.has_point(pos))
		return true
	if g.mode == g.Mode.ARCHIVE:
		if findings:
			if RETURN.has_point(pos):
				leave_findings(g)
			elif TAB.has_point(pos):
				findings = {}
				bonds = true
				bond_page = 0
			return true
		if history_findings() and HISTORY_FINDINGS.has_point(pos):
			findings = entry.findings
			return true
		if MORE.has_point(pos):
			if bonds:
				bond_page = (bond_page + 1) % 5
			else:
				gallery = not gallery
			return true
		if TAB.has_point(pos):
			bonds = not bonds
			gallery = false
			return true
		if not bonds:
			var hit = history_hit(g, pos)
			if hit >= 4:
				turn_page(g, history_index + (-1 if hit == 4 else 1))
				return true
			if hit >= 0:
				history_tab = hit
				return true
	if g.mode in [g.Mode.MENU, g.Mode.TRAINING]:
		for i in 2:
			if endurance_box(i, g.mode == g.Mode.MENU).has_point(pos):
				select(g, i + 3)
				return true
	if g.mode == g.Mode.MENU:
		if SETTINGS.has_point(pos):
			g.mode = g.Mode.OPTIONS
		elif ARCHIVE.has_point(pos):
			show_archive(g, false)
		elif BOND_BUTTON.has_point(pos):
			show_archive(g, true)
		elif TRAIN.has_point(pos):
			g.mode = g.Mode.TRAINING
		else:
			return false
	elif g.mode in [g.Mode.OPTIONS, g.Mode.ARCHIVE, g.Mode.TRAINING]:
		if RETURN.has_point(pos):
			close_archive(g)
		elif g.mode == g.Mode.OPTIONS:
			for i in OPTION_COUNT:
				for side in 2:
					if option(i, side).has_point(pos):
						row = i
						change(g, i, side)
		elif g.mode == g.Mode.TRAINING:
			for i in 3:
				if training(i).has_point(pos):
					select(g, i)
	else:
		return false
	return true


func key(g, k):
	if g.mode == g.Mode.TRAINING:
		if lab.opened:
			return lab.key(g, k)
		if k == KEY_TAB:
			lab.opened = true
			return true
	if g.mode == g.Mode.RESULT and not g.spell_lab and k in [KEY_B, KEY_J]:
		g.book.finish(g)
		show_archive(g, k == KEY_B)
		return true
	if g.mode == g.Mode.ARCHIVE:
		if findings:
			if k == KEY_ESCAPE:
				leave_findings(g)
			elif k in [KEY_B, KEY_TAB]:
				tap(g, TAB.get_center())
			return true
		if k == KEY_F and history_findings():
			findings = entry.findings
			return true
		if k == KEY_P:
			if bonds:
				bond_page = (bond_page + 1) % 5
			else:
				gallery = not gallery
			return true
		if k in [KEY_J, KEY_B, KEY_TAB]:
			bonds = not bonds if k == KEY_TAB else k == KEY_B
			gallery = false
			return true
		if not bonds and not gallery:
			if k in [KEY_LEFT, KEY_RIGHT]:
				turn_page(g, history_index + (-1 if k == KEY_LEFT else 1))
				return true
			if entry and not entry.legacy and k >= KEY_1 and k <= KEY_4:
				history_tab = k - KEY_1
				return true
	if g.mode in [g.Mode.MENU, g.Mode.TRAINING] and k in [KEY_4, KEY_5]:
		select(g, k - KEY_1)
		return true
	if g.mode == g.Mode.MENU:
		if k == KEY_O:
			g.mode = g.Mode.OPTIONS
		elif k in [KEY_J, KEY_B]:
			show_archive(g, k == KEY_B)
		elif k == KEY_L:
			g.mode = g.Mode.TRAINING
		else:
			return false
	elif g.mode in [g.Mode.OPTIONS, g.Mode.ARCHIVE, g.Mode.TRAINING]:
		if k == KEY_ESCAPE:
			close_archive(g)
		elif g.mode == g.Mode.TRAINING and k in [KEY_1, KEY_2, KEY_3]:
			select(g, k - KEY_1)
		elif g.mode == g.Mode.OPTIONS:
			if k == KEY_UP:
				row = posmod(row - 1, OPTION_COUNT)
			if k == KEY_DOWN:
				row = (row + 1) % OPTION_COUNT
			if k in [KEY_LEFT, KEY_RIGHT]:
				change(g, row, k == KEY_RIGHT)
	else:
		return false
	return true


func hover(g):
	if g.mode == g.Mode.ARCHIVE:
		if findings:
			return RETURN.has_point(g.mouse) or TAB.has_point(g.mouse)
		if history_findings() and HISTORY_FINDINGS.has_point(g.mouse):
			return true
	if g.mode == g.Mode.RESULT:
		return (
			not g.spell_lab and (FINDINGS.has_point(g.mouse) or RESULT_HISTORY.has_point(g.mouse))
		)
	if (
		g.mode == g.Mode.ARCHIVE
		and (
			TAB.has_point(g.mouse)
			or MORE.has_point(g.mouse)
			or (not bonds and history_hit(g, g.mouse) >= 0)
		)
	):
		return true
	if g.mode in [g.Mode.MENU, g.Mode.TRAINING]:
		for i in 2:
			if endurance_box(i, g.mode == g.Mode.MENU).has_point(g.mouse):
				return true
	if g.mode == g.Mode.MENU:
		return (
			BOND_BUTTON.has_point(g.mouse)
			or SETTINGS.has_point(g.mouse)
			or TRAIN.has_point(g.mouse)
			or ARCHIVE.has_point(g.mouse)
		)
	if g.mode == g.Mode.OPTIONS:
		for i in OPTION_COUNT:
			for side in 2:
				if option(i, side).has_point(g.mouse):
					return true
	if g.mode == g.Mode.TRAINING:
		for i in 3:
			if training(i).has_point(g.mouse) and g.book.seen(g.book.pages[i]):
				return true
	return g.mode in [g.Mode.OPTIONS, g.Mode.ARCHIVE, g.Mode.TRAINING] and RETURN.has_point(g.mouse)


func draw(g):
	g.hud.draw_rect(g.FULL, Color("060f27db"))
	if g.mode == g.Mode.ARCHIVE:
		if findings:
			draw_findings(g)
			return
		var title = "历史战绩" if bonds else "羁绊图鉴"
		if not bonds:
			if gallery:
				draw_gallery(g)
			else:
				draw_history(g)
			var action = "历史战绩" if gallery else "人物图鉴"
			g.button(MORE, action if g.touch_ui else action + "   [ P ]", false)
		g.button(TAB, title if g.touch_ui else title + "   [ Tab ]", false)
		var back = "返回结算" if from_results else "返回选角"
		g.button(RETURN, back if g.touch_ui else back + "   [ Esc ]", false)
		if bonds:
			discoveries(g)
		return
	var context = g.HERO[g.hero] + ("   /   困难" if g.hard else "   /   普通")
	match g.mode:
		g.Mode.OPTIONS:
			g.mid("游戏设置", 640, 94, 40, g.GOLD, true)
			var choices = [
				"%d%%" % roundi(g.music.volume * 100) if g.music_enabled else "静音",
				"%d%%" % roundi(g.sounds.volume * 100),
				"开" if g.shake_enabled else "关",
				"完整" if g.full_effects else "精简",
				["自机附近", "固定", "浮动"][g.wheel_mode],
				["自动", "标准", "加宽", "关闭"][g.thumb_space]
			]
			for i in OPTION_COUNT:
				var y = option(i, 0).get_center().y + 8
				g.label(
					["背景音乐", "战斗音效", "受击震动", "战斗特效", "右手轮盘", "触屏两侧留白"][i],
					333,
					y,
					25,
					g.GOLD if row == i else g.WHITE
				)
				for j in 2:
					g.button(option(i, j), ">" if j else "<", false)
				g.mid(choices[i], 795, y, 24, g.WHITE)
			g.mid(
				(
					[
						"从主屏幕打开时自动留白，横屏战斗时左右黑边都能起杆",
						"横屏战斗时两侧各留 15%，黑边可起杆",
						"横屏战斗时两侧各留 19%，黑边可起杆",
						"横屏战斗时不额外留白，原有黑边仍可起杆"
					][g.thumb_space]
					if row == 5
					else (
						["推杆时在自机附近显示选项", "轮盘固定在右侧栏", "轮盘跟随指尖上移"][g.wheel_mode]
						if row == 4
						else ("按左右键调整，上下键选项" if not g.touch_ui else "点击两侧箭头调整")
					)
				),
				640,
				563,
				19,
				g.MUTED
			)
		g.Mode.TRAINING:
			if lab.opened:
				lab.draw(g)
				return
			g.button(lab.ENTRY, "异变与道中首领" + ("" if g.touch_ui else " [ Tab ]"))
			g.mid("符卡练习", 640, 55, 36, g.GOLD, true)
			g.mid(context + "   /   正关符卡满灵力起步，无援助，受击即结束", 640, 94, 21)
			for i in 3:
				var p = g.book.pages[i]
				var r = training(i)
				var x = r.get_center().x
				var seen = g.book.seen(p)
				g.hud.draw_rect(r, g.DARK)
				g.trim(r, g.GOLD if seen and r.has_point(g.mouse) else g.RULE)
				g.mid("第 %d 张    /    %d 秒" % [i + 1, g.SPELL_LIMITS[p]], x, 151, 19, g.SKY)
				if not seen:
					g.mid("未遇见", x, 208, 28, g.MUTED, true)
					g.mid("正关中遇见后开放", x, 266, 19, g.MUTED)
					continue
				var record = g.book.record(g, p)
				g.mid(g.BOSS_SPELLS[p], x, 195, 25, g.WHITE, true)
				g.mid(
					"尝试 %d   通过 %d   收取 %d" % [record.tries, record.clears, record.captures],
					x,
					232,
					17
				)
				g.mid("最快收取 %.2f 秒" % record.best if record.best else "尚未完美收取", x, 265, 18, g.MUTED)
				g.button(
					Rect2(x - 130, 282, 260, 56),
					"练习  [ %d ]" % (i + 1) if not g.touch_ui else "开始练习"
				)
			g.mid("正关符卡无伤且不用大招击破可收取，撑过时限也算通过", 640, 374, 16, g.MUTED)
			draw_endurance(g, false)
	g.button(RETURN, "返回选角" if g.touch_ui else "返回选角   [ Esc ]", false)


func draw_gallery(g):
	g.mid("人物图鉴", 640, 103, 40, g.GOLD, true)
	g.mid(
		(
			"%s   /   %s   /   三幕最高 %d   /   短篇最高 %d"
			% [
				g.HERO[g.hero],
				"困难" if g.hard else "普通",
				g.book.best(g, true),
				g.book.best(g, false)
			]
		),
		640,
		149,
		19,
		g.MUTED
	)
	for i in 2 + g.ALLIES.size():
		var x = 163 + i % 10 * 106
		var y = 184 + i / 10 * 120
		var box = Rect2(x - 37, y, 74, 74)
		if i < 2 or g.book.seen(i + 8):
			g.portrait(g.ART[i] if i < 2 else i - 2, box)
			g.mid(g.HERO[i] if i < 2 else g.ALLIES[i - 2], x, y + 96, 16)
		else:
			g.trim(box, g.RULE)
			g.mid("?", x, y + 45, 26, g.MUTED)
	g.mid("正关招募后点亮", 640, 567, 18, g.SKY)


func draw_history(g):
	var count = g.book.history().size()
	if not entry:
		g.mid("历史战绩", 640, 213, 44, g.GOLD, true)
		g.mid("完成一局正关后，这里会保留最近 %d 局的战绩" % g.book.HISTORY_LIMIT, 640, 326, 22)
		g.mid("练习不计入战绩", 640, 377, 18, g.MUTED)
		return
	if entry.legacy:
		draw_legacy(g)
	else:
		g.result_screen(entry, history_tab)
	g.mid(
		"历史战绩    %02d / %02d     ·     %s" % [history_index + 1, count, entry.get("date", "旧版记录")],
		640,
		30,
		19,
		g.GOLD
	)
	if history_index > 0:
		g.button(NEWER, "较新一局" if g.touch_ui else "←  较新一局", false)
	else:
		g.mid("最新一局", 126, 63, 19, g.MUTED)
	if history_index + 1 < count:
		g.button(OLDER, "较早一局" if g.touch_ui else "较早一局  →", false)
	else:
		g.mid("最早一局", 1154, 63, 19, g.MUTED)


func draw_legacy(g):
	var box = Rect2(249, 60, 782, 515)
	g.hud.draw_rect(box, g.DARK)
	g.trim(box.grow(-8))
	var outcome = (
		entry.kind if entry.kind in ["真结局", "EX 止步"] else entry.kind + ("通关" if entry.won else "止步")
	)
	g.mid(outcome, 640, 148, 43, g.GOLD if entry.won else g.WHITE, true)
	g.mid(
		"%s   /   %s   /   %s" % [g.HERO[entry.hero], "困难" if entry.hard else "普通", entry.title],
		640,
		198,
		20
	)
	g.mid(
		(
			"得分 %d     /     最高评价 %s     /     收取 %d"
			% [entry.score, g.RANKS[entry.peak], entry.captures]
		),
		640,
		246,
		21,
		g.GOLD
	)
	var n = 0
	for id in entry.levels.size():
		if not entry.levels[id]:
			continue
		var x = 298 + n % 4 * 175
		var y = 285 + n / 4 * 49
		g.portrait(id, Rect2(x, y, 34, 34))
		g.label(g.CARDS[id] + " %d阶" % entry.levels[id], x + 41, y + 23, 16, g.HUES[id])
		n += 1
	g.mid("旧版战绩只保留结算摘要，未记录伤害明细", 640, 524, 18, g.MUTED)


func result(g, data, archive):
	if not archive:
		result_link(g)
	for x in [126, 1154]:
		var r = Rect2(x - 106, 105, 212, 480 if archive else 502)
		g.hud.draw_rect(r, g.DARK)
		g.trim(r, g.RULE)
	g.mid(data.title, 126, 161, 27, g.GOLD, true)
	var names = ["最长连破", "最多连擦", "极限闪避", "最长无伤", "最高评级保持"]
	var values = [
		str(data.best_kills),
		str(data.best_grazes),
		str(data.close_calls),
		"%.1f 秒" % data.best_clean,
		"%.1f 秒" % data.best_rank_time
	]
	var show_log = archive and not data.get("findings", {}).is_empty()
	var pitch = 64 if show_log else 78
	for i in 5:
		g.mid(names[i], 126, 213 + i * pitch, 17, g.MUTED)
		g.mid(values[i], 126, 246 + i * pitch, 23)
	if show_log:
		var text = "羁绊进展 %d 组" % data.findings.size()
		g.button(HISTORY_FINDINGS, text + ("  ›" if g.touch_ui else "  [ F ]"), false)
	g.mid(("困难" if data.hard else "普通") + "  ·  得分", 1154, 161, 21, g.GOLD)
	g.mid(str(data.score), 1154, 209, 32, g.WHITE, true)
	g.mid(("当时最高  %d" if archive else "最高  %d") % data.best, 1154, 247, 17, g.MUTED)
	if data.get("detour_points", 0):
		g.mid("含岔路奖励 %d 分" % data.detour_points, 1154, 275, 16, g.SKY)
	if data.highlight:
		g.mid(data.highlight, 640, 582 if archive else 648, 16, g.SKY)
	var id = data.lead
	g.mid("输出最高的援助" if id >= 0 else "援助消弹", 1154, 311, 17, g.MUTED)
	if id >= 0:
		g.portrait(id, Rect2(1116, 336, 76, 76))
		g.mid(g.CARDS[id], 1154, 445, 20, g.HUES[id])
	else:
		g.mid("%d 发" % data.contrib[2], 1154, 393, 25, g.SKY)
	g.line(1070, 468, 1238, 468, g.RULE)
	if data.won:
		g.mid("受击次数", 1154, 508, 17, g.MUTED)
		g.mid("%d 次" % data.hits, 1154, 550, 26, g.SKY)
	else:
		g.mid(data.cause, 1154, 499, 21, g.ROSE)
		if data.advice:
			g.hud.draw_rect(Rect2(1056, 513, 196, 64), Color(g.GOLD, 0.08))
			g.mid("下局建议", 1154, 537, 16, g.GOLD)
			g.mid(data.advice, 1154, 564, 17, g.WHITE)


func practice_result(g):
	if g.drill:
		g.drill.result(g)
		return
	var r = Rect2(251, 62, 778, 595)
	g.hud.draw_rect(r, g.DARK)
	g.trim(r)
	if g.trial != g.Trial.SKIP:
		var record = g.book.record(g, g.book.practice_id(g))
		g.mid("耐久练习  ·  " + g.TRIAL_NAMES[g.trial], 640, 147, 30, g.GOLD, true)
		g.mid("「绝对零度的十二秒」", 640, 207, 36, g.WHITE, true)
		g.mid(
			"通过  ·  " + g.trial_grade() if g.won else "未达成",
			640,
			284,
			39,
			g.SKY if g.won else g.ROSE,
			true
		)
		g.mid(
			"%.1f 秒    /    受击 %d 次    /    擦弹 %d 次" % [g.trial_time, g.trial_hits, g.trial_grazes],
			640,
			340,
			22
		)
		g.mid("目标  ·  坚持 12 秒，" + g.TRIAL_OBJECTIVES[g.trial], 640, 389, 20, g.GOLD)
		g.mid(
			"尝试 %d    通过 %d    /    练习不发放奖励" % [record.tries, record.clears], 640, 455, 20, g.MUTED
		)
		g.mid("点击重试再练一次" if g.touch_ui else "按 R 重试", 640, 516, 18, g.MUTED)
		g.nav("重试符卡")
		return
	g.mid(g.BOSS_SPELLS[g.phase], 640, 156, 38, g.GOLD, true)
	g.mid(g.finish_text if g.won else "练习受击", 640, 245, 41, g.SKY if g.won else g.ROSE, true)
	g.mid(
		(
			"%s    /    %s    /    %.2f 秒    /    擦弹 %d"
			% [g.HERO[g.hero], "困难" if g.hard else "普通", g.phase_time, g.grazes]
		),
		640,
		317,
		21
	)
	var record = g.book.record(g, g.phase)
	g.mid(
		"尝试 %d     通过 %d     收取 %d" % [record.tries, record.clears, record.captures], 640, 393, 23
	)
	g.mid("最快收取 %.2f 秒" % record.best if record.best else "尚未完美收取", 640, 439, 19, g.MUTED)
	g.mid("无射击收取累计 %d 次" % record.get("silent", 0), 640, 477, 17, g.SKY)
	g.mid("按 R 快速重试" if not g.touch_ui else "点击重试可直接进入宣告", 640, 520, 18, g.MUTED)
	g.nav("重试符卡")


func collection(g):
	var total = 0
	var clears = 0
	for id in 8:
		var done = bool(g.book.stamps() & (1 << id))
		var n = g.book.earned(id)
		clears += int(done)
		total += n
		var x = 125 + id * 147
		var ink = g.Incidents.INK[id] if done else g.MUTED
		var rect = Rect2(x - 65, 393, 130, 105)
		g.hud.draw_rect(rect, g.DARK)
		g.trim(rect, ink if done else g.RULE)
		g.mid(g.Incidents.NAMES[id], x, 430, 22, ink, true)
		g.mid("已破" if done else "未破", x, 454, 14, ink)
		for j in 4:
			g.diamond(
				x - 27 + j * 18, 478, 6, g.GOLD if g.book.captures_for(id) & (1 << j) else g.RULE
			)
	g.mid(
		(
			"长期挑战     /     异变通关  %d / 8       符卡收取  %d / 32       EX 收取  %d / 6       真结局  × %d"
			% [clears, total, g.book.earned(8), g.book.ex_wins()]
		),
		640,
		370,
		20,
		g.GOLD
	)
	g.mid("第三幕开放全部四张符卡，金色标记表示曾完美收取。", 640, 520, 16, g.SKY)
	g.label("终幕耐久成就", 155, 552, 19, g.GOLD)
	for i in g.book.ENDURANCE.size():
		var done = g.book.endurance_marks() & (1 << i)
		g.mid(
			g.book.ENDURANCE[i] + (" · 已达成" if done else " · 未达成"),
			450 + i * 249,
			552,
			18,
			g.GOLD if done else g.MUTED
		)
