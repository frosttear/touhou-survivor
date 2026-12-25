extends AudioStreamPlayer

const LAKE = preload("res://assets/lake.ogg")
const SPELL = preload("res://assets/spell.ogg")
const Patterns = preload("res://spell_patterns.gd")
const ENTRY = {1: 0, 2: 3, 4: 6}
const LEVEL := -8.0
var current := -1
var phrase := -1
var last_position := 0.0


func update(g, dt):
	if g.mode != g.Mode.PLAY:
		if current == -1:
			return
		# Web samples restart on unpause. Resume explicitly from the simulation clock.
		var paused = g.mode in [g.Mode.PAUSE, g.Mode.CHOICE]
		volume_linear = move_toward(volume_linear, 0, dt * 1.5)
		if paused or volume_linear <= 0.001:
			stop()
			current = -1
		return

	var section = g.phase if g.boss else 0
	var elapsed = g.phase_time if section else (g.hall_time if g.phase == 3 else g.time)
	if g.trial_active:
		elapsed = g.trial_time
	var position = offset(section, elapsed)
	var cycle = floori(elapsed / Patterns.CYCLE)
	var volume = db_to_linear(LEVEL) if g.music_enabled else 0.0
	if section != current:
		current = section
		stream = SPELL if section else LAKE
		volume_linear = volume
		play(position)
	elif OS.has_feature("web") and position < last_position:
		# A browser sample may loop back to the entry offset instead of the track start.
		play(position)
	elif section and cycle != phrase:
		# Correct large stalls at phrase boundaries only. Never drive combat from audio time.
		var actual = get_playback_position()
		var drift = wrapf(actual - position, -stream.get_length() / 2, stream.get_length() / 2)
		if actual > 0 and absf(drift) > 0.20:
			play(position)
	phrase = cycle
	last_position = position
	if not is_equal_approx(volume_linear, volume):
		volume_linear = move_toward(volume_linear, volume, dt * 4)


static func offset(section, elapsed):
	if section == 0:
		return fposmod(elapsed, LAKE.get_length())
	return fposmod(ENTRY[section] * Patterns.CYCLE + elapsed, SPELL.get_length())
