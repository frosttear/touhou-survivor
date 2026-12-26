extends RefCounted

enum { DIRECT, ELITE, CLUE, VISITOR, TRADE, PARTNER }
const ENTRY = Rect2(966, 423, 254, 56)
const TITLES = ["直达", "精英拦路", "隐藏调查", "道中来信", "永远亭换宝", "援护奇遇"]
var opened = false
var chapter = -1
var story = CLUE
var chosen = DIRECT
var partner = -1
var old = -1
var gift = -1
var departed = false
var start_grazes = 0
var paid = false
var points = 0
const KEYS = [
	"chapter",
	"story",
	"chosen",
	"partner",
	"old",
	"gift",
	"departed",
	"start_grazes",
	"paid",
	"points"
]


func roll(g):
	if chapter == g.act:
		return
	chapter = g.act
	opened = false
	departed = false
	paid = false
	chosen = DIRECT
	partner = -1
	old = -1
	gift = -1
	# Draw from the route itself so a reload at the preceding loan cannot reroll this event.
	var seed_id = g.itinerary[0] * 64 + g.itinerary[1] * 8 + g.itinerary[2] + chapter * 37
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_id
	var pool = [CLUE, VISITOR]
	var candidates = g.roster.filter(func(id): return g.levels[id] > 0 and g.has_room(id))
	if candidates:
		partner = candidates[rng.randi_range(0, candidates.size() - 1)]
		pool.append(PARTNER)
	var owned = g.treasures.held.filter(func(id): return not g.Treasures.COST.has(id))
	var deck = g.treasures.deck.filter(func(id): return not g.Treasures.COST.has(id))
	if owned and deck:
		old = owned[0]
		gift = deck[rng.randi_range(0, deck.size() - 1)]
		pool.append(TRADE)
	story = pool[rng.randi_range(0, pool.size() - 1)]


func depart(g):
	if departed or chapter != g.act:
		return
	departed = true
	start_grazes = g.grazes
	match chosen:
		TRADE:
			var tr = g.treasures
			tr.held.erase(old)
			tr.deck.append(old)
			tr.take(g, tr.deck.find(gift))
		PARTNER:
			g.apply_aid(partner)
		VISITOR:
			g.gain_sp(30)
			g.announce("道中来信 · 获得灵力")


func active(g, kind):
	return (
		chapter == g.act
		and departed
		and chosen == kind
		and not paid
		and not g.in_ex
		and g.time - g.stage_origin < 40
	)


func award(g, n):
	if paid:
		return
	paid = true
	points += n
	g.cue("capture")
	g.announce(("精英击破 · 回复两格" if chosen == ELITE else "隐藏调查完成") + " +%d分" % n)


func box(i):
	return Rect2(52 + 397 * i, 178, 380, 340)


func tap(g, p):
	if not opened:
		opened = ENTRY.has_point(p)
		return opened
	for i in 3:
		if box(i).has_point(p):
			chosen = [DIRECT, ELITE, story][i]
			opened = false
			g.page_guard = 0.3
	return true


func key(g, k):
	if not opened:
		opened = k == KEY_Y
		return opened
	if k in [KEY_ESCAPE, KEY_Y]:
		opened = false
	elif k in [KEY_1, KEY_2, KEY_3]:
		tap(g, box(k - KEY_1).get_center())
	return true


func lines(g, id):
	match id:
		DIRECT:
			return ["按原路线前进", "保持常规编队", "没有额外奖励", "保留所有珍宝"]
		ELITE:
			return [
				"26秒强化精英，金线间留空" if chapter < 2 else "26秒精英血量翻倍，金线间留空",
				"%d生命，每轮追加7发瞄准弹" % (g.director.ELITE_HP[chapter] * 2),
				"40秒前击破回两格生命",
				"另得8000分，超时照常前进"
			]
		CLUE:
			return ["雾中留有模仿者的声音。", "前40秒内擦弹12次", "成功加5000分，失败无奖励", "与隐藏关的三证无关"]
		VISITOR:
			var who = g.ALLIES[g.director.Road.visitor(g.incident, chapter)]
			return [who + "捎来一封信。", "「先收下这些，等我来。」", "出发回灵30，受上限与赝品影响", "道中仍会交手"]
		TRADE:
			return [
				"归还" + g.Treasures.NAMES[old] + "，失去其效果",
				"换取正品 · " + g.Treasures.NAMES[gift],
				g.Treasures.HELP[gift],
				g.Treasures.GUIDE[gift]
			]
	return [
		g.ALLIES[partner] + "发现了另一道足迹。",
		"「让我再探一次路吧。」",
		"出发升至%d阶，不消耗招募次数" % (g.levels[partner] + 1),
		g.mastery_help(partner) if g.levels[partner] == 2 else "同时可使已成型的羁绊觉醒"
	]


func draw(g):
	g.mid("岔路 · 第%d幕" % (chapter + 1), 640, 72, 36, g.GOLD, true)
	g.mid("三选一，选完返回路线。选定契约并出发后生效。", 640, 121, 21, g.WHITE)
	for n in 3:
		var id = [DIRECT, ELITE, story][n]
		var r = box(n)
		var x = r.get_center().x
		var ink = g.GOLD if id == chosen else g.SKY
		g.hud.draw_rect(r, Color("44253e") if id == chosen else g.DARK)
		g.trim(r, g.WHITE if r.has_point(g.mouse) else ink)
		g.mid(("" if g.touch_ui else "[%d] " % (n + 1)) + TITLES[id], x, 244, 27, ink, true)
		var info = lines(g, id)
		for j in 4:
			g.mid(info[j], x, 313 + j * 43, 17, g.WHITE if j < 2 else g.GOLD)
		g.mid("已选" if id == chosen else "选择此路", x, 488, 20, ink)
	g.mid("未选的岔路本幕放弃，不扣除已有奖励。分数用于本局结算和最高分。", 640, 594, 18, g.WHITE)
	g.mid("出发前可以重新选择，强化道中首领可单独开启。", 640, 642, 18, g.SKY)
