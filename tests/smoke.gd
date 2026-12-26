extends SceneTree
const Game = preload("res://expedition.gd")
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


func check_thumb_space():
	var g = preload("res://main.gd").new()
	g.start_run()
	g.touch_ui = true
	var landscape = Vector2i(844, 390)
	check(g.thumb_scale(landscape) == 1.0, "Browser default")
	g.installed_app = true
	g.play_scale = g.thumb_scale(landscape)
	check(is_equal_approx(g.play_scale * 390 * 1280 / 720, 844 * 0.70), "Count native margins")
	check(
		g.thumb_scale(Vector2i(390, 844)) == 1 and g.thumb_scale(Vector2i(1200, 400)) == 1,
		"Orientation or ultrawide"
	)
	var t = g.play_transform()
	touch(g, 1, Vector2(26, 430))
	touch(g, 2, Vector2(1250, 612))
	check(
		g.stick.center.x < 0 and g.action_origin.x > 1280 and g.stick.concentrated(),
		"Margin ownership"
	)
	var drag = InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(109, 430)
	g._input(drag)
	check(g.stick.axis().x > 0.8, "Left margin steering")
	drag.index = 2
	drag.position = Vector2(1184, 612)
	g._input(drag)
	g.skill_cd = 0
	check(g.slide_box == g.TOUCH_SKILL and g.skill_cd == 0, "Margin skill preview")
	touch(g, 2, drag.position, false)
	check(g.skill_cd > 0 and not g.stick.concentrated(), "Margin skill release")
	touch(g, 1, Vector2(109, 430), false)
	touch(g, 3, t * g.TOUCH_FIRE.get_center())
	touch(g, 4, t * g.TOUCH_PAUSE.get_center())
	check(g.ceasefire and g.mode == g.Mode.PAUSE, "Scaled controls")
	touch(g, 5, t * g.AGAIN.get_center())
	check(g.mode == g.Mode.PLAY, "Scaled resume")
	g.thumb_space = g.ThumbSpace.WIDE
	check(g.thumb_scale(landscape) < g.play_scale, "Wider margins")
	g.thumb_space = g.ThumbSpace.OFF
	check(g.thumb_scale(landscape) == 1, "Disable margins")
	g.mode = g.Mode.MENU
	g.thumb_space = g.ThumbSpace.NORMAL
	check(g.thumb_scale(landscape) == 1, "Menu should retain size")
	g.field.free()
	g.hud.free()
	g.free()


func check_touch():
	var g = preload("res://main.gd").new()
	g.start_run()
	# Both browser IDs can coincide with internal sentinel values.
	touch(g, -1, Vector2(180, 450))
	touch(g, -2, Vector2(810, 420))
	var signed_drag = InputEventScreenDrag.new()
	signed_drag.index = -2
	signed_drag.position = Vector2(730, 420)
	g._input(signed_drag)
	g._physics_process(0.2)
	check(g.focus and g.skill_cd <= 0 and g.stick.finger != -1, "Signed touch IDs lost right stick")
	touch(g, -2, signed_drag.position, false)
	check(g.skill_cd > 0 and g.skill_flash > 0, "Release missed skill")
	touch(g, -1, Vector2(180, 450), false)
	check(not g.stick.concentrated() and g.stick.finger == -1, "Signed touch stuck")
	g.start_run()
	g.treasures.deck = range(g.Treasures.NAMES.size())  # No spell reset during input checks.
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
		(
			not g.focus
			and g.stick.precise()
			and g.player.x > before.x
			and g.player.x < before.x + 6.25
		),
		"Imprecise small movement"
	)
	drag.position = base + Vector2(130, 0)
	g._input(drag)
	before = g.player
	g._physics_process(0.05)
	check(not g.focus and is_equal_approx(g.player.x - before.x, 14.0), "Stick full speed")
	var slow = Vector2(845, 550)
	touch(g, 3, slow)
	before = g.player
	g._physics_process(0.05)
	check(g.focus and is_equal_approx(g.player.x - before.x, 6.25), "Slow press delayed")
	for frame in 20:
		g._physics_process(1.0 / 60)
	check(g.focus, "Holding slow timed out")
	touch(g, 4, g.TOUCH_SKILL.get_center())
	touch(g, 4, g.TOUCH_SKILL.get_center(), false)
	g.sp = 100
	touch(g, 4, g.TOUCH_SPELL.get_center())
	touch(g, 4, g.TOUCH_SPELL.get_center(), false)
	check(
		g.skill_cd > 0 and g.cast_count == 1 and g.stick.finger == 2 and g.stick.concentrated(),
		"Multi-touch actions"
	)
	touch(g, 3, Vector2(940, 640), false)
	before = g.player
	g._physics_process(0.05)
	check(
		not g.focus and is_equal_approx(g.player.x - before.x, 14.0),
		"Release outside did not restore speed"
	)
	touch(g, 3, slow)
	touch(g, 3, slow, false)
	g._physics_process(0.05)
	check(not g.focus and not g.stick.concentrated(), "Short tap left slow enabled")
	touch(g, 3, slow)
	touch(g, 2, base, false)
	check(
		g.stick.axis() == Vector2.ZERO and g.stick.concentrated(), "Joystick release canceled slow"
	)
	var cancel = InputEventScreenTouch.new()
	cancel.index = 3
	cancel.canceled = true
	g._input(cancel)
	check(not g.stick.concentrated(), "Canceled slow touch remained active")
	touch(g, 2, base)
	g.kills = 17
	g.draft()
	touch(g, 3, g.quick_box(0).get_center())
	touch(g, 3, g.quick_box(0).get_center(), false)
	check(
		(
			g.mode == g.Mode.CHOICE
			and g.card_select == 0
			and g.upgrades == 0
			and g.stick.suspended_finger == 2
		),
		"Sidebar committed an aid"
	)
	touch(g, 3, g.choice_box(0).get_center())
	touch(g, 3, g.choice_box(0).get_center(), false)
	check(g.upgrades == 1, "Fresh confirmation failed")
	touch(g, 3, g.TOUCH_BACK.get_center())
	touch(g, 3, g.TOUCH_BACK.get_center(), false)
	touch(g, 4, slow)
	touch(g, 3, g.TOUCH_DETAIL.get_center())
	check(
		g.mode == g.Mode.CHOICE and g.stick.finger == -1 and not g.stick.concentrated(),
		"Details left controls active"
	)
	touch(g, 3, g.TOUCH_BACK.get_center())
	check(g.mode == g.Mode.PLAY and g.pending() == 1, "Hold choice for later")
	touch(g, 2, base)
	touch(g, 4, slow)
	g._physics_process(0.05)
	touch(g, 3, g.TOUCH_PAUSE.get_center())
	check(
		(
			g.mode == g.Mode.PAUSE
			and g.stick.finger == -1
			and not g.stick.concentrated()
			and not g.focus
		),
		"Pause left controls active"
	)
	touch(g, 3, g.AGAIN.get_center())
	touch(g, 2, base)
	touch(g, 4, slow)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(
		g.mode == g.Mode.PAUSE and g.stick.finger == -1 and not g.stick.concentrated(),
		"Focus loss left controls active"
	)
	g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(
		g.mode == g.Mode.PAUSE and g.resume_mode == g.Mode.PLAY,
		"Repeated background event lost resume"
	)
	touch(g, 3, g.AGAIN.get_center())
	check(g.mode == g.Mode.PLAY, "Background pause failed to resume")
	g.mode = g.Mode.DIALOGUE
	g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(g.mode == g.Mode.PAUSE and g.resume_mode == g.Mode.DIALOGUE, "Dialogue background pause")
	g.stick.press_slow(3)
	g.start_run()
	check(not g.stick.concentrated() and not g.focus, "New run retained slow")
	g.hud.free()
	g.field.free()
	g.free()


func check_stick_resume():
	var g = preload("res://main.gd").new()
	g.start_run()
	for point in [
		Vector2(-115, 400),
		Vector2(221, -55),
		Vector2(322, 790),
		Vector2.ZERO,
		Vector2(639, 360),
		Vector2(639, 1),
		Vector2(639, 719)
	]:
		touch(g, 2, point)
		check(
			g.stick.finger == 2 and g.stick.center == point and g.stick.axis() == Vector2.ZERO,
			"Battlefield touch missed"
		)
		touch(g, 2, point, false)
	for point in [Vector2(980, 400), Vector2(1160, 110)]:
		touch(g, 2, point)
		check(g.stick.finger == -1, "Sidebar stole movement")
		touch(g, 2, point, false)
	var drag = InputEventScreenDrag.new()
	drag.index = 2
	touch(g, 2, Vector2(520, 640))
	drag.position = Vector2(920, 640)
	g._input(drag)
	g._physics_process(0.05)
	var before = g.player
	g.kills = 5
	g.draft()
	touch(g, 3, g.TOUCH_PAUSE.get_center())
	touch(g, 3, g.PAUSE_OFFERS.get_center())
	drag.position = Vector2(805, 235)
	g._input(drag)
	touch(g, 3, g.choice_box(1).get_center())
	check(g.mode == g.Mode.PAUSE and g.stick.finger == -1, "Menu drag resumed movement")
	touch(g, 3, g.AGAIN.get_center())
	g._physics_process(0.05)
	check(g.mode == g.Mode.PLAY and g.player == before, "Resumed with stale direction")
	drag.index = 3
	drag.position = Vector2(900, 320)
	g._input(drag)
	check(g.stick.finger == -1, "Resume button became stick")
	drag.index = 2
	drag.position = Vector2(805, 335)
	g._input(drag)
	g._physics_process(0.05)
	check(
		g.stick.finger == 2 and g.player.is_equal_approx(before + Vector2.DOWN * 14),
		"Held thumb failed to resume from pause"
	)
	g.kills = 17
	g.draft()
	touch(g, 3, g.TOUCH_DETAIL.get_center())
	touch(g, 3, g.TOUCH_BACK.get_center())
	drag.position = Vector2(705, 335)
	g._input(drag)
	check(g.stick.axis() == Vector2.LEFT, "Held thumb lost after choice")
	g.pause_game()
	touch(g, 2, drag.position, false)
	touch(g, 3, g.AGAIN.get_center())
	drag.position = Vector2(805, 335)
	g._input(drag)
	check(g.stick.finger == -1, "Released finger reclaimed stick")
	touch(g, 1, Vector2(610, 420))
	check(
		g.stick.finger == 1 and g.stick.center == Vector2(610, 420),
		"Fresh touch missed after pause"
	)
	g.pause_game()
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	touch(g, 3, g.AGAIN.get_center())
	drag.index = 1
	g._input(drag)
	check(g.stick.finger == -1, "Stale drag activated after focus loss")
	g.hud.free()
	g.field.free()
	g.free()


func check_modes():
	var pad = preload("res://touch_stick.gd").new()
	pad.begin(2, Vector2(-120, 380))
	pad.drag(2, Vector2(-70, 380))
	check(pad.axis().x > 0, "Left margin drag ignored")
	pad.clear(true)
	pad.drag(2, Vector2(-90, 380), false)
	pad.drag(2, Vector2(-90, 320))
	check(pad.axis().y < 0 and pad.axis().x == 0, "Margin drag lost after pause")
	pad.release(2)
	pad.begin(2, Vector2(160, 500))
	pad.press_slow(2)
	check(not pad.concentrated(), "Joystick finger became slow finger")
	pad.press_slow(3)
	pad.press_slow(4)
	pad.release(4)
	check(pad.concentrated(), "Unrelated touch released slow")
	pad.release(3)
	check(not pad.concentrated() and pad.finger == 2, "Slow finger did not release independently")
	var g = Game.new()
	for hero in 2:
		g.hero = hero
		g.start_run()
		var target = {p = g.player + Vector2(0, -200), hp = 100, r = 16, big = false}
		g.enemies.append(target)
		g.focus = false
		g.volley(target)
		check(
			g.shots.size() == 3 and g.shots[1].lock == null and g.shots[2].lock == null,
			"Wide fire needs ballistic wings"
		)
		var power = 0
		for s in g.shots:
			power += s.power
		g.shots.clear()
		g.focus = true
		g.volley(target)
		check(g.shots.size() == (2 if hero == 0 else 0), "Wrong concentrated weapon")
		power -= 100 - target.hp
		for s in g.shots:
			power -= s.power
		check(power == 0, "Volley damage differs between modes")
	g.field.free()
	g.free()


func arrive_at_fork(g):
	g.start_run()
	g.kills = 125
	g.phase = 2
	g.perfect = false
	g.hp = 1
	g.life = 0
	g.sp = 100
	g.skill_cd = 6
	g.style = 31
	g.draft()
	var first = g.offers.duplicate()
	g.next_phase()
	check(g.mode == g.Mode.FORK and g.lake_clear and not g.won, "Lake checkpoint missing")
	check(g.pending() == 5 and first == g.offers, "Lost queued choice or clear reward")


func check_clock_and_slide():
	var g = preload("res://main.gd").new()
	g.start_run()
	g.treasures.deck = range(g.Treasures.NAMES.size())
	g.skill_cd = 4
	g.sp = 25
	check(
		g.action_progress(true) == 0.5 and g.action_progress(false) == 0.25, "Action ring fractions"
	)
	g.skill_duration = 5
	g.skill_cd = 2.5
	check(g.action_progress(true) == 0.5, "Short cooldown ring")
	g.skill_duration = 8
	g.skill_cd = 0.01
	g.sp = 99
	g.update_readiness(0.1)
	check(g.action_status(true) == "0.1s" and g.action_status(false) == "99%", "Early ready")
	g.skill_cd = 0
	g.sp = 100
	g.update_readiness(0.1)
	check(g.ready_timers.min() > 0 and g.action_status(false) == "可用", "Readiness notice missing")
	g.update_readiness(1.3)
	check(g.ready_timers.max() == 0 and g.action_ready(true), "Ready notice repeated")
	g.hero = 1
	check(not g.action_ready(true), "Cannon ready without a target")
	g.hero = 0
	g.sp = 0
	var spawn = g.player
	g.player = Vector2(38, 290)
	check(
		g.choice_side() == 1 and g.player_choice_anchor().x >= 230,
		"Player choices clipped at top left"
	)
	g.player.y = 333
	check(g.choice_side() == 1, "Choice side jittered")
	g.player = Vector2(940, 665)
	check(
		g.choice_side() == -1 and g.player_choice_anchor().x <= 754,
		"Choices clipped at bottom right"
	)
	g.player = spawn
	check("1阶" in g.aid_preview(2), "Missing initial aid level")
	g.levels[2] = 1
	check("2阶" in g.aid_preview(2), "Missing next aid level")
	g.inv = 0
	for d in [25, 47, 80, 170]:
		g.field.fan(g.player + Vector2(d, 0), 0, 1, 0, 0)
	g.step(0.01, Vector2.ZERO, false)
	check(
		g.grazes == 1 and g.contrib[2] == 1 and g.field.bullets.size() == 3,
		"Watch consumed graze lane"
	)
	check(g.timers[2] == 5 and g.erase(200, false) == 3, "Active clear lost inner ring")
	g.kills = 17
	g.draft()
	var drag = InputEventScreenDrag.new()
	drag.index = 5
	touch(g, 2, Vector2(240, 420))
	for origin in [Vector2(785, 655), Vector2(785, 390)]:
		g.wheel_mode = g.Wheel.FIXED if origin.y > 600 else g.Wheel.PLAYER
		check(
			(g.quick_box(0).position.x < g.quick_box(1).position.x) == g.fixed_wheel,
			"Wrong offer layout"
		)
		check(
			not g.fixed_wheel or not g.action_hit(g.TOUCH_SKILL, g.WHEEL_CENTER),
			"Wheel hub casts skill"
		)
		g.skill_cd = 0
		g.sp = 100
		var casts = g.cast_count
		var picks = g.upgrades
		var chosen = g.offers[1]
		var level = g.levels[chosen]
		touch(g, 5, origin)
		for side in [-1, 1]:
			drag.position = origin + Vector2(side * 54, -60)
			g._input(drag)
			g._physics_process(0.1)
			check(g.slide_slot == side + 1, "Wrong aid direction")
			var wheel = g.action_wheel_center()
			check(
				wheel.y < drag.position.y and g.action_origin == origin,
				"Wheel changed gesture origin"
			)
			if origin.y > 600:
				check(wheel == drag.position - Vector2(0, 168), "Wheel did not follow fingertip")
			else:
				check(
					wheel.y >= 229 and wheel.distance_to(drag.position) > 160,
					"Wheel clipped near top"
				)
			drag.position = origin
			g._input(drag)
			g._physics_process(0.4)
			check(g.upgrades == picks, "Return to center failed")
		touch(g, 5, origin, false)
		check(g.upgrades == picks, "Center release picked aid")
		for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			touch(g, 5, origin)
			drag.position = origin
			g._input(drag)
			drag.position = origin + offset * 75
			g._input(drag)
			g._physics_process(0.08)
			check(g.upgrades == picks and g.stick.finger == 2, "Premature pick or lost stick")
			for frame in 32:
				g._physics_process(1.0 / 60)
			check(g.focus and g.upgrades == picks, "Hold committed early")
			if offset == Vector2.LEFT:
				check(g.skill_cd <= 0, "Hold cast skill")
			if offset == Vector2.RIGHT:
				check(g.cast_count == casts, "Hold cast spell")
			touch(g, 5, drag.position, false)
		check(
			g.mode == g.Mode.CHOICE and g.card_select == 1 and g.upgrades == picks,
			"Slide spent an aid"
		)
		touch(g, 5, g.choice_box(1).get_center())
		touch(g, 5, g.choice_box(1).get_center(), false)
		if g.mode == g.Mode.CHOICE:
			touch(g, 5, g.TOUCH_BACK.get_center())
			touch(g, 5, g.TOUCH_BACK.get_center(), false)
		touch(g, 2, Vector2(240, 420))
		check(
			(
				g.skill_cd > 0
				and g.cast_count == casts + 1
				and g.upgrades == picks + 1
				and g.levels[chosen] == level + 1
				and g.aid_feedback == chosen
				and g.aid_time > 0
				and g.spell_flash > 0
			),
			"Right stick missed action"
		)
		check(not g.stick.concentrated() and not g.slide_box.has_area(), "Stick stuck")
		g._physics_process(0.05)
		check(not g.focus, "Release failed to restore full speed")
	g.skill_cd = 0
	touch(g, 5, g.TOUCH_SKILL.get_center())
	g.action_started -= 500
	touch(g, 5, g.TOUCH_SKILL.get_center(), false)
	check(g.skill_cd <= 0, "Long hold cast on release")
	g.hud.free()
	g.field.free()
	g.free()


func check_fork_input():
	var g = preload("res://main.gd").new()
	arrive_at_fork(g)
	var skip = g.offer_box(2).get_center()
	for i in 6:
		g._physics_process(0.16)
		touch(g, 1, skip)
		touch(g, 1, skip, false)
		key_press(g, KEY_ENTER)
		key_press(g, KEY_1)
		check(g.mode == g.Mode.FORK and not g.skip_pending, "Dialogue taps crossed into fork")
	g._physics_process(0.6)
	touch(g, 1, skip)
	touch(g, 1, skip, false)
	touch(g, 1, skip)
	touch(g, 1, skip, false)
	check(g.mode == g.Mode.FORK and g.skip_pending, "Repeated skip tap confirmed")
	touch(g, 2, g.SKIP_CONFIRM.get_center())
	touch(g, 2, g.SKIP_CONFIRM.get_center(), false)
	key_press(g, KEY_ENTER)
	touch(g, 1, skip)
	check(g.mode == g.Mode.GIFT and g.upgrades == 0, "Skip carried into gift")
	g._physics_process(0.5)
	key_press(g, KEY_1)
	check(g.mode == g.Mode.CONTRACT, "Fresh gift input blocked")
	arrive_at_fork(g)
	g._physics_process(0.6)
	key_press(g, KEY_3)
	key_press(g, KEY_ESCAPE)
	check(g.mode == g.Mode.FORK and not g.skip_pending, "Cannot cancel skip")
	key_press(g, KEY_3)
	key_press(g, KEY_2)
	check(g.trial_active and g.trial == g.Trial.BOLD, "Cannot change route")
	arrive_at_fork(g)
	g._physics_process(0.6)
	key_press(g, KEY_3)
	key_press(g, KEY_ENTER)
	check(g.mode == g.Mode.GIFT, "Keyboard skip confirmation failed")
	g.hud.free()
	g.field.free()
	g.free()


func check_trials():
	var g = preload("res://main.gd").new()
	for path in [g.Trial.SAFE, g.Trial.BOLD]:
		arrive_at_fork(g)
		var first = g.offers.duplicate()
		g._physics_process(g.FORK_GUARD + 0.01)
		touch(g, 0, g.offer_box(path).get_center())
		g.read_offers()
		g.pick(0)
		key_press(g, KEY_SPACE)
		key_press(g, KEY_E)
		g.step(1.0, Vector2.RIGHT, true)
		check(
			g.trial_intro > 0 and g.trial_time == 0 and g.field.bullets.is_empty(),
			"Trial declaration skipped"
		)
		g.step(1.3, Vector2.ZERO, false)
		g.skill_cd = 0
		g.activate()
		g.spell()
		touch(g, 5, Vector2(815, 430))
		var drag = InputEventScreenDrag.new()
		drag.index = 5
		drag.position = Vector2(750, 430)
		g._input(drag)
		g._physics_process(0.03)
		check(
			g.focus and g.trial_time > 0 and not g.slide_box.has_area(),
			"Trial stick should only focus"
		)
		touch(g, 5, drag.position, false)
		var mark = g.trial_time
		g.pause_game()
		g._physics_process(1.0)
		check(g.trial_time == mark, "Trial timer advanced while paused")
		key_press(g, KEY_P)
		check(
			(
				g.sp == 100
				and g.skill_cd == 0
				and g.barrier_left == 0
				and g.inv == 0
				and not g.slide_box.has_area()
			),
			"Trial defense leak"
		)
		for hit in 2 - path:
			g.inv = 0
			g.field.fan(g.player, 0, 1, 0, 0)
			g.step(1.0 / 60, Vector2.ZERO, false)
		check(g.trial_break > 0 and g.field.bullets.is_empty(), "No frozen ending")
		g.step(0.9, Vector2.ZERO, false)
		check(g.mode == g.Mode.GIFT and not g.reward_available and g.lake_clear, "Trial failure")
		check(
			g.hp == 1 and g.life == 0 and g.sp == 100 and g.skill_cd == 6, "Trial spent resources"
		)
		check(
			g.time == 0 and g.style == 31 and g.cast_count == 0 and g.grazes == 0,
			"Trial polluted stats"
		)
		check(g.pending() == 5 and g.offers == first and g.upgrades == 0, "Trial spent a pick")
		g._physics_process(0.5)

		var slot = 1 if g.treasures.choices[1] != g.Treasures.FAN else 0
		touch(g, 0, g.offer_box(slot).get_center())
		check(g.mode == g.Mode.CONTRACT and g.upgrades == 0 and g.pending() == 5, "Missing gift")
		check(
			g.pact_choices[0] != g.pact_choices[1] and g.pact_choices[2] == g.Pact.NONE,
			"Contract options"
		)
		touch(g, 0, g.offer_box(2).get_center())
		check(g.mode == g.Mode.PLAY and g.hp == 3 and g.pact == g.Pact.NONE, "Declining pact")
		g.inv = 0
		g.hp = 1
		g.hurt()
		check(g.mode == g.Mode.RESULT and g.lake_clear and not g.won, "Hall death lost lake clear")

		# Both difficulties can be cleared by movement alone.
		arrive_at_fork(g)
		first = g.offers.duplicate()
		g.choose_trial(path)
		g.levels[2] = 2
		g.timers[2] = 0.04
		g.levels[3] = 2
		var watched = g.timers.duplicate()
		var frozen = false
		var reversed = false
		var rings = false
		for frame in 930:
			if not g.trial_active:
				break
			if g.trial_time > 4.1 and not frozen:
				var b = g.field.bullets[0]
				var pos = b.pos
				g.step(1.0 / 60, Vector2.from_angle(21 * 0.042) * sin(g.trial_time * 0.56), true)
				check(b.pos == pos, "Moving frozen ice")
				frozen = true
			if g.reversed_ice:
				reversed = true
			if g.trial_time > 10 and g.trial_break == 0 and g.field.bullets.size() > 0:
				rings = true
			var t = g.trial_time
			var move = Vector2.from_angle(21 * 0.042) * sin(t * 0.56)
			if t >= 8:
				# Follow one rotating gap on a 140 px orbit at focus speed.
				var target = (
					g.RING_CENTER + Vector2.from_angle(4 * TAU / 6 + (t - 8 + 0.1) * 0.46) * 140
				)
				move = (target - g.player) / 12.5
			g.step(1.0 / 60, move, true)
		check(frozen and reversed and rings and g.trial_time == 12.0, "Missing endurance phase")
		check(
			g.timers == watched and g.shots.is_empty() and g.counters == 0, "Trial assist activated"
		)
		check(g.trial_success and g.reward_available and g.trial_grazes >= 8, "Unreachable bonus")
		g.levels.fill(0)
		g._physics_process(0.5)
		var old = g.treasures.choices.duplicate()
		if path == g.Trial.SAFE:
			g.intermission_key(KEY_RIGHT, false)
			g.intermission_key(KEY_R, false)
			check(
				g.treasures.choices[1] not in old and g.treasures.choices[0] == old[0],
				"Single reroll"
			)
			g.reroll(0)
			check(g.treasures.choices[0] == old[0], "Rerolled twice")
		else:
			touch(g, 1, g.NOMINATE_BUTTON.get_center())
			touch(g, 1, g.ally_box(old[0]).get_center())
			check(g.mode == g.Mode.NOMINATE, "Duplicate nominee")
			var candidate = g.treasures.alternatives(2).front()
			touch(g, 1, g.ally_box(candidate).get_center())
			check(g.mode == g.Mode.GIFT and g.treasures.choices[2] == candidate, "Nomination lost")
		check(
			g.reward_used and not g.reward_available and g.pending() == 5, "Bonus consumed a level"
		)
		var selected = g.treasures.choices[2]
		g.decide(2)
		check(
			(
				g.upgrades == 0
				and not g.standby
				and g.offers == first
				and g.treasures.held == [selected]
			),
			"Gift affected aid queue"
		)

	arrive_at_fork(g)
	g.choose_trial(g.Trial.BOLD)
	g.trial_time = g.TRIAL_SECONDS
	g.trial_grazes = 7
	g.finish_trial()
	check(not g.reward_available, "Seven grazes granted bonus")
	g.hud.free()
	g.field.free()
	g.free()


func check_pacts(g):
	for id in [g.Pact.MIST, g.Pact.NIGHT, g.Pact.SNOW]:
		arrive_at_fork(g)
		g.choose_trial(g.Trial.SKIP)
		check(g.mode == g.Mode.GIFT and not g.reward_available and g.pending() == 5, "Skip bonus")
		# Use the graze ally so a random opening laser cannot kill the test target.
		g.offers = [3, 2, 1]
		g.pick_gift(0)
		g.pact_choices[0] = id
		g.enter_hall(0)
		g.summon()
		var e = g.enemies[0]
		e.p = g.player
		g.damage(e, 999)
		g.damage(e, 999)
		if id == g.Pact.MIST:
			check(g.field.bullets.size() == 3, "Mist death volley")
			g.summon()
			var target = g.enemies.back()
			target.hp = 100
			g.attack_cd = 2.0
			g.attacks(1.6)
			check(g.pact_uses == 1 and target.hp == 30, "Mist explosion")
		elif id == g.Pact.NIGHT:
			g.skill_cd = 0
			g.activate()
			check(g.skill_cd == 5 and g.pact_uses == 1, "Night cooldown")
			g.hall_time = 3.5
			g.step(0.01, Vector2.ZERO, false)
			check(g.bullet_speed == 0 and g.night_stop, "Night stop")
			g.hall_time = 4.1
			g.step(0.01, Vector2.ZERO, false)
			check(g.bullet_speed > 1 and not g.night_stop, "Night acceleration")
		else:
			var start = g.player
			g.step(0.05, Vector2.RIGHT, false)
			check(is_equal_approx(g.player.x - start.x, 8.4), "Snow slow")
			g.field.fan(g.player, 0, 1, 0, 0)
			g.stack = 4
			g.graze()
			check(g.pact_uses == 1 and not g.field.bullets.back().alive, "Snow cancel")
	g.start_run()
	check(
		g.pact == g.Pact.NONE and g.snow.is_empty() and g.bullet_speed == 1 and not g.lake_clear,
		"Pact reset"
	)
	g.levels = [0, 0, 1, 1, 0, 1]
	g.next_phase()
	g.field.fan(g.player, 0, 4, 0, 0)
	g.attacks(0.01)
	check(g.reactions[1] == 1 and g.freeze > 0, "Watch slash and freeze")
	g.field.fan(g.player, 0, 3, 0, 0)
	g.attacks(1.1)
	check(g.reactions[3] == 1 and g.contrib[2] == 7, "Thaw cancel count")
	g.start_run()
	g.next_phase()
	g.levels = [0, 1, 0, 0, 1, 0]
	g.player = g.boss.p + Vector2(0, 100)
	for frame in 30:
		g.attacks(1.0 / 60)
	check(g.reactions[2] == 1, "Doll ignition")


func key_press(g, code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)


func check_pause_offers():
	var test_keys = preload("res://main.gd").new()
	test_keys.start_run()
	test_keys.kills = 5
	test_keys.draft()
	check(test_keys.keyboard_wheel(false), "Missing automatic wheel")
	test_keys.offer_preview = 0
	check(not test_keys.keyboard_wheel(false) and test_keys.keyboard_wheel(true), "Wheel hold")
	var chosen = test_keys.offers[1]
	test_keys.tap(test_keys.quick_box(2).get_center())
	check(
		(
			test_keys.mode == test_keys.Mode.CHOICE
			and test_keys.card_select == 2
			and not test_keys.upgrades
		),
		"Mouse bypassed review"
	)
	key_press(test_keys, KEY_ESCAPE)
	key_press(test_keys, KEY_2)
	check(
		(
			test_keys.mode == test_keys.Mode.CHOICE
			and test_keys.card_select == 1
			and not test_keys.upgrades
		),
		"Keyboard bypassed review"
	)
	key_press(test_keys, KEY_ENTER)
	check(
		(
			test_keys.levels[chosen] == 1
			and test_keys.aid_time > 0
			and not test_keys.keyboard_wheel(false)
		),
		"Keyboard aid feedback"
	)
	test_keys.aid_time = 0
	test_keys.trial_active = true
	check(not test_keys.keyboard_wheel(true), "Trial wheel")
	test_keys.hud.free()
	test_keys.field.free()
	test_keys.free()
	var g = preload("res://main.gd").new()
	g.start_run()
	g.kills = 17
	g.draft()
	g.skill_cd = 4
	g.sp = 100
	g.field.fan(Vector2(150, 150), 0, 1, 0, 120)
	var saved = g.offers.duplicate()
	key_press(g, KEY_ESCAPE)
	key_press(g, KEY_F)
	check(g.mode == g.Mode.CHOICE and g.offers == saved, "Pause rerolled aid")
	g._physics_process(1.0)
	key_press(g, KEY_ESCAPE)
	check(g.mode == g.Mode.PAUSE and g.pending() == 2, "Cancel did not return to pause")
	touch(g, 1, g.PAUSE_OFFERS.get_center())
	touch(g, 1, g.TOUCH_BACK.get_center())
	check(g.mode == g.Mode.PAUSE and g.offers == saved, "Lost held aid on touch")
	touch(g, 1, g.PAUSE_OFFERS.get_center())
	touch(g, 1, g.choice_box(1).get_center())
	check(g.mode == g.Mode.CHOICE and g.pending() == 1 and g.levels[saved[1]] == 1, "Queued aid")
	key_press(g, KEY_RIGHT)
	key_press(g, KEY_ENTER)
	check(
		g.mode == g.Mode.PAUSE and g.upgrades == 2 and g.offers.is_empty(), "Auto-resumed after aid"
	)
	key_press(g, KEY_F)
	g._physics_process(1.0)
	check(
		g.mode == g.Mode.PAUSE and g.time == 0 and g.skill_cd == 4 and g.sp == 100, "Pause leaked"
	)
	check(g.field.bullets[0].pos == Vector2(150, 150), "Bullet moved during draft")
	key_press(g, KEY_P)
	g.kills = 40
	g.draft()
	key_press(g, KEY_Q)
	key_press(g, KEY_3)
	check(g.upgrades == 2 and g.card_select == 2, "Changing focus spent an aid")
	key_press(g, KEY_ENTER)
	check(g.upgrades == 3 and g.mode == g.Mode.PLAY, "Regular choice returned to pause")
	g.kills = 80
	g.draft()
	g.trial_active = true
	g.pause_game()
	key_press(g, KEY_F)
	check(g.mode == g.Mode.PAUSE and g.pending() == 1, "Spent aid in trial")
	g.trial_active = false
	g.mode = g.Mode.DECLARE
	g.pause_game()
	key_press(g, KEY_F)
	key_press(g, KEY_ENTER)
	check(g.mode == g.Mode.DECLARE, "Aid skipped spell declaration")
	g.hud.free()
	g.field.free()
	g.free()


func check_encounters():
	var g = preload("res://main.gd").new()
	for hero in 2:
		g.hero = hero
		g.start_run()
		g.time = g.BOSS_AT - 0.01
		g.kills = 5
		g.draft()
		var choices = g.offers.duplicate()
		g.sp = 100
		g.summon()
		g.enemies[0].p = g.player
		g.field.fan(g.player, 0, 3, 0, 0)
		touch(g, 2, Vector2(120, 530))
		g._physics_process(0.02)
		check(g.mode == g.Mode.RETREAT and g.stick.finger == -1, "Stick held during exit")
		check(
			g.field.bullets.is_empty() and g.departing.size() == 1 and g.enemies == [g.boss],
			"Retreat cleanup"
		)
		var from = g.retreat_position(0)
		var stamp = g.time
		g._physics_process(0.38)
		check(
			g.retreat_position(0) != from and g.kills == 5 and g.hp == 5,
			"Retreat did not move safely"
		)
		g._physics_process(0.38)
		check(g.mode == g.Mode.DIALOGUE and g.departing.is_empty(), "No lake dialogue")
		g._physics_process(12)
		key_press(g, KEY_E)
		key_press(g, KEY_Q)
		key_press(g, KEY_1)
		touch(g, 3, Vector2(240, 555))
		check(g.lines[g.line_index][0] == hero and g.line_index == 1, "Wrong hero or tap")
		key_press(g, KEY_ESCAPE)
		check(g.mode == g.Mode.DECLARE and g.phase == 1, "Skipped first declaration")
		check(
			(
				g.time == stamp
				and g.boss.hp == g.MAX_BOSS
				and g.sp == 100
				and g.skill_cd <= 0
				and g.offers == choices
			),
			"Intro advanced play"
		)
		g._physics_process(g.DECLARE_TIME)
		check(g.mode == g.Mode.PLAY and g.phase_time == 0, "Declaration did not end")
		g.boss.hp = 0
		var point = g.boss.p
		g.field.fan(point, 0, 8, 0.2, 130)
		g._physics_process(0.01)
		stamp = g.time
		check(
			g.mode == g.Mode.FINALE and g.finale.origin == point and g.finale.remnants.size() == 8,
			"Missing impact snapshot"
		)
		key_press(g, KEY_ESCAPE)
		touch(g, 1, g.Intro.SKIP.get_center())
		check(
			g.mode == g.Mode.FINALE and g.field.bullets.is_empty(), "Skipped impact or left hazards"
		)
		g._physics_process(g.finale.duration)
		check(g.mode == g.Mode.DECLARE and g.phase == 2 and g.lines.is_empty(), "Repeated dialogue")
		var click = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = g.Intro.SKIP.get_center()
		for i in 3:
			for code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z, KEY_ESCAPE, KEY_E, KEY_1]:
				key_press(g, code)
			g._input(click)
			touch(g, 1, click.position)
			touch(g, 1, click.position, false)
			g._physics_process(0.5)
			check(g.mode == g.Mode.DECLARE and g.time == stamp, "Input skipped declaration")
		check(g.cast_count == 0 and g.sp == 100 and g.offers == choices, "Input leaked into combat")
		g._physics_process(g.DECLARE_TIME - 1.5)
		check(g.mode == g.Mode.PLAY and g.phase_time == 0, "Second declaration did not end")
		g.boss.hp = 0
		g._physics_process(0.01)
		var end_time = g.time
		g._physics_process(g.finale.duration)
		check(
			(
				g.mode == g.Mode.DIALOGUE
				and g.lines[0][0] == 2
				and g.lines[1][0] == hero
				and g.phase == 2
			),
			"No victory exchange"
		)
		key_press(g, KEY_ENTER)
		g._physics_process(2)
		check(
			g.line_index == 1 and g.time == end_time and g.offers == choices,
			"Dialogue changed battle"
		)
		touch(g, 2, Vector2(320, 555))
		check(
			g.mode == g.Mode.FORK and g.captures == 2 and g.pending() == 1,
			"Duplicate reward or missing fork"
		)
		touch(g, 2, Vector2(320, 555), false)
		touch(g, 2, g.offer_box(2).get_center())
		check(g.mode == g.Mode.FORK and not g.skip_pending, "Final dialogue press skipped fork")
		g.choose_trial(g.Trial.SKIP)
		g.pick_gift(0)
		g.enter_hall(2)
		g.levels[5] = hero
		g.summon()
		g.hall_time = g.HALL_SECONDS
		g._physics_process(0.02)
		check(g.mode == g.Mode.RETREAT and g.phase == 4, "Hall exit")
		g._physics_process(0.8)
		check(g.mode == g.Mode.DIALOGUE and g.lines[1][0] == (2 if hero else 3), "Hall response")
		touch(g, 2, g.Intro.SKIP.get_center())
		check(g.mode == g.Mode.DECLARE, "Skip dialogue touch")
		g._physics_process(0.75)
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(g.mode == g.Mode.PAUSE, "Focus loss during declaration")
		g._physics_process(3.0)
		if hero == 0:
			key_press(g, KEY_ENTER)
		else:
			touch(g, 2, g.AGAIN.get_center())
		check(g.mode == g.Mode.DECLARE and g.intro_elapsed == 0.75, "Resume skipped declaration")
		g._physics_process(g.DECLARE_TIME - 0.75)
		check(g.mode == g.Mode.PLAY and g.phase_time == 0, "Core declaration did not end")
		g._physics_process(0.1)
		check(g.mode == g.Mode.PLAY and g.boss.p.x == 492, "Core moved during opening")
		g.boss.hp = 0
		g._physics_process(0.02)
		g._physics_process(g.finale.duration)
		check(
			g.mode == g.Mode.DIALOGUE and g.lines[0][0] == (2 if hero else 3) and not g.won,
			"Missing last lines"
		)
		check("红魔馆" in g.lines[1][1], "Missing trail to mansion")
		key_press(g, KEY_ESCAPE)
		check(
			g.mode == g.Mode.RESULT and g.captures == 3 and g.won and not g.finale,
			"No results after core"
		)
	g.hud.free()
	g.field.free()
	g.free()


func check_practice():
	var g = preload("res://main.gd").new()
	touch(g, 1, g.PRACTICE.get_center())
	check(g.practice and g.levels[3] == 1 and g.counter_threshold() == 5, "Practice entry")
	for i in 600:
		g.step(1.0 / 60, Vector2.ZERO, false)
	check(
		g.grazes >= 10 and g.counters >= 1 and g.field.bullets.size() > 60,
		"No real practice counters"
	)
	touch(g, 1, g.practice_switch().get_center())
	check(g.counter_threshold() == 3 and g.stack == 0, "Practice switch")
	var total = g.counters
	for i in 3:
		g.graze_cd = 0
		g.graze()
		g.graze()
	check(g.counters == total + 1 and g.stack == 0, "Graze gate or threshold")
	g.inv = 0
	g.stack = 2
	g.hurt()
	check(g.stack == 0 and g.hp == 5 and g.practice_hits == 1, "Practice damage")
	key_press(g, KEY_T)
	check(g.levels[3] == 3 and g.counter_threshold() == 3, "Practice mastery")
	key_press(g, KEY_T)
	check(g.levels[3] == 0 and g.counter_threshold() == 5, "Base counter")
	g.time = g.BOSS_AT
	g.step(0.01, Vector2.ZERO, false)
	check(not g.boss and g.offers.is_empty() and g.kills == 0, "Practice escaped to main run")
	g.start_run()
	check(not g.practice and g.counters == 0 and g.levels[3] == 0, "Practice leaked")
	g.activate()
	check(g.inv == g.BARRIER_TIME and g.barrier_left == g.inv, "Barrier activation")
	g.step(0.5, Vector2.ZERO, false)
	key_press(g, KEY_P)
	g._physics_process(2)
	check(g.barrier_left == 1.25 and g.inv == 1.25, "Paused barrier ticked")
	key_press(g, KEY_P)
	g.step(1.26, Vector2.ZERO, false)
	check(g.inv <= 0 and g.barrier_left == 0 and g.skill_cd > 0, "Barrier and cooldown mismatch")
	g.hud.free()
	g.field.free()
	g.free()


func check_spell_clock():
	var g = Game.new()
	g.start_run()
	g.next_phase()
	g.tick_intro(4)
	check(g.spell_remaining() == 30, "Dialogue consumed spell time")
	g.advance_dialogue(true)
	for stage in [1, 2, 4]:
		var seconds = 40 if stage == 4 else 30
		check(g.phase == stage and g.mode == g.Mode.DECLARE, "Wrong spell declaration")
		g.tick_intro(g.DECLARE_TIME)
		check(g.spell_remaining() == seconds, "Spell clock not reset")
		# Keep the boss and player alive to exercise the entire survival path.
		g.boss.hp = 100000
		g.inv = 60
		for frame in seconds * 60 - 1:
			g.step(1.0 / 60, Vector2.ZERO, false)
		check(g.mode == g.Mode.PLAY and g.phase == stage and g.spell_remaining() > 0, "Early clear")
		var remaining = g.spell_remaining()
		for paused in [g.Mode.PAUSE, g.Mode.CHOICE]:
			g.mode = paused
			g.step(2.0, Vector2.ZERO, false)
			check(g.spell_remaining() == remaining, "Paused clock advanced")
		g.mode = g.Mode.PLAY
		g.inv = 0
		g.life = 0
		g.hp = 1
		g.field.fan(g.player, 0, 1, 0, 0)
		g.step(1.0 / 60, Vector2.ZERO, false)
		check(
			g.hp == 1 and g.field.bullets.is_empty() and stage in g.survived_spells,
			"Deadline hit player"
		)
		check(g.mode == g.Mode.FINALE and g.finale.timeout, "Timeout incorrectly displayed as kill")
		g.tick_intro(g.finale.duration)
		if stage != 1:
			check(g.mode == g.Mode.DIALOGUE, "Missing survival dialogue")
			g.advance_dialogue(true)
		check(g.captures == 0 and g.kills == 0, "Survival counted as capture or kill")
		if stage == 2:
			check(
				g.mode == g.Mode.FORK and g.lake_clear and g.pending() == 0, "Unexpected clear aid"
			)
			g.choose_trial(g.Trial.SKIP)
			g.pick_gift(0)
			g.enter_hall(2)
			g.hall_time = g.HALL_SECONDS
			g.step(1.0 / 60, Vector2.ZERO, false)
			if g.mode == g.Mode.RETREAT:
				g.tick_intro(g.RETREAT_TIME)
			g.advance_dialogue(true)
	check(g.won and g.mode == g.Mode.RESULT and g.survived_spells.size() == 3, "Core timeout loss")
	g.start_run()
	check(g.survived_spells.is_empty(), "Survival count leaked")
	g.next_phase()
	g.advance_dialogue(true)
	g.tick_intro(g.DECLARE_TIME)
	g.phase_time = 29.99
	g.damage(g.boss, 10000)
	g.step(1.0 / 60, Vector2.ZERO, false)
	g.tick_intro(g.finale.duration)
	check(g.captures == 1 and g.survived_spells.is_empty(), "Pre-deadline capture lost")
	g.field.free()
	g.free()


func dummy(pos):
	return {p = pos, hp = 1000, big = false, r = 12, blink = 0.0}


func check_skill_bonds():
	var g = Game.new()
	for allies in [[2], [3], [2, 3]]:
		g.hero = 0
		g.start_run()
		for ally in allies:
			g.levels[ally] = 1
		var enemy = dummy(g.player + Vector2.UP * 210)
		g.enemies = [enemy]
		g.field.fan(g.player, 0, 9, 0, 0)
		g.activate()
		g.activate()
		var active = allies.size() == 2
		check(g.barrier_left > 0 and g.skill_cd == 8, "Lost base barrier")
		check(
			enemy.hp == (960 if active else 1000) and g.reactions[1] == int(active),
			"Barrier slash gating"
		)
		check(
			g.link_damage[1] == (40 if active else 0) and g.erase(135) == 0,
			"Duplicate barrier damage"
		)
		g.skill_cd = 0
		g.activate()
		check(g.reactions[1] == int(active), "Slash without clearing")
	for partner in [-1, 0, 4]:
		g.hero = 1
		g.start_run()
		g.levels[1] = 1
		if partner >= 0:
			g.levels[partner] = 1
		var aim = dummy(g.player + Vector2.UP * 110)
		var splash = dummy(g.player + Vector2(293, -240))
		g.enemies = [aim, splash]
		g.ignite(g.player + Vector2(200, -240))
		g.ignite(g.player + Vector2(210, -240))
		g.ignite(g.player + Vector2(200, 170))
		g.activate()
		g.magic.step(g, 0.12)
		check(not g.pools[0].spent and splash.hp == 1000, "Distant circle triggered")
		g.player.x += 200
		g.magic.step(g, 0.6)
		var active = partner >= 0
		check(g.pools[0].spent == active and not g.pools[2].spent, "Wrong circle triggered")
		check(
			splash.hp == (964 if active else 1000) and aim.hp == 981,
			"Explosion damage or repeated pulse"
		)
		if active:
			var link = 0 if partner == 0 else 2
			check(g.link_damage[link] == 36 and g.reactions[link] == 1, "Fire attribution")
		g.magic.clear()
		g.ignite(splash.p)
		g.sp = 100
		g.spell()
		g.magic.step(g, 0.24)
		check(not g.pools.back().spent, "Spell consumed skill combo")
	g.field.free()
	g.free()


func check_magic():
	var g = Game.new()
	g.hero = 1
	g.start_run()
	var front = dummy(g.player + Vector2.UP * 150)
	var rear = dummy(g.player + Vector2.DOWN * 180)
	var side = dummy(g.player + Vector2(150, -220))
	var late = dummy(g.player + Vector2(250, -180))
	g.enemies = [front, rear, side, late]
	g.activate()
	rear.p = g.player + Vector2.DOWN * 50
	check(front.hp == 1000 and g.magic.beams.size() == 1, "Cannon should channel")
	g.magic.step(g, 0.36)
	check(front.hp == 943 and rear.hp == 1000 and side.hp == 1000, "Beam angle or pulses")
	g.mode = g.Mode.PAUSE
	g.step(1.0, Vector2.ZERO, false)
	check(g.magic.beams.front().age == 0.36 and front.hp == 943, "Paused beam kept firing")
	g.mode = g.Mode.PLAY
	g.player.x += 150
	g.magic.step(g, 0.24)
	late.p.x = g.player.x
	g.magic.step(g, 0.60)
	check(front.hp == 943 and side.hp == 867 and late.hp == 905, "Beam failed to sweep")
	check(g.magic.beams.is_empty(), "Cannon did not end")
	check(g.stats.direct == {g.Origin.SKILL: 285}, "Skill beam attribution")
	for fps in [30, 60, 120]:
		g.start_run()
		front = dummy(g.player + Vector2.UP * 160)
		side = dummy(g.player + Vector2(200, -240))
		g.enemies = [front, side]
		g.field.fan(g.player, 0, 4, 0, 0)
		g.sp = 100
		g.spell()
		check(g.cleaned == 4 and front.hp == 950 and side.hp == 950, "Spell opening blast")
		for i in roundi(fps * g.magic.SPELL_TIME):
			g.magic.step(g, 1.0 / fps)
		check(front.hp == 710 and side.hp == 950 and g.magic.beams.is_empty(), "Master Spark ticks")
		check(g.stats.direct == {g.Origin.SPELL: 340}, "Spell beam attribution")
	g.start_run()
	g.sp = 100
	g.spell()
	check(g.magic.beams.front().axis == Vector2.UP, "No-target spell direction")
	g.next_phase()
	check(g.magic.beams.is_empty(), "Laser leaked to next phase")
	g.hero = 0
	g.start_run()
	front = dummy(g.player + Vector2.UP * 180)
	g.enemies = [front]
	g.sp = 100
	g.spell()
	g.magic.step(g, 0.5)
	check(g.magic.seal.targets.size() == 1 and front.hp == 950, "Missing seal launch")
	front.p.x += 90
	g.magic.step(g, 0.65)
	check(
		g.magic.seal.hits.size() == 8 and g.magic.seal.hits[0] == front.p and front.hp == 760,
		"Seal hit more than once or missed"
	)
	g.magic.step(g, 0.7)
	check(g.magic.seal.is_empty() and front.hp == 760, "Seal did not end")
	check(g.stats.direct == {g.Origin.SPELL: 240}, "Seal attribution")
	g.start_run()
	g.inv = 0
	g.field.fan(g.player + Vector2.RIGHT * 28, 0, 2, 0, 0)
	g.step(0.01, Vector2.ZERO, false)
	check(
		g.magic.graze_count == 2 and g.stack == 1 and g.magic.sparks.size() == 2,
		"Graze count and layers"
	)
	g.step(0.5, Vector2.ZERO, false)
	check(
		g.magic.graze_time == 0 and g.magic.sparks.is_empty() and g.grazes == 2, "Repeated graze FX"
	)
	arrive_at_fork(g)
	g.choose_trial(g.Trial.SAFE)
	g.step(g.TRIAL_INTRO, Vector2.ZERO, false)
	g.field.fan(g.player + Vector2.RIGHT * 30, 0, 1, 0, 0)
	g.step(0.01, Vector2.ZERO, false)
	check(g.magic.graze_count == 1 and g.trial_grazes == 1 and g.grazes == 0, "Trial spark")
	g.spell()
	g.finish_trial()
	check(g.magic.seal.is_empty() and g.magic.sparks.is_empty(), "Trial effects leaked")
	g.field.free()
	g.free()


func check_score():
	var score = preload("res://soundtrack.gd")
	var patterns = preload("res://spell_patterns.gd")
	check(score.LAKE.loop and score.SPELL.loop, "Missing music loop")
	check(absf(score.LAKE.get_length() - 78.0) < 0.001, "Stage loop length")
	check(absf(score.SPELL.get_length() - 8 * patterns.CYCLE) < 0.001, "Boss loop length")
	check(is_equal_approx(score.offset(3, 0), 40.0), "Corridor entry")
	check(is_equal_approx(score.offset(score.TRIAL, 0), 26.0), "Trial entry")
	check(is_equal_approx(score.offset(1, 0), 0.0), "Wheel entry")
	check(is_equal_approx(score.offset(2, 0), 16.2), "Flower entry")
	check(is_equal_approx(score.offset(4, 0), 32.4), "Crystal entry")
	check(absf(score.offset(4, 11.1) - 0.3) < 0.001, "Crystal loop did not wrap")
	for cue in patterns.CUES:
		var ticks = cue / patterns.BEAT * 3.0
		check(is_equal_approx(ticks, round(ticks)), "Cue left the triplet grid")
	var g = load("res://main.gd").new()
	touch(g, 0, g.MENU_MUSIC.get_center())
	check(not g.music_enabled and g.mode == g.Mode.MENU, "Music menu toggle")
	g.start_run()
	g.pause_game()
	touch(g, 0, g.PAUSE_MUSIC.get_center())
	check(g.music_enabled and g.mode == g.Mode.PAUSE, "Music pause toggle")
	key_press(g, KEY_M)
	check(not g.music_enabled and g.mode == g.Mode.PAUSE, "Music keyboard toggle")
	var music = score.new()
	root.add_child(music)
	g.music_enabled = true
	g.start_run()
	music.update(g, 0.2)
	var lake = music.active
	var playback = lake.get_stream_playback()
	for mode in [
		g.Mode.PAUSE,
		g.Mode.CHOICE,
		g.Mode.PLAY,
		g.Mode.RETREAT,
		g.Mode.DIALOGUE,
		g.Mode.FINALE,
		g.Mode.DECLARE
	]:
		g.mode = mode
		music.update(g, 1.0)
		check(
			lake.playing and lake.volume_linear > 0 and lake.get_stream_playback() == playback,
			"Interrupted stage music"
		)
	g.phase = 1
	g.mode = g.Mode.PLAY
	music.update(g, 0.1)
	var first = music.active
	check(first.stream == score.SPELL and first.playing and lake.playing, "Missing crossfade")
	music.update(g, 0.5)
	check(not lake.playing and first.playing, "Stage music did not fade out")
	g.mode = g.Mode.PAUSE
	g.music_enabled = false
	music.update(g, 0.5)
	check(first.playing and is_zero_approx(first.volume_linear), "Mute during pause")
	g.music_enabled = true
	g.phase = 2
	g.mode = g.Mode.DECLARE
	music.update(g, 2.0)
	check(first.playing and first.volume_linear > 0 and music.current == 1, "Declaration cut music")
	g.mode = g.Mode.PLAY
	music.update(g, 0.1)
	check(music.current == 2 and music.active.playing and first.playing, "Spell handover")
	for mode in [g.Mode.FORK, g.Mode.GIFT, g.Mode.NOMINATE, g.Mode.CONTRACT]:
		g.mode = mode
		music.update(g, 1.0)
		check(music.active.playing and music.current == 2, "Intermission stopped music")
	g.mode = g.Mode.MENU
	music.update(g, 1.0)
	check(not music.active.playing and not music.outgoing.playing, "Menu kept combat music")
	music.free()
	g.hud.free()
	g.field.free()
	g.free()


func check_patterns():
	var g = Game.new()
	for hz in [30, 60, 120]:
		for phase in [1, 2, 4]:
			g.phase = phase
			g.pattern_cue = 0
			var center = g.Patterns.position(phase, 0)
			g.boss = {p = center, hp = g.CORE_HP}
			var ticks = roundi(g.Patterns.CYCLE * hz)
			for cycle in 2:
				var anchor = g.boss.p
				for i in range(1, ticks + 1):
					var previous = g.boss.p
					var count = g.field.bullets.size()
					g.phase_time = float(cycle * ticks + i) / hz
					g.Patterns.step(g)
					check(previous.distance_to(g.boss.p) < 96.0 / hz, "Boss jumped between stops")
					if i <= g.Patterns.STAY * hz:
						check(g.boss.p == anchor, "Boss drifted while firing")
					else:
						check(g.field.bullets.size() == count, "Boss fired during glide")
				check(g.boss.p != anchor, "Boss did not change position")
				var expected = {1: 144, 2: 130, 4: 168}[phase]
				check(g.field.bullets.size() == expected, "Missed or repeated spell pattern")
				for b in g.field.bullets:
					check(b.origin == anchor, "Pattern has multiple centres")
				g.field.clear()
	# A stopped clock must freeze both the snowflake and its refraction.
	g.field.shard(Vector2(492, 275), Vector2(100, 0), g.field.ICE, 0, PI / 4)
	var shard = g.field.bullets[0]
	g.field.advance(g.field.BEND_TIME, g.AREA)
	var corner = shard.pos
	g.field.advance(0, g.AREA)
	check(shard.pos == corner and shard.age == g.field.BEND_TIME, "Shard moved while frozen")
	g.field.advance(0.25, g.AREA)
	check(
		shard.pos.is_equal_approx(corner + Vector2.from_angle(PI / 4) * 25), "Incorrect refraction"
	)
	g.field.free()
	g.free()


func check_awakening(g):
	for i in 6:
		g.start_run()
		g.bond_enabled[i] = true
		var a = g.BONDS[i][0]
		var b = g.BONDS[i][1]
		g.levels[a] = 1
		g.levels[b] = 1
		check(not g.awakened(i) and g.AWAKEN[i] in g.new_bonds(b), "Wrong awakening preview")
		g.offers = [a, b]
		g.pick(0)
		check(
			g.awakened(i) and g.level_name(b) == "初鸣" and g.level_name(a) == "共鸣", "Awakening lost"
		)
		g.next_phase()
		g.player = g.boss.p + Vector2.DOWN * 110
		match i:
			0:
				g.ignite(g.boss.p)
				for j in 100:
					g.attacks(1.0 / 60)
				check(g.pools[0].bursts == 3 and g.contrib[1] > 0, "Missing chain")
			1:
				g.stack = g.counter_threshold() - 1
				g.graze()
				var hp = g.boss.hp
				for j in 40:
					g.advance_blades(1.0 / 60)
				check(g.boss.hp == hp - 52 and not g.blades, "Blade multi-hit")
			2:
				g.attacks(0.01)
				check(g.contrib[4] == 14, "No crossfire")
			3:
				g.freeze = 0.01
				g.field.fan(g.player, 0, 24, 0.25, 50)
				g.attacks(0.02)
				var ice = g.shots.filter(func(s): return s.kind == 3)
				check(
					ice.size() == 8 and ice.all(func(s): return s.lock == null),
					"Ice tracking or overflow"
				)
				for j in 20:
					g.attacks(1.0 / 60)
				check(g.ice_damage == 88 and g.contrib[5] == 1, "Ice damage attribution")
			4:
				g.rift_blade()
				check(g.link_damage[i] == 64, "Missing cross slash")
			5:
				g.silver_thread()
				check(g.link_damage[i] == 36, "Missing doll beam")
		check(g.triggers[i] > 0, "No awakening contribution")


func check_stage(g):
	var amounts = []
	for hard in [false, true]:
		g.start_run()
		g.hard = hard
		for i in [0, 12, 26, 40, 46, 48]:
			g.director.dispatch(g, i, false)
			if i == 46:
				check("精英" in g.banner, "No elite warning")
		check(
			g.enemies.filter(func(e): return e.role == g.director.ELITE).size() == 1, "Elite count"
		)
		var n = g.enemies.size()
		g.next_phase()
		g.phase_time = 1.4
		g.Patterns.step(g)
		amounts.append([n, g.field.bullets.size(), g.boss.hp])
	check(
		(
			amounts[1][0] > amounts[0][0]
			and amounts[1][1] > amounts[0][1]
			and amounts[1][2] == amounts[0][2]
		),
		"Difficulty failed"
	)
	g.hard = false
	g.start_run()
	g.director.spawn(g, g.director.SNIPER, 0)
	var sniper = g.enemies[0]
	g.director.move(g, sniper, 0.5)
	check(sniper.aim != Vector2.ZERO and not g.field.bullets, "Sniper warning")
	g.player += Vector2.UP * 100
	var aim = sniper.aim
	g.director.move(g, sniper, 0.51)
	check(
		g.field.bullets[0].velocity.normalized().is_equal_approx(aim),
		"Sniper retargeted after warning"
	)


func check_stage_loading():
	var g = preload("res://main.gd").new()
	g.start_run()
	g.clock = 3
	check(not g.wants_hall(), "Fresh save loaded later stage")
	g.phase = 1
	check(g.wants_hall(), "Lake boss did not start background load")
	g.phase = 3
	g.lake_clear = true
	g.book.track(g)
	g.start_run()
	check(g.wants_hall(), "Reached stage not remembered")
	g.book = preload("res://chronicle.gd").new()
	g.book.discover(4)
	check(g.wants_hall(), "Old save with core encounter ignored")
	g.hud.free()
	g.field.free()
	g.free()


func check_records():
	var g = preload("res://main.gd").new()
	var location = "user://smoke-%d.cfg" % Time.get_ticks_usec()
	root.add_child(g)
	g.book = preload("res://chronicle.gd").new()
	g.book.open(g, location)
	g.hard = false
	g.music.volume = 1
	g.sounds.volume = 1
	g.shake_enabled = true
	key_press(g, KEY_O)
	key_press(g, KEY_LEFT)
	g.tap(g.journal.option(1, 0).get_center())
	g.tap(g.journal.option(2, 1).get_center())
	check(g.wheel_mode == g.Wheel.PLAYER, "Expected near-player options")
	g.tap(g.journal.option(4, 1).get_center())
	check(g.fixed_wheel, "Fixed wheel missing")
	g.tap(g.journal.option(4, 1).get_center())
	check(not g.fixed_wheel, "Wheel setting failed")
	g.tap(g.journal.option(5, 1).get_center())
	check(g.thumb_space == g.ThumbSpace.NORMAL, "Margin option")
	key_press(g, KEY_ESCAPE)
	key_press(g, KEY_L)
	key_press(g, KEY_1)
	check(g.mode == g.Mode.TRAINING, "Practice unlock bypass")
	touch(g, 7, g.journal.endurance_box(1, false).get_center())
	check(
		g.spell_lab and g.trial_active and g.trial == g.Trial.BOLD, "Endurance locked on fresh save"
	)
	g.trial_time = 12
	g.trial_grazes = 8
	g.finish_trial()
	check(
		g.mode == g.Mode.RESULT and g.won and not g.reward_available, "Practice entered gift flow"
	)
	g.book.finish(g)
	key_press(g, KEY_R)
	check(
		g.trial_active and g.trial == g.Trial.BOLD and g.trial_time == 0 and g.trial_intro > 0,
		"Trial retry"
	)
	g.finish_trial()
	key_press(g, KEY_ESCAPE)
	touch(g, 7, g.journal.endurance_box(0, true).get_center())
	check(g.trial_active and g.trial == g.Trial.SAFE, "Menu trial shortcut")
	g.finish_trial()
	g.book.finish(g)
	check(
		(
			g.book.record(g, 5).tries == 1
			and g.book.record(g, 6).tries == 2
			and g.book.record(g, 6).clears == 1
			and not g.book.history()
			and not g.book.seen(2)
		),
		"Practice records mixed"
	)
	key_press(g, KEY_ESCAPE)
	key_press(g, KEY_5)
	check(g.trial_active and g.trial == g.Trial.BOLD, "Keyboard trial shortcut")
	g.start_run()
	g.levels[4] = 1
	g.book.track(g)
	g.next_phase()
	g.book.track(g)
	g.mode = g.Mode.MENU
	g.tap(g.journal.TRAIN.get_center())
	g.tap(g.journal.training(0).get_center())
	check(
		g.mode == g.Mode.DECLARE and g.hp == 1 and g.life == 0 and g.levels.max() == 0,
		"Practice setup"
	)
	g.tick_intro(2)
	g.inv = 0
	g.hurt()
	g.book.finish(g)
	key_press(g, KEY_R)
	g.tick_intro(2)
	g.phase_time = 3.45
	g.boss.hp = 0
	g.step(0.1, Vector2.ZERO, false)
	g.tick_intro(g.finale.duration)
	g.book.finish(g)
	g.book.finish(g)
	var record = g.book.record(g, 1)
	check(
		g.won and record.tries == 2 and record.captures == 1 and record.best == 3.45,
		"Capture not recorded"
	)
	g.retry()
	g.tick_intro(2)
	g.phase_time = 29.99
	g.step(0.02, Vector2.ZERO, false)
	g.tick_intro(g.finale.duration)
	g.book.finish(g)
	check(
		(
			g.book.record(g, 1).clears == 2
			and g.book.record(g, 1).captures == 1
			and not g.book.history()
		),
		"Timeout or practice leaked"
	)
	g.start_run()
	g.time = 1
	g.attack_cd = 3  # Isolate the synthetic kill chain from actual stage kills.
	g.inv = 0
	g.field.fan(g.player + Vector2(12, 0), 0, 1, 0, 50)
	for i in 40:
		g.step(1.0 / 60, Vector2.ZERO, false)
	check(g.stats.close_calls == 1, "Near miss was not counted once")
	for i in 5:
		g.stats.on_kill(g)
	g.time += 2
	g.stats.on_kill(g)
	check(g.stats.kill_chain == 1 and g.stats.best_kills == 5, "Chain expiry")
	g.mode = g.Mode.RESULT
	g.book.finish(g)
	g.book = preload("res://chronicle.gd").new()
	g.wheel_mode = g.Wheel.PLAYER
	g.thumb_space = g.ThumbSpace.AUTO
	g.book.open(g, location)
	check(g.wheel_mode == g.Wheel.FLOATING, "Wheel preference lost")
	check(g.thumb_space == g.ThumbSpace.NORMAL, "Margin preference lost")
	check(
		g.book.history().size() == 1 and g.book.best(g) > 0 and g.book.seen(14),
		"History load failed"
	)
	check(
		(
			not g.shake_enabled
			and is_equal_approx(g.sounds.volume, 0.8)
			and is_equal_approx(g.music.volume, 0.8)
		),
		"Settings load"
	)
	g.hard = true
	check(not g.book.best(g) and not g.book.record(g, 1).tries, "Difficulty records leaked")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(location))
	g.sounds.silence()
	g.free()


func check_tuning(g):
	g.start_run()
	g.rate(5, "贯穿  ×  4")
	var first = g.style
	g.rate(5, "贯穿  ×  5")
	check(g.style == first, "Repeated penetration scoring")
	g.start_run()
	g.next_phase()
	g.levels[1] = 2
	g.timers.fill(5.0)
	g.ignite(g.boss.p)
	g.ignite(g.boss.p)
	g.attacks(0.01)
	check(g.contrib[1] == 20, "Stacked burn damage")
	check(g.stats.best_damage == 20 and g.CARDS[1] in g.stats.highlight, "Missing damage highlight")
	g.field.fan(g.player, 0, 600, 0.2, 34)
	check(g.field.bullets.size() == g.Field.LIMIT, "Projectile cap")
	var last = g.field.bullets.back()
	for i in range(0, g.Field.LIMIT, 2):
		g.field.bullets[i].alive = false
	g.field.advance(0.01, g.AREA)
	check(
		(
			g.field.bullets.size() == 240
			and g.field.bullets.back() == last
			and g.field.bullets.all(func(b): return b.alive)
		),
		"Compaction changed bullet order"
	)


func check_local_status():
	var g = preload("res://main.gd").new()
	g.start_run()
	for x in [34, 492, 950]:
		for y in [34, 575, 576, 686]:
			g.player = Vector2(x, y)
			for f in [0.0, 0.5, 1.0]:
				var l = Vector2.from_angle(g.meter_angle(-1, f)) * g.METER_RADIUS
				var r = Vector2.from_angle(g.meter_angle(1, f)) * g.METER_RADIUS
				check(
					l.x < 0 and r.x > 0 and is_equal_approx(l.x, -r.x) and absf(l.y - r.y) < 0.001,
					"Meter sides shifted"
				)
				check(is_equal_approx(r.angle(), (1 - 2 * f) * g.METER_HALF_ANGLE), "Meter rotated")
	g.update_meters(0)
	g.hp = 4
	g.sp = 55
	g.update_meters(0.1)
	check(
		g.left_value() == 4 and g.left_slots() == 5 and g.lost_segment == 4 and g.left_flash > 0,
		"Life loss flash"
	)
	check(g.right_value() == 2.75 and g.right_flash > 0, "Partial spirit segment")
	g.update_meters(1)
	check(g.left_flash == 0 and g.right_flash == 0, "Stuck meter highlight")
	g.practice_trial(g.Trial.SAFE)
	check(g.left_value() == 1 and g.left_slots() == 1 and g.left_flash == 0, "Safe trial allowance")
	g.trial_hits = 1
	g.trial_time = 6.25
	check(g.left_value() == 0 and g.right_value() == 6.25, "Safe trial hit and elapsed")
	g.practice_trial(g.Trial.BOLD)
	g.trial_grazes = 6
	check(g.left_value() == 6 and g.left_slots() == 8, "Bold trial graze count")
	g.trial_grazes = 10
	check(g.left_value() == 8, "Bold meter overflow")
	g.start_run()
	check(g.left_value() == 5 and g.right_value() == 0 and g.lost_segment == -1, "Meter reset")
	g.hud.free()
	g.field.free()
	g.free()


func check_feedback():
	var g = preload("res://main.gd").new()
	root.add_child(g)
	g.start_run()
	g.cue("shot")
	g.cue("shot")
	check(g.sounds.voices.filter(func(v): return v.playing).size() == 1, "Shot audio flood")
	for key in g.sounds.BANK:
		g.cue(key)
	check(
		(
			g.sounds.voices.size() == 8
			and g.sounds.voices.any(func(v): return v.stream == g.sounds.BANK.capture[0])
		),
		"Audio priority"
	)
	g.inv = 0
	g.hurt()
	for i in 3:
		g._physics_process(1.0 / 60)
	check(g.time == 0 and g.hp == 4 and g.flash > 0, "Missing brief hit stop")
	g.start_run()
	g.next_phase()
	g.next_phase()
	g.tick_intro(g.Finale.BREAK_AT)
	check(g.mode == g.Mode.FINALE and g.sounds.cooldown.has("capture"), "Missing capture feedback")
	g.sounds.silence()
	g.free()


func check_weapons():
	var g = Game.new()
	for hero in 2:
		g.hero = hero
		g.start_run()
		g.inv = 0
		var edge = g.player + Vector2(9.5, 0)
		check(g.watch_target(edge, 154) == (hero == 1), "Watch vs hit radius")
		g.field.fan(edge, 0, 1, 0, 0)
		g.step(1.0 / 60, Vector2.ZERO, false)
		check(g.hp == 5 - hero and g.grazes == 1 - hero, "Hero collision boundary")
		g.practice_trial(g.Trial.SAFE)
		g.trial_intro = 0
		g.field.fan(g.player + Vector2(9.5, 0), 0, 1, 0, 0)
		g.trial_step(1.0 / 60, Vector2.ZERO, false)
		check(g.trial_hits == hero and g.trial_grazes == 1 - hero, "Trial collision boundary")
	g.hero = 1
	for speed in [91, 402]:
		g.start_run()
		var e = {
			p = g.player + Vector2(0, -400),
			motion = Vector2(speed, 0),
			hp = 100,
			r = 16,
			big = false
		}
		g.enemies.append(e)
		g.attack_cd = 2
		g.shoot(g.player, e, 1)
		var old_miss = INF
		for frame in 42:
			e.p += e.motion / 60.0
			old_miss = minf(
				old_miss, e.p.distance_to(g.player + Vector2.UP * 820 * (frame + 1) / 60.0)
			)
			g.attacks(1.0 / 60)
		check(old_miss > 22 and e.hp == 74, "Intercept missed moving target")
	g.start_run()
	g.focus = true
	for offset in [Vector2(0, -120), Vector2(34, -260), Vector2(50, -360), Vector2(100, -120)]:
		g.enemies.append({p = g.player + offset, hp = 100, r = 16, big = false})
	g.volley(g.enemies[0])
	check(g.enemies.map(func(e): return e.hp) == [66, 100, 100, 100], "Pulse auto-aimed")
	g.player.x += 40
	g.enemies.append({p = g.player + Vector2.DOWN * 45, hp = 100, r = 16, big = false})
	g.volley(g.nearest(g.player))
	check(
		g.enemies.map(func(e): return e.hp) == [66, 66, 66, 100, 100],
		"Pulse failed to follow horizontal movement"
	)
	g.player.x -= 40
	g.levels[4] = 1
	g.volley(g.enemies[0])
	check(
		g.enemies.map(func(e): return e.hp) == [32, 66, 66, 90, 100] and g.contrib[4] == 10,
		"Doll cross"
	)
	for level in [1, 2]:
		g.start_run()
		g.levels[4] = level
		g.attack_cd = 2
		g.timers[4] = 2
		for x in [0, 100, 200, 300]:
			g.enemies.append({p = g.player + Vector2(x, -120), hp = 100, r = 16, big = false})
		g.shoot(g.player, g.enemies[0], 1)
		for tick in 12:
			g.attacks(1.0 / 60)
		var expected = [74, 90, 100, 100] if level == 1 else [74, 84, 84, 100]
		check(g.enemies.map(func(e): return e.hp) == expected, "Cross range or recursive split")
	g.start_run()
	for i in range(6, 0, -1):
		g.enemies.append({p = g.player + Vector2.UP * 60 * i, hp = 100, r = 16, big = false})
	g.pulse()
	check(g.enemies.map(func(e): return e.hp) == [100, 66, 66, 66, 66, 66], "Nearest five only")
	g.field.free()
	g.free()


func check_lake_routes():
	var g = Game.new()
	var original = []
	for pass_id in 2:
		g.start_run()
		g.player = Vector2(32, 28) if pass_id else Vector2(940, 80)
		var rows = []
		for t in [0.0, 12.0, 26.0, 40.0, 46.0, 48.0, 64.9]:
			g.director.dispatch(g, t, false)
		for e in g.enemies:
			rows.append([e.role, e.born, e.p, g.director.lake_position(e, 2.6)])
		if pass_id:
			check(rows == original, "Spawn schedule or route changed with player position")
		else:
			original = rows
		var sniper = g.enemies.filter(func(e): return e.role == g.director.SNIPER)[0]
		g.time = sniper.born + 1.04
		g.director.move(g, sniper, 0.01)
		var locked = sniper.aim
		g.player = Vector2(492, 680)
		g.time += 0.3
		g.director.move(g, sniper, 0.01)
		check(
			(
				g.field.bullets.size() == 3
				and locked.is_equal_approx(g.field.bullets[0].velocity.normalized())
			),
			"Sniper changed locked heading"
		)
		var elite = g.enemies.filter(func(e): return e.role == g.director.ELITE)[0]
		g.time = 49.7
		g.director.move(g, elite, 0.01)
		check(g.field.bullets.size() == 51, "Lost lotus petals")
		g.director.move(g, sniper, 0.01)
		check(sniper.hp == 0 and not g.kills, "Escaping enemy granted rewards")
	g.field.free()
	g.free()


func check_treasures():
	var g = Game.new()
	for slot in 3:
		g.start_classic()
		var t = g.treasures
		for turn in 4:
			if turn:
				g.begin_gift()
			check(
				(
					t.choices.size() == 3
					and t.choices.filter(func(id): return t.COST.has(id)).size() == 1
					and t.COST.has(t.choices[2])
				),
				"Loan split"
			)
			var selected = t.choices[slot]
			g.pick_gift(slot)
			check(
				(
					t.held.size() == turn + 1
					and t.held.back() == selected
					and selected not in t.deck
					and not g.upgrades
					and not g.standby
				),
				"Independent treasure"
			)
	g.start_run()
	var t = g.treasures
	for i in t.NAMES.size():
		t.take(g)
	g.levels[0] = 1
	g.timers[0] = 3
	g.field.ring(g.player, 16, 0, 0)
	g.enemies = [dummy(g.player + Vector2.UP * 70)]
	g.activate()
	check(
		(
			g.shots.size() == 12
			and t.benefits[t.COMET] == 12
			and t.benefits[t.BELL] == 2
			and g.timers[0] == 1
			and is_equal_approx(g.skill_cd, 10.4)
			and g.skill_ready()
		),
		"Comet or double cast"
	)
	g.activate()
	check(not g.skill_ready() and t.uses[t.MIRROR] == 1, "Double charge spent")
	g.enemies.clear()
	g.skill_cd = 0.01
	g.step(0.02, Vector2.ZERO, false)
	check(g.skill_ready() and g.skill_cd > 10, "Charge recovery")
	g.gain_sp(300)
	g.spell()
	check(g.sp == 100 and not g.spell_ready() and t.uses[t.DEW] == 1, "Stored spell")
	g.magic.advance_seal(g, 2)
	g.spell()
	check(g.sp == 0 and g.cast_count == 2, "Second seal")
	g.hp = 1
	g.inv = 0
	g.life = 1
	g.hurt()
	check(g.hp == 1 and g.life == 1 and t.ward_used, "Ward before life")
	g.inv = 0
	g.hurt()
	check(g.life == 0, "Ward repeated")
	g.hp = 3
	t.lotus_kills = 0
	t.elixir_kills = 0
	for i in 35:
		t.on_kill(g)
	check(g.hp == 4 and t.uses[t.LOTUS] == 2, "Elixir or lotus")
	g.practice_trial(g.Trial.BOLD)
	check(g.treasures.held.is_empty(), "Practice treasure")
	g.field.free()
	g.free()


func check_bond_save():
	var g = preload("res://main.gd").new()
	root.add_child(g)
	var path = "user://bonds-%d.cfg" % Time.get_ticks_usec()
	var old = ConfigFile.new()
	old.set_value("seen", "4", true)
	old.set_value("options", "hard", true)
	old.set_value("history", "runs", [[0, false, true, 200, 3, "旧记录", [1, 1, 0, 0, 0, 0], 1]])
	old.save(path)
	g.book = preload("res://chronicle.gd").new()
	g.book.open(g, path)
	var b = g.book
	check(g.hard and b.reached_hall() and b.history().size() == 1, "Old save lost")
	check(
		(
			b.count_at_least(b.AVAILABLE) == 19
			and not b.count_at_least(b.FOUND)
			and (
				b.begin_run().slice(0, 9)
				== [true, true, true, true, false, false, false, false, true]
			)
		),
		"Incorrect legacy unlocks"
	)
	touch(g, 4, g.journal.BOND_BUTTON.get_center())
	check(g.mode == g.Mode.ARCHIVE and g.journal.bonds, "Missing touch archive")
	key_press(g, KEY_TAB)
	check(not g.journal.bonds, "Archive tab")
	key_press(g, KEY_ESCAPE)
	g.start_practice()
	g.stack = 4
	g.graze()
	check(not b.highlights and b.state(4) == b.LOCKED, "Practice unlocked a bond")
	g.start_run()
	g.mode = g.Mode.FORK
	g.choose_trial(g.Trial.SAFE)
	b.advance(g, 4, b.AVAILABLE)
	check(b.state(4) == b.LOCKED, "Trial unlocked a bond")
	g.start_run()
	g.levels = [1, 0, 1, 1, 1, 0]
	check(not g.awakened(4, 3) and not g.bond_preview(0).is_empty(), "Locked badges")
	check(
		g.BONDS[4][2] not in g.quick_hint(0) and not str(g.bond_preview(0)).contains(g.BONDS[4][2]),
		"Locked hint leaked"
	)
	g.attacks(0.01)
	check(b.state(5) == b.LOCKED, "Empty watch unlocked thread")
	g.director.spawn(g, g.director.ELITE, 0)
	g.enemies[0].p = g.player + Vector2.UP * 150
	g.stack = 4
	g.graze()
	g.timers[2] = 0
	g.field.fan(g.player + Vector2.UP * 86, 0, 2, 0, 0)
	g.attacks(0.01)
	check(
		b.state(1) == b.FOUND and b.state(4) == b.AVAILABLE and b.state(5) == b.AVAILABLE,
		"Accomplishment missing"
	)
	check(
		g.reactions[4] == 0 and g.reactions[5] == 0 and not g.awakened(5, 4),
		"Unlock changed current build"
	)
	g.mode = g.Mode.RESULT
	g.tap(g.journal.FINDINGS.get_center())
	check(g.mode == g.Mode.ARCHIVE and g.journal.from_results, "Result link")
	key_press(g, KEY_ESCAPE)
	g.book.finish(g)
	check(g.mode == g.Mode.RESULT and b.history().size() == 2, "Duplicate result")
	g.book = preload("res://chronicle.gd").new()
	g.book.open(g, path)
	b = g.book
	g.hard = false
	g.hero = 1
	g.start_run()
	check(
		(
			g.bond_enabled.slice(0, 6).all(func(x): return x)
			and not b.highlights
			and b.state(1) == b.FOUND
		),
		"Reload or shared unlock failed"
	)
	g.levels = [1, 0, 1, 1, 1, 0]
	check(g.awakened(4, 3) and g.awakened(5, 4), "Next run preview missing")
	g.director.spawn(g, g.director.ELITE, 0)
	g.enemies[0].p = g.player + Vector2.UP * 150
	g.stack = 4
	g.graze()
	g.field.fan(g.player + Vector2.UP * 86, 0, 1, 0, 0)
	g.attacks(0.01)
	check(
		(
			g.link_damage[4] == 32
			and g.link_damage[5] == 18
			and b.state(4) == b.FOUND
			and b.state(5) == b.FOUND
		),
		"New bonds did not fire"
	)
	g.levels[0] = 2
	g.levels[4] = 2
	g.timers[2] = 0
	g.graze_cd = 0
	g.stack = 4
	g.enemies[0].hp = 2000
	g.graze()
	g.field.fan(g.player + Vector2.UP * 86, 0, 1, 0, 0)
	g.attacks(0.01)
	check(b.state(4) == b.MASTERED and b.state(5) == b.MASTERED, "Missing mastery")
	g.reaction(4)
	check(b.state(4) == b.MASTERED, "Discovery downgraded mastery")
	var disk = ConfigFile.new()
	check(
		disk.load(path) == OK and disk.get_value("bonds", "rift_blade") == b.MASTERED,
		"Save delayed until settlement"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.sounds.silence()
	g.free()


func _initialize():
	preload("res://tests/checkpoint.gd").run(self)
	check_history_pages()
	check_damage_sources()
	check_reserve_wheel()
	check_mastery()
	check_aid_entry()
	check_wheel_inspection()
	check_bond_markers()
	preload("res://tests/campaign.gd").run(self)
	preload("res://tests/roadmap.gd").run(self)
	check_lake_routes()
	check_treasures()
	check_weapons()
	await process_frame
	preload("res://tests/portrait.gd").run(self)
	check_stage_loading()
	check_records()
	check_bond_save()
	check_local_status()
	check_feedback()
	check_score()
	check_patterns()
	check_magic()
	check_skill_bonds()
	check_spell_clock()
	check_pause_offers()
	check_encounters()
	check_practice()
	check_modes()
	check_touch()
	check_thumb_space()
	check_stick_resume()
	var game = Game.new()
	check_tuning(game)
	check_stage(game)
	check_awakening(game)
	check_homing(game)
	check_queue(game)
	check_clock_and_slide()
	check_fork_input()
	check_trials()
	check_pacts(game)
	game.field.free()
	game.free()
	for hero in 2:
		for move in [false, true]:
			seed(23)
			var g = Game.new()
			g.hero = hero
			g.start_run()
			g.treasures.deck.sort()
			g.treasures.rng.seed = 72
			g.treasures.take(g, g.treasures.deck.find(g.Treasures.WATCH))
			for frame in 60 * 160:
				if g.mode == g.Mode.RESULT:
					break
				if g.mode in [g.Mode.RETREAT, g.Mode.FINALE, g.Mode.DECLARE]:
					g.tick_intro(1.0 / 60)
					continue
				if g.mode == g.Mode.DIALOGUE:
					g.advance_dialogue(true)
					continue
				if g.mode == g.Mode.FORK:
					g.choose_trial(g.Trial.SKIP)
					g.pick_gift(0)
					g.enter_hall(2)
				if not g.offers.is_empty():
					check(g.offers.size() == 3, "Missing upgrade options")
					for id in g.offers:
						check(g.has_room(id) and g.offers.count(id) == 1, "Invalid upgrade")
					g.pick(0)
				var direction = Vector2.ZERO
				if move:
					direction = Vector2.from_angle(g.time * 1.7)
					# Move into homing range against the boss instead of circling at long range.
					if g.hero == 0 and g.boss and g.player.distance_to(g.boss.p) > 255:
						direction = g.player.direction_to(g.boss.p)
					# Steer away from immediate threats instead of following a fixed circle through them.
					for b in g.field.bullets:
						if b.alive and g.inv <= 0 and g.player.distance_to(b.pos) < 45:
							direction = b.pos.direction_to(g.player)
							break
					if g.sp >= 100:
						g.spell()
					if g.skill_cd <= 0:
						g.activate()
				g.step(1.0 / 60, direction, g.phase >= 3 or (g.hero == 1 and g.boss != null))
			print([hero, move, g.won, g.time, g.peak, g.levels, g.contrib])
			check(g.mode == g.Mode.RESULT and g.won == move, "Unexpected outcome")
			if g.won:
				check(
					g.phase == 4 and g.lake_clear and g.upgrades == 6 and g.cast_count > 0,
					"Missing phase"
				)
			g.start_run()
			check(g.kills == 0 and g.peak == 0 and g.field.bullets.is_empty(), "Reset failed")
			g.levels = [1, 1, 1, 0, 0, 0]
			g.next_phase()
			g.field.fan(g.player, 0, 7, 0.2, 90)
			g.attacks(0.01)
			check(g.combos == 1 and g.pools.size() == 2, "Flame combo failed")
			check(g.contrib[2] == 7 and g.erase(200) == 0, "Duplicate cancels")
			g.field.free()
			g.free()
	quit(failures)


func check_bond_markers():
	var g = preload("res://main.gd").new()
	g.start_run()
	check(g.MARKS.length() == g.CARDS.size(), "Missing mark")
	check(g.ALLY.size() == g.CARDS.size(), "Incomplete portrait table")
	for tex in g.ALLY:
		check(
			tex is Texture2D and tex.get_width() >= 170 and tex.get_width() == tex.get_height(),
			"Missing portrait"
		)
	for id in g.CARDS.size():
		check(g.MARKS.count(g.MARKS[id]) == 1, "Ambiguous mark")
	g.levels[2] = 1
	g.offers = [3, 1, 4]
	check(g.aid_tag(3) == "成型" and g.quick_hint(3) == "时之怀表 · 时停斩", "Formation preview")
	check(g.bond_stage(1) == g.Link.MISSING and not g.bond_changes(4), "Locked link")
	g.pick(0)
	check(
		(
			g.changed_links == [1]
			and g.bond_stage(1) == g.Link.FORMED
			and g.book.state(1) == g.book.AVAILABLE
		),
		"Formation confused with trigger"
	)
	g.reaction(1)
	check(g.link_until[1] > g.time and g.book.state(1) == g.book.FOUND, "Activation not shown")
	g.offers = [2, 1, 4]
	check(g.aid_tag(2) == "觉醒" and g.AWAKEN_HELP[1] in g.slide_hint(2), "Awakening preview")
	g.pick(0)
	check(
		g.awakened(1) and g.changed_links == [1] and not g.bond_changes(3),
		"Repeat awakening preview"
	)
	check(g.stage_uses(1) == 0 and g.reactions[1] == 1, "Base effect counted as awakening")
	g.trigger_awakening(1)
	check(g.stage_uses(1) == 1, "Awakening count missing")
	g.start_run()
	g.levels[0] = 1
	g.levels[4] = 2
	check(not g.changed_links and g.bond_changes(1) == [2, 0], "Multiple links")
	g.hud.free()
	g.field.free()
	g.free()


func check_wheel_inspection():
	var g = preload("res://main.gd").new()
	var origin = Vector2(810, 520)
	var drag = InputEventScreenDrag.new()
	drag.index = 9
	for layout in [g.Wheel.PLAYER, g.Wheel.FIXED, g.Wheel.FLOATING]:
		g.start_run()
		g.wheel_mode = layout
		g.limits = [5]  # Isolate one pick even if the pilot scores another level during the hold.
		g.kills = 5
		g.levels[2] = 1
		g.offers = [0, 1, 3]
		var saved = g.offers.duplicate()
		touch(g, 7, Vector2(223, 453))
		touch(g, 9, origin)
		# Slow movement, skill and spell holds never inspect an aid.
		for direction in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT]:
			drag.position = origin + direction * 80
			g._input(drag)
			for n in 54:
				g._physics_process(1.0 / 60)
			check(g.mode == g.Mode.PLAY and g.inspect_elapsed == 0, "Non-aid paused game")
		for delta in [Vector2(-60, -80), Vector2.UP * 80, Vector2.ZERO, Vector2(60, -80)]:
			drag.position = origin + delta
			g._input(drag)
			for n in 34:
				g._physics_process(1.0 / 60)
			check(g.mode == g.Mode.PLAY and g.upgrades == 0, "Inspection timer leaked")
		for n in 16:
			g._input(drag)
			g._physics_process(1.0 / 60)
		check(
			g.mode == g.Mode.CHOICE and g.card_select == 2 and g.offers == saved,
			"Hold lost focus or rerolled"
		)
		check(
			(
				g.inspection_links(3) == [1]
				and g.stick.suspended_finger == 7
				and not g.stick.concentrated()
			),
			"Inspection state"
		)
		var before = g.time
		var cd = g.skill_cd
		touch(g, 9, drag.position, false)
		g._physics_process(2)
		check(
			g.mode == g.Mode.CHOICE and g.time == before and g.skill_cd == cd and g.upgrades == 0,
			"Lift or time passed through inspection"
		)
		touch(g, 9, g.TOUCH_BACK.get_center())
		touch(g, 9, g.TOUCH_BACK.get_center(), false)
		g.stick.drag(7, Vector2(205, 446))
		check(
			g.mode == g.Mode.PLAY and g.offers == saved and g.stick.finger == 7,
			"Stash lost selection or movement"
		)
		touch(g, 9, origin)
		g._input(drag)
		for n in 50:
			g._physics_process(1.0 / 60)
		touch(g, 9, drag.position, false)
		touch(g, 9, g.choice_box(0).get_center())
		touch(g, 9, g.choice_box(0).get_center(), false)
		check(
			g.mode == g.Mode.PLAY and g.upgrades == 1 and g.levels[0] == 1,
			"Cannot choose different card"
		)
	g.start_run()
	g.kills = 5
	g.draft()
	touch(g, 9, origin)
	g._input(drag)
	g._physics_process(0.2)
	g.background_pause()
	touch(g, 9, drag.position, false)
	check(g.mode == g.Mode.PAUSE and g.inspect_elapsed == 0 and not g.upgrades, "Background hold")
	g.hud.free()
	g.field.free()
	g.free()


func check_aid_entry():
	var g = preload("res://main.gd").new()
	for tier in 4:
		g.start_run()
		g.inv = 0
		g.limits = [5]
		g.kills = 5
		g.levels[3] = tier % 2
		g.levels[2] = int(tier >= 2)
		g.offers = [3, 1, 4]
		var radius = [140, 180, 230, 290][tier]
		g.field.ring(g.player + Vector2.RIGHT * (radius - 1), 8, 0, 0)
		g.field.ring(g.player + Vector2.LEFT * (radius + 1), 1, 0, 0)
		if tier % 2:
			g.read_offers()
			check(g.entry_left == 0 and g.field.bullets[0].alive, "Preview triggered entry")
		g.pick(0)
		check(
			g.entry_sparks.size() == 8 and g.entry_sparks[0].distance_to(g.player) == radius - 1,
			"Wrong entry sparks"
		)
		check(g.entry_title() == ["半灵反击", "半灵反击", "时停斩", "环形剑阵"][tier], "Entry title")
		check(g.entry_tier == tier and g.entry_left == 0.5 and g.inv == 0.5, "Entry protection")
		check(
			(
				g.field.bullets.filter(func(b): return b.alive).size() == 1
				and g.field.bullets.back().alive
			),
			"Entry radius"
		)
		check(g.style == 0 and g.grazes == 0 and g.counters == 0, "Entry awarded combat credit")
		g.hurt()
		check(g.hp == 5, "Entry damage")
		g.mode = g.Mode.PAUSE
		g.step(1, Vector2.ZERO, false)
		check(g.inv == 0.5 and g.entry_left == 0.5, "Paused entry elapsed")
		g.mode = g.Mode.PLAY
		g.timers[2] = 3  # Isolate the pulse from the independent pocket watch.
		g.field.ring(g.player + Vector2.RIGHT * 60, 1, 0, 0)
		for n in 31:
			g.step(1.0 / 60, Vector2.ZERO, false)
		check(
			g.entry_left == 0 and g.inv <= 0 and g.field.bullets.size() >= 2,
			"Entry did not expire or erased twice"
		)
	g.start_run()
	g.offers = [0, 1, 2]
	g.inv = 2
	g.trial_active = true
	g.pick(0)
	check(g.entry_left == 0 and g.levels[0] == 0, "Trial allowed entry")
	g.trial_active = false
	g.pick(0)
	check(g.inv == 2 and g.entry_left == 0.5, "Entry shortened invulnerability")
	g.hud.free()
	g.field.free()
	g.free()


func check_mastery():
	var g = preload("res://main.gd").new()
	g.plan()
	g.itinerary = [0, 1, 2]
	g.preview()
	g.depart(2)
	g.pick_gift(0)
	g.bond_enabled.fill(false)
	for chapter in 3:
		g.act = chapter
		var base = g.weight(3)
		g.standby.assign([2])
		g.bond_enabled[1] = true
		check(g.weight(3) == base + g.PARTNER_BONUS[chapter], "Missing partner bonus")
		g.bond_enabled[1] = false
		check(g.weight(3) == base, "Locked partner bonus")
		g.standby.assign([3])
		var one = g.weight(3)
		g.standby.append(3)
		var two = g.weight(3)
		check(
			(
				(base > one and one > two)
				if chapter == 0
				else (base < one and (two > one if chapter == 2 else two < one))
			),
			"Act upgrade preference"
		)
		g.standby.append(3)
		check(not g.has_room(3) and g.weight(3) == 0 and g.levels[3] == 0, "Standby cap")
		g.standby.clear()
	g.bond_enabled.fill(true)
	g.levels[2] = 1
	for step in [1, 2, 3]:
		g.levels[3] = step
		check(
			g.bond_stage(1) == (g.Link.FORMED if step == 1 else g.Link.AWAKE), "Link stage changed"
		)
	g.roster = range(g.ALLIES.size())
	g.levels.fill(2)
	for id in g.roster:
		g.offers = [id]
		check(g.aid_help(id) == g.mastery_help(id) and g.has_room(id), "Missing mastery preview")
		g.pick(0)
		check(
			(
				g.mastery_entry()
				and g.entry_title() == g.CARDS[id]
				and not g.has_room(id)
				and g.level_name(id) == "极意"
			),
			"Mastery entry %d" % id
		)
	g.levels.fill(0)
	g.attack_cd = 100
	var target = {p = g.player + Vector2.UP * 100, hp = 100000, r = 12, big = false}
	g.enemies = [target]
	for id in g.roster:
		g.levels.fill(0)
		g.levels[id] = 3
		g.timers.fill(0)
		g.shots.clear()
		var hp = target.hp
		match id:
			1:
				g.ignite(target.p)
				g.pools[0].t = 0.01
				g.pools[0].cd = 1
				g.timers[1] = 10
			2:
				g.field.ring(target.p, 1, 0, 100)
			3:
				g.stack = 2
				g.graze()
				hp = target.hp
			5:
				g.freeze = 0.01
		g.attacks(0.02)
		for j in 2:
			g.time += 0.2
			g.advance_mastery(0.2)
		match id:
			2:
				check(g.stop_left > 0 and not g.field.bullets[0].alive, "Watch mastery")
				for x in [20, 100, 250]:
					g.field.ring(g.player + Vector2.RIGHT * x, 1, 0, 100)
				g.field.advance(0.1, g.AREA, g.stop_origin, g.watch_radius(), g.WATCH_INNER)
				for i in 3:
					check(
						is_equal_approx(
							g.field.bullets[i].pos.x - g.player.x, float([30, 100, 260][i])
						),
						"Watch safe ring"
					)
				g.field.clear()
			5:
				check(g.shots.size() == 16 and g.shots[0].kind == 4, "Thaw shards")
			_:
				var expected = (
					[135, 54, 0, 68, 0, 0][id]
					if id < 6
					else [126, 165, 69, 144, 84][g.STYLES[id - 6]]
				)
				check(
					hp - target.hp == expected if expected else hp > target.hp,
					"Mastery damage %d got %d" % [id, hp - target.hp]
				)
	g.hud.free()
	g.field.free()
	g.free()


func check_reserve_wheel():
	var g = preload("res://main.gd").new()
	var origin = Vector2(810, 455)
	var drag = InputEventScreenDrag.new()
	drag.index = 9
	for layout in [g.Wheel.PLAYER, g.Wheel.FLOATING, g.Wheel.FIXED]:
		g.start_run()
		g.wheel_mode = layout
		g.standby.assign([2, 3])
		touch(g, 9, origin)
		drag.position = origin + Vector2(54, -80)
		g._input(drag)
		check(g.slide_id == 3 and g.slide_stored and g.slide_slot == 1, "Upper standby fan")
		g.offers = [1, 3, 4]
		g._input(drag)
		check(g.slide_stored, "Draft changed active gesture")
		touch(g, 9, drag.position, false)
		check(g.standby_view and g.card_select == 1 and not g.levels[3], "Standby release")
		key_press(g, KEY_ESCAPE)
		touch(g, 9, origin)
		drag.position = origin + Vector2.UP * 80
		g._input(drag)
		g.update_inspection(0.56)
		check(g.slide_id == 3 and not g.slide_stored, "Mixed draft upper fan")
		drag.position = origin + Vector2(54, 80)
		g._input(drag)
		g.update_inspection(0.35)
		check(g.mode == g.Mode.PLAY and g.slide_stored, "Equal ID carried hold across fans")
		drag.position = origin
		g._input(drag)
		touch(g, 9, origin, false)
		check(g.mode == g.Mode.PLAY and g.standby == [2, 3], "Wheel cancel")
		touch(g, 9, origin)
		drag.position = origin + Vector2(54, 80)
		g._input(drag)
		g.update_inspection(0.81)
		touch(g, 9, drag.position, false)
		check(g.mode == g.Mode.CHOICE and g.standby_view and g.card_select == 1, "Standby hold")
		key_press(g, KEY_ENTER)
		check(
			g.levels[3] == 1 and g.standby == [2] and g.offers == [1, 3, 4],
			"Standby spent ordinary choice"
		)
	g.start_run()
	g.standby.assign([2, 3, 4])
	key_press(g, KEY_3)
	check(g.standby_view and g.card_select == 2, "Keyboard standby")
	key_press(g, KEY_ESCAPE)
	g.trial_active = true
	touch(g, 9, origin)
	g.aim_slide(origin + Vector2.UP * 80)
	check(not g.slide_valid() and not g.can_read_offers(true), "Trial exposed standby")
	g.trial_active = false
	g.start_run()
	g.levels = [1, 1, 1, 0, 0, 1]
	g.contrib = [120, 230, 9999, 0, 0, 999]
	g.ice_damage = 170
	for id in [0, 1, 5]:
		g.stats.record_damage(g, id, g.ice_damage if id == 5 else g.contrib[id])
	check(
		g.stats.damage_order(g) == [1, 5, 0] and g.stats.lead(g) == 1, "Defense counted as damage"
	)
	g.start_run()
	var center = g.player
	for dist in [134, 136]:
		g.field.ring(center + Vector2.RIGHT * dist, 1, 0, 0)
	g.activate()
	check(not g.field.bullets[0].alive and g.field.bullets[1].alive, "Barrier clear radius")
	g.step(0.1, Vector2.UP, false)
	check(
		g.barrier_origin == center and g.player != center and is_equal_approx(g.barrier_left, 1.65),
		"Moving barrier timing"
	)
	g.hud.free()
	g.field.free()
	g.free()


func check_damage_sources():
	var g = preload("res://main.gd").new()
	g.start_run()
	var enemy = dummy(g.player + Vector2.UP * 60)
	g.enemies = [enemy]
	g.levels[2] = 1
	g.levels[3] = 1
	g.field.ring(g.player, 2, 0, 0)
	g.activate()
	check(
		g.player_opacity() < 0.6 and g.link_damage[1] == 40 and g.stats.direct.is_empty(),
		"Barrier slash counted twice"
	)
	g.damage(enemy, 100)
	g.damage(enemy, 160, 3)
	g.damage(enemy, 50, g.Origin.PACT)
	g.damage(enemy, 1800, 3, 1)
	g.damage(enemy, 999)
	check(
		g.stats.breakdown(g) == [100, 160, 690, 50] and g.contrib[3] == 850,
		"Overkill or duplicate attribution"
	)
	g.mode = g.Mode.RESULT
	g.tap(g.damage_box(2).get_center())
	check(g.current_damage_tab() == g.DamageGroup.BOND, "Result tab tap")
	key_press(g, KEY_1)
	check(g.current_damage_tab() == g.DamageGroup.PILOT, "Result tab key")
	g.start_run()
	check(g.stats.breakdown(g) == [0, 0, 0, 0] and g.damage_tab == -1, "Result carried over")
	g.inv = 0
	check(g.player_opacity() == 1.0, "Opacity not restored")
	g.inv = 0.01
	check(g.player_opacity() < 0.6, "Invincibility without barrier")
	g.inv = 0
	enemy = dummy(g.player + Vector2.UP * 60)
	g.enemies = [enemy]
	for item in [g.Treasures.COMET, g.Treasures.PETAL]:
		g.treasures.take(g, g.treasures.deck.find(item))
	g.attack_cd = 10
	g.field.ring(g.player, 3, 0, 0)
	g.treasures.petals = 1
	g.activate()
	g.attacks(0.07)
	g.stack = g.counter_threshold() - 1
	g.graze()
	check(
		(
			g.stats.direct.get(g.Origin.COMET, 0) > 0
			and g.stats.direct.get(g.Origin.PETAL, 0) == 108
			and g.stats.direct.get(g.Origin.COUNTER, 0) == 40
		),
		"Treasure and counter attribution"
	)
	check(
		g.stats.breakdown(g)[0] == 40 and g.stats.breakdown(g)[3] == 960 - enemy.hp,
		"Treasure mixed into pilot"
	)
	g.hud.free()
	g.field.free()
	g.free()


func check_history_pages():
	var g = preload("res://main.gd").new()
	var j = g.journal
	var location = "user://pages-%d.cfg" % Time.get_ticks_usec()
	var b = g.book
	b.path = location
	key_press(g, KEY_J)
	key_press(g, KEY_RIGHT)
	check(
		g.mode == g.Mode.ARCHIVE and not j.entry and j.history_index == 0,
		"Empty history navigation"
	)
	key_press(g, KEY_ESCAPE)
	b.file.set_value("history", "runs", [[1, false, false, 230, 1, "旧记录", [1, 0, 1, 0, 0, 0], 0]])
	g.start_run()
	g.hero = 1
	g.hard = true
	g.kills = 12
	g.time = 64
	g.levels[2] = 1
	g.levels[3] = 2
	b.advance(g, 1, b.FOUND)
	g.stats.direct[g.Origin.SHOT] = 810
	g.link_damage[1] = 120
	g.reactions[1] = 3
	g.treasures.take(g)
	var item = g.treasures.held[0]
	g.treasures.uses[item] = 5
	g.treasures.record(item, 3.25)
	g.mode = g.Mode.RESULT
	b.finish(g)
	g.plan()
	g.hero = 0
	g.hard = false
	g.time = 300
	g.kills = 125
	g.levels[0] = 3
	g.stats.direct[0] = 1000
	g.mode = g.Mode.RESULT
	b.finish(g)
	g.damage_tab = 2
	touch(g, 1, j.RESULT_HISTORY.get_center())
	check(
		g.mode == g.Mode.ARCHIVE and j.from_results and j.history_tab == 2 and j.entry.kills == 125,
		"Result to history"
	)
	key_press(g, KEY_RIGHT)
	check(
		(
			j.history_tab == 2
			and j.entry.hero == 1
			and j.entry.levels[3] == 2
			and j.entry.links == [1]
			and j.entry.totals == [810, 0, 120, 0]
		),
		"Previous run changed"
	)
	touch(g, 1, j.HISTORY_FINDINGS.get_center())
	check(
		j.findings == {1: b.FOUND} and not b.highlights, "History findings leaked into live report"
	)
	key_press(g, KEY_ESCAPE)
	check(not j.findings and j.history_index == 1 and j.history_tab == 2, "Lost history page")
	touch(g, 1, g.damage_box(0).get_center())
	check(j.history_tab == 0 and g.damage_tab == 2, "Archive changed live tab")
	touch(g, 1, j.OLDER.get_center())
	key_press(g, KEY_RIGHT)
	check(j.entry.legacy and j.history_index == 2 and not j.entry.has("direct"), "Legacy record")
	key_press(g, KEY_P)
	check(j.gallery, "Missing gallery")
	key_press(g, KEY_P)
	touch(g, 1, j.NEWER.get_center())
	check(j.entry.kills == 12 and not j.gallery, "History lost position")
	key_press(g, KEY_ESCAPE)
	check(
		(
			g.mode == g.Mode.RESULT
			and g.kills == 125
			and g.damage_tab == 2
			and b.history().size() == 3
		),
		"Return to live result"
	)
	var saved = ConfigFile.new()
	check(saved.load(location) == OK, "Save history")
	var restored = b.report(saved.get_value("history", "runs")[1])
	check(
		(
			restored.hard
			and restored.direct[g.Origin.SHOT] == 810
			and restored.treasures[item] == 5
			and restored.benefits[item] == 3.25
			and restored.findings == {1: b.FOUND}
			and restored.time == 64
			and restored.link_damage[1] == 120
			and restored.date.length() == 16
		),
		"Reload detailed history"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(location))
	b.path = ""
	for i in b.HISTORY_LIMIT + 2:
		g.start_run()
		g.kills = i
		g.mode = g.Mode.RESULT
		b.finish(g)
	check(
		b.history().size() == b.HISTORY_LIMIT and b.report(b.history().back()).kills == 2,
		"History retention"
	)
	g.hud.free()
	g.field.free()
	g.free()
