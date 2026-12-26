extends SceneTree

var failed := false
const Game = preload("res://expedition.gd")
const LOADOUTS = {
	"stand": [],
	"orbit": [],
	"fire": [1, 0, 4],
	"graze": [3, 2, 5],
	"ice": [2, 5, 3],
	"doll": [4, 1, 0]
}


func _initialize():
	await process_frame
	print(
		"seed,hard,hero,plan,pact,won,time,hits,kills,graze,counters,peak,score,phase1,phase2,core,max_bullets,levels,awaken,contrib,trial"
	)
	for n in [23, 61, 97]:
		for difficulty in [false, true]:
			for hero in 2:
				for plan in LOADOUTS:
					run(n, hero, difficulty, plan)
	quit(1 if failed else 0)


func choose(g, plan):
	for id in LOADOUTS[plan]:
		if g.offers.has(id):
			return g.offers.find(id)
	return 0


func run(n, hero, difficulty, plan):
	seed(n)
	var g = Game.new()
	g.hard = difficulty
	g.hero = hero
	g.start_run()
	var peak = 0
	var times = [0.0, 0.0, 0.0, 0.0, 0.0]
	for frame in 60 * 240:
		match g.mode:
			g.Mode.RESULT:
				break
			g.Mode.RETREAT, g.Mode.FINALE, g.Mode.DECLARE:
				g.tick_intro(1.0 / 60)
				continue
			g.Mode.DIALOGUE:
				g.advance_dialogue(true)
				continue
			g.Mode.FORK:
				g.choose_trial(
					(
						g.Trial.SKIP
						if plan in ["stand", "orbit"]
						else (g.Trial.SAFE if n == 61 else g.Trial.BOLD)
					)
				)
				continue
			g.Mode.GIFT:
				if g.reward_available:
					if g.trial == g.Trial.BOLD:
						g.mode = g.Mode.NOMINATE
						for id in LOADOUTS[plan]:
							g.nominate(id)
							if g.reward_used:
								break
						g.mode = g.Mode.GIFT
					else:
						g.reroll(2)
				g.pick_gift(choose(g, plan))
				continue
			g.Mode.CONTRACT:
				g.enter_hall(2 if plan in ["stand", "orbit"] or n == 97 else 0)
				continue
		if g.standby and not g.trial_active:
			g.deploy_gift(0)
		if g.offers and not g.trial_active:
			g.pick(choose(g, plan))
		var dir = Vector2.ZERO
		if plan != "stand":
			dir = Vector2.from_angle((g.trial_time if g.trial_active else g.time) * 1.7)
			if hero == 0 and g.boss and g.player.distance_to(g.boss.p) > 255:
				dir = g.player.direction_to(g.boss.p)
			if g.sp >= 100:
				g.spell()
			if g.skill_cd <= 0:
				g.activate()
		if g.boss:
			times[g.phase] = g.phase_time
		g.step(1.0 / 60, dir, g.phase >= 3 or (hero == 1 and g.boss != null))
		peak = maxi(peak, g.field.bullets.size())
	if g.mode != g.Mode.RESULT or peak > g.Field.LIMIT or (plan == "stand" and g.won):
		failed = true
		push_error("Unexpected outcome or overflow")
	var row = [
		n,
		int(difficulty),
		hero,
		plan,
		g.pact,
		int(g.won),
		snapped(g.time, 0.1),
		g.stats.hits,
		g.kills,
		g.grazes,
		g.counters,
		g.peak,
		g.stats.score(g),
		snapped(times[1], 0.1),
		snapped(times[2], 0.1),
		snapped(times[4], 0.1),
		peak,
		"".join(g.levels),
		"-".join(g.triggers),
		"-".join(g.contrib),
		int(g.trial_success)
	]
	print(",".join(row))
	g.field.free()
	g.free()
