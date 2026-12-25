extends SceneTree
const Game = preload("res://battle.gd")
var failures = 0


func check(condition, message):
	if not condition:
		push_error(message)
		failures += 1


func check_homing(g):
	for kind in [0, 2]:
		g.start_run()
		var target = {p = Vector2(291, 0), hp = 5}
		g.shoot(Vector2.ZERO, target, kind)
		var far = g.shots.back()
		target.p = Vector2(100, 60)
		g.steer(far, 0.2)
		check(far.lock == null and far.v.y == 0, "Distant shot acquired a lock")
		target.p = Vector2(290, 0)
		g.shoot(Vector2.ZERO, target, kind)
		var close = g.shots.back()
		target.p = Vector2(140, 120)
		g.steer(close, 0.06)
		check(close.v.y == 0, "Launch inertia broken")
		g.steer(close, 0.02)
		check(is_equal_approx(close.v.angle(), g.TURN_RATE * 0.02), "Steering exceeded limit")
		target.p = Vector2(10, 180)
		g.steer(close, 0.1)
		check(close.lock == null, "Shot turned outside initial cone")
		target.p = Vector2(150, 0)
		g.shoot(Vector2.ZERO, target, kind)
		var lost = g.shots.back()
		target.hp = 0
		g.enemies = [{p = Vector2(-10, 10), hp = 3}]
		g.steer(lost, 0.2)
		check(lost.lock == null and lost.v.y == 0, "Reacquired a target after kill")
		target.hp = 1
		g.shoot(Vector2.ZERO, target, kind)
		var escaping = g.shots.back()
		target.p = Vector2(300, 0)
		g.steer(escaping, 0.1)
		check(escaping.lock == null, "Kept tracking outside range")


func check_queue(g):
	g.start_run()
	g.kills = 5
	g.step(1.0 / 60, Vector2.ZERO, false)
	var saved = g.offers.duplicate()
	g.kills = 125
	g.step(1.0 / 60, Vector2.ZERO, false)
	check(
		g.mode == g.Mode.PLAY and g.pending() == 5 and saved == g.offers,
		"Queue interrupted combat or rerolled"
	)
	g.next_phase()
	check(g.offers == saved and g.pending() == 5, "Lost choices at boss")
	g.mode = g.Mode.CHOICE
	for i in 5:
		check(g.offers.size() == 3 and g.mode == g.Mode.CHOICE, "Missing queued draft")
		g.pick(0)
	check(g.mode == g.Mode.PLAY and g.offers.is_empty() and g.upgrades == 5, "Final pick failed")
	g.rate(20, "test")
	check(g.grade() == 1 and g.rank_flash > 0 and g.rank_trigger == "test", "Missing rank feedback")
	g.inv = 0
	g.hurt()
	check(g.grade() == 0 and g.rank_flash == 0 and g.peak == 1, "Rank loss feedback")


func touch(g, id, point, down = true):
	var event = InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	g._input(event)


func check_touch():
	var g = preload("res://main.gd").new()
	g.start_run()
	var base = Vector2(170, 545)
	var drag = InputEventScreenDrag.new()
	drag.index = 2
	touch(g, 2, base)
	drag.position = base + Vector2(5, 0)
	g._input(drag)
	check(g.stick.axis() == Vector2.ZERO, "Stick drift")
	drag.position = base + Vector2(35, 0)
	g._input(drag)
	var before = g.player
	g._physics_process(0.05)
	check(
		g.focus and g.player.x > before.x and g.player.x < before.x + 6.25,
		"Imprecise small movement"
	)
	drag.position = base + Vector2(130, 0)
	g._input(drag)
	before = g.player
	g._physics_process(0.05)
	check(not g.focus and is_equal_approx(g.player.x - before.x, 14.0), "Stick full speed")
	touch(g, 3, g.TOUCH_SLOW.get_center())
	touch(g, 3, g.TOUCH_SLOW.get_center(), false)
	before = g.player
	g._physics_process(0.05)
	check(
		g.focus and is_equal_approx(g.player.x - before.x, 6.25), "Slow cap or second finger failed"
	)
	touch(g, 3, g.TOUCH_SKILL.get_center())
	touch(g, 3, g.TOUCH_SKILL.get_center(), false)
	g.sp = 100
	touch(g, 3, g.TOUCH_SPELL.get_center())
	touch(g, 3, g.TOUCH_SPELL.get_center(), false)
	check(g.skill_cd > 0 and g.cast_count == 1 and g.stick.finger == 2, "Multi-touch actions")
	touch(g, 2, base, false)
	check(g.stick.axis() == Vector2.ZERO and g.stick.locked, "Lock should survive a release")
	touch(g, 2, base)
	touch(g, 3, g.TOUCH_SLOW.get_center())
	check(not g.stick.locked, "Cannot unlock")
	g.kills = 17
	g.draft()
	touch(g, 3, g.quick_box(0).get_center())
	check(g.upgrades == 1 and g.stick.finger == 2, "Quick pick interrupted steering")
	touch(g, 3, g.TOUCH_DETAIL.get_center())
	check(g.mode == g.Mode.CHOICE and g.stick.finger == -1, "Details left movement active")
	touch(g, 3, g.TOUCH_BACK.get_center())
	check(g.mode == g.Mode.PLAY and g.pending() == 1, "Hold choice for later")
	touch(g, 2, base)
	touch(g, 3, g.TOUCH_PAUSE.get_center())
	check(g.mode == g.Mode.PAUSE and g.stick.finger == -1, "Pause left movement active")
	touch(g, 3, g.AGAIN.get_center())
	touch(g, 2, base)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.mode == g.Mode.PAUSE and g.stick.finger == -1, "Focus loss left movement active")
	g.stick.locked = true
	g.start_run()
	check(not g.stick.locked and not g.focus, "New run still locked")
	g.hud.free()
	g.field.free()
	g.free()


func _initialize():
	check_touch()
	var game = Game.new()
	check_homing(game)
	check_queue(game)
	game.field.free()
	game.free()
	for hero in 2:
		for move in [false, true]:
			seed(23)
			var g = Game.new()
			g.hero = hero
			g.start_run()
			for frame in 60 * 160:
				if g.mode == g.Mode.RESULT:
					break
				if not g.offers.is_empty():
					check(g.offers.size() == 3, "Missing upgrade options")
					for id in g.offers:
						check(g.levels[id] < 2 and g.offers.count(id) == 1, "Invalid upgrade")
					g.pick(0)
				var direction = Vector2.ZERO
				if move:
					direction = Vector2.from_angle(g.time * 1.7)
					# Move into homing range against the boss instead of circling at long range.
					if g.hero == 0 and g.boss and g.player.distance_to(g.boss.p) > 255:
						direction = g.player.direction_to(g.boss.p)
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
