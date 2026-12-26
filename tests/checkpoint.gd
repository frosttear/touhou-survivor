extends RefCounted
const Game = preload("res://main.gd")


static func dispose(g):
	g.field.free()
	g.hud.free()
	g.free()


static func reload_game(t, g, location):
	g.checkpoint.save(g, true)
	var next = Game.new()
	next.checkpoint.open(next, location)
	t.check(not next.checkpoint.pending.is_empty(), "No checkpoint " + next.checkpoint.warning)
	if not next.checkpoint.pending:
		dispose(next)
		return g
	next.tap(next.checkpoint.ACTION.get_center())
	dispose(g)
	return next


static func legacy_final_loan(t):
	for early in [false, true]:
		var g = Game.new()
		g.checkpoint.load_fixture(g)
		if early:
			g.evidence.append(g.Proof.FAKE)
			g.treasures.held.pop_back()
		g.begin_gift()
		var choices = g.treasures.choices.duplicate()
		var previous = g.checkpoint.capture(g, g.mode).duplicate(true)
		previous.erase("gate_before_loan")
		g.checkpoint.pending = previous
		g.checkpoint.resume(g)
		t.check(g.mode == g.Mode.GATE, "Old final loan bypassed EX decision")
		g.enter_ex()
		if early:
			t.check(g.mode == g.Mode.GIFT and g.treasures.choices == choices, "Lost old loan")
			g.pick_gift(0)
		t.check(g.in_ex and g.treasures.held.size() == 3, "Wrong legacy loan count")
		dispose(g)


static func check_fixture(t):
	var g = Game.new()
	g.checkpoint.load_fixture(g)
	t.check(
		g.checkpoint.fixture and g.mode == g.Mode.PAUSE and g.resume_mode == g.Mode.PLAY,
		"Test save did not pause"
	)
	t.check(
		(
			g.act == 2
			and not g.in_ex
			and g.director.section == 0
			and g.director.wave == 3
			and is_equal_approx(g.time - g.stage_origin, 3.0)
		),
		"Wrong fixture wave"
	)
	t.check(
		g.enemies.filter(func(e): return is_equal_approx(e.born - g.stage_origin, 3.0)).size() == 5,
		"Missing third formation"
	)
	t.check(
		g.upgrades == 8 and g.treasures.held.size() == 3 and g.inv <= 0 and g.hp == 5,
		"Test rewards or hit protection"
	)
	var initial = g.time
	g.tap(g.AGAIN.get_center())
	for i in 100:
		g.step(1.0 / 60, Vector2.ZERO, false)
	t.check(g.director.wave == 4, "Test save did not advance")
	g.pause_game()
	g.tap(g.RESET_TEST.get_center())
	t.check(
		g.mode == g.Mode.PAUSE and g.time == initial and g.director.wave == 3,
		"Failed to rewind test"
	)
	t.check(
		not g.book.path and not g.checkpoint.active and not g.checkpoint.path,
		"Test storage is writable"
	)
	g.mode = g.Mode.PLAY
	g.stack = g.counter_threshold() - 1
	g.graze_cd = 0
	g.graze()
	g.mode = g.Mode.RESULT
	g.tap(g.journal.FINDINGS.get_center())
	t.check(
		(
			g.journal.findings
			== {2: g.book.FOUND, 7: g.book.AVAILABLE, 4: g.book.AVAILABLE, 8: g.book.MASTERED}
		),
		"Wrong four fixture findings"
	)
	g.tap(g.journal.RETURN.get_center())
	t.check(g.mode == g.Mode.RESULT and not g.journal.findings, "Did not return to result")
	g.retry()
	t.check(
		(
			g.book.highlights.size() == 2
			and g.book.state(7) == g.book.AVAILABLE
			and g.book.state(4) == g.book.LOCKED
		),
		"Fixture kept previous progress"
	)
	t.check(g.mode == g.Mode.PAUSE and g.time == initial, "Result retry lost test")
	g.tap(g.HOME.get_center())
	t.check(
		(
			g.mode == g.Mode.MENU
			and not g.checkpoint.fixture
			and not g.checkpoint.pending
			and not g.book.history()
		),
		"Test leaked into normal profile"
	)
	dispose(g)


static func run(t):
	manor_knives(t)
	check_visitor_resume(t)
	legacy_final_loan(t)
	check_fixture(t)
	var path = "user://test-continue-%d.dat" % Time.get_ticks_usec()
	var g = Game.new()
	g.checkpoint.open(g, path)
	g.hero = 1
	g.hard = true
	g.plan()
	g.depart(2)
	g.pick_gift(2)
	t.check(g.checkpoint.active and FileAccess.file_exists(path), "Missing opening checkpoint")
	g.kills = 12
	g.draft()
	g.read_offers(0)
	var aid = g.offers[0]
	g.confirm_choice(0)
	var held = g.treasures.held.duplicate()
	var itinerary = g.itinerary.duplicate()
	g.hp = 3
	g.sp = 54
	g.time = 4.95
	g.checkpoint.save(g)
	t.check(g.checkpoint.pending.state.time == 0, "Early periodic save")
	g.time = 6.25
	g.checkpoint.save(g)
	t.check(g.checkpoint.pending.state.time == 6.25, "Periodic checkpoint missing")
	g.stats.direct[g.Origin.SHOT] = 500
	g.field.shard(g.player, Vector2.UP * 78, g.Field.ICE, 0.5)
	g.field.bullets[0].grazed = true
	g.background_pause()
	g = reload_game(t, g, path)
	t.check(
		(
			g.mode == g.Mode.PAUSE
			and g.resume_mode == g.Mode.PLAY
			and g.hp == 3
			and g.sp == 54
			and g.time == 6.25
			and g.hero == 1
			and g.hard
		),
		"Lost player"
	)
	t.check(
		(
			g.treasures.held == held
			and g.levels[aid] == 1
			and g.upgrades == 1
			and not g.pending()
			and g.itinerary == itinerary
			and g.stats.direct.get(g.Origin.SHOT) == 500
		),
		"Lost build"
	)
	t.check(g.field.bullets.size() == 1 and g.field.bullets[0].grazed, "Lost bullets")
	g.mode = g.resume_mode
	g.step(0.02, Vector2.ZERO, false)
	g.begin_card()
	g = reload_game(t, g, path)
	t.check(
		g.mode in [g.Mode.DIALOGUE, g.Mode.DECLARE] and g.boss and is_same(g.boss, g.enemies[0]),
		"Boss not linked"
	)
	g.advance_dialogue(true)
	g.tick_intro(2)
	g.player = g.boss.p + Vector2.DOWN * 100
	g.shoot(g.player, g.boss, 0)
	g.shots.back().hits.append(g.boss)
	g.activate()
	g = reload_game(t, g, path)
	t.check(
		(
			g.mode == g.Mode.PAUSE
			and is_same(g.boss, g.shots.back().lock)
			and is_same(g.boss, g.shots.back().hits[0])
		),
		"Shot target not linked"
	)
	g.mode = g.resume_mode
	g.boss.hp = 0
	g.step(0.02, Vector2.ZERO, false)
	g = reload_game(t, g, path)
	t.check(g.mode == g.Mode.FINALE and g.finale != null, "Lost boss finale")
	g.tick_intro(2)
	t.check(g.card == 1 and g.mode == g.Mode.DECLARE, "Duplicate spell")
	g.clear_arena()
	g.mode = g.Mode.FORK
	g.choose_trial(g.Trial.BOLD)
	g.trial_time = 9.0
	g.close_rings()
	g = reload_game(t, g, path)
	t.check(
		g.trial_active and g.trial_time == 0 and g.trial_intro > 0 and g.mode == g.Mode.PAUSE,
		"Trial restart"
	)
	g.mode = g.resume_mode
	g.finish_trial()
	var candidates = g.treasures.choices.duplicate()
	g = reload_game(t, g, path)
	t.check(
		g.mode == g.Mode.GIFT and g.treasures.choices == candidates and g.fork_guard > 0,
		"Rerolled gifts"
	)
	g.pick_gift(1)
	var pacts = g.pact_choices.duplicate()
	g = reload_game(t, g, path)
	t.check(
		(
			g.mode == g.Mode.ROUTE
			and g.act == 1
			and g.pact_choices == pacts
			and g.treasures.held.size() == 2
		),
		"Lost next act"
	)
	g.depart(2)
	g.pause_game()
	g.mode = g.Mode.MENU
	g.tap(g.START.get_center())
	t.check(g.mode == g.Mode.MENU and g.checkpoint.confirmation == "route", "No overwrite prompt")
	g.tap(g.checkpoint.CANCEL.get_center())
	g.start_practice()
	g.checkpoint.save(g, true)
	g = reload_game(t, g, path)
	t.check(
		not g.practice and g.act == 1 and g.treasures.held.size() == 2,
		"Practice overwrote snapshot"
	)
	g.act = 2
	g.investigating = true
	g.evidence.assign([0, 1, 2])
	g.trial = g.Trial.BOLD
	g.trial_success = true
	g.mode = g.Mode.GATE
	g = reload_game(t, g, path)
	t.check(g.mode == g.Mode.GATE and g.evidence.size() == 3, "Lost EX gate")
	g.enter_ex()
	var loans = g.treasures.choices.duplicate()
	g = reload_game(t, g, path)
	t.check(
		g.mode == g.Mode.GIFT and loans.size() == 3 and g.treasures.choices == loans,
		"EX loan rerolled"
	)
	g.pick_gift(0)
	g = reload_game(t, g, path)
	t.check(g.in_ex and g.card_count == 6 and g.boss and g.mode == g.Mode.DIALOGUE, "Lost EX entry")
	t.check(g.final_trial_bonus() == 3500, "Lost trial points in EX")
	g.mode = g.Mode.RESULT
	g.checkpoint.save(g)
	t.check(
		not g.checkpoint.pending and not FileAccess.file_exists(path), "Save survived settlement"
	)
	g.start_classic()
	g.pick_gift(0)
	g = reload_game(t, g, path)
	t.check(g.mode == g.Mode.PAUSE and g.act == -1 and g.levels.size() == 6, "Lost classic")
	var data = g.checkpoint.pending.duplicate(true)
	data.format = 900
	t.check(
		(
			not g.checkpoint.decode(g, g.checkpoint.encode(data))
			and not g.checkpoint.decode(g, "incomplete")
		),
		"Unsupported version accepted"
	)
	g.checkpoint.finish()
	dispose(g)


static func check_visitor_resume(t):
	var g = Game.new()
	g.checkpoint.load_fixture(g, true)
	t.check(g.enhanced and g.evidence == [g.Proof.ECHO], "Boosted fixture proof state")
	g.evidence.append(g.Proof.SOURCE)
	g.tap(g.RESET_TEST.get_center())
	t.check(g.enhanced and g.Proof.SOURCE not in g.evidence, "Boosted reset kept previous proof")
	g.checkpoint.load_fixture(g)
	t.check(not g.enhanced and g.Proof.SOURCE in g.evidence, "Boosted test changed original")
	dispose(g)
	for act in 3:
		for id in 8:
			g = Game.new()
			g.plan()
			g.act = act
			for i in 3:
				g.itinerary[i] = (id + i - act + 8) % 8
			g.preview()
			g.enhanced = true
			g.investigating = true
			g.mode = g.Mode.PLAY
			g.time = g.stage_origin + 40
			g.waves(0.01)
			g.advance_dialogue(true)
			g.tick_intro(3)
			g.step(0.7, Vector2.ZERO, false)
			var saved = g.checkpoint.capture(g, g.mode)
			g.checkpoint.pending = g.checkpoint.decode(g, g.checkpoint.encode(saved))
			g.checkpoint.fixture = true
			g.checkpoint.resume(g)
			t.check(g.mode == g.Mode.PAUSE and g.enhanced, "Visitor snapshot did not pause")
			t.check(g.visiting() and g.beat == 1 and g.boss.part == 0, "Visitor lost")
			g.tap(g.AGAIN.get_center())
			for i in 2:
				g.time += g.duration - g.phase_time - 0.01
				g.phase_time = g.duration - 0.01
				g.step(0.02, Vector2.ZERO, false)
				g.tick_intro(2)
				if not i:
					g.tick_intro(3)
			t.check(
				g.mode == g.Mode.DIALOGUE and g.boss.leaving and g.evidence.is_empty(),
				"Timeout granted proof"
			)
			g.advance_dialogue(true)
			t.check(g.mode == g.Mode.PLAY and not g.boss and not g.enemies, "Missing approach")
			g.time += 2
			g.waves(0)
			t.check(not g.enemies, "No breathing room")
			g.time += 1
			g.waves(0)
			t.check(g.enemies and not g.visiting(), "Final formation missing")
			var after = g.checkpoint.capture(g, g.mode)
			g.checkpoint.pending = g.checkpoint.decode(g, g.checkpoint.encode(after))
			g.checkpoint.resume(g)
			g.tap(g.AGAIN.get_center())
			t.check(g.approaching and g.beat == 1 and g.director.next == 45, "Approach resume")
			g.time += 26.99
			g.waves(0)
			t.check(not g.boss and g.approaching, "Early final boss")
			g.time += 0.01
			g.waves(0)
			if g.mode == g.Mode.RETREAT:
				g.tick_intro(2)
			t.check(
				g.mode == g.Mode.DIALOGUE and not g.visiting() and g.card == 0,
				"Lost handoff after timeout"
			)
			dispose(g)


static func manor_knives(t):
	var g = Game.new()
	g.checkpoint.load_fixture(g, false, false, false, true)
	g.field.emitting = true
	g.Manor.knives(g, Vector2(492, 100), 1, 0.9)
	g.field.emitting = false
	var b = g.field.bullets.back()
	var p = b.pos
	g.field.advance(0.4, g.AREA)
	t.check(b.pos == p and b.hold > 0, "Knife not suspended")
	g.checkpoint.pending = g.checkpoint.decode(
		g, g.checkpoint.encode(g.checkpoint.capture(g, g.Mode.PLAY))
	)
	g.checkpoint.resume(g)
	var resumed = g.field.bullets.back()
	t.check(
		(
			resumed.cast
			and resumed.origin == p
			and resumed.pos == p
			and is_equal_approx(resumed.hold, b.hold)
		),
		"Knife delay lost"
	)
	g.field.advance(1.0, g.AREA)
	t.check(resumed.pos != p and resumed.hold == 0, "Knife stopped permanently")
	t.check([0, 12, 26, 40, 65].map(g.Manor.location) == [0, 1, 2, 3, 4], "Manor route sequence")
	dispose(g)
