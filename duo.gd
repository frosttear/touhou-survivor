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


static func fire(g, i, target):
	if not target or not g.bond_stage(i) or g.trial_active or g.spell_lab:
		return
	var source = g.BONDS[i][0]
	var partner = g.BONDS[i][1]
	var ink = g.HUES[partner]
	var p = target.p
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
			g.gain_sp(8 if awake else 4)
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
			burst(g, i, g.player, 1300, 180 if awake else 90)
			if awake:
				g.gain_sp(20)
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
			g.beam(Vector2(p.x, 0), target, 38, ink, source, 25, i)
			if awake:
				for side in [-1, 1]:
					g.beam(Vector2(p.x + 90 * side, 0), target, 17, ink, source, 14, i)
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
			for side in [-1, 1]:
				g.beam(
					p + Vector2(150 * side, 150),
					target,
					23 if awake else 16,
					ink,
					source,
					34 if awake else 13,
					i
				)
			if awake:
				g.timers[27] = maxf(0, g.timers[27] - 1)
		22:
			burst(g, i, p, 180 if awake else 80, 42 if awake else 29)
			if awake:
				g.skill_cd = maxf(0, g.skill_cd - 0.65)
