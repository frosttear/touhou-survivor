extends RefCounted

# Keyed by the ally whose attack starts the combination. Links 15 and 16
# instead listen for a real counter and a successful spell cast.
const TIMED = {
	6: 9, 8: 10, 11: 11, 13: 12, 14: 13, 16: 14, 21: 17, 22: 18, 24: 19, 25: 20, 26: 21, 10: 22
}


static func burst(g, i, origin, radius, power):
	var source = g.BONDS[i][0]
	g.effect(origin, origin, g.HUES[source], radius, 0.32)
	for e in g.enemies:
		if e.hp > 0 and origin.distance_to(e.p) <= radius + e.r:
			g.damage(e, power, source, i)


static func fire(g, i, target, cleared = 0):
	if (
		g.ceasefire
		or (not target and i != 16)
		or not g.bond_stage(i)
		or g.trial_active
		or g.spell_lab
	):
		return
	var source = g.BONDS[i][0]
	var partner = g.BONDS[i][1]
	var ink = g.HUES[partner]
	var p = target.p if target else g.player
	var awake = g.awakened(i)
	g.reaction(i)
	if awake:
		g.trigger_awakening(i)
	match i:
		9:
			g.timers[2] = maxf(0, g.timers[2] - 0.8)
			g.effect(p - Vector2(26, 26), p + Vector2(26, 26), ink, 14)
			g.damage(target, 25, source, i)
			if awake:
				g.beam(Vector2(p.x, 0), target, 27, ink, source, 19, i)
		10:
			g.effect(p + Vector2(60, -42), p - Vector2(60, -42), ink, 10)
			burst(g, i, p, 114 if awake else 15, 34 if awake else 23)
		11:
			var before = g.sp
			var overflow = g.gain_sp(8 if awake else 4)
			var saved = minf(maxf(0, g.skill_cd), overflow * 0.1) if awake else 0.0
			g.skill_cd -= saved
			g.duo_totals.moon += g.sp - before
			g.duo_totals.saved += saved
			g.link_feedback[i] = "回灵 %.1f" % (g.sp - before) if g.sp > before else "灵力已满"
			if saved > 0:
				g.link_feedback[i] += " · 减%.1f秒" % saved
			sigil(g, i, g.player, g.player, 0.65)
			for side in [-1, 1, 0] if awake else [-1, 1]:
				g.beam(g.player + Vector2(105 * side, 0), target, 14, ink, source, 10, i)
		12:
			for side in 2 if awake else 1:
				g.beam(g.doll(side), target, 32, ink, source, 22, i)
		13:
			for e in g.enemies:
				if e.hp > target.hp:
					target = e
			g.effect(g.player, target.p, ink, 9)
			g.damage(target, 47, source, i)
			if awake:
				g.beam(Vector2(0, target.p.y), target, 30, ink, source, 23, i)
		14:
			burst(g, i, p, 210 if awake else 115, 39 if awake else 32)
			if awake:
				burst(g, i, g.player, 170, 42)
		15:
			g.beam(g.player, target, 75, ink, source, 22, i)
			if awake:
				g.beam(p + Vector2(0, -120), target, 55, ink, source, 35, i)
				g.gain_sp(10)
		16:
			if awake:
				var before = g.sp
				g.gain_sp(10 + mini(20, cleared / 3))
				g.duo_totals.lotus += g.sp - before
				g.link_feedback[i] = "消弹%d · 回灵%.1f" % [cleared, g.sp - before]
			sigil(g, i, g.player, g.player, 0.82)
			burst(g, i, g.player, 1300, 180 if awake else 90)
		17:
			g.effect(g.doll(0), p, ink, 16)
			burst(g, i, p, 85, 36)
			if awake:
				for side in [-1, 1]:
					burst(g, i, p + Vector2(115 * side, 0), 118, 17)
		18:
			g.beam(p + (p - g.player).normalized() * 160, target, 40, ink, source, 25, i)
			if awake:
				g.beam(Vector2(p.x, 720), target, 32, ink, source, 30, i)
		19:
			sigil(g, i, Vector2(p.x, 0), p)
			g.beam(Vector2(p.x, 0), target, 38, ink, source, 25, i, false)
			if awake:
				chain(g, target, source)

		20:
			var far = target
			for e in g.enemies:
				if (
					e.hp > 0
					and g.player.distance_squared_to(e.p) > g.player.distance_squared_to(far.p)
				):
					far = e
			g.beam(Vector2(0, far.p.y), far, 40, ink, source, 23, i)
			if awake:
				g.beam(far.p + Vector2.UP * 20, target, 34, ink, source, 20, i)
		21:
			var axis = Vector2(150, 150)
			var power = 23
			var radius = 13
			if awake:
				axis = Vector2(38, 155) if g.focus else Vector2(160, 37)
				radius = 19 if g.focus else 42
				power = 41 if g.focus else 28
				g.link_feedback[i] = "低速 · 集中纵斩" if g.focus else "高速 · 横扫敌群"
				g.timers[27] = maxf(0, g.timers[27] - 1)
			for side in [-1, 1]:
				var d = Vector2(axis.x * side, axis.y).normalized()
				var origin = p + d * 1150
				var end = p - d * 1150
				sigil(g, i, origin, end, 0.42)
				for e in g.enemies:
					if (
						e.hp > 0
						and (
							Geometry2D.get_closest_point_to_segment(e.p, origin, end).distance_to(
								e.p
							)
							< radius + e.r
						)
					):
						g.damage(e, power, source, i)

		22:
			burst(g, i, p, 180 if awake else 80, 42 if awake else 29)
			if awake:
				g.skill_cd = maxf(0, g.skill_cd - 0.65)


static func sigil(g, id, a, b, duration = 0.46):
	g.effects.append({link = id, a = a, b = b, t = duration, d = duration})


static func chain(g, first, source):
	# Ignore the struck enemy even if the opening bolt killed it.
	var hit = [first]
	var p = first.p
	for hop in 3:
		var next = null
		var reach = 235.0
		for e in g.enemies:
			if e.hp <= 0 or hit.any(func(other): return is_same(other, e)):
				continue
			var distance = p.distance_to(e.p)
			if distance < reach:
				next = e
				reach = distance
		if not next:
			break
		hit.append(next)
		sigil(g, 19, p, next.p, 0.55 + hop * 0.08)
		g.damage(next, 29, source, 19)
		p = next.p
	if hit.size() == 1 and first.hp > 0:
		sigil(g, 19, p + Vector2(125, -185), p, 0.65)
		g.damage(first, 28, source, 19)
		g.link_feedback[19] = "孤敌 · 二次落雷"
	else:
		g.link_feedback[19] = "雷击 %d 名敌人" % hit.size()


# These strokes use combat time, so pause and checkpoint restore freeze the pose.
static func draw(g, fx):
	var a = clampf(fx.t / fx.d, 0, 1)
	var u = 1 - a
	var pair = g.BONDS[fx.link]
	var ink = Color(g.HUES[pair[0]], a * 0.82)
	var edge = Color(g.HUES[pair[1]], a * 0.78)
	var p = fx.a
	var q = fx.b
	var core = Color(g.WHITE, a * 0.87)
	match fx.link:
		11:
			for side in [-1, 1]:
				var angle = side * PI / 2 + u * 1.35
				var r = 50 + 42 * u
				g.draw_arc(
					p, r, angle, angle + 2.1, 28, edge if side == 1 else ink, 4 * a + 1, true
				)
				if g.full_effects:
					g.draw_arc(p, r + 6, angle + 0.3, angle + 2.6, 28, core, 1.3, true)
					g.diamond(
						(p + Vector2.from_angle(angle) * r).x,
						(p + Vector2.from_angle(angle) * r).y,
						5,
						core
					)
		16:
			var radius = 65 + 235 * (1 - a * a)
			for i in 8:
				var axis = Vector2.from_angle(i * TAU / 8 + u * 0.38)
				var tip = p + axis * radius
				var root = p + axis * radius * 0.18
				for side in [-1, 1]:
					var arc = PackedVector2Array()
					for j in 13:
						var k = j / 12.0
						arc.append(
							(
								root.lerp(tip, k)
								+ axis.orthogonal() * side * radius * 0.14 * sin(PI * k)
							)
						)
					g.draw_polyline(arc, edge if i % 2 else ink, 2.3, true)
				if g.full_effects:
					g.draw_line(p + axis * radius * 0.48, tip, core, 1.4, true)
			g.draw_arc(p, radius * 0.82, 0, TAU, 80, edge, 1.4, true)
		19:
			if p.y == 0 and p.x == q.x:
				g.draw_line(q, Vector2(q.x, 720), Color(edge, a * 0.5), 4, true)
			var normal = p.direction_to(q).orthogonal()
			var points = PackedVector2Array([p])
			var steps = clampi(int(p.distance_to(q) / 19), 3, 32)
			for j in range(1, steps):
				points.append(p.lerp(q, float(j) / steps) + normal * sin(j * 7.5 + p.x) * 12)
			points.append(q)
			if g.full_effects:
				g.draw_polyline(points, Color(ink, 0.28 * a), 14 * a, true)
			g.draw_polyline(points, edge, 8 * a, true)
			g.draw_polyline(points, core, 3.4 * a, true)
			g.draw_arc(q, 12 + 42 * u, 0, TAU, 30, ink, 3 * a, true)
		21:
			var axis = p.direction_to(q)
			var side = axis.orthogonal()
			var center = p.lerp(q, 0.5)
			var width = (38 if absf(axis.x) > 0.9 else 18) * a
			var color = ink if axis.x < 0 else edge
			g.draw_line(p, q, Color(color, a * 0.23), width, true)
			g.draw_line(p, q, core, 2 * a, true)
			if g.full_effects:
				for sign in [-1, 1]:
					var at = center + axis * (u - 0.35) * 360 + side * width * sign
					g.draw_polyline(
						PackedVector2Array([center - axis * 420, at, center + axis * 420]),
						color,
						3 * a,
						true
					)
