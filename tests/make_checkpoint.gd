extends SceneTree


# Rebuild the fixed Web test slot through the normal chapter and reward flow.
func _initialize():
	var g = preload("res://main.gd").new()
	seed(7310)
	g.book.unlock_investigation()
	g.plan()
	g.treasures.rng.seed = 313
	g.treasures.deck = range(g.Treasures.NAMES.size())
	g.itinerary = [0, 1, 2]
	g.preview()
	var ok = false
	for frame in 60 * 500:
		match g.mode:
			g.Mode.ROUTE:
				g.enhanced = g.act < 2 and g.Proof.SOURCE not in g.evidence
				g.depart(2)
			g.Mode.PLAY:
				if g.act == 2:
					g.step(1.0 / 60, Vector2.ZERO, false)
					if g.director.section == 0 and g.director.wave == 3:
						ok = write_slot(g)
						break
					continue
				if g.offers and not g.trial_active:
					g.pick(0)
				# Only the two simulated chapters have hit protection.
				g.inv = 10
				var axis = sin(g.time * 2.4)
				for e in g.enemies:
					if e.get("warden", false):
						axis = clampf((e.p.x - g.player.x) / 10, -1, 1)
				g.step(1.0 / 60, Vector2(axis, 0), true)
			g.Mode.GIFT:
				g.pick_gift(0)
			g.Mode.RETREAT, g.Mode.DECLARE, g.Mode.FINALE:
				g.tick_intro(3)
			g.Mode.DIALOGUE:
				g.advance_dialogue(true)
			g.Mode.FORK:
				g.choose_trial(g.Trial.SKIP if g.Proof.ECHO in g.evidence else g.Trial.SAFE)
			_:
				break
	g.field.free()
	g.hud.free()
	g.free()
	quit(0 if ok else 1)


func write_slot(g):
	print(
		"Stage time ",
		g.time - g.stage_origin,
		" HP ",
		g.hp,
		" inv ",
		g.inv,
		" kills ",
		g.kills,
		" proof ",
		g.evidence,
		" treasure ",
		g.treasures.held,
		" levels ",
		g.levels,
		" upgrades ",
		g.upgrades,
		" pending ",
		g.pending()
	)
	if g.inv > 0 or g.evidence.size() != 2 or g.upgrades != 8:
		return false
	var raw = g.checkpoint.encode(g.checkpoint.capture(g, g.Mode.PLAY))
	if not g.checkpoint.decode(g, raw):
		return false
	var f = FileAccess.open(g.checkpoint.FIXTURE_PATH, FileAccess.WRITE)
	return f and f.store_string(raw)
