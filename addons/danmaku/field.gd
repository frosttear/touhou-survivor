extends Node2D
## Projectile field, in local coordinates. Caller advances time to allow pausing.
const LIMIT = 480


class Bullet:
	var pos: Vector2
	var velocity: Vector2
	var pink: bool
	var grazed := false
	var alive := true


var bullets: Array[Bullet] = []


func fan(origin: Vector2, angle: float, count: int, step: float, speed: float, pink := false):
	for i in range(count):
		if bullets.size() >= LIMIT:
			break
		var b := Bullet.new()
		b.pos = origin
		b.velocity = Vector2.from_angle(angle + (i - (count - 1) * 0.5) * step) * speed
		b.pink = pink
		bullets.append(b)


func ring(origin: Vector2, count: int, rotation_offset: float, speed: float):
	fan(origin, rotation_offset, count, TAU / count, speed)


func advance(dt: float, bounds: Rect2):
	for b in bullets:
		b.pos += b.velocity * dt
		b.alive = b.alive and bounds.has_point(b.pos)
	bullets = bullets.filter(func(b): return b.alive)
	queue_redraw()


func clear():
	bullets.clear()
	queue_redraw()


func _draw():
	for b in bullets:
		if not b.alive:
			continue
		var ink := Color("ff427f") if b.pink else Color("16ceff")
		draw_circle(b.pos, 10, Color(ink, 0.22))
		draw_circle(b.pos, 7, Color("08142e"))
		draw_circle(b.pos, 6, ink)
		draw_circle(b.pos, 3.7, Color.WHITE)
