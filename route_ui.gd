extends RefCounted

const WARDEN = Rect2(927, 30, 308, 66)
const FAKE = Rect2(991, 7, 250, 50)
const CONTINUE = Rect2(461, 573, 358, 74)
const ACCEPT = Rect2(655, 524, 310, 70)
const DECLINE = Rect2(315, 524, 310, 70)
const CLASSIC = Rect2(646, 544, 208, 64)
const BACK = Rect2(29, 24, 155, 56)


static func path(i):
	return Rect2(60 + i * 392, 494, 376, 133)


static func active(g):
	return g.mode in [g.Mode.ROUTE, g.Mode.GATE, g.Mode.ENDING]


static func hover(g):
	if (
		g.mode == g.Mode.ROUTE
		and (g.planner.ENTRY.has_point(g.mouse) or g.detour.ENTRY.has_point(g.mouse))
	):
		return true
	if g.mode == g.Mode.ENDING:
		return CONTINUE.has_point(g.mouse)
	if g.can_inspect() and FAKE.has_point(g.mouse):
		return true
	if g.mode == g.Mode.GATE:
		return ACCEPT.has_point(g.mouse) or DECLINE.has_point(g.mouse)
	if g.mode == g.Mode.ROUTE and g.investigating and WARDEN.has_point(g.mouse):
		return true
	if g.mode == g.Mode.MENU:
		return CLASSIC.has_point(g.mouse)
	if not active(g):
		return false
	for i in 3:
		if path(i).has_point(g.mouse):
			return true
	return BACK.has_point(g.mouse) and g.act == 0


static func tap(g, pos):
	if g.can_inspect() and FAKE.has_point(pos):
		if not g.block_fork_press():
			g.inspecting = not g.inspecting
			g.card_select = 2 if g.inspecting else 0
		return true
	if g.mode == g.Mode.MENU and CLASSIC.has_point(pos):
		g.start_classic()
		return true
	if not active(g):
		return false
	if g.page_guard > 0:
		return true
	if (
		g.mode == g.Mode.ROUTE
		and (
			g.detour.tap(g, pos)
			if g.detour.opened
			else (g.planner.tap(g, pos) or g.detour.tap(g, pos))
		)
	):
		g.checkpoint.save(g, true)
		return true
	if g.mode == g.Mode.ENDING:
		if CONTINUE.has_point(pos):
			g.mode = g.Mode.RESULT
		return true
	if g.mode == g.Mode.GATE:
		if ACCEPT.has_point(pos):
			g.enter_ex()
		elif DECLINE.has_point(pos):
			g.show_ending()
		return true
	if g.investigating and WARDEN.has_point(pos) and g.Proof.SOURCE not in g.evidence:
		g.enhanced = not g.enhanced
		return true
	if g.act == 0 and BACK.has_point(pos):
		g.mode = g.Mode.MENU
		g.act = -1
		return true
	for i in 3:
		if path(i).has_point(pos):
			g.depart(i)
			return true
	return true


static func key(g, k):
	if (
		g.mode == g.Mode.ROUTE
		and (
			g.page_guard > 0
			or (
				g.detour.key(g, k)
				if g.detour.opened
				else (g.planner.key(g, k) or g.detour.key(g, k))
			)
		)
	):
		g.checkpoint.save(g, true)
		return true
	if g.mode == g.Mode.ENDING:
		if k in [KEY_ENTER, KEY_KP_ENTER]:
			tap(g, CONTINUE.get_center())
		return true
	if g.mode == g.Mode.GATE:
		if k in [KEY_1, KEY_2]:
			return tap(g, (ACCEPT if k == KEY_2 else DECLINE).get_center())
		return true
	if k == KEY_X:
		if g.mode == g.Mode.ROUTE:
			return tap(g, WARDEN.get_center())
		if g.can_inspect():
			return tap(g, FAKE.get_center())
	if g.mode == g.Mode.MENU and k == KEY_C:
		g.start_classic()
		return true
	if not active(g):
		return false
	if k == KEY_ESCAPE:
		return tap(g, BACK.get_center())
	if k in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]:
		g.card_select = posmod(g.card_select + (-1 if k in [KEY_LEFT, KEY_A] else 1), 3)
	if k in [KEY_ENTER, KEY_KP_ENTER, KEY_1, KEY_2, KEY_3]:
		return tap(g, path(k - KEY_1 if k in [KEY_1, KEY_2, KEY_3] else g.card_select).get_center())
	return true


static func draw(g):
	g.hud.draw_rect(g.FULL, Color("061025d9"))
	if g.mode == g.Mode.ROUTE:
		if g.detour.opened:
			g.detour.draw(g)
			return
		if g.planner.opened:
			g.planner.draw(g)
			return
		g.button(
			g.detour.ENTRY,
			"岔路 · " + g.detour.TITLES[g.detour.chosen] + ("" if g.touch_ui else " [Y]"),
			g.detour.chosen != 0
		)
		g.button(
			g.planner.ENTRY,
			("自动招募" if g.planner.automatic else "羁绊规划") + ("" if g.touch_ui else " [P]"),
			g.planner.automatic
		)
	if g.mode == g.Mode.ENDING:
		ending(g)
		return
	if g.mode == g.Mode.GATE:
		var investigate = g.Proof.FAKE not in g.evidence
		var action = "进入 EX"
		var note = "三证已齐，带着已有珍宝追查幕后黑手"
		if investigate:
			action = "调查赝品并进入 EX"
			note = "放弃最后一次借宝，调查赝品取得伪物之证，直接进入隐藏关"
		elif g.can_borrow_for_ex():
			action = "借宝并进入 EX"
			note = "三证已齐，选择进入隐藏关后可再借一件珍宝"
		if g.trial != g.Trial.SKIP:
			g.mid(
				"耐久挑战  " + g.trial_grade() + "  ·  +%d 分" % g.final_trial_bonus(),
				640,
				66,
				20,
				g.SKY
			)
		g.mid("无名异变", 640, 135, 50, g.GOLD, true)
		g.mid("三处传闻，竟是同一个声音。", 640, 195, 24)
		for i in 3:
			var x = 342 + i * 298
			var found = i in g.evidence
			var ink = g.Incidents.INK[g.itinerary[i]] if found else g.GOLD
			g.diamond(x, 280, 31, ink)
			if not found:
				g.diamond(x, 280, 24, g.DARK)
			g.mid(g.PROOFS[i], x, 357, 26, g.WHITE, true)
			g.mid("已取得" if found else "待调查", x, 389, 18, g.SKY if found else g.GOLD)
		g.mid(note, 640, 439, 21, g.GOLD)
		g.mid("EX 六张符卡  ·  保留构筑，恢复两格生命，解除契约", 640, 478, 20, g.SKY)
		g.button(DECLINE, "普通结局" if g.touch_ui else "[ 1 ] 普通结局", false)
		g.button(ACCEPT, action if g.touch_ui else "[ 2 ] " + action)
		return
	if g.investigating:
		if g.Proof.SOURCE not in g.evidence:
			g.button(
				WARDEN,
				("强化道中首领 · 已选" if g.enhanced else "强化道中首领") + ("" if g.touch_ui else " [ X ]"),
				g.enhanced
			)
		g.mid(g.evidence_text() + "    /    集齐三证并通关可进入隐藏关 EX", 640, 681, 18, g.GOLD)
		if g.Proof.SOURCE not in g.evidence:
			g.mid(
				(
					"道中生命　第一张 %d → %d　第二张 %d → %d　每轮多 7 发瞄准弹"
					% [
						g.director.spell_hp(g.act, 0),
						g.director.spell_hp(g.act, 0, true),
						g.director.spell_hp(g.act, 1),
						g.director.spell_hp(g.act, 1, true)
					]
				),
				640,
				86,
				17,
				g.ROSE
			)
			g.mid("第 40 秒交手，击破第二张取得异源之证  /  撑过时限仍可前进", 640, 112, 17, g.SKY)
		else:
			g.mid("异源之证已取得    /    本幕道中首领恢复普通状态", 640, 102, 18, g.SKY)
	else:
		g.mid("首次通过三幕后，下一局开放调查取证", 640, 680, 18, g.MUTED)
	g.mid("异 变 调 查", 640, 51 if g.investigating else 64, 35, g.GOLD, true)
	if g.act == 0:
		g.button(BACK, "返回选角", false)
	if not g.investigating:
		g.mid(
			g.HERO[g.hero] + ("   /   困难" if g.hard else "   /   普通") + "     ·     本局路线已确定",
			640,
			103,
			19
		)
	for i in 3:
		var id = g.itinerary[i]
		var x = 60 + i * 392
		var c = g.Incidents.INK[id]
		var r = Rect2(x, 132, 376, 277)
		g.hud.draw_rect(r, g.DARK)
		g.Incidents.scene(g.hud, id, Rect2(x, 132, 376, 146))
		g.hud.draw_rect(Rect2(x, 132, 376, 146), Color("060c2244"))
		g.hud.draw_rect(Rect2(x, 225, 376, 53), Color("061124bf"))
		g.mid(g.Incidents.NAMES[id] + "异变", x + 188, 262, 29, g.WHITE, true)
		g.hud.draw_rect(Rect2(x, 132, 128, 36), g.DARK)
		g.mid(
			["第一幕", "第二幕", "第三幕"][i] + ("  已破" if i < g.act else ("  当前" if i == g.act else "")),
			x + 64,
			158,
			18,
			c
		)
		g.mid(g.Incidents.PLACES[id] + "  ·  " + g.Incidents.STYLE[id], x + 188, 313, 21, c, true)
		var name = g.ALLIES[g.director.Road.visitor(id, i)]
		var boosted = i == g.act and g.enhanced
		var encounter = ("强化 · " if boosted else "") + name
		g.mid(
			encounter + "  /  道中 2 张 · 关底 %d 张" % (i + 2),
			x + 188,
			347,
			17,
			g.ROSE if boosted else g.WHITE
		)
		g.mid("援助倾向  ·  " + g.ALLIES[g.Incidents.FAVORS[id]], x + 188, 382, 18, g.MUTED)
		g.trim(r, g.GOLD if i == g.act else g.RULE)
		if i == g.act:
			g.diamond(x + 188, 408, 8, g.GOLD)
	g.mid("选择本幕契约" + (" · 出发恢复两格生命" if g.act else " · 下一步借一件珍宝"), 640, 466, 23, g.GOLD, true)
	for i in 3:
		var r = path(i)
		var x = r.get_center().x
		var pact = g.pact_choices[i]
		var chosen = r.has_point(g.mouse) if g.touch_ui else i == g.card_select
		g.hud.draw_rect(r, Color("293956") if chosen else g.DARK)
		g.trim(r, g.GOLD if chosen else g.RULE)
		g.mid(
			("" if g.touch_ui else "[ %d ]  " % (i + 1)) + g.PACT_NAMES[pact],
			x,
			533,
			23,
			g.GOLD,
			true
		)
		g.mid(g.PACT_GAIN[pact], x, 569, 18, g.SKY)
		g.mid(g.PACT_COST[pact], x, 602, 17, g.MUTED)


static func ending(g):
	var title = "初声传入人间之里" if g.in_ex else "三封送错的信"
	var lines = ["天亮时，三封写着「此事与我无关」的回信摆在神社门口。", "纸张、笔迹各不相同。奇怪的是，三封信都多了同一句话。", "「这回，你记住我的名字了吗？」"]
	if g.in_ex:
		lines = ["神社的钟还没响，山里先传来一声清亮的长鸣。", "「今天的异变叫什么？」村里的孩子追着巫女问。", "「山谷初声。」这一次，山那头没有跟着重复。"]
	g.mid("真结局    /    EX" if g.in_ex else "普通结局    /    三幕调查", 640, 77, 22, g.SKY)
	g.mid(title, 640, 149, 48, g.GOLD, true)
	for i in 3:
		var id = g.itinerary[i]
		var rect = Rect2(174 + i * 316, 192, 300, 113)
		g.Incidents.scene(g.hud, id, rect)
		g.trim(rect, g.Incidents.INK[id])
		g.mid(lines[i], 640, 368 + i * 49, 24, g.WHITE, true)
	var hint = (
		"真结局  × %d    ·    EX 累计收取  %d / 6" % [g.book.ex_wins(), g.book.earned(8)]
		if g.in_ex
		else ("下次集齐三证，追寻山里的声音" if g.investigating else "调查已开放    ·    下局可收集三种证据")
	)
	if not g.in_ex and g.investigating:
		if g.Proof.SOURCE not in g.evidence:
			hint = "未取得异源之证  ·  下局可在出发前强化道中首领"
		elif g.Proof.ECHO not in g.evidence:
			hint = "未取得残响之证  ·  下局通过一次耐久挑战即可取得"
		else:
			hint = "本局调查结束  ·  已保留战绩与图鉴进展"
	if not g.in_ex and g.trial != g.Trial.SKIP:
		g.mid(
			"耐久挑战  " + g.trial_grade() + "  ·  +%d 分" % g.final_trial_bonus(), 640, 491, 18, g.GOLD
		)
	g.mid(hint, 640, 530, 20, g.SKY)
	g.button(CONTINUE, "查看战绩" if g.touch_ui else "查看战绩    [ Enter ]")
