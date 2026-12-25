extends RefCounted

# Godot viewport coordinates. Track the owning finger even if another finger
# taps an action or slides over the stick.
const AREA := Rect2(0, 0, 640, 720)
const HOME := Vector2(163, 552)
const RADIUS := 100.0
const DEAD := 10.0
const PRECISION := 51.0

var finger := -1
var center := HOME
var offset := Vector2.ZERO
var locked := false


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
		clear()


func clear():
	finger = -1
	center = HOME
	offset = Vector2.ZERO


func axis() -> Vector2:
	var strength = clampf((offset.length() - DEAD) / (RADIUS - DEAD), 0, 1)
	return offset.normalized() * strength


func precise() -> bool:
	return locked or (offset.length() > DEAD and offset.length() <= PRECISION)
