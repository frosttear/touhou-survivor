extends SceneTree
# 每幕取满五次，固定选首张，过关援护立即登场。依次统计人数、二阶人数和三阶人数。
const RUNS = 500


func _initialize():
	var g = preload("res://main.gd").new()
	seed(7357)
	var counts = {}
	var means = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for run in RUNS:
		g.plan()
		g.mode = g.Mode.PLAY
		for i in 3:
			g.act = i
			g.incident = g.itinerary[i]
			for j in 5:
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
