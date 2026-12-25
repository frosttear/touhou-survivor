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
	var slot = "user://route-%d.cfg" % Time.get_ticks_usec()
	g.book.path = slot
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
			if g.mode == g.Mode.FORK:
				g.choose_trial(g.Trial.SKIP)
			t.check(g.mode == g.Mode.GIFT and g.offers.size() == 3, "Missing gift")
			g.pick_gift(0)
		t.check(
			g.won and g.mode == g.Mode.RESULT and g.captures == 6 and g.survived_spells.size() == 3,
			"Incomplete run"
		)
		t.check(g.upgrades == 3 and g.treasures.held.size() == 4, "Carryover failed")
	g.book = preload("res://chronicle.gd").new()
	t.check(g.book.file.load(slot) == OK, "Missing route flag")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	proof_run(t, g)
	builds(t, g)
	g.start_run()
	t.check(g.act == -1 and not g.itinerary and g.stage_origin == 0, "Campaign polluted classic")
	g.hud.free()
	g.field.free()
	g.free()


static func proof_run(t, g):
	t.check(g.book.cleared_route(), "No first clear")
	g.plan()
	t.check(g.investigating and not g.evidence, "Carry-over evidence")
	g.page_guard = 0
	t.key_press(g, KEY_X)
	g.depart(2)
	g.director.dispatch(g, 48, false)
	var warden = g.enemies.back()
	for e in g.enemies:
		if e.get("warden", false):
			warden = e
	t.check(warden.hp == 840, "No enhanced elite")
	g.damage(warden, 1000)
	g.damage(warden, 1000)
	t.check(g.evidence == [g.Proof.SOURCE], "Duplicate or missing source")
	g.clear_arena()
	g.mode = g.Mode.FORK
	g.choose_trial(g.Trial.BOLD)
	g.finish_trial()
	t.check(g.evidence.size() == 1, "Failed trial gave evidence")
	g.mode = g.Mode.FORK
	g.choose_trial(g.Trial.SAFE)
	g.trial_time = g.TRIAL_SECONDS
	g.finish_trial()
	t.check(g.evidence.has(g.Proof.ECHO), "Survival evidence lost")
	g.limits = [0]
	g.draft()
	g.fork_guard = 0
	g.tap(g.RouteUI.FAKE.get_center())
	g.pick_gift(1)
	t.check(
		g.evidence.size() == 3 and g.treasures.held.size() == 1 and g.upgrades == 1,
		"Fake trade missing cost"
	)
	t.check(g.mode == g.Mode.ROUTE and g.act == 1, "EX opened before act 3")
	for i in [1, 2]:
		g.depart(2)
		g.time = g.stage_origin + 65
		g.step(0.02, Vector2.ZERO, false)
		for j in i + 2:
			play_card(t, g)
		t.check(g.mode == g.Mode.FORK, "No repeated investigation opportunity")
		g.choose_trial(g.Trial.SKIP)
		t.check(not g.can_inspect(), "Duplicate fake offered")
		g.pick_gift(0)
	t.check(g.mode == g.Mode.GATE, "EX gate missing")
	g.tap(g.RouteUI.ACCEPT.get_center())
	t.check(g.mode == g.Mode.GATE, "EX input leaked")
	g._physics_process(1)
	t.key_press(g, KEY_2)
	t.check(g.in_ex, "EX confirmation missing")
	g.plan()
	g.end_investigation()
	t.check(g.mode != g.Mode.GATE, "Empty EX access")


static func builds(t, g):
	g.book = preload("res://chronicle.gd").new()
	for k in 8:
		g.plan()
		g.itinerary = [k, (k + 1) % 8, (k + 2) % 8]
		g.preview()
		g.depart(2)
		t.check(
			g.roster.size() == 13 and g.roster.all(func(id): return g.roster.count(id) == 1),
			"Invalid partner pool"
		)
		g.limits = [0]
		g.draft()
		g.mode = g.Mode.GIFT
		g.reward_available = true
		g.trial = g.Trial.SAFE
		g.reroll(1)
		t.check(
			(
				g.offers.size() == 3
				and g.offers.all(func(id): return id in g.roster and g.offers.count(id) == 1)
			),
			"Invalid redraw"
		)
		g.mode = g.Mode.NOMINATE
		g.trial = g.Trial.BOLD
		g.reward_available = true
		g.nominate(g.GROUPS[(k + 3) % 8][0])
		t.check(g.mode == g.Mode.NOMINATE, "Off-route nomination")
		var candidate = g.roster.filter(func(id): return id not in g.offers).back()
		g.fork_guard = 0
		g.tap(g.ally_box(candidate).get_center())
		t.check(g.offers[2] == candidate and g.mode == g.Mode.GIFT, "Nomination lost")
		g.mode = g.Mode.PLAY
		g.director.spawn(g, g.director.ELITE, 0)
		g.enemies[0].p = g.player + Vector2.UP * 136
		g.enemies[0].hp = 9000
		for id in g.GROUPS[k]:
			g.levels[id] = 1
		g.attacks(0.01)
		for id in g.GROUPS[k]:
			if id >= 6:
				t.check(g.contrib[id] > 0, "Missing assist " + str(id))
	g.plan()
	g.itinerary = [0, 1, 2]
	g.preview()
	g.levels[1] = 1
	g.levels[2] = 1
	for i in 3:
		g.act = i
		g.preview()
		g.depart(2)
		g.card = g.card_count - 1
		g.begin_card()
		play_card(t, g)
	t.check(not g.bond_enabled[6] and not g.bond_enabled[7], "Early event")
	g.plan()
	g.itinerary = [0, 1, 2]
	g.preview()
	g.depart(2)
	var base = g.weight(10)
	for id in [1, 2, 3, 7, 10]:
		g.levels[id] = 2
	g.levels[10] = 0
	t.check(g.weight(10) > base, "Missing partner weight")
	g.levels[10] = 1
	g.skill_cd = 6
	g.director.spawn(g, g.director.ELITE, 0)
	g.enemies[0].hp = 9000
	g.enemies[0].p = g.player + Vector2.UP * 125
	g.field.fan(g.player + Vector2.UP * 86, 0, 2, 0, 0)
	g.attacks(0.01)
	g.stack = 4
	g.graze()
	for i in [6, 7, 8]:
		t.check(
			g.link_damage[i] > 0 and g.book.state(i) == g.book.MASTERED, "Broken link " + str(i)
		)
