extends RefCounted
const ENTRY = Rect2(60, 423, 249, 56)
const BACK = Rect2(43, 616, 233, 64)
const AUTO = Rect2(886, 616, 342, 64)
const NEXT = Rect2(956, 20, 274, 62)
var page = 0
var opened = false
var automatic = false
var order = []
var busy = false


func options(g):
	return range(g.BONDS.size()).filter(func(i): return g.bond_enabled[i])


func visible_ids(g):
	return options(g).slice(page * 9, (page + 1) * 9)


func toggle(i):
	if i in order:
		order.erase(i)
	else:
		order.append(i)


func choice(g):
	if g.ceasefire:
		return -1
	if not automatic or busy or g.mode != g.Mode.PLAY or g.trial_active or g.spell_lab or g.in_ex:
		return -1
	for i in order:
		var pair = g.BONDS[i]
		var a = g.owned(pair[0])
		var b = g.owned(pair[1])
		var goal = 1 if not a or not b else 2
		if goal == 2 and maxi(a, b) >= 2:
			continue
		var found = -1
		for n in g.offers.size():
			var id = g.offers[n]
			if id in [pair[0], pair[1]] and g.owned(id) < goal:
				if found != -1:
					return -1
				found = n
		if found != -1:
			return found
	return -1


func box(n):
	return Rect2(46 + (n % 3) * 400, 131 + floori(n / 3.0) * 152, 387, 139)


func tap(g, p):
	if not opened:
		opened = ENTRY.has_point(p)
		return opened
	if NEXT.has_point(p) and options(g).size() > 9:
		page = (page + 1) % ceili(options(g).size() / 9.0)
	elif BACK.has_point(p):
		opened = false
	elif AUTO.has_point(p):
		automatic = not automatic
	else:
		var ids = visible_ids(g)
		for n in ids.size():
			if box(n).has_point(p):
				toggle(ids[n])
	return true


func key(g, k):
	if not opened:
		opened = k == KEY_P
		return opened
	if k in [KEY_ESCAPE, KEY_P, KEY_ENTER]:
		opened = false
	elif k == KEY_TAB:
		tap(g, NEXT.get_center())
	elif k == KEY_A:
		automatic = not automatic
	elif k >= KEY_1 and k < KEY_1 + visible_ids(g).size():
		toggle(visible_ids(g)[k - KEY_1])
	return true


func draw(g):
	if options(g).size() > 9:
		g.button(
			NEXT,
			(
				"翻页 %d/%d" % [page + 1, ceili(options(g).size() / 9.0)]
				+ ("" if g.touch_ui else " [Tab]")
			),
			false
		)
	g.mid("本局羁绊规划", 640, 52, 34, g.GOLD, true)
	g.mid("依次点选目标，再选取消。每组先凑齐两人，再将任一人升到二阶觉醒。", 640, 92, 19, g.WHITE)
	var ids = visible_ids(g)
	for n in ids.size():
		var i = ids[n]
		var pair = g.BONDS[i]
		var r = box(n)
		var x = r.position.x
		var y = r.position.y
		var chosen = i in order
		var ink = g.GOLD if chosen else g.SKY
		g.hud.draw_rect(r, Color("462642") if chosen else g.DARK)
		g.trim(r, g.WHITE if r.has_point(g.mouse) else ink)
		var prefix = "" if g.touch_ui else "[%d] " % (n + 1)
		g.label(prefix + pair[2], x + 14, y + 29, 20, ink)
		g.label("优先 %d" % (order.find(i) + 1) if chosen else "可选", x + 294, y + 29, 17, ink)
		for j in 2:
			var id = pair[j]
			var left = x + 13 + j * 183
			g.portrait(id, Rect2(left, y + 39, 33, 33))
			g.label(g.MARKS[id] + " · " + g.ALLIES[id], left + 37, y + 52, 14, g.HUES[id])
			g.label(
				"未加入" if not g.levels[id] else "%d阶" % g.levels[id],
				left + 37,
				y + 71,
				14,
				g.MUTED if not g.levels[id] else g.GOLD
			)
		g.label("成型 · " + pair[3], x + 15, y + 97, 17, g.WHITE)
		g.label("觉醒 · " + g.AWAKEN_HELP[i], x + 15, y + 122, 16, g.GOLD)
	g.button(BACK, "返回路线" + ("" if g.touch_ui else " [Esc]"), false)
	g.button(
		AUTO, ("自动招募已开" if automatic else "自动招募已关") + ("" if g.touch_ui else " [A]"), automatic
	)
	g.mid("开启后，新三选一按顺序找人，命中即登场", 574, 638, 18, g.GOLD)
	g.mid("同组两人并列或都没抽到目标时，留给你手选", 574, 670, 17, g.WHITE)
