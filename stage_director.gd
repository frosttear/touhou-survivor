extends RefCounted

enum { SCOUT, FAN, DASH, SNIPER, RING, ELITE }
const HP = [18, 32, 23, 28, 36, 420]
const COLORS = [
	Color("76c1ff"),
	Color("c098ff"),
	Color("ffa26d"),
	Color("ff779b"),
	Color("94ffce"),
	Color("ffdc80")
]
var section := -1
var wave := 0
var next := 0.0


func dispatch(g, t, hall):
	var part = (
		6
		if hall
		else (
			0
			if t < 12
			else (1 if t < 26 else (2 if t < 40 else (3 if t < 46 else (4 if t < 48 else 5))))
		)
	)
	if section != part:
		section = part
		next = t
		wave = 0
		if part == 4:
			g.cue("alert")
			g.announce("精英接近  ·  留意环形弹")
		if part == 5:
			spawn(g, ELITE, -PI / 2)
	if t < next or section == 4:
		return
	var count = [2, 3, 4, 3, 0, 5, 4][section]
	var period = [1.32, 1.25, 1.22, 2.8, 1.0, 1.24, 1.34][section]
	var angle = (
		-PI / 2 + (wave % 2 * 2 - 1) * (0.56 + (wave % 3) * 0.4) if section <= 1 else wave * 2.4
	)
	var leader = [FAN, DASH, SNIPER, SCOUT, SCOUT, RING, SNIPER][section]
	if section == 0 and wave % 3 != 2:
		leader = SCOUT
	if section >= 2 and section != 3 and wave % 3 == 1:
		leader = FAN
	for j in count:
		var role = leader if j == 0 else SCOUT
		if section >= 2 and section != 3 and j == 3 and (g.hard or wave % 3 != 0):
			role = DASH if wave % 3 == 1 else FAN
		var opposite = PI if j >= 3 and section >= 2 else 0.0
		spawn(g, role, angle + opposite + (j - 1) * 0.16)
	if g.hard and section in [1, 2, 5, 6]:
		spawn(g, SNIPER if wave % 2 else RING, angle + PI / 2)
	wave += 1
	next += period * (0.92 if g.hard and section >= 1 else 1.0)


func spawn(g, role, angle):
	var center = g.AREA.get_center()
	var pos = center + Vector2(cos(angle) * 449, sin(angle) * 315)
	if pos.distance_to(g.player) < 215:
		pos = 2 * center - pos
	g.enemies.append(
		{
			p = pos,
			role = role,
			hp = HP[role],
			blink = 0.0,
			big = false,
			r = 27 if role == ELITE else 16,
			fairy = role != SCOUT,
			cd = 1.35 if role == DASH else 1.0,
			aim = Vector2.ZERO,
			dash = 0.0,
			rounds = 0
		}
	)


func move(g, e, dt):
	var role = e.role
	if role == SCOUT:
		e.p = e.p.move_toward(g.player, dt * 85)
		return
	if e.dash > 0:
		e.dash -= dt
		e.p = (e.p + e.aim * dt * 402).clamp(g.AREA.position, g.AREA.end)
		if e.dash <= 0:
			e.role = SCOUT
		return
	e.cd -= dt
	if e.cd > 0.62:
		var goal = Vector2(492, 185) if role == ELITE else g.player
		e.p = e.p.move_toward(goal, dt * (91 if role in [ELITE, DASH] else 58))
		return
	if e.aim == Vector2.ZERO:
		e.aim = e.p.direction_to(g.player)
	if e.cd > 0:
		return
	var a = e.aim.angle()
	match role:
		DASH:
			e.dash = 0.88
			return
		FAN:
			g.field.fan(e.p, a, 6, 0.18, 120, true)
		SNIPER:
			for speed in [215, 255, 295]:
				g.field.fan(e.p, a, 1, 0, speed, true)
		RING:
			g.field.ring(e.p, 13, a + 0.23, 119)
		ELITE:
			g.field.ring(e.p, 22, e.rounds * 0.15, 106)
			g.field.fan(e.p, a, 6, 0.21, 165, true)
	e.rounds += 1
	e.aim = Vector2.ZERO
	e.cd = 1.55 if role == ELITE else 2.9


func warning(g, e, p):
	var c = COLORS[e.role]
	if e.role == ELITE:
		g.sigil(p, 39, c)
		g.bar(p.x - 35, p.y - 49, 70, 5, e.hp / float(HP[ELITE]), c)
	if e.aim == Vector2.ZERO or e.dash > 0 or e.role == SCOUT:
		return
	if e.role in [DASH, SNIPER]:
		var length = 355 if e.role == DASH else 1200
		var end = p + e.aim * length
		g.draw_dashed_line(p, end, Color(c, 0.62), 2, 10)
		if e.role == DASH:
			g.diamond(end.x, end.y, 6, c)
	else:
		g.draw_arc(p, 21 + e.cd * 28, 0, TAU, 28, Color(c, 0.8), 2, true)
