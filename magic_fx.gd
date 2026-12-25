extends RefCounted

const ORB_COLORS = [
	Color("ff407e"),
	Color("ffc13b"),
	Color("59efcb"),
	Color("4fa5ff"),
	Color("ba7aff"),
	Color("ff6ab8"),
	Color("f35935"),
	Color("ffe981")
]
const SPECTRUM = [
	Color("ad5aff"),
	Color("418aff"),
	Color("35faff"),
	Color("6bffc0"),
	Color("ffe464"),
	Color("ff6e4c"),
	Color("ff469d")
]
const MINT = Color("86ffe3")


static func star(v, p, radius, color):
	if radius < 0.5:
		return
	var points = PackedVector2Array()
	for i in 8:
		var distance = radius if i % 2 == 0 else radius * 0.22
		points.append(p + Vector2.from_angle(i * PI / 4) * distance)
	v.draw_colored_polygon(points, color)


static func magic_circle(v, center, r, angle, color, points):
	for f in [0.78, 0.94, 1.0]:
		v.draw_arc(center, r * f, 0, TAU, 72, color, 1.6, true)
	for i in points:
		var a = angle + i * TAU / points
		var from = center + Vector2.from_angle(a) * r * 0.94
		var to = center + Vector2.from_angle(a + 2 * TAU / points) * r * 0.94
		v.draw_line(from, to, color, 1.6, true)
		v.diamond(from.x, from.y, 5, color)
	for i in 36:
		var d = Vector2.from_angle(i * TAU / 36 - angle)
		v.draw_line(center + d * r * 0.8, center + d * r * 0.89, color, 1.5, true)


static func draw_casts(v):
	var m = v.magic
	if not m.seal.is_empty():
		draw_seal(v, m)
	if not m.beams.is_empty():
		v.draw_rect(v.AREA, Color("08042847"))
		for b in m.beams:
			draw_laser(v, b)


static func ray_band(v, radius, color):
	var edge = PackedVector2Array(
		[
			Vector2(14, 0),
			Vector2(32, -radius * 0.54),
			Vector2(80, -radius),
			Vector2(1300, -radius),
			Vector2(1300, radius),
			Vector2(80, radius),
			Vector2(32, radius * 0.54)
		]
	)
	v.draw_colored_polygon(edge, color)


static func draw_laser(v, b):
	var t = b.age
	var intensity = clampf(minf(t / 0.1, (b.duration - t) / 0.1), 0.0, 1.0)
	var width = b.radius * (0.55 + 0.45 * intensity)
	var glow = Color("ffbe44") if not b.wide else Color("85e4ff")
	v.draw_set_transform(v.player, b.axis.angle())
	for i in 5:
		ray_band(v, width * (1.02 + i * 0.12), Color(glow, 0.075))
	if b.wide:
		for i in SPECTRUM.size():
			ray_band(v, width * (1 - i * 0.10), Color(SPECTRUM[i], 0.76))
	else:
		ray_band(v, width, Color("ff7d2aca"))
		ray_band(v, width * 0.83, Color("ffcf4fe8"))
	ray_band(v, width * (0.39 + 0.025 * sin(t * 33)), Color("fff5b9"))
	ray_band(v, width * (0.26 + 0.02 * cos(t * 26)), Color.WHITE)
	# Flowing strands and moving wavefronts make the beam readable while stationary.
	for side in [-1, 1]:
		for i in 3:
			var path = PackedVector2Array()
			for j in 54:
				var x = 66.0 + j * 25
				var wave = 0.15 * sin(x * 0.024 - t * 16 + i * 2.1)
				path.append(Vector2(x, width * side * (0.81 + wave)))
			v.draw_polyline(path, Color(Color.WHITE, 0.48), 2, true)
		for i in 18:
			var x = 40 + fposmod(i * 185.2 + t * (750 + i * 12), 1160)
			var y = width * side * (0.45 + fmod(i * 0.327, 0.83))
			v.draw_line(
				Vector2(x, y),
				Vector2(x + 30 + i * 3, y),
				Color(Color.WHITE, 0.67),
				1.4 + i % 3,
				true
			)
			if i % 3 == 0:
				star(v, Vector2(x, y), 8 + i % 7, Color.WHITE)
	for i in 6:
		var x = 55 + fmod(205 * i + 820 * t, 1230)
		var ring = PackedVector2Array()
		for j in 33:
			var a = TAU * j / 32
			ring.append(Vector2(x + width * 0.29 * cos(a), width * 1.10 * sin(a)))
		v.draw_polyline(ring, Color("ffffff8a"), 2, true)
	v.draw_set_transform(Vector2.ZERO)
	var origin = v.player + b.axis * 42
	magic_circle(v, origin, width * 1.15, t * 3.6, Color("fff7b5e8"), 5)
	v.draw_circle(origin, width * 0.48, Color("ffffffab"), true, -1, true)
	star(v, origin, width * 0.95, Color.WHITE)
	for i in 12:
		var a = t * 1.8 + i * TAU / 12
		var p = origin + Vector2.from_angle(a) * width * (1.24 + 0.33 * sin(i + t * 11))
		star(v, p, 6 + i % 5, SPECTRUM[i % 7] if b.wide else v.GOLD)


static func orb_position(m, i, t, origin):
	var angle = i * TAU / m.ORBS + minf(t, m.SEAL_LAUNCH) * 4.5
	var d = Vector2.from_angle(angle)
	var start = origin + d * (26 + 93 * sin(PI / 2 * minf(1, t / m.SEAL_LAUNCH)))
	if t <= m.SEAL_LAUNCH:
		return start
	var u = clampf((t - m.SEAL_LAUNCH) / (m.SEAL_HIT - m.SEAL_LAUNCH), 0, 1)
	var dest = m.seal_destination(i)
	var bend = d.orthogonal() * minf(174, 56 + 0.32 * start.distance_to(dest))
	return start.lerp(dest, u * u) + bend * sin(PI * u)


static func draw_seal(v, m):
	var t = m.seal.age
	var origin = v.player if t < m.SEAL_LAUNCH else m.seal.origin
	var fade = minf(1, (m.SPELL_TIME - t) * 2.5)
	v.draw_rect(v.AREA, Color(Color("300828"), 0.22 * fade))
	magic_circle(v, origin, 84 + 60 * minf(t * 2.2, 1), -t * 1.7, Color(v.ROSE, fade * 0.69), 8)
	var blossom = t >= m.SEAL_HIT
	for i in m.ORBS:
		var ink = ORB_COLORS[i]
		if blossom:
			# Separate petals when several orbs hit the same target.
			var u = (t - m.SEAL_HIT) / (m.SPELL_TIME - m.SEAL_HIT)
			var hit = m.seal.hits[i]
			var d = Vector2.from_angle(i * TAU / m.ORBS + u * 0.55)
			var p = hit + d * (1 - pow(1 - u, 3)) * 117
			v.draw_arc(hit, 15 + 90 * u, 0, TAU, 42, Color(ink, 1 - u), 3, true)
			v.draw_circle(hit, 74 * (1 - u), Color(ink, 0.26 * (1 - u)), true, -1, true)
			v.draw_line(hit, p, Color(ink, 0.6 * (1 - u)), 14 * (1 - u), true)
			v.draw_set_transform(hit.lerp(p, 0.7), d.angle() + u * 3.0)
			v.draw_rect(Rect2(-15, -6, 30, 12), Color(ink, fade))
			v.draw_rect(Rect2(-13, -4, 26, 8), Color(v.WHITE, fade))
			v.diamond(0, 0, 5, Color(ink, fade))
			v.draw_set_transform(Vector2.ZERO)
			star(v, p, 28 * (1 - u), Color(Color.WHITE, 1 - u))
			for j in 5:
				var a = i * PI / 4 + j * 1.25 + t * 2.2
				var q = p + Vector2.from_angle(a) * (15 + u * 64)
				v.diamond(q.x, q.y, 7 * (1 - u), Color(ink, fade))
			continue
		var p = orb_position(m, i, t, origin)
		var tail = p
		for j in range(1, 11):
			var q = orb_position(m, i, maxf(0, t - j * 0.016), origin)
			v.draw_line(tail, q, Color(ink, 0.75 - j * 0.06), 22 - j * 2, true)
			tail = q
		for j in 3:
			v.draw_circle(p, 33 - j * 6, Color(ink, 0.19 + j * 0.09), true, -1, true)
		v.draw_set_transform(p, t * 5 + i)
		v.draw_circle(Vector2.ZERO, 19, ink, true, -1, true)
		v.yin(Vector2.ZERO, 15, v.WHITE)
		star(v, Vector2(24, 0), 8, v.GOLD)
		v.draw_set_transform(Vector2.ZERO)


static func draw_graze(v):
	var m = v.magic
	if m.graze_time <= 0:
		return
	for s in m.sparks:
		var u = s.age / 0.27
		v.draw_arc(
			v.player, 36 + u * 12, s.angle - 0.52, s.angle + 0.52, 12, Color(MINT, 1 - u), 4, true
		)
		for j in [-1, 0, 1]:
			var dir = Vector2.from_angle(s.angle + j * 0.85)
			var p = s.pos + dir * (8 + u * 36)
			v.draw_line(p, p + dir * (14 - u * 11), Color(MINT, 1 - u), 3, true)
			star(v, p, 6 * (1 - u), Color.WHITE)
	var alpha = minf(1.0, m.graze_time * 6)
	var x = clampf(v.player.x, 95, 885)
	var y = v.player.y + (78 if v.player.y < 140 else -52) - 14 * (1 - m.graze_time / m.GRAZE_TIME)
	if v.player.y < 140 or v.player.y > 575:
		# Leave the local health and endurance readouts clear at both edges.
		x = v.player.x + (121 if v.player.x < 492 else -121)
		y = v.player.y + (40 if v.player.y < 140 else -24)
	var caption = "擦弹  +%d" % m.graze_count
	var ink = MINT
	if not v.trial_active and v.counter_flash > 0.45:
		caption = "擦弹反击"
		ink = v.GOLD
	v.draw_string_outline(
		v.SANS, Vector2(x - 80, y), caption, v.CENTER, 160, 21, 5, Color(v.DARK, alpha)
	)
	v.draw_string(v.SANS, Vector2(x - 80, y), caption, v.CENTER, 160, 21, Color(ink, alpha))
