extends Node
## Clip, gain in dB, minimum interval, priority.
const BANK = {
	"shot": [preload("res://assets/fx/shot.wav"), -27, 0.135, 0],
	"pierce": [preload("res://assets/fx/slash.wav"), -23, 0.35, 1],
	"hit": [preload("res://assets/fx/hit.wav"), -23, 0.085, 0],
	"breaks": [preload("res://assets/fx/breaks.wav"), -17, 0.11, 1],
	"graze": [preload("res://assets/fx/graze.wav"), -15, 0.07, 2],
	"hurt": [preload("res://assets/fx/hurt.wav"), -9, 0.4, 4],
	"declare": [preload("res://assets/fx/declare.wav"), -13, 0.5, 3],
	"cannon": [preload("res://assets/fx/cannon.wav"), -14, 0.16, 3],
	"seal": [preload("res://assets/fx/seal.wav"), -12, 0.5, 3],
	"shield": [preload("res://assets/fx/shield.wav"), -14, 0.2, 2],
	"clear": [preload("res://assets/fx/clear.wav"), -12, 0.55, 3],
	"capture": [preload("res://assets/fx/capture.wav"), -11, 0.6, 4],
	"rank": [preload("res://assets/fx/rank.wav"), -15, 0.45, 2],
	"slash": [preload("res://assets/fx/slash.wav"), -13, 0.2, 2],
	"alert": [preload("res://assets/fx/alert.wav"), -17, 1, 3],
}
const LIMIT := 8
var voices: Array[AudioStreamPlayer] = []
var cooldown := {}
var volume := 1.0


func _ready():
	for i in LIMIT:
		var voice = AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)


func _process(dt):
	for key in cooldown:
		cooldown[key] = maxf(0, cooldown[key] - dt)


func play(key, pitch = 1.0):
	if volume <= 0 or cooldown.get(key, 0.0) > 0:
		return
	var clip = BANK[key]
	var selected = null
	var priority = clip[3]
	for voice in voices:
		if not voice.playing:
			selected = voice
			break
		if voice.get_meta("priority") < priority:
			priority = voice.get_meta("priority")
			selected = voice
	if selected == null:
		return
	cooldown[key] = clip[2]
	selected.stop()
	selected.set_meta("priority", clip[3])
	selected.stream = clip[0]
	selected.volume_db = clip[1] + linear_to_db(volume)
	selected.pitch_scale = pitch
	selected.play()


func silence():
	for voice in voices:
		voice.stop()
	cooldown.clear()
