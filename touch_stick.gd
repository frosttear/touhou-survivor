extends RefCounted

# Godot viewport coordinates. Track the owning finger even if another finger
# taps an action or slides over the stick.
# Letterbox touches can have negative coordinates. Only the sidebar limits steering.
const SIDEBAR_X := 980.0
const HOME := Vector2(163, 552)
const RADIUS := 100.0
const DEAD := 10.0
const PRECISION := 50.0

var finger := -1
var center := HOME
var offset := Vector2.ZERO
var slow_finger := -1
var suspended_finger := -1


func press_slow(index: int):
	if slow_finger == -1 and index != finger:
		slow_finger = index


func concentrated() -> bool:
	return slow_finger != -1


func begin(index: int, point: Vector2) -> bool:
	if finger != -1 or index == slow_finger or point.x >= SIDEBAR_X:
		return false
	suspended_finger = -1
	finger = index
	center = point
	offset = Vector2.ZERO
	return true


func drag(index: int, point: Vector2, playing := true):
	if index == suspended_finger and suspended_finger != -1:
		# Ignore movement made in menus. Resume from the last known thumb position.
		if not playing or point.x >= SIDEBAR_X:
			center = point
			return
		if center.x >= SIDEBAR_X:
			center = point
		finger = index
		suspended_finger = -1
	if index != finger:
		return
	offset = (point - center).limit_length(RADIUS)
	# Follow the thumb beyond full deflection so a reversal responds immediately.
	center = point - offset


func release(index: int):
	if index == slow_finger:
		slow_finger = -1
	if index == finger or index == suspended_finger:
		suspended_finger = -1
		finger = -1
		center = HOME
		offset = Vector2.ZERO


func clear(keep_thumb := false):
	slow_finger = -1
	if keep_thumb:
		if finger != -1:
			suspended_finger = finger
			center += offset
	else:
		suspended_finger = -1
		center = HOME
	finger = -1
	offset = Vector2.ZERO


func axis() -> Vector2:
	var strength = clampf((offset.length() - DEAD) / (RADIUS - DEAD), 0, 1)
	return offset.normalized() * strength


func precise() -> bool:
	return offset.length() > DEAD and offset.length() <= PRECISION
