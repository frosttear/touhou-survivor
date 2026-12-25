extends Node

const LAKE = preload("res://assets/lake.ogg")
const SPELL = preload("res://assets/spell.ogg")
const Patterns = preload("res://spell_patterns.gd")
const ENTRY = {1: 0, 2: 3, 4: 6}
const TRIAL := -2
const STAGE_START = {0: 0.0, TRIAL: 26.0, 3: 40.0}
const LEVEL := -8.0
const FADE := 0.36

var active := AudioStreamPlayer.new()
var outgoing := AudioStreamPlayer.new()
var current := -1
var phrase := -1
var mix := 1.0
var volume := 1.0
var gain := 0.0
var web_entry := 0.0
var web_started_ms := 0


func _ready():
	add_child(active)
	add_child(outgoing)


static func offset(section, elapsed):
	if section in STAGE_START:
		return fposmod(STAGE_START[section] + elapsed, LAKE.get_length())
	return fposmod(ENTRY[section] * Patterns.CYCLE + elapsed, SPELL.get_length())


func transition(section, position):
	var spare = outgoing
	outgoing = active
	active = spare
	active.stop()
	current = section
	active.stream = SPELL if section in ENTRY else LAKE
	active.volume_linear = 0.0
	active.play(position)
	web_entry = position
	web_started_ms = Time.get_ticks_msec()
	mix = 0.0 if outgoing.playing else 1.0


func follow_battle(g):
	var section = TRIAL if g.trial_active else g.phase
	var cycle = floori(g.phase_time / Patterns.CYCLE)
	if section != current:
		# Let the stage arrangement run on its own clock, including during pauses.
		transition(section, offset(section, g.phase_time if section in ENTRY else 0.0))
	elif section in ENTRY and cycle != phrase:
		# Resume on the nearest matching beat, preserving whole phrases heard while paused.
		var actual = web_position() if OS.has_feature("web") else active.get_playback_position()
		var half = Patterns.CYCLE / 2
		var drift = wrapf(actual - g.phase_time, -half, half)
		if actual > 0 and absf(drift) > 0.12:
			transition(section, fposmod(actual - drift, SPELL.get_length()))
	phrase = cycle


# The Web sample position worklet resets its counter during the first second.
# Track elapsed real time so the music clock keeps moving when gameplay pauses.
func web_position():
	return web_entry + (Time.get_ticks_msec() - web_started_ms) / 1000.0


func update(g, dt):
	# Web samples loop back to their initial seek offset. Start the full loop once.
	if (
		OS.has_feature("web")
		and web_entry > 0
		and active.playing
		and web_position() >= active.stream.get_length()
	):
		active.play(0.0)
		web_entry = 0.0
		web_started_ms = Time.get_ticks_msec()
	var leaving = (
		g.mode
		in [
			g.Mode.MENU,
			g.Mode.GUIDE,
			g.Mode.RESULT,
			g.Mode.TRAINING,
			g.Mode.ARCHIVE,
			g.Mode.OPTIONS
		]
	)
	if leaving:
		current = -1
	elif g.mode == g.Mode.PLAY:
		follow_battle(g)
	else:
		# Keep the same recording through retreat, dialogue, declarations and menus.
		phrase = -1

	var target = db_to_linear(LEVEL) * volume if g.music_enabled and not leaving else 0.0
	gain = move_toward(gain, target, dt * (1.2 if leaving else 4.0))
	mix = minf(1.0, mix + dt / FADE)
	if active.playing:
		active.volume_linear = gain * sin(mix * PI / 2)
		if leaving and gain == 0.0:
			active.stop()
	if outgoing.playing:
		outgoing.volume_linear = gain * cos(mix * PI / 2)
		if mix >= 1.0 or (leaving and gain == 0.0):
			outgoing.stop()
