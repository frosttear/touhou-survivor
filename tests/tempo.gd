extends SceneTree


func _initialize():
	var g = preload("res://main.gd").new()
	for hero in 2:
		for run in 3:
			seed(81 + run)
			g.hero = hero
			g.plan()
			g.itinerary = [0, 1, 2]
			g.preview()
			g.treasures.rng.seed = 81 + run
			var prev = null
			var out = []
			var count = [0, 0, 0]
			var fired = [0, 0, 0]
			var base = 0
			for frame in 40000:
				match g.mode:
					g.Mode.ROUTE:
						base = g.kills
						g.depart(2)
					g.Mode.PLAY:
						if g.offers:
							g.pick(0)
						g.inv = 10
						var axis = sin(g.time * 2.4)
						for e in g.enemies:
							if (
								not e.big
								and e.role in [g.director.SNIPER, g.director.FAN, g.director.RING]
							):
								if not e.has("checked"):
									e.checked = true
									count[g.act] += 1
								if e.rounds and not e.has("reported"):
									fired[g.act] += 1
									e.reported = true
						if g.boss:
							axis = clampf((g.boss.p.x - g.player.x) / 10, -1, 1)
							prev = g.boss
						g.step(1.0 / 60, Vector2(axis, 0), true)
						if prev and (prev.hp <= 0 or g.mode != g.Mode.PLAY):
							out.append(
								[
									g.act + 1,
									prev.has("guest"),
									snappedf(g.phase_time, 0.1),
									g.duration,
									g.kills - base,
									g.upgrades
								]
							)
							prev = null
					g.Mode.RETREAT, g.Mode.FINALE, g.Mode.DECLARE:
						g.tick_intro(3)
					g.Mode.DIALOGUE:
						g.advance_dialogue(true)
					g.Mode.GIFT:
						g.pick_gift(0)
					g.Mode.FORK:
						g.choose_trial(g.Trial.SKIP)
					_:
						break
			print(hero, " ", run, " ", out, " ; ", count, " ", fired)
	g.field.free()
	g.hud.free()
	g.free()
	quit()
