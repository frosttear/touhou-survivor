extends SceneTree
# 每幕取满四次，固定选首张。依次统计人数、二阶人数和三阶人数。
const RUNS = 500


func _initialize():
	var g = preload("res://main.gd").new()
	if "--routes" in OS.get_cmdline_user_args():
		seed(824)
		var misses = check_routes(g)
		g.hud.free()
		g.field.free()
		g.free()
		quit(int(misses > 0))
		return
	seed(7357)
	var counts = {}
	var means = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for run in RUNS:
		g.plan()
		g.mode = g.Mode.PLAY
		for i in 3:
			g.act = i
			g.incident = g.itinerary[i]
			for j in 4:
				g.limits.append(0)
				g.draft()
				g.pick(0)
			var total = g.levels.size() - g.levels.count(0)
			means[i] += Vector3(total, g.levels.count(2), g.levels.count(3)) / RUNS
			if i == 2:
				counts[total] = counts.get(total, 0) + 1
	print("各幕平均人数、二阶、三阶 ", means, " 终局人数分布 ", counts)
	g.hud.free()
	g.field.free()
	g.free()
	quit()


func check_routes(g):
	var routes = 0
	var draws = 0
	var blocked = 0
	var hand = 0
	var sizes = {}
	var misses = 0
	for a in 8:
		for b in 8:
			for c in 8:
				if a == b or b == c or a == c:
					continue
				g.book = preload("res://chronicle.gd").new()
				g.plan()
				g.itinerary = [a, b, c]
				g.preview()
				g.mode = g.Mode.PLAY
				var n = g.candidates().size()
				sizes[n] = sizes.get(n, 0) + 1
				routes += 1
				if n < 13:
					blocked += 1
				for i in 12:
					g.act = i / 4
					g.incident = g.itinerary[g.act]
					g.limits.append(0)
					g.draft()
					draws += 1
					if (
						g.offers.size() != 3
						or g.offers.any(
							func(id): return not g.inspection_links(id) or not g.has_room(id)
						)
					):
						misses += 1
					if g.roster.any(
						func(id): return g.has_room(id) and g.bond_changes(id).size() > 0
					):
						hand += 1
						if not g.offers.any(func(id): return g.bond_changes(id).size() > 0):
							misses += 1
					g.pick(randi_range(0, 2))
	print(
		(
			"路线 %d，筛出无搭档援护的路线 %d，开场池 %s，抽取 %d，能直接成型或觉醒 %d，异常 %d"
			% [routes, blocked, sizes, draws, hand, misses]
		)
	)
	return misses
