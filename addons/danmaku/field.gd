extends Node2D
## Projectile field, in local coordinates. Caller advances time to allow pausing.
const LIMIT = 480
const ICE := Color("22cfff")
const LILAC := Color("ae83ff")
const ROSE := Color("ff518f")
const GOLD := Color("ffce52")
const BEND_TIME := 1.65


class Bullet:
	var pos: Vector2
	var velocity: Vector2
	var pink: bool
	var grazed := false
	var close_pass := false
	var alive := true
	var ink := Color.TRANSPARENT
	var origin: Vector2
	var age := 0.0
	var spin := 0.0
	var bend := 0.0
	var direction: Vector2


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


func shard(origin: Vector2, velocity: Vector2, ink: Color, spin := 0.0, bend := 0.0):
	if bullets.size() >= LIMIT:
		return
	var b := Bullet.new()
	b.origin = origin
	b.pos = origin + velocity * 0.28
	b.velocity = velocity
	b.direction = velocity.normalized()
	b.ink = ink
	b.spin = spin
	b.bend = bend
	bullets.append(b)


func advance_shard(b: Bullet, dt: float):
	var previous = b.pos
	b.age += dt
	if b.bend != 0 and b.age > BEND_TIME:
		var corner = b.origin + b.velocity * (BEND_TIME + 0.28)
		b.pos = corner + b.velocity.rotated(b.bend) * (b.age - BEND_TIME)
	else:
		var rotation = b.spin * smoothstep(0, 1.9, b.age)
		b.pos = b.origin + b.velocity.rotated(rotation) * (b.age + 0.28)
	b.direction = previous.direction_to(b.pos)


func advance(dt: float, bounds: Rect2):
	for b in bullets:
		if b.ink.a == 0:
			b.pos += b.velocity * dt
		elif dt > 0:
			advance_shard(b, dt)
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
		if b.ink.a > 0:
			draw_shard(b)
			continue
		var ink := Color("ff427f") if b.pink else Color("16ceff")
		draw_circle(b.pos, 10, Color(ink, 0.22))
		draw_circle(b.pos, 7, Color("08142e"))
		draw_circle(b.pos, 6, ink)
		draw_circle(b.pos, 3.7, Color.WHITE)


func draw_shard(b: Bullet):
	var d = b.direction
	var p = b.pos
	var ink = b.ink
	draw_line(p - d * 19, p, Color(ink, 0.30), 4, true)
	draw_circle(p, 10, Color(ink, 0.21))
	if ink == GOLD:
		draw_circle(p, 7, Color("181438"))
		draw_circle(p, 6, ink)
		draw_circle(p, 3.7, Color.WHITE)
		return
	var normal = d.orthogonal()
	draw_colored_polygon(
		PackedVector2Array([p - d * 11, p + normal * 7, p + d * 9, p - normal * 7]), Color("0c193e")
	)
	draw_colored_polygon(
		PackedVector2Array([p - d * 9, p + normal * 5.6, p + d * 7, p - normal * 5.6]), ink
	)
	draw_line(p - d * 4, p + d * 4, Color.WHITE, 4, true)
