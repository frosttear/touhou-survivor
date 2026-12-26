extends RefCounted
const Scene = preload("res://main.gd")


static func run(t):
	var g = Scene.new()
	drills(t, g)
	links(t, g)
	g.field.free()
	g.hud.free()
	g.free()


static func drills(t, g):
	g.mode = g.Mode.TRAINING
	g.journal.key(g, KEY_TAB)
	var d = g.journal.lab
	t.check(d.opened, "Missing lab tab")
	for id in 8:
		for target in 4:
			d.incident = id
			d.target = target
			for single in range(-1, d.names(g).size()):
				d.single = single
				d.start(g)
				var total = d.names(g).size() if single < 0 else 1
				for i in total:
					t.check(g.mode == g.Mode.DECLARE, "Practice declaration")
					g.tick_intro(3)
					g.step(0.01, Vector2.ZERO, false)
					g.damage(g.boss, 99999)
					g.step(0.01, Vector2.ZERO, false)
					g.tick_intro(3)
				t.check(
					g.mode == g.Mode.RESULT and g.won and d.record(g).captures == total, "Drill win"
				)
	g.return_home()
	g.tap(d.AUTO.get_center())
	g.tap(d.LIFE.get_center())
	g.tap(d.START.get_center())
	g.tick_intro(3)
	g.inv = 0
	g.hurt()
	g.damage(g.boss, 9999)
	t.check(g.mode == g.Mode.PLAY and g.hp and g.boss.hp == g.max_health, "Practice options")
	g.pause_game()
	g.tap(g.RESET_TEST.get_center())
	t.check(g.mode == g.Mode.DECLARE and g.time == 0, "Practice retry")
	g.tick_intro(3)
	g.phase_time = g.duration - 0.01
	g.step(0.02, Vector2.ZERO, false)
	g.tick_intro(3)
	t.check(
		g.won and not g.book.history() and not g.book.stamps() and not g.captures,
		"Practice progression leak"
	)
	g.return_home()
	g.journal.key(g, KEY_ESCAPE)
	d.preview_all = false
	g.plan()
	g.begin_card()
	d.target = 3
	d.incident = g.incident
	t.check(not d.available(g, 0), "unseen drill")
	d.discover(g)
	t.check(d.available(g, 0) and not d.available(g, -1), "unlock seen drill")
	g.mode = g.Mode.MENU


static func links(t, g):
	for i in 9:
		for level in [1, 2]:
			g.plan()
			g.itinerary = [0, 1, 2]
			g.preview()
			g.mode = g.Mode.PLAY
			g.bond_enabled[i] = true
			g.levels[g.BONDS[i][0]] = level
			g.levels[g.BONDS[i][1]] = 1
			g.director.spawn(g, g.director.ELITE, 0)
			var e = g.enemies[0]
			e.hp = 5000
			e.p = g.player + Vector2.UP * (400 if i == 8 else 110)
			g.field.fan(g.player + Vector2.UP * 80, 0, 4, 0, 0)
			g.sp = 0
			g.skill_cd = 0.4
			if i == 3:
				g.freeze = 0.001
			if i == 7:
				g.ignite(e.p)
			if i in [1, 4, 8]:
				g.stack = g.counter_threshold() - 1
				g.graze()
			for frame in 50:
				g.time += 0.016
				g.attacks(0.016)
			t.check(g.reactions[i] and g.last_link == i, "reaction " + str(i))
			t.check((g.triggers[i] > 0) == (level == 2), "awakening " + str(i))
			if i == 6:
				t.check(is_equal_approx(g.link_saved, 0.4) and g.link_sp == 8, "cooldown overflow")
			elif i == 3:
				t.check(g.thaw_count == 4, "shatter")
			else:
				t.check(g.link_damage[i] > 0, "missing damage " + str(i))
