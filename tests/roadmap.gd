extends RefCounted
const Scene = preload("res://main.gd")


static func run(t):
	var g = Scene.new()
	drills(t, g)
	links(t, g)
	planning(t, g)
	events(t, g)
	tempo(t, g)
	formations(t, g)
	duos(t, g)
	draft_checks(t, g)
	awaken_checks(t, g)
	ceasefire_checks(t, g)
	seasons(t, g)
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


static func planning(t, g):
	g.plan()
	g.itinerary = [0, 1, 2]
	g.preview()
	g.page_guard = 0
	g.RouteUI.key(g, KEY_P)
	var p = g.planner
	g.tap(p.box(0).get_center())
	g.RouteUI.key(g, KEY_A)
	g.tap(p.BACK.get_center())
	t.check(p.order == [0] and p.automatic and not p.opened, "planning inputs")
	g.mode = g.Mode.PLAY
	g.offers = [0, 1, 2]
	t.check(p.choice(g) == -1, "tie")
	g.offers = [2, 3, 4]
	t.check(p.choice(g) == -1, "miss")
	g.offers.clear()
	g.roster = [0, 2, 3]
	g.kills = 5
	g.limits = [5]
	g.draft()
	t.check(g.levels[0] == 1 and g.upgrades == 1 and not g.offers, "auto pick")
	var tr = g.treasures
	for id in [tr.WATCH, tr.BELL, tr.LOTUS]:
		tr.take(g, tr.deck.find(id))
	g.timers[0] = 3.5
	g.apply_aid(1)
	t.check(g.timers[0] == 1.5, "resonance")
	g.sp = 0
	for i in 6:
		g.director.spawn(g, g.director.ELITE, 0)
		g.damage(g.enemies.back(), 9999)
	t.check(tr.benefits.get("chain", 0) == 12, "chain")
	g.director.spawn(g, g.director.ELITE, 0)
	var e = g.enemies.back()
	g.freeze = 1
	g.damage(e, 100)
	var hp = e.hp
	tr.release(g)
	t.check(hp == e.hp, "early release")
	g.freeze = 0
	tr.release(g)
	tr.release(g)
	t.check(e.hp == hp - 30, "release once")
	var c = g.checkpoint
	c.pending = c.decode(g, c.encode(c.capture(g, g.mode)))
	c.resume(g)
	t.check(g.planner.automatic and g.planner.order == [0], "planning restore")


static func reload_game(g):
	var c = g.checkpoint
	c.pending = c.decode(g, c.encode(c.capture(g, g.mode)))
	c.resume(g)
	if g.mode == g.Mode.PAUSE:
		g.mode = g.Mode.PLAY
	g.page_guard = 0


static func events(t, g):
	var seen = []
	for a in 8:
		for b in 8:
			if a == b:
				continue
			g.plan()
			g.itinerary = [a, b, (b + 2) % 8 if (b + 1) % 8 == a else (b + 1) % 8]
			g.act = 1
			g.levels[2] = 1
			g.treasures.take(g, g.treasures.deck.find(g.Treasures.LOTUS))
			g.preview()
			if g.detour.story not in seen:
				seen.append(g.detour.story)
	t.check(seen.size() == 4, "event distribution")
	for kind in 6:
		g.plan()
		g.act = 1
		g.sp = 0
		g.levels[2] = 1
		g.treasures.take(g, g.treasures.deck.find(g.Treasures.LOTUS))
		g.preview()
		g.page_guard = 0
		var d = g.detour
		if kind >= 2:
			d.story = kind
		g.RouteUI.key(g, KEY_Y)
		g.tap(d.box(mini(kind, 2)).get_center())
		reload_game(g)
		t.check(
			g.detour.chosen == kind and g.detour.story == d.story and g.detour.gift == d.gift,
			"saved fork"
		)
		g.depart(2)
		if kind == d.TRADE:
			t.check(g.treasures.held == [d.gift], "exchange")
		if kind == d.VISITOR:
			t.check(g.sp == 30, "visitor")
		if kind == d.PARTNER:
			t.check(g.levels[2] == 2, "partner")
		if kind == d.CLUE:
			for j in 13:
				g.graze_cd = 0
				g.graze()
			t.check(g.detour.points == 5000, "clue reward")
		if kind == d.ELITE:
			g.time = g.stage_origin + 26
			g.director.dispatch(g, 26, false)
			var elite = g.enemies.filter(func(e): return e.get("detour", false))
			t.check(elite.size() == 1 and elite[0].hp == 2400, "elite spawn")
			g.time = g.stage_origin + 40
			t.check(not g.detour.active(g, d.ELITE), "late reward")
			g.time -= 0.01
			g.damage(elite[0], 2400)
			t.check(g.detour.points == 8000, "elite points")
		var state = [g.levels.duplicate(), g.treasures.held.duplicate(), g.sp, g.stats.score(g)]
		reload_game(g)
		g.detour.depart(g)
		t.check(
			g.detour.departed and state == [g.levels, g.treasures.held, g.sp, g.stats.score(g)],
			"event repeated"
		)


static func tempo(t, g):
	for act in 3:
		g.plan()
		g.act = act
		g.preview()
		g.depart(2)
		if g.opening:
			g.pick_gift(0)
		for i in 4:
			g.time = g.stage_origin + [7, 17, 28, 38][i]
			g.waves(0)
			t.check(g.pending() == i + 1, "aid guarantee without kills")
		for role in [0, 1, 5]:
			g.director.place(g, role, Vector2(492, 170), 1)
			t.check(
				(
					g.enemies.back().hp
					== [[14, 18, 22], [45, 70, 110], [800, 1200, 1800]][[0, 1, 5].find(role)][act]
				),
				"road health"
			)
		g.begin_card()
		t.check(g.max_health == [2805, 4290, 5775][act], "boss health")


static func formations(t, g):
	g.plan()
	var d = g.director
	d.section = 1
	d.wave = 0
	d.next = 12
	d.lake_wave(g)
	var wings = g.enemies.filter(func(e): return e.role == d.FAN)
	t.check(
		wings.size() == 2 and absf(wings[0].stagger - wings[1].stagger) > 0.5, "staggered wings"
	)
	g.time = 13.6
	for e in wings:
		d.lake_move(g, e)
	t.check(wings[0].rounds + wings[1].rounds == 1, "simultaneous wings")
	g.clear_arena()
	d.section = 2
	d.next = 26
	d.place(g, d.ELITE, Vector2(492, 130), 1)
	var elite = g.enemies.back()
	elite.detour = true
	var gaps = []
	for i in 3:
		g.field.clear()
		g.time = 27.2 + i * 1.8
		d.lake_move(g, elite)
		var angle = elite.gate
		gaps.append(angle)
		var aim = elite.locked
		g.player.x += 50
		g.time += 0.5
		d.lake_move(g, elite)
		t.check(g.field.bullets.size() == 52, "petal and aimed volleys")
		for j in 45:
			t.check(
				absf(angle_difference(g.field.bullets[j].velocity.angle(), angle)) > 0.25,
				"closed gate"
			)
		t.check(
			absf(angle_difference(g.field.bullets[48].velocity.angle(), aim)) < 0.001,
			"late tracking"
		)
	t.check(gaps[0] < gaps[2] and gaps[1] > gaps[2], "missing alternation")


static func duos(t, g):
	var covered = []
	for pair in g.BONDS:
		for n in 2:
			if pair[n] not in covered:
				covered.append(pair[n])
	t.check(covered.size() == g.ALLIES.size(), "missing partner")
	for i in range(9, g.BONDS.size()):
		var previous = 0
		for level in [1, 2]:
			g.plan()
			var pair = g.BONDS[i]
			var chapter = 0
			for c in 8:
				if pair[0] in g.GROUPS[c]:
					chapter = c
			g.itinerary = [chapter, (chapter + 1) % 8, (chapter + 2) % 8]
			g.preview()
			g.mode = g.Mode.PLAY
			g.levels[pair[0]] = level
			g.levels[pair[1]] = 1
			g.director.spawn(g, g.director.ELITE, 0)
			var e = g.enemies[0]
			e.p = g.player + Vector2.UP * 160
			e.hp = 5000
			g.timers.fill(4)
			g.timers[pair[0]] = 0
			if i == 15:
				g.stack = g.counter_threshold() - 1
				g.graze()
			elif i == 16:
				g.sp = 100
				g.spell()
			else:
				g.attacks(0.01)
			t.check(
				g.reactions[i] == 1 and g.triggers[i] == level - 1 and g.link_damage[i] > previous,
				"duo " + str(i)
			)
			t.check(g.book.state(i) == g.book.FOUND + level - 1, "discovery " + str(i))
			previous = g.link_damage[i]
			g.mode = g.Mode.RESULT
			g.book.finish(g)
			t.check(i in g.book.history()[0][9].links, "duo history")
	g.plan()
	g.itinerary = [0, 1, 2]
	g.preview()
	g.bond_enabled.fill(true)
	g.page_guard = 0
	var p = g.planner
	g.RouteUI.key(g, KEY_P)
	g.RouteUI.key(g, KEY_TAB)
	g.tap(p.box(0).get_center())
	t.check(p.order == [9], "planner next page")
	var c = g.checkpoint
	var data = c.capture(g, g.mode)
	for key in ["bond_enabled", "link_until", "link_damage", "triggers", "reactions"]:
		data.state[key] = data.state[key].slice(0, 9)
	c.pending = c.decode(g, c.encode(data))
	c.resume(g)
	t.check(g.bond_enabled[9] and not g.bond_enabled[21] and g.link_damage.size() == 23, "old save")
	g.book = preload("res://chronicle.gd").new()
	g.plan()
	for a in 8:
		for b in 8:
			for k in 8:
				if a == b or a == k or b == k:
					continue
				g.itinerary = [a, b, k]
				g.preview()
				for id in g.roster.slice(4):
					t.check(
						g.planner.options(g).any(func(i): return id in g.BONDS[i]),
						"unpaired recruit " + str(id)
					)


static func seasons(t, g):
	var d = g.journal.lab
	d.preview_all = true
	d.infinite = true
	d.shooting = false
	for id in [1, 2]:
		d.incident = id
		for target in 4:
			d.target = target
			d.single = -1
			var names = d.names(g)
			d.start(g)
			for card in names.size():
				t.check(
					g.mode == g.Mode.DECLARE and names[card] in g.spell_label, "wrong declaration"
				)
				g.tick_intro(3)
				var counts = [0, 0, 0]
				for frame in int(ceil(g.duration * 10)):
					if g.mode != g.Mode.PLAY:
						break
					var before = g.beat
					g.step(0.1, Vector2.ZERO, false)
					if g.beat > before:
						counts[g.boss.get("verse", 0)] += 1
					t.check(g.field.bullets.size() < g.Field.LIMIT, "season overflow")
				if g.mode == g.Mode.PLAY:
					g.step(0.1, Vector2.ZERO, false)
				t.check(
					counts == ([7, 8, 9] if target == 3 else [8, 0, 0]),
					"full seasonal phrases " + str(counts)
				)
				t.check(
					g.mode == g.Mode.FINALE and g.finale.timeout and g.boss.hp == g.max_health,
					"survival"
				)
				g.tick_intro(3)
			t.check(g.mode == g.Mode.RESULT and g.won and g.captures == 0, "seasonal endurance")
			g.return_home()
	g.plan()
	g.itinerary = [0, 1, 2]
	g.act = 2
	g.preview()
	g.card = 3
	g.card_count = 4
	g.begin_card()
	g.mode = g.Mode.PLAY
	g.phase_time = 24.8
	g.spell_wave()
	t.check(g.boss.verse == 2 and g.field.bullets[0].hold > 0, "delayed moon")
	var saved = g.field.bullets[0].hold
	reload_game(g)
	t.check(g.boss.verse == 2 and g.beat == 1 and g.field.bullets[0].hold == saved, "moon resume")
	g.spell_wave()
	t.check(g.beat == 1, "moon duplicated")


static func ceasefire_checks(t, g):
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F
	var d = g.journal.lab
	d.preview_all = true
	d.incident = 1
	d.target = 3
	d.single = 0
	d.shooting = true
	d.infinite = true
	g.hero = 0
	for action in ["clean", "toggle", "skill", "spell", "hit"]:
		d.start(g)
		g.handle_input(key)
		g.tick_intro(3)
		t.check(g.ceasefire and g.silent_ok, "Declare ceasefire")
		match action:
			"toggle":
				g.handle_input(key)
				g.tap(g.fire_box().get_center(), 2)
			"skill":
				g.inv = 0
				g.skill_cd = 0
				g.activate()
				t.check(g.inv > 0 and g.skill_cd > 0, "Ceasefire skill")
			"spell":
				g.inv = 0
				g.sp = 100
				g.spell()
				t.check(g.inv > 0 and g.sp == 0, "Ceasefire spell")
			"hit":
				g.inv = 0
				g.hurt()
		t.check(g.ceasefire and g.silent_ok == (action == "clean"), "Eligibility " + action)
		g.phase_time = g.duration - 0.01
		g.step(0.02, Vector2.ZERO, false)
		g.tick_intro(3)
		t.check(
			g.won and g.silent_count == int(action == "clean") and not g.captures,
			"Timeout " + action
		)
	g.return_home()
	g.plan()
	g.depart(2)
	if g.opening:
		g.pick_gift(0)
	g.mode = g.Mode.PLAY
	g.inv = 0
	g.sp = 0
	g.director.place(g, 5, g.player + Vector2.UP * 130, 1)
	var e = g.enemies.back()
	var hp = e.hp
	g.levels.fill(2)
	g.timers.fill(0)
	g.pact = g.Pact.MIST
	g.field.fan(g.player + Vector2.UP * 80, 0, 4, 0, 0)
	g.set_ceasefire(true)
	g.attacks(0.1)
	for i in 12:
		g.graze_cd = 0
		g.graze()
	t.check(
		g.sp > 0 and not g.counters and g.shots.is_empty() and e.hp == hp, "Passive fire suppressed"
	)
	t.check(g.inv == 0 and g.field.bullets[0].alive, "Toggle protection leak")
	g.apply_aid(2)
	t.check(g.inv > 0 and not g.field.bullets[0].alive, "Manual aid protection")
	g.pause_game()
	g.tap(g.PAUSED_FIRE.get_center())
	t.check(not g.ceasefire and g.mode == g.Mode.PAUSE, "Pause fire")
	g.mode = g.Mode.PLAY
	g.trial_active = true
	g.handle_input(key)
	t.check(not g.ceasefire and not g.fire_box().has_area(), "Endurance lock")
	g.trial_active = false
	g.set_ceasefire(true)
	g.silent_count = 2
	reload_game(g)
	t.check(g.ceasefire and g.silent_count == 2, "Ceasefire resume")
	g.begin_card()
	g.advance_dialogue(true)
	g.tick_intro(3)
	reload_game(g)
	t.check(g.silent_ok and g.ceasefire, "Resume during clean card")
	g.hero = 1
	g.skill_cd = 0
	var before = g.boss.hp
	g.activate()
	g.magic.step(g, 0.12)
	t.check(g.boss.hp < before and g.ceasefire and not g.silent_ok, "Manual laser during ceasefire")
	var c = g.checkpoint
	var old = c.capture(g, g.mode)
	for key_name in ["ceasefire", "silent_ok", "silent_count"]:
		old.erase(key_name)
	c.pending = c.decode(g, c.encode(old))
	c.resume(g)
	t.check(not g.ceasefire and not g.silent_ok and not g.silent_count, "Legacy fire defaults")
	g.set_ceasefire(true)
	g.plan()
	t.check(not g.ceasefire and not g.silent_count, "Fresh run")


static func draft_checks(t, g):
	g.book = preload("res://chronicle.gd").new()
	g.plan()
	for a in 8:
		for b in 8:
			for c in 8:
				if a == b or a == c or b == c:
					continue
				g.itinerary = [a, b, c]
				g.act = 0
				g.preview()
				g.mode = g.Mode.PLAY
				g.levels.fill(0)
				g.limits = [0]
				g.upgrades = 0
				g.offers.clear()
				var ids = g.candidates()
				for id in g.roster:
					t.check(
						(id in ids) == (not g.inspection_links(id).is_empty()),
						"Route pairing " + str(g.itinerary)
					)
				g.draft()
				t.check(
					g.offers.size() == 3 and g.offers.all(func(id): return id in ids),
					"Opening draw"
				)
				g.levels[g.offers[0]] = 1
				g.offers.clear()
				g.draft()
				t.check(
					g.offers.any(func(id): return not g.bond_changes(id).is_empty()),
					"Missing formation"
				)
				var stored = g.offers.duplicate()
				g.draft()
				t.check(g.offers == stored, "Rerolled existing aid")
				g.levels.fill(1)
				g.levels[2] = 3
				g.offers.clear()
				g.draft()
				t.check(
					(
						2 not in g.offers
						and g.offers.any(func(id): return not g.bond_changes(id).is_empty())
					),
					"Missing awakening"
				)
	g.itinerary = [1, 2, 4]
	g.preview()
	t.check(0 not in g.candidates() and 4 not in g.candidates(), "Unpaired core aid")


static func awaken_checks(t, g):
	g.plan()
	g.itinerary = [2, 6, 7]
	g.preview()
	g.depart(2)
	if g.opening:
		g.pick_gift(0)
	g.mode = g.Mode.PLAY
	g.treasures.held.clear()
	g.bond_enabled.fill(true)
	g.levels.fill(2)
	for x in [0, 160, 320, 480, 640]:
		g.director.add_enemy(g, 5, Vector2(190 + x, 220))
		g.enemies.back().hp = 5000
	var first = g.enemies[0]
	g.Duo.fire(g, 19, first)
	t.check(g.link_damage[19] == 38 + 3 * 29 and g.enemies[4].hp == 5000, "Chain range")
	g.focus = false
	g.Duo.fire(g, 21, first)
	var wide = g.link_damage[21]
	g.focus = true
	var before = first.hp
	g.Duo.fire(g, 21, first)
	t.check(wide > 82 and before - first.hp == 82 and g.link_damage[21] - wide == 82, "Dance mode")
	g.enemies = [first]
	before = first.hp
	g.Duo.fire(g, 19, first)
	t.check(before - first.hp == 66, "Isolated lightning")
	g.sp = 97
	g.skill_cd = 0.2
	g.Duo.fire(g, 11, first)
	t.check(
		(
			g.sp == 100
			and g.duo_totals.moon == 3
			and is_equal_approx(g.duo_totals.saved, 0.2)
			and g.skill_cd == 0
		),
		"Overflow cap"
	)
	reload_game(g)
	t.check(
		g.duo_totals.moon == 3 and is_equal_approx(g.duo_totals.saved, 0.2), "Resource checkpoint"
	)
	g.bond_enabled[16] = true
	g.field.fan(g.player, 0, 72, 0, 0)
	g.sp = 100
	g.spell()
	t.check(g.duo_totals.lotus == 30 and g.sp == 30, "Lotus refund")
	t.check(g.book.report(g.book.snapshot(g)).duo_totals == g.duo_totals, "Resource history")
	g.plan()
	t.check(g.duo_totals.moon == 0 and not g.duo_totals.lotus, "Reset bonus")
