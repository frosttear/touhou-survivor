extends SceneTree
const Game = preload("res://battle.gd")
var failures = 0


func check(condition, message):
	if not condition:
		push_error(message)
		failures += 1


func _initialize():
	for hero in 2:
		for move in [false, true]:
			seed(23)
			var g = Game.new()
			g.hero = hero
			g.start_run()
			for frame in 60 * 160:
				if g.mode == g.Mode.RESULT:
					break
				if g.mode == g.Mode.CHOICE:
					check(g.offers.size() == 3, "Missing upgrade options")
					for id in g.offers:
						check(g.levels[id] < 2 and g.offers.count(id) == 1, "Invalid upgrade")
					g.pick(0)
				var direction = Vector2.ZERO
				if move:
					direction = Vector2.from_angle(g.time * 1.7)
					if g.sp >= 100:
						g.spell()
					if g.skill_cd <= 0:
						g.activate()
				g.step(1.0 / 60, direction, false)
			print([hero, move, g.won, g.time, g.peak, g.levels, g.contrib])
			check(g.mode == g.Mode.RESULT and g.won == move, "Unexpected outcome")
			if g.won:
				check(g.phase == 3 and g.upgrades == 5 and g.cast_count > 0, "Missing phase")
			g.start_run()
			check(g.kills == 0 and g.peak == 0 and g.field.bullets.is_empty(), "Reset failed")
			g.levels = [1, 1, 1, 0, 0]
			g.next_phase()
			g.field.fan(g.player, 0, 7, 0.2, 90)
			g.attacks(0.01)
			check(g.combos == 1 and g.pools.size() == 2, "Flame combo failed")
			check(g.contrib[2] == 7 and g.erase(200) == 0, "Duplicate cancels")
			g.field.free()
			g.free()
	quit(failures)
