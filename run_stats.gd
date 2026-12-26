extends RefCounted

var kill_chain := 0
var graze_chain := 0
var best_kills := 0
var best_grazes := 0
var last_kill := -10.0
var last_graze := -10.0
var clean := 0.0
var best_clean := 0.0
var next_clean := 15
var close_calls := 0
var direct := {}
var burst_second := -1
var burst_phase := -1
var burst := [0, 0, 0, 0, 0, 0]
var best_damage := 0
var best_cancel := 0
var highlight := ""
var defense := ""
var hits := 0
var cause := ""
var advice := ""
var rank_time := 0.0
var current_rank := 0
var best_rank_time := 0.0


func moment(g):
	var area = ["雾之湖", "月下冰轮", "交错霜华", "冰晶回廊", "雪华折光"][g.phase]
	if g.act >= 0:
		area = "无名山彦" if g.in_ex else g.Incidents.NAMES[g.incident]
	return "%02d:%02d  ·  %s" % [int(g.time) / 60, int(g.time) % 60, area]


func record_damage(g, id, amount):
	direct[id] = direct.get(id, 0) + amount
	if id < 0:
		return
	if int(g.time) != burst_second or burst_phase != g.phase:
		burst.fill(0)
		burst_second = int(g.time)
		burst_phase = g.phase
	burst[id] += amount
	if burst[id] > best_damage:
		best_damage = burst[id]
		highlight = moment(g) + "   /   %s 在这一秒造成 %d 伤害" % [g.CARDS[id], best_damage]


func record_cancel(g, n, thaw):
	if n <= best_cancel:
		return
	best_cancel = n
	defense = moment(g) + "   /   %s 一次消除 %d 发敌弹" % ["碎冰结界" if thaw else "时之怀表", n]


func tick(g, dt):
	clean += dt
	best_clean = maxf(best_clean, clean)
	if clean >= next_clean:
		next_clean += 15
		g.rate(3, "连续无伤")
	if current_rank != g.grade():
		current_rank = g.grade()
		rank_time = 0
	rank_time += dt
	if current_rank == g.peak:
		best_rank_time = maxf(best_rank_time, rank_time)


func on_hit(g, contact):
	hits += 1
	clean = 0
	next_clean = 15
	last_graze = -10
	last_kill = -10
	cause = "撞上敌人" if contact else "被敌弹击中"
	if contact:
		advice = "沿侧面绕开敌人"
	elif g.sp >= 100:
		advice = "满灵力时用符卡清弹"
	elif g.skill_cd <= 0:
		advice = "技能就绪时可避险"
	else:
		advice = "按住低速穿过弹隙"


func on_kill(g):
	kill_chain = kill_chain + 1 if g.time - last_kill <= 1.25 else 1
	best_kills = maxi(best_kills, kill_chain)
	last_kill = g.time
	if kill_chain % 6 == 0:
		g.rate(3, "连破 × %d" % kill_chain)


func on_graze(g):
	graze_chain = graze_chain + 1 if g.time - last_graze <= 1.0 else 1
	best_grazes = maxi(best_grazes, graze_chain)
	last_graze = g.time
	if graze_chain % 5 == 0:
		g.rate(3, "连擦 × %d" % graze_chain)


func score(g):
	return (
		g.detour.points
		+ g.kills * 50
		+ g.grazes * 120
		+ g.captures * 3500
		+ g.peak * 1000
		+ close_calls * 200
		+ int(best_clean) * 30
		+ g.combos * 120
		+ (10000 if g.won else 0)
		+ (g.final_trial_bonus() if g.act == 2 else 0)
	)


func title(g):
	if g.captures == (15 if g.in_ex else 9 if g.act >= 0 else 3):
		return "无瑕收取"
	if close_calls >= 6 or best_grazes >= 8:
		return "刀尖起舞"
	if g.cleaned + g.contrib[2] >= 100:
		return "弹幕结界"
	if best_kills >= 24:
		return "火力至上"
	if g.combos >= 10:
		return "并肩作战"
	if best_clean >= 30:
		return "静水无痕"
	return "寻声而来" if g.act >= 0 else "初探雾湖"


enum Group { PILOT, AID, BOND, EXTRA }


func breakdown(g):
	var groups = [0, 0, 0, 0]
	for id in direct:
		var group = (
			Group.AID if id >= 0 else (Group.PILOT if id >= g.Origin.COUNTER else Group.EXTRA)
		)
		groups[group] += direct[id]
	for amount in g.link_damage:
		groups[Group.BOND] += amount
	return groups


func damage_order(g):
	var ids = []
	for id in g.levels.size():
		if g.levels[id] and (id != 2 or direct.has(id)):
			ids.append(id)
	ids.sort_custom(func(a, b): return direct.get(a, 0) > direct.get(b, 0))
	return ids


func lead(g):
	var ids = damage_order(g)
	return ids[0] if ids and direct.get(ids[0], 0) > 0 else -1
