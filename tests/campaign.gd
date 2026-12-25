extends RefCounted

const Scene = preload("res://main.gd")


static func play_card(t, g, timeout = false):
	if g.mode == g.Mode.RETREAT:
		g.tick_intro(1.0)
	if g.mode == g.Mode.DIALOGUE:
		g.advance_dialogue(true)
	t.check(g.mode == g.Mode.DECLARE, "Missing announcement")
	g.tick_intro(g.DECLARE_TIME + 0.01)
	g.phase_time = 0.7
	g.waves(0.01)
	t.check(g.field.bullets.size() > 0 and g.spell_label.length() > 3, "Silent spell")
	if timeout:
		g.phase_time = g.duration - 0.01
	else:
		g.boss.hp = 0
	g.step(0.02, Vector2.ZERO, false)
	t.check(g.mode == g.Mode.FINALE and g.finale.timeout == timeout, "Incorrect spell ending")
	g.tick_intro(2)


static func run(t):
	var g = Scene.new()
	t.key_press(g, KEY_ENTER)
	t.check(g.mode == g.Mode.ROUTE, "Missing route preview")
	g.tap(g.RouteUI.path(1).get_center())
	t.check(g.mode == g.Mode.ROUTE, "Menu touch leaked")
	for k in 42:
		g.plan()
		t.check(
			(
				g.itinerary.size() == 3
				and g.itinerary.all(func(i): return i >= 0 and i < 8 and g.itinerary.count(i) == 1)
			),
			"Invalid campaign"
		)
	for k in 8:
		g.plan()
		g.itinerary = [k, (k + 1) % 8, (k + 2) % 8]
		g.preview()
		for i in 3:
			t.check(g.act == i and g.mode == g.Mode.ROUTE, "Act order")
			g._physics_process(0.6)
			g.tap(g.RouteUI.path(2).get_center())
			t.check(g.card_count == i + 2 and g.mode == g.Mode.PLAY, "Depart failed")
			g.waves(0.01)
			var first = g.enemies[0]
			t.check(first.born == g.stage_origin, "Stale formation time")
			g.director.dispatch(g, 51, false)
			var n = g.enemies.filter(func(e): return e.role == g.director.ELITE).size()
			t.check(n == 1 + int(i == 2), "Elite count")
			g.time = g.stage_origin + 65
			g.step(0.02, Vector2.ZERO, false)
			for j in i + 2:
				play_card(t, g, j == 0)
			t.check(g.mode == g.Mode.GIFT and g.offers.size() == 3, "Missing gift")
			g.pick_gift(0)
		t.check(
			g.won and g.mode == g.Mode.RESULT and g.captures == 6 and g.survived_spells.size() == 3,
			"Incomplete run"
		)
		t.check(g.upgrades == 3 and g.treasures.held.size() == 4, "Carryover failed")
	g.start_run()
	t.check(g.act == -1 and not g.itinerary and g.stage_origin == 0, "Campaign polluted classic")
	g.hud.free()
	g.field.free()
	g.free()
