extends RefCounted
const Scene = preload("res://main.gd")


static func run(t):
	var g = Scene.new()
	t.root.add_child(g)
	g.sounds.volume = 0
	var book = g.book
	var checkpoint = g.checkpoint
	g.open_vertical()
	t.check(g.book.path == "" and g.checkpoint.path == "", "Test run must be isolated")
	t.check(g.AREA.size.x * 4 == g.AREA.size.y * 3, "Battle aspect")
	var f = g.field
	f.emitting = true
	f.shard(Vector2(-100, 120), Vector2(100, 0), f.ICE)
	f.ring(Vector2(400, 250), 4, 0, 100)
	f.emitting = false
	f.advance(.15, g.AREA)
	for b in f.bullets:
		t.check(
			b.cast and b.hold > 0 and b.pos == b.origin and g.AREA.has_point(b.pos),
			"Visible muzzle before launch"
		)
	f.advance(.10, g.AREA)
	for b in f.bullets:
		t.check(is_equal_approx(b.pos.distance_to(b.origin), 5.0), "No jump on release")
	for act in 3:
		g.tall.chapter = act
		g.tall.start(g, act != 0)
		g.set_ceasefire(true)
		var stages = {}
		var volleys = 0
		var missing = false
		for i in 5400:
			match g.mode:
				g.Mode.PLAY:
					g.inv = 100
					g.step(1.0 / 15, Vector2.ZERO, false)
					if g.boss and g.field.bullets:
						var last = g.field.bullets.back()
						if not last.cast:
							missing = true
						elif last.hold > 0:
							volleys += 1
				g.Mode.DIALOGUE:
					g.advance_dialogue(true)
				g.Mode.DECLARE:
					stages[g.spell_label] = true
					g.tick_intro(3)
				g.Mode.RETREAT, g.Mode.FINALE:
					g.tick_intro(3)
				_:
					break
		t.check(
			g.won and g.mode == g.Mode.RESULT and stages.size() == 4 + act,
			"Complete red route %d, mode %d, stages %s" % [act, g.mode, stages]
		)
		t.check(not missing and volleys > 0, "Red boss source missing")
	g.tall.leave(g)
	t.check(
		g.book == book and g.checkpoint == checkpoint and g.AREA == g.STANDARD_AREA,
		"Return to standard menu"
	)
	g.free()
