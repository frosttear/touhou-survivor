extends RefCounted

# Godot viewport coordinates. Track the owning finger even if another finger
# taps an action or slides over the stick.
const AREA := Rect2(0, 0, 640, 720)
const HOME := Vector2(163, 552)
const RADIUS := 100.0
const DEAD := 10.0
const PRECISION := 50.0
const HOLD_MS := 260

var finger := -1
var center := HOME
var offset := Vector2.ZERO
var locked := false
var mode_finger := -1
var pressed_at := 0


# Flip on contact. A short press keeps the change, a hold borrows
# the opposite mode until release. Never wait for a timer to start dodging.
func press_mode(index: int, now: int):
	if mode_finger == -1 and index != finger:
		mode_finger = index
		pressed_at = now


func release_mode(index: int, now: int, canceled: bool):
	if mode_finger != index:
		return
	if not canceled and now - pressed_at < HOLD_MS:
		locked = not locked
	mode_finger = -1


func concentrated() -> bool:
	return locked != (mode_finger != -1)


func held() -> bool:
	return mode_finger != -1 and Time.get_ticks_msec() - pressed_at >= HOLD_MS


func begin(index: int, point: Vector2) -> bool:
	if finger != -1 or not AREA.has_point(point):
		return false
	finger = index
	center = point
	offset = Vector2.ZERO
	return true


func drag(index: int, point: Vector2):
	if index != finger:
		return
	offset = (point - center).limit_length(RADIUS)
	# Follow the thumb beyond full deflection so a reversal responds immediately.
	center = point - offset


func release(index: int):
	if index == finger:
		finger = -1
		center = HOME
		offset = Vector2.ZERO


func clear():
	mode_finger = -1
	finger = -1
	center = HOME
	offset = Vector2.ZERO


func axis() -> Vector2:
	var strength = clampf((offset.length() - DEAD) / (RADIUS - DEAD), 0, 1)
	return offset.normalized() * strength


func precise() -> bool:
	return offset.length() > DEAD and offset.length() <= PRECISION
