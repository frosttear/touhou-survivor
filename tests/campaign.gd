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
	road_formations(t)
	road_visitors(t)
	visitor_dialogue(t)
	spell_signatures(t)
	scarlet_phases(t)
	scarlet_survival(t)
	endurance(t)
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
			if i == 0:
				t.check(
					g.opening and g.mode == g.Mode.GIFT and not g.can_inspect(),
					"Opening treasure choice missing"
				)
				g._physics_process(0.45)
				t.key_press(g, KEY_1)
			t.check(g.card_count == i + 2 and g.mode == g.Mode.PLAY, "Depart failed")
			g.waves(0.01)
			var first = g.enemies[0]
			t.check(first.born == g.stage_origin, "Stale formation time")
			g.director.dispatch(g, 51, false)
			var n = g.enemies.filter(func(e): return e.role == g.director.ELITE).size()
			t.check(n == int(i == 2), "Elite count")
			g.time = g.stage_origin + 65
			g.step(0.02, Vector2.ZERO, false)
			for j in i + 2:
				play_card(t, g, j == 0)
			if g.mode == g.Mode.FORK:
				g.choose_trial(g.Trial.SKIP)
			if i < 2:
				t.check(g.mode == g.Mode.GIFT and g.treasures.choices.size() == 3, "Missing gift")
				g.pick_gift(0)
			else:
				t.check(g.mode == g.Mode.ENDING, "Unusable final gift")
		t.check(
			g.won and g.mode == g.Mode.ENDING and g.captures == 6 and g.survived_spells.size() == 3,
			"Incomplete run"
		)
		g._physics_process(1)
		t.key_press(g, KEY_ENTER)
		t.check(g.mode == g.Mode.RESULT, "No ending exit")
		t.check(g.upgrades == 0 and g.treasures.held.size() == 3, "Carryover failed")
	g.book = preload("res://chronicle.gd").new()
	t.check(g.book.file.load(slot) == OK, "Missing route flag")
	t.check(g.book.stamps() == 255 and g.book.earned(0) == 3, "Bad collection after reload")
	g.book.path = slot
	proof_run(t, g)
	var archive = preload("res://chronicle.gd").new()
	t.check(
		archive.file.load(slot) == OK and archive.ex_wins() == 1 and archive.earned(8) == 5,
		"EX records lost on reload"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	aid_budget(t, g)
	final_paths(t, g)
	builds(t, g)
	simulate(t, g)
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
	if g.opening:
		g.pick_gift(0)
	g.time = g.stage_origin + 40
	g.waves(0.01)
	if g.mode == g.Mode.RETREAT:
		g.tick_intro(1)
	g.advance_dialogue(true)
	for i in 2:
		g.tick_intro(3)
		t.check(g.boss.hp == [3927, 4435][i], "No enhanced visitor")
		g.damage(g.boss, g.boss.hp - 1)
		t.check(g.evidence.is_empty(), "Premature proof")
		g.damage(g.boss, 1)
		g.step(0.02, Vector2.ZERO, false)
		g.tick_intro(2)
		t.check(g.evidence == ([] if i == 0 else [g.Proof.SOURCE]), "Wrong proof timing")
	g.advance_dialogue(true)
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
	t.check(g.mode == g.Mode.GIFT and g.can_inspect(), "Authentic treasure used as forgery")
	g.pick_gift(2)
	t.check(
		(
			g.evidence.size() == 3
			and g.treasures.held.size() == 1
			and g.upgrades == 0
			and g.pending() == 1
		),
		"Fake trade missing cost"
	)
	t.check(g.mode == g.Mode.ROUTE and g.act == 1, "EX opened before act 3")
	for i in [1, 2]:
		g.depart(2)
		if g.opening:
			g.pick_gift(0)
		if i == 1:
			t.check(not g.standby and g.pending() == 1, "Investigation lost road offer")
			g.pick(0)
		g.time = g.stage_origin + 65
		g.step(0.02, Vector2.ZERO, false)
		for j in i + 2:
			play_card(t, g)
		t.check(g.mode == g.Mode.FORK, "No repeated investigation opportunity")
		g.choose_trial(g.Trial.SKIP)
		t.check(not g.can_inspect(), "Duplicate fake offered")
		if i == 1:
			g.pick_gift(0)
	t.check(g.mode == g.Mode.GATE, "EX gate missing")
	g.tap(g.RouteUI.ACCEPT.get_center())
	t.check(g.mode == g.Mode.GATE, "EX input leaked")
	g._physics_process(1)
	var earned = g.limits.duplicate()
	t.key_press(g, KEY_2)
	t.check(
		g.mode == g.Mode.GIFT and not g.in_ex and g.treasures.held.size() == 2, "No loan before EX"
	)
	g._physics_process(0.6)
	t.key_press(g, KEY_1)
	t.check(g.treasures.held.size() == 3, "Missing EX treasure")
	t.check(g.in_ex and g.mimics and not g.won and g.pact == g.Pact.NONE, "EX confirmation missing")
	t.check(not g.standby and g.upgrades == 1, "EX granted an extra aid")
	for i in 6:
		if i < 3:
			t.check(g.incident == g.itinerary[i], "EX route order")
		if i == 4:
			t.check(g.CARDS[g.mimics[0]] in g.spell_label, "Mimic mismatch")
		play_card(t, g, i == 1)
		t.check(g.limits == earned, "EX added aid")
	t.check(
		g.mode == g.Mode.ENDING and g.won and g.book.ex_wins() == 1 and g.book.earned(8) == 5,
		"EX end"
	)
	t.check(g.book.history()[0][8] == "真结局" and g.stats.title(g) != "无瑕收取", "Lost true ending")
	g.tap(g.RouteUI.CONTINUE.get_center())
	t.check(g.mode == g.Mode.ENDING, "Ending input leak")
	g._physics_process(1)
	g.tap(g.RouteUI.CONTINUE.get_center())
	g.book.finish(g)
	t.check(g.mode == g.Mode.RESULT and g.book.history()[1][8] != "真结局", "Double finish")
	g.plan()
	g.act = 2
	g.evidence = [0, 1, 2]
	g.end_investigation()
	g.page_guard = 0
	t.key_press(g, KEY_1)
	t.check(g.mode == g.Mode.ENDING and not g.in_ex and g.book.ex_wins() == 1, "Decline EX")
	g.plan()
	g.act = 2
	g.evidence = [0, 1, 2]
	g.end_investigation()
	g.enter_ex()
	# Avoid the lethal-hit ward when testing EX defeat.
	g.pick_gift(2)
	g.mode = g.Mode.PLAY
	g.hp = 1
	g.life = 0
	g.inv = 0
	g.hurt()
	t.check(not g.won and g.mode == g.Mode.RESULT and g.book.ex_wins() == 1, "Failed EX")
	g.book.finish(g)
	t.check(g.book.history()[0][8] == "EX 止步", "Wrong loss label")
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
		if g.opening:
			g.pick_gift(0)
		t.check(
			g.roster.size() == 13 and g.roster.all(func(id): return g.roster.count(id) == 1),
			"Invalid partner pool"
		)
		g.limits = [0]
		g.draft()
		var held = g.offers.duplicate()
		g.begin_gift()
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
		g.nominate(g.treasures.held[0])
		t.check(g.mode == g.Mode.NOMINATE, "Repeated treasure")
		var candidate = g.treasures.alternatives(2).back()
		g.fork_guard = 0
		g.tap(g.ally_box(candidate).get_center())
		t.check(
			g.treasures.choices[2] == candidate and g.mode == g.Mode.GIFT and g.offers == held,
			"Nomination lost"
		)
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
		if g.opening:
			g.pick_gift(0)
		g.card = g.card_count - 1
		g.begin_card()
		play_card(t, g)
	t.check(not g.bond_enabled[6] and not g.bond_enabled[7], "Early event")
	g.plan()
	g.itinerary = [0, 1, 2]
	g.preview()
	g.depart(2)
	if g.opening:
		g.pick_gift(0)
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


# Accelerate menus only. Run actual attacks and projectile integration. The
# invulnerable pilot checks flow and field limits, not player difficulty.
static func simulate(t, g):
	seed(7310)
	g.book = preload("res://chronicle.gd").new()
	g.book.unlock_investigation()
	g.plan()
	g.hard = true
	g.treasures.deck = range(g.Treasures.NAMES.size())
	g.itinerary = [1, 4, 6]
	g.preview()
	var peak = 0
	var ex_start = 0.0
	for frame in 60 * 980:
		match g.mode:
			g.Mode.ROUTE:
				g.enhanced = g.Proof.SOURCE not in g.evidence
				g.depart(2)
			g.Mode.PLAY:
				if g.standby and not g.trial_active:
					g.deploy_gift(0)
				if g.offers and not g.trial_active:
					g.pick(0)
				g.inv = 10
				if g.trial_active:
					g.step(1.0 / 60, Vector2.ZERO, false)
					continue
				var axis = sin(g.time * 2.4)
				for e in g.enemies:
					if e.get("warden", false):
						axis = clampf((e.p.x - g.player.x) / 10, -1, 1)
				g.step(1.0 / 60, Vector2(axis, 0), true)
				peak = maxi(peak, g.field.bullets.size())
			g.Mode.RETREAT, g.Mode.FINALE, g.Mode.DECLARE:
				g.tick_intro(3)
			g.Mode.DIALOGUE:
				g.advance_dialogue(true)
			g.Mode.FORK:
				g.choose_trial(g.Trial.SKIP if g.Proof.ECHO in g.evidence else g.Trial.SAFE)
			g.Mode.GIFT:
				g.inspecting = g.can_inspect()
				g.pick_gift(2 if g.inspecting else 0)
			g.Mode.GATE:
				ex_start = g.time
				g.enter_ex()
			_:
				break
	t.check(
		g.mode == g.Mode.ENDING and g.in_ex and g.won,
		"Timed run stalled at " + str([g.mode, g.act, g.card, g.evidence])
	)
	t.check(peak < g.Field.LIMIT, "Field overflow")
	print("Route seconds, EX seconds, max projectiles ", [ex_start, g.time - ex_start, peak])


static func aid_budget(t, g):
	g.book = preload("res://chronicle.gd").new()
	g.plan()
	g.investigating = false
	for chapter in 3:
		g.depart(2)
		if g.opening:
			g.pick_gift(0)
		var base = g.kills
		var steps = [5, 35, 80, 125] if chapter == 0 else [23, 60, 105, 150]
		for threshold in steps:
			g.kills = base + threshold - 1
			g.draft()
			t.check(g.pending() == 0 and g.offers.is_empty(), "Early aid")
			g.kills += 1
			g.draft()
			t.check(g.pending() == 1 and g.offers.size() == 3, "Missing aid at threshold")
			g.pick(0)
		g.kills += 50
		t.check(g.pending() == 0, "Fifth road aid")
		g.card = g.card_count - 1
		g.complete_phase()
		t.check(g.pending() == 0 and not g.offers, "Clear added a road offer")
		if chapter == 2:
			t.check(g.mode == g.Mode.FORK, "First clear lost trial")
			g.choose_trial(g.Trial.SKIP)
			t.check(g.won and not g.in_ex and g.mode == g.Mode.ENDING, "First clear should end")
		else:
			g.pick_gift(0)
		t.check(g.upgrades == 4 * (chapter + 1) and not g.standby, "Incorrect chapter budget")
	t.check(g.limits.size() == 12 and g.pending() == 0, "Incorrect campaign cap")


static func final_paths(t, g):
	for mask in 8:
		for outcome in 4:
			g.book = preload("res://chronicle.gd").new()
			g.book.unlock_investigation()
			g.plan()
			g.act = 2
			g.preview()
			g.depart(2)
			for proof in 3:
				if mask & (1 << proof):
					g.evidence.append(proof)
			var had_fake = g.Proof.FAKE in g.evidence
			var had_echo = g.Proof.ECHO in g.evidence
			var source = g.Proof.SOURCE in g.evidence
			for i in 2 if had_fake else 3:
				g.treasures.take(g)
			g.card = 3
			g.complete_phase()
			t.check(g.mode == g.Mode.FORK, "Final endurance unavailable")
			var success = outcome >= 2
			if outcome == 0:
				g.choose_trial(g.Trial.SKIP)
			else:
				g.choose_trial(g.Trial.BOLD if outcome == 3 else g.Trial.SAFE)
				g.trial_time = g.TRIAL_SECONDS if success else 0
				g.trial_grazes = 8
				g.finish_trial()
			var bonus = [0, 0, 1500, 3500][outcome]
			t.check(g.final_trial_bonus() == bonus and not g.reward_available, "Wrong trial reward")
			var score = g.stats.score(g)
			var complete = g.trial_success
			g.trial_success = false
			t.check(g.stats.score(g) == score - bonus, "Bonus not applied exactly once")
			g.trial_success = complete
			t.check(g.treasures.choices.is_empty(), "Premature deal")
			if not source or not (had_echo or success):
				t.check(
					g.mode == g.Mode.ENDING and g.won and g.book.history().size() == 1,
					"Missing proof did not end"
				)
				continue
			t.check(g.mode == g.Mode.GATE and not g.won, "Missing EX decision")
			g.page_guard = 0
			g.tap(g.RouteUI.ACCEPT.get_center())
			if had_fake:
				t.check(
					g.mode == g.Mode.GIFT and g.treasures.choices.size() == 3, "EX loan missing"
				)
				g.pick_gift(0)
			t.check(
				(
					g.in_ex
					and g.evidence.size() == 3
					and g.treasures.held.size() == 3
					and g.final_trial_bonus() == bonus
				),
				"EX trade or score mismatch"
			)


static func road_formations(t):
	var g = Scene.new()
	for act in 3:
		g.act = act
		for hard in [false, true]:
			g.hard = hard
			var reference = []
			var wings = []
			var ranks = []
			for id in g.Incidents.NAMES.size():
				g.incident = id
				for replay in 2:
					g.director.section = -1
					g.enemies.clear()
					g.player = Vector2(200 + replay * 550, 570)
					g.director.dispatch(g, g.BOSS_AT, false)
					var schedule = []
					var wing = []
					var rank = []
					for e in g.enemies:
						schedule.append([e.born, e.role, e.cd])
						t.check(g.AREA.has_point(e.slot), "Formation outside field")
						if e.route == 1:
							wing.append(e.slot)
						if e.route == 2:
							rank.append(e.slot)
					if reference.is_empty():
						reference = schedule
					t.check(reference == schedule, "Incident changed wave timing or enemy roles")
					if replay == 0:
						t.check(
							wing not in wings and rank not in ranks, "Duplicate incident formation"
						)
						wings.append(wing)
						ranks.append(rank)
					else:
						t.check(
							wing == wings[id] and rank == ranks[id], "Formation changed on replay"
						)
	g.field.free()
	g.hud.free()
	g.free()


static func road_visitors(t):
	var g = Scene.new()
	var road = g.director.Road
	for act in 3:
		for id in g.Incidents.NAMES.size():
			var normal = 0
			for boosted in [false, true]:
				g.plan()
				g.act = act
				g.incident = id
				g.investigating = true
				g.enhanced = boosted
				g.director.section = -1
				g.mode = g.Mode.PLAY
				g.time = g.stage_origin + 39.99
				g.waves(0.01)
				t.check(not g.visiting(), "Visitor too early")
				g.time = g.stage_origin + 40
				g.waves(0.01)
				if g.mode == g.Mode.RETREAT:
					g.tick_intro(1)
				t.check(
					g.mode == g.Mode.DIALOGUE and g.boss.guest == road.visitor(id, act),
					"Missing visitor"
				)
				g.advance_dialogue(true)
				g.hp = 2
				for part in 2:
					t.check(
						g.mode == g.Mode.DECLARE and g.boss.part == part,
						"Missing visitor declaration"
					)
					g.advance_dialogue(true)
					t.check(g.mode == g.Mode.DECLARE, "Skipped declaration")
					g.tick_intro(3)
					g.phase_time = 0.7
					g.spell_wave()
					var shots = g.field.bullets.size()
					t.check(
						(
							shots > 0
							and (
								g.boss.hp
								== (roundi(
									(
										([2805, 4290, 5775][act] + 363 * part)
										* (1.4 if boosted else 1.0)
									)
								))
							)
						),
						"Silent visitor"
					)
					if part == 0:
						if boosted:
							t.check(shots == normal + 7, "Missing challenge shots")
						else:
							normal = shots
					g.damage(g.boss, g.max_health)
					g.step(0.01, Vector2.ZERO, false)
					g.tick_intro(2)
					if part == 0:
						t.check(g.hp == 2 and g.evidence.is_empty(), "First spell rewarded")
				t.check(
					(
						g.mode == g.Mode.DIALOGUE
						and g.boss.leaving
						and g.hp == 4
						and (g.Proof.SOURCE in g.evidence) == boosted
					),
					"Visitor outcome"
				)
				g.advance_dialogue(true)
				g.step(0.01, Vector2.ZERO, false)
				t.check(g.mode == g.Mode.PLAY and not g.boss, "Repeated visitor")
	g.field.free()
	g.hud.free()
	g.free()


static func spell_signatures(t):
	var g = Scene.new()
	g.plan()
	g.act = 2
	g.hard = true
	var peak = 0
	for id in 8:
		g.incident = id
		var signatures = []
		for index in 4:
			g.card = index
			g.begin_card()
			var pattern = []
			for frame in 360:
				g.phase_time = frame * 0.1
				var before = g.field.bullets.size()
				g.spell_wave()
				if g.field.bullets.size() > before and pattern.size() < 3:
					var b = g.field.bullets[before]
					pattern.append(
						[b.pos, b.velocity, b.bend, b.spin, g.field.bullets.size() - before]
					)
				peak = maxi(peak, g.field.bullets.size())
				g.field.advance(0.1, g.AREA)
			t.check(
				pattern.size() == 3 and pattern not in signatures,
				"Missing spell variation %d/%d" % [id, index]
			)
			signatures.append(pattern)
	t.check(peak < g.Field.LIMIT, "Spell field full")
	print("Hard spell peak ", peak)
	g.field.free()
	g.hud.free()
	g.free()


static func endurance(t):
	var g = Scene.new()
	var slot = "user://endurance-%d.cfg" % Time.get_ticks_usec()
	g.book.path = slot
	for i in 5:
		g.plan()
		g.act = 2
		g.mode = g.Mode.FORK
		g.choose_trial(g.Trial.BOLD if i >= 3 else g.Trial.SAFE)
		g.trial_time = 0 if i == 0 else g.TRIAL_SECONDS
		g.trial_hits = 1 if i == 1 else 0
		g.trial_grazes = 8
		g.finish_trial()
		t.check(
			g.mode == g.Mode.ENDING and g.book.endurance_marks() == [0, 1, 3, 7, 7][i],
			"Wrong endurance marks"
		)
		t.check(
			g.book.last_result.endurance.size() == [0, 1, 1, 1, 0][i],
			"Duplicate or missing endurance notice"
		)
		g.book = preload("res://chronicle.gd").new()
		g.book.path = slot
		t.check(
			g.book.file.load(slot) == OK and g.book.endurance_marks() == [0, 1, 3, 7, 7][i],
			"Lost achievements"
		)
		t.check(
			g.book.history()[0][9].endurance.size() == [0, 1, 1, 1, 0][i],
			"Achievement history missing"
		)
	DirAccess.remove_absolute(slot)
	g.field.free()
	g.hud.free()
	g.free()


static func scarlet_phases(t):
	var g = Scene.new()
	g.checkpoint.load_fixture(g, false, true)
	for act in 3:
		g.duration = 26 + act * 5
		for cut in [1, 2]:
			g.phase_time = cut * g.duration / 3.0 - 0.001
			t.check(g.Scarlet.verse(g) == cut - 1, "Early verse")
			g.phase_time += 0.001
			t.check(g.Scarlet.verse(g) == cut, "Late verse")
	t.check(
		g.incident == 0 and g.itinerary[2] == 0 and g.card_count == 4 and g.mode == g.Mode.DIALOGUE,
		"Wrong scarlet start"
	)
	for i in 4:
		g.card = i
		for low_hp in [false, true]:
			g.begin_card()
			g.mode = g.Mode.PLAY
			if low_hp:
				g.boss.hp = 1
			var patterns = []
			for stage in 3:
				if stage:
					g.phase_time = stage * g.duration / 3.0 - 0.01
					g.spell_wave()
					t.check(g.boss.get("verse", 0) == stage - 1, "HP or early clock changed attack")
					g.field.clear()
					g.phase_time = stage * g.duration / 3.0
					g.spell_wave()
					t.check(g.boss.verse == stage and not g.beat, "Scarlet transition missed")
				g.phase_time += 0.7
				g.spell_wave()
				var shape = []
				for b in g.field.bullets:
					shape.append([b.pos, b.velocity, b.spin, b.bend])
				t.check(shape.size() > 0 and shape not in patterns, "Unchanged scarlet attack")
				patterns.append(shape)
				g.field.clear()
			g.phase_time = g.duration - 0.01
			g.step(0.02, Vector2.ZERO, false)
			t.check(g.mode == g.Mode.FINALE and g.finale.timeout, "Scarlet timeout reset")
			g.finale = null
	g.checkpoint.resume(g)
	t.check(g.card == 0 and g.incident == 0 and g.phase_time == 0 and g.beat == 0, "Scarlet reset")
	g.mode = g.Mode.PLAY
	g.phase_time = 12.0
	g.spell_wave()
	g.phase_time += 0.8
	g.spell_wave()
	var data = g.checkpoint.capture(g, g.mode)
	g.checkpoint.pending = g.checkpoint.decode(g, g.checkpoint.encode(data))
	g.checkpoint.resume(g)
	t.check(g.boss.verse == 1 and g.phase_time == 12.8 and g.beat == 1, "Lost scarlet clock")
	g.field.free()
	g.hud.free()
	g.free()


static func scarlet_survival(t):
	var g = Scene.new()
	g.checkpoint.load_fixture(g, false, true, true)
	g.advance_dialogue(true)
	var passed = g.survived_spells.size()
	for card in 4:
		t.check(g.mode == g.Mode.DECLARE and card == g.card, "Missing scarlet declaration")
		g.tick_intro(2)
		var fired = [0, 0, 0]
		for frame in 2162:
			g.inv = 1
			var before = g.beat
			g.step(1.0 / 60, Vector2.ZERO, false)
			if g.mode != g.Mode.PLAY:
				break
			if g.beat > before:
				fired[g.Scarlet.verse(g)] += 1
		t.check(
			fired == [7, 8, 9] and g.boss.hp == g.max_health,
			"Incomplete no-damage pattern: " + str(fired)
		)
		t.check(g.mode == g.Mode.FINALE and g.finale.timeout, "No-damage clear failed")
		g.tick_intro(2)
	t.check(
		g.mode == g.Mode.FORK and g.survived_spells.size() == passed + 4, "Failed to reach trial"
	)
	g.checkpoint.load_fixture(g)
	t.check(not g.watch_scarlet and g.incident == 2, "Test setting leaked")
	g.field.free()
	g.hud.free()
	g.free()


static func visitor_dialogue(t):
	var g = Scene.new()
	var story = g.director.Road.Dialogue
	var openings = []
	g.plan()
	for incident in 8:
		g.incident = incident
		for act in 3:
			g.act = act
			for hero in 2:
				g.hero = hero
				g.investigating = false
				g.enhanced = false
				g.evidence = []
				var text = story.opening(g)
				t.check(text[1][0] == hero and text not in openings, "Dialogue repeated")
				openings.append(text)
				g.investigating = true
				var variants = []
				for mask in 8:
					g.evidence = []
					for proof in 3:
						if mask & (1 << proof):
							g.evidence.append(proof)
					var variant = story.opening(g)
					t.check(variant != text and variant not in variants, "Investigation line")
					variants.append(variant)
					for line in variant:
						t.check(line[1].length() <= 31, "Dialogue overflow " + line[1])
				g.enhanced = true
				var win = story.closing(g, true)
				var survived = story.closing(g, false)
				t.check(
					win[0] != survived[0] and win[1] != survived[1] and win[1][0] == hero,
					"Proof response"
				)
	g.field.free()
	g.hud.free()
	g.free()
