extends RefCounted

# Only visual data survives the transition. No live projectiles or targets.
const BREAK_AT := 0.21
const ICE := Color("90edff")
const LILAC := Color("d4baff")
const PINK := Color("ffa2de")
var origin: Vector2
var remnants := PackedVector2Array()
var timeout: bool
var short_form: bool
var duration: float


func _init(g):
	origin = g.boss.p
	timeout = (
		g.spell_remaining() <= 1e-8 and g.boss.hp > 0
		if g.act >= 0
		else g.phase in g.survived_spells
	)
	short_form = g.spell_lab or g.phase == 1
	duration = 0.86 if short_form else 1.72
	var stride = maxi(1, ceili(g.field.bullets.size() / (110.0 if g.full_effects else 24.0)))
	for i in range(0, g.field.bullets.size(), stride):
		var b = g.field.bullets[i]
		if b.alive:
			remnants.append(b.pos)


func dialogue(g):
	var hero = g.hero
	if g.phase == 2:
		var boast = "我、我才没输！是月亮自己从冰里跑出来了！"
		if timeout:
			boast = "时间到！我的冰都快化光了，你怎么还在这儿？"
		elif g.perfect:
			boast = "一片都没沾上？喂，你真的没偷偷停下时间吗？"
		return [[2, boast], [hero, ["还不服气？想再比的话，先把路让开。", "想再来一场？那可得拿点彩头出来啊！"][hero]]]
	var answer = ["红雾正往红魔馆里飘。上回，方向可正好相反。", "红魔馆在吸雾？走，找咲夜问问谁把风向弄反了。"][hero]
	if g.levels[5]:
		return [[2, "冰化了！咦，红雾怎么全往那座洋馆跑？" if not timeout else "雪停了！快看，湖上的红雾在往哪儿跑？"], [hero, answer]]
	return [[3, "……不许踩……不许……" if not timeout else "……月亮……冻在……湖里……"], [hero, answer]]


func draw(v):
	var t = v.intro_elapsed
	var u = clampf(t / duration, 0, 1)
	var core = v.phase == 4
	var accent = ICE if timeout else (PINK if core else LILAC)
	var pan = (Vector2(492 if v.tall else 640, 282) - origin) * smoothstep(0.0, 0.46, t)
	var p = origin + pan
	var fade = 1.0 - smoothstep(0.81, 1.0, u)
	v.draw_rect(v.FULL, Color("04112a", 0.43 + 0.27 * smoothstep(0, 0.24, t)))
	var player_pos = v.player + pan
	# Let the camera ease the player above the caption near the bottom edge.
	player_pos.y = lerpf(player_pos.y, minf(player_pos.y, 494), smoothstep(0, 0.38, t))
	v.actor(v.hero, player_pos, 68, false)
	for i in remnants.size():
		var a = remnants[i] + pan
		var k = clampf((t - 0.001 * i) / 0.46, 0, 1)
		if k > 0.87:
			continue
		var b = a + (Vector2.UP if timeout else p.direction_to(a)) * (25 + 8 * (i % 5)) * k * k
		v.draw_line(a, b, Color(ICE, (1 - k) * 0.56), 2)
		v.diamond(b.x, b.y, 6 * (1 - k), v.WHITE)
	if v.shade():
		v.draw_shade(p, 1 - u)
		if t >= BREAK_AT:
			burst(v, p, t - BREAK_AT, (t - BREAK_AT) / (duration - BREAK_AT), true, accent)
	elif v.visiting() and v.incident in [1, 2]:
		v.Seasons.actor(v, p + Vector2(185 if timeout else -185, -260) * u * u, v.boss.guest, 1 - u)
		if not timeout and t >= BREAK_AT:
			burst(v, p, t - BREAK_AT, (t - BREAK_AT) / (duration - BREAK_AT), true, accent)
	elif v.visiting() and v.incident == 0:
		var wing = 1 if timeout else -1
		var rise = pow(u, 2)
		for j in 3:
			var t2 = maxf(0, rise - 0.055 * j)
			v.Manor.actor(
				v,
				p + Vector2(wing * 260, -390) * t2,
				v.boss.guest,
				(1 - u) * (1.0 if j == 0 else 0.18)
			)
		if not timeout and t >= BREAK_AT:
			burst(v, p, t - BREAK_AT, (t - BREAK_AT) / (duration - BREAK_AT), true, accent)
	elif timeout:
		thaw(v, p, u, core)
	else:
		var age = maxf(0, t - BREAK_AT)
		var progress = age / (duration - BREAK_AT)
		if t < BREAK_AT or not core:
			var recoil = (
				Vector2(84, -88) * sin(minf(1, age * 1.45) * PI / 2)
				if not short_form
				else Vector2.ZERO
			)
			if core:
				v.crystal(p, t * 5, true)
			else:
				v.actor(2, p + recoil, 105, t < BREAK_AT)
		if t < BREAK_AT:
			var charge = t / BREAK_AT
			v.draw_arc(p, 125 - 83 * charge, 0, TAU, 72, Color(accent, 0.8), 3, true)
			v.draw_circle(p, charge * 57, Color(v.WHITE, charge * 0.75))
		else:
			burst(v, p, age, progress, core, accent)
	var show = smoothstep(0.18, 0.36, t) * fade
	if show > 0.02:
		title(v, show, accent, core)


func burst(v, p, age, u, core, ink):
	var fade = 1 - smoothstep(0.36, 1.0, u)
	var flash = (1.0 - smoothstep(0, 0.27, age)) * (1.0 if v.full_effects else 0.4)
	var radius = 45 + 325 * (1 - pow(1 - u, 3))
	for i in 3:
		var r = radius * (1 - 0.13 * i)
		v.draw_arc(p, r, 0, TAU, 104, Color(ink, fade * (0.8 - 0.22 * i)), 2 + i, true)
	for i in 12 if core else 6:
		var d = Vector2.from_angle(i * TAU / (12 if core else 6) + 0.04 + u * 0.16)
		var wing = d.orthogonal() * (5 + 12 * flash)
		var tip = p + d * radius * (1.42 if i % 2 == 0 else 1.07)
		v.draw_colored_polygon(
			PackedVector2Array([p, p + d * 85 + wing, tip, p + d * 85 - wing]),
			Color(ink, fade * 0.38)
		)
		v.draw_line(p, tip, Color(v.WHITE, fade * 0.5), 1.6, true)
	for i in 52 if v.full_effects else 16:
		var d = Vector2.from_angle(i * 2.39996)
		var distance = (100 + (i * 97) % 420) * (1 - exp(-age * 3.3))
		var pos = p + d * distance + Vector2.DOWN * age * age * 118
		var axis = d.rotated(age * (i % 9 - 4)) * ((9 + i % 13) if core else (5 + i % 10)) * fade
		var side = axis.orthogonal() * 0.36
		var color = [ICE, ink, v.GOLD, v.WHITE][i % 4]
		if axis.length_squared() < 1.0:
			continue
		v.draw_colored_polygon(
			PackedVector2Array([pos + axis, pos + side, pos - axis]), Color(color, fade)
		)
		v.draw_colored_polygon(
			PackedVector2Array([pos + axis, pos - side, pos - axis]), Color(ICE, 0.48 * fade)
		)
	if flash > 0:
		for i in 6:
			v.draw_circle(p, 38 + i * 21, Color(ink, 0.13 * flash))
		v.draw_circle(p, flash * 74, Color(v.WHITE, flash))
		v.draw_line(
			p - Vector2.RIGHT * 600, p + Vector2.RIGHT * 600, Color(v.WHITE, flash), flash * 9, true
		)
	if core:
		# A warm moon remains where the cold core fractured.
		var reveal = smoothstep(0.12, 0.58, age)
		if reveal <= 0:
			return
		for i in 5:
			v.draw_circle(p, (54 + 12 * i) * reveal, Color(v.GOLD, 0.055))
		v.draw_circle(p, 40 * reveal, v.GOLD)
		v.draw_circle(p, 35 * reveal, v.WHITE)
		for i in 8:
			var a = i * TAU / 8 + age * 0.32
			var q = p + Vector2.from_angle(a) * reveal * 66
			if reveal > 0.25:
				v.diamond(q.x, q.y, 4 * reveal, Color(v.GOLD, 0.8))


func thaw(v, p, u, core):
	var melt = smoothstep(0.06, 0.84, u)
	if not core:
		v.actor(2, p + Vector2.UP * 52 * melt, 105, false)
	elif melt < 0.98:
		v.draw_set_transform(p, 0, Vector2.ONE * (1 - melt))
		v.crystal(Vector2.ZERO, u, false)
		v.draw_set_transform(Vector2.ZERO)
	for i in 3:
		v.draw_arc(p, 65 + i * 16 + 95 * melt, 0, TAU, 92, Color(ICE, 0.65 * (1 - melt)), 2, true)
	for i in 36 if v.full_effects else 12:
		var pos = (
			p
			+ Vector2.from_angle(i * 2.4) * (55 + i % 7 * 14)
			- Vector2.DOWN * melt * (60 + i % 9 * 21)
		)
		v.diamond(pos.x, pos.y, 2 + i % 5, Color(ICE, 1 - melt))
	if core:
		v.draw_circle(p, 36 * melt, Color(v.GOLD, melt))


func title(v, show, ink, core):
	var heading = "冰晶消融" if core else ("冰轮消散" if v.phase == 1 else "冰雪初霁")
	if not timeout:
		heading = "冰晶核心击破" if core else ("月下冰轮击破" if v.phase == 1 else "琪露诺击破")
	var y = 595 + 12 * (1 - show)
	var x = 492 if v.tall else 640
	var width = (245 if v.tall else 302) * show
	v.draw_rect(Rect2(x - width, y - 62, width * 2, 133), Color("07132c", 0.87 * show))
	for edge in [y - 62, y + 71]:
		v.draw_line(Vector2(x - width, edge), Vector2(x + width, edge), Color(ink, show), 2, true)
		for side in [-1, 1]:
			v.diamond(x + side * width, edge, 6, Color(ink, show))
	if v.act >= 0:
		heading = "撑过时限" if timeout else ("符卡击破" if v.visiting() else "回声消散")
	v.mid(heading, x, y - 3, 39, Color(v.WHITE, show), true)
	v.mid(v.finish_text, x, y + 45, 19 if v.tall else 23, Color(v.GOLD, show))
