extends RefCounted
const Road = preload("res://road_encounter.gd")

enum { SCOUT, FAN, DASH, SNIPER, RING, ELITE }
const ELITE_HP = [800, 1200, 1800]
const SCOUT_HP = [14, 18, 22]
const FAIRY_HP = [45, 70, 110]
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

# Lake routes use absolute stage time. Only marked shots sample the player.
const STARTS = [0, 12, 26, 40, 46, 48]
const BEATS = [1.5, 1.75, 2.0, 3.0, 2.0, 1.5]


func dispatch(g, t, hall):
	if hall:
		hall_wave(g, t)
		return
	if section < 0:
		section = 0
		wave = 0
		next = 0.0
	while next <= t and next < g.BOSS_AT:
		if section < 5 and next >= STARTS[section + 1]:
			section += 1
			wave = 0
		lake_wave(g)
		advance_schedule()


func advance_schedule():
	wave += 1
	next = STARTS[section] + wave * BEATS[section]
	if section < 5 and next >= STARTS[section + 1]:
		section += 1
		wave = 0
		next = STARTS[section]


# Each wing has two escorts and a fan shooter. Mirror the same three
# offsets on both sides so that aimed shots remain the only reactive part.
const WINGS = [
	[Vector2(86, 260), Vector2(180, 195), Vector2(274, 130)],
	[Vector2(72, 158), Vector2(176, 275), Vector2(272, 158)],
	[Vector2(98, 220), Vector2(186, 160), Vector2(266, 220)],
	[Vector2(66, 215), Vector2(157, 215), Vector2(248, 215)],
	[Vector2(212, 125), Vector2(150, 210), Vector2(88, 295)],
	[Vector2(94, 138), Vector2(238, 196), Vector2(94, 254)],
	[Vector2(74, 278), Vector2(148, 146), Vector2(226, 278)],
	[Vector2(84, 140), Vector2(140, 232), Vector2(250, 275)]
]


func wing_slot(id, j, side):
	if id < 0:
		return Vector2(492 + side * (94 + 75 * j), 154 + 58 * j)
	var v = WINGS[id][j]
	match id:
		1:
			v = v.rotated(0.13 * sin(wave * PI / 2))
		2:
			v.y += side * 60 * cos(wave * PI)
		3:
			v.y += 65 * sin((wave + j) * PI / 2)
		4:
			v.x += 26 * (wave % 4)
		5:
			v.y += side * 40 * sin(wave * PI / 2)
		6:
			v.y = 424 - v.y if wave % 2 else v.y
		7:
			v = v.rotated([0.0, -0.21, 0.12, -0.08][wave % 4])
	return Vector2(492 + side * v.x, v.y)


# Change the shape of the three ranks without moving their firing times.
func rank_slot(id, lane, row, side):
	var v = Vector2(492 + lane * 235 + side * 58, 145 + 90 * row)
	match id:
		0:
			v.x += side * (row - 1) * 57
		1:
			v.x += lane * (1 - row) * 70
		2:
			v.x += side * (65 if row == 1 else -48)
		3:
			v.y += 50 * cos((lane + wave) * PI / 2)
		4:
			v.y += 48 * (abs(lane) - 1)
		5:
			v += Vector2(side * (row - 1) * 48, lane * side * 46)
		6:
			v.y = 470 - v.y if side < 0 else v.y
		7:
			v.x += 68 * sin((wave + row) * PI / 2)
	return v


func lake_wave(g):
	var side = 1 if wave % 2 == 0 else -1
	var center = Vector2(492, 0)
	var id = g.incident if g.act >= 0 else -1
	match section:
		0:
			# Alternate the approach and leave a gap between the two wings.
			if wave in [3, 6]:
				place(g, SNIPER, Vector2(492 - side * 310, 133), -side)
			for j in range(-2, 3):
				var slot = (
					center + Vector2(side * (185 - 44 * (wave % 4)) + 62 * j, 295 - 48 * abs(j))
				)
				place(g, FAN if j == 0 else SCOUT, slot, side)
		1:
			# Mirrored wings cross the lake after firing.
			for sign_x in [-1, 1]:
				for j in 3:
					var slot = wing_slot(id, j, sign_x)
					place(g, FAN if j == 1 else SCOUT, slot, sign_x)
		2:
			# Three vertical lanes reward lining up a piercing shot.
			for j in [-1, 0, 1]:
				var lead = SNIPER if j == side else (RING if j == 0 else SCOUT)
				for row in 3:
					place(g, lead if row == 0 else SCOUT, rank_slot(id, j, row, side), side)
		3:
			for j in range(-2, 3):
				place(g, SCOUT, Vector2(492 + j * 96, 230 + 28 * abs(j)), side)
		4:
			if g.act < 0:
				g.cue("alert")
				g.announce("精英接近  ·  留意莲花弹")
			return
		5:
			if wave == 0 and g.act < 0:
				place(g, ELITE, Vector2(492, 168), 1)
			for j in [-2, -1, 1, 2]:
				place(
					g, FAN if j == side else SCOUT, Vector2(492 + 153 * j, 310 - abs(j) * 57), side
				)
	if section in [1, 5]:
		place(g, SNIPER, Vector2(492 + side * 340, 119), side)
	if g.act >= 1 and section in [1, 2, 5] and wave % 2 == 0:
		place(g, FAN, Vector2(492 - side * 298, 174), -side)
	if section == 2 and wave == 0 and g.act >= 0:
		var challenge = g.detour.active(g, g.detour.ELITE)
		if challenge or g.act >= 2:
			place(g, ELITE, Vector2(492, 130), 1)
			var elite = g.enemies.back()
			elite.expiry = 14
			if challenge:
				elite.detour = true
				elite.hp = ELITE_HP[g.act] * 2
				elite.full_hp = elite.hp
				g.cue("alert")
				g.announce("强化精英 · 40秒前击破加8000分")
	if g.act >= 2:
		if section == 5 and wave % 3 == 1:
			place(g, RING, Vector2(492 - side * 92, 220), -side)
	if g.hard and section in [1, 2, 5]:
		place(g, SNIPER if wave % 2 else RING, Vector2(492 - side * 375, 161), -side)


func place(g, role, slot, side):
	add_enemy(g, role, lake_position({slot = slot, role = role, route = section, side = side}, 0.0))
	var e = g.enemies.back()
	e.p.x = g.lane(e.p.x)
	e.route = section
	e.side = side
	e.slot = slot
	e.born = next + g.stage_origin
	e.cd = 1.65
	if g.act >= 0:
		e.hp = (
			ELITE_HP[g.act]
			if role == ELITE
			else (SCOUT_HP[g.act] if role == SCOUT else FAIRY_HP[g.act])
		)
		e.full_hp = e.hp
		e.stagger = 0.0
		if section == 1 and role == FAN:
			e.stagger = -0.28 if side == (1 if wave % 2 == 0 else -1) else 0.28
		if section == 2 and role == RING:
			e.stagger = 0.35
		if role == SNIPER:
			e.stagger = -0.14
		e.sweep = side * (1 if wave % 2 == 0 else -1)
	elif role == SCOUT:
		e.hp = 14


func lake_position(e, age):
	var slot = e.slot
	if age < 1.0:
		var offset = 0 if e.role == ELITE or e.route == 2 else e.side * 80
		return slot + Vector2(offset, -14 - slot.y) * (1.0 - age) ** 2
	if e.role == ELITE:
		return slot + Vector2(72 * sin((age - 1) * 0.55), 0)
	if e.has("sweep"):
		if e.role == SNIPER:
			var retreat = clampf((age - 1.35) / 3.6, 0, 1)
			return slot + Vector2(e.sweep * 165 * sin(PI * retreat), -440 * retreat * retreat)
		if e.role == RING:
			var turn = clampf((age - 2.05) / 2.9, 0, 1)
			return slot + Vector2(e.sweep * 185 * sin(TAU * turn), -370 * turn * turn)
		if e.role == SCOUT and e.route == 2:
			var dive = clampf((age - 1) / 3.95, 0, 1)
			return (
				slot
				+ Vector2(e.sweep * 114 * sin(TAU * dive), 220 * sin(PI * dive) - 410 * dive ** 4)
			)
	var u = clampf((age - 1.85) / 3.1, 0, 1)
	if e.route == 1:
		return (
			slot.lerp(Vector2(492 - 526 * e.side, slot.y + 80), u) + Vector2(0, sin(u * PI) * 148)
		)
	if e.route == 2:
		return slot + Vector2(128 * e.side * sin(u * PI), -390 * u * u)
	return slot + Vector2(-e.side * 160 * sin(u * PI), 125 * sin(u * PI) - 400 * u * u)


func lake_move(g, e):
	var age = g.time - e.born
	e.p = lake_position(e, age)
	e.p.x = g.lane(e.p.x)
	if (age >= 4.95 and e.role != ELITE) or age >= e.get("expiry", INF):
		e.hp = 0
		return
	if e.role == SCOUT or (e.role != ELITE and e.rounds):
		return
	e.cd = (1.28 if e.role == SNIPER else 1.65) + e.get("stagger", 0.0) + 1.8 * e.rounds - age
	if e.cd > 0.62:
		return
	if e.aim == Vector2.ZERO:
		e.aim = e.slot.direction_to(g.player) if e.role == SNIPER else Vector2.DOWN
	if e.role == ELITE and e.has("sweep") and not e.has("locked"):
		e.locked = e.p.angle_to_point(g.player)
		e.gate = PI / 2 + [-0.48, 0.48, 0.0][e.rounds % 3]
	if e.cd > 0:
		return
	if g.act >= 0 and g.incident in [1, 2] and e.role in [FAN, RING]:
		g.Seasons.formation(g, e)
		e.aim = Vector2.ZERO
		e.rounds += 1
		return
	match e.role:
		FAN:
			var a = PI / 2 + e.side * (0.42 if e.route == 1 else 0.0)
			for i in range(-4, 5):
				g.field.shard(
					e.p,
					Vector2.from_angle(a + i * 0.172) * (148 - abs(i) * 8),
					g.Field.ICE if e.side > 0 else g.Field.LILAC
				)
		SNIPER:
			for speed in [174, 214, 254]:
				g.field.fan(e.p, e.aim.angle(), 1, 0, speed, true)
		RING:
			for i in 16:
				g.field.shard(
					e.p, Vector2.from_angle(i * TAU / 16) * 118, g.Field.LILAC, e.side * 0.38
				)
		ELITE:
			if e.has("gate"):
				elite_wave(g, e)
				e.aim = Vector2.ZERO
				e.rounds += 1
				return
			if e.get("warden", false) or e.get("detour", false):
				g.field.fan(e.p, e.p.angle_to_point(g.player), 7, 0.22, 161, true)
			if Road.is_visitor(g, e):
				Road.volley(g, e)
				e.aim = Vector2.ZERO
				e.rounds += 1
				return
			# Six scalloped petals alternate with a half-petal phase shift.
			for i in 48:
				var a = i * TAU / 48
				var v = Vector2.from_angle(a + e.rounds * PI / 6) * (117 + 27 * cos(6 * a))
				g.field.shard(
					e.p,
					v,
					g.Field.ROSE if i % 8 < 4 else g.Field.LILAC,
					0.15 if e.rounds % 2 else -0.15
				)
	e.aim = Vector2.ZERO
	e.rounds += 1


# The indicated opening applies to the petal ring. Red rays are separately aimed.
func elite_wave(g, e):
	for i in range(2, 47):
		var a = i * TAU / 48
		var speed = 116 + 25 * cos(a * (6 if e.rounds % 3 != 2 else 4))
		g.field.shard(
			e.p,
			Vector2.from_angle(a + e.gate) * speed,
			g.Field.GOLD if i in [2, 46] else (g.Field.ROSE if i % 8 < 4 else g.Field.LILAC)
		)
	if e.get("detour", false):
		g.field.fan(e.p, e.locked, 7, 0.22, 161, true)
	e.erase("locked")
	e.erase("gate")


func hall_wave(g, t):
	if section != 6:
		section = 6
		next = t
		wave = 0
	if t < next:
		return
	var angle = wave * 2.4
	for j in 4:
		var role = SCOUT
		if j == 0:
			role = FAN if wave % 3 == 1 else SNIPER
		if j == 3 and (g.hard or wave % 3 != 0):
			role = DASH if wave % 3 == 1 else FAN
		spawn(g, role, angle + (PI if j == 3 else 0.0) + (j - 1) * 0.16)
	if g.hard:
		spawn(g, SNIPER if wave % 2 else RING, angle + PI / 2)
	wave += 1
	next += 1.34 * (0.92 if g.hard else 1.0)


func spawn(g, role, angle):
	var center = g.AREA.get_center()
	var pos = center + Vector2(cos(angle) * 449, sin(angle) * 315)
	if pos.distance_to(g.player) < 215:
		pos = 2 * center - pos
	add_enemy(g, role, pos)


func add_enemy(g, role, pos):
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
	if "route" in e:
		lake_move(g, e)
		return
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
		g.bar(
			p.x - 35,
			p.y - 49,
			70,
			5,
			e.hp / float(e.get("full_hp", 840 if e.get("detour", false) else HP[ELITE])),
			c
		)
	if e.aim == Vector2.ZERO or e.dash > 0 or e.role == SCOUT:
		return
	if e.has("gate"):
		for side in [-1, 1]:
			var ray = Vector2.from_angle(e.gate + side * PI / 12)
			g.draw_line(p + ray * 40, p + ray * 125, Color(g.GOLD, 0.8), 2, true)
		if e.get("detour", false):
			for n in range(-3, 4):
				g.draw_dashed_line(
					p, p + Vector2.from_angle(e.locked + n * 0.22) * 190, Color(g.ROSE, 0.7), 1.5, 8
				)
	elif e.has("sweep") and e.role == FAN:
		var a = PI / 2 + e.side * (0.42 if e.route == 1 else 0.0)
		g.draw_arc(e.slot, 38 + e.cd * 18, a - 0.688, a + 0.688, 20, c, 3, true)
	elif e.role in [DASH, SNIPER]:
		var length = 355 if e.role == DASH else 1200
		if "route" in e:
			p = e.slot
		var end = p + e.aim * length
		g.draw_dashed_line(p, end, Color(c, 0.62), 2, 10)
		if e.role == DASH:
			g.diamond(end.x, end.y, 6, c)
	else:
		g.draw_arc(p, 21 + e.cd * 28, 0, TAU, 28, Color(c, 0.8), 2, true)


# The two road spells mirror the first two cards of the same act.
static func spell_hp(act, part, enhanced = false):
	var base = roundi((1700 + act * 900 + part * 220) * 1.65)
	return roundi(base * 1.4) if enhanced else base
