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
	var sprite := 0
	var grazed := false
	var close_pass := false
	var alive := true
	var ink := Color.TRANSPARENT
	var origin: Vector2
	var age := 0.0
	var cast := false
	var hold := 0.0
	var spin := 0.0
	var bend := 0.0
	var direction: Vector2


var bullets: Array[Bullet] = []

var emitting := false
var bounds_cast := Rect2(20, 20, 944, 680)
const WARMUP = 0.20


func source(b: Bullet, origin: Vector2):
	b.cast = emitting
	if emitting:
		var safe = bounds_cast.grow(-12)
		origin = origin.clamp(safe.position, safe.end)
		b.hold = WARMUP
	b.origin = origin
	b.pos = origin


func fan(origin: Vector2, angle: float, count: int, step: float, speed: float, pink := false):
	for i in range(count):
		if bullets.size() >= LIMIT:
			break
		var b := Bullet.new()
		source(b, origin)
		b.velocity = Vector2.from_angle(angle + (i - (count - 1) * 0.5) * step) * speed
		b.sprite = int(pink)
		bullets.append(b)


func ring(origin: Vector2, count: int, rotation_offset: float, speed: float):
	fan(origin, rotation_offset, count, TAU / count, speed)


func shard(origin: Vector2, velocity: Vector2, ink: Color, spin := 0.0, bend := 0.0):
	if bullets.size() >= LIMIT:
		return
	var b := Bullet.new()
	source(b, origin)
	if not emitting:
		b.pos += velocity * 0.28
	b.velocity = velocity
	b.direction = velocity.normalized()
	b.ink = ink
	b.sprite = 2 if ink == GOLD else (3 if ink == ICE else (4 if ink == LILAC else 5))
	b.spin = spin
	b.bend = bend
	bullets.append(b)


func advance_shard(b: Bullet, dt: float):
	var lead = 0.0 if b.cast else 0.28
	var previous = b.pos
	b.age += dt
	if b.bend != 0 and b.age > BEND_TIME:
		var corner = b.origin + b.velocity * (BEND_TIME + lead)
		b.pos = corner + b.velocity.rotated(b.bend) * (b.age - BEND_TIME)
	else:
		var rotation = b.spin * smoothstep(0, 1.9, b.age)
		b.pos = b.origin + b.velocity.rotated(rotation) * (b.age + lead)
	b.direction = previous.direction_to(b.pos)


func advance(dt: float, bounds: Rect2, center := Vector2.ZERO, outer := 0.0, inner := 0.0):
	var kept := 0
	for b in bullets:
		var advance_time = dt
		if outer > 0:
			var d = b.pos.distance_squared_to(center)
			if d >= inner * inner and d < outer * outer:
				advance_time = 0.0
		if b.hold > 0:
			var wait = minf(advance_time, b.hold)
			advance_time -= wait
			b.hold -= wait
		if b.ink.a == 0:
			b.age += advance_time
			b.pos += b.velocity * advance_time
		elif advance_time > 0:
			advance_shard(b, advance_time)
		b.alive = b.alive and bounds.has_point(b.pos)
		if b.alive:
			bullets[kept] = b
			kept += 1
	bullets.resize(kept)
	queue_redraw()


func clear():
	bullets.clear()
	queue_redraw()


# One textured quad per bullet. Frame selection and orientation never affect collision.
var batch: MultiMesh


func _ready():
	var layer = MultiMeshInstance2D.new()
	layer.texture = load("res://addons/danmaku/bullets.svg")
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://addons/danmaku/bullets.gdshader")
	layer.material = mat
	var quad = QuadMesh.new()
	quad.size = Vector2(44, 44)
	batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.use_custom_data = true
	batch.mesh = quad
	batch.instance_count = LIMIT
	batch.visible_instance_count = 0
	layer.multimesh = batch
	add_child(layer)


func _draw():
	var count := 0
	var sources = {}
	for b in bullets:
		if not b.alive:
			continue
		if b.cast and b.age < 0.38:
			if not sources.has(b.origin):
				sources[b.origin] = true
				var ink = b.ink if b.ink.a else (ROSE if b.sprite else ICE)
				var light = 1.0 - b.age / 0.38
				var r = 9 + 6 * minf(1, b.hold / WARMUP) + b.age * 30
				draw_circle(b.origin, r + 4, Color(ink, 0.17 * light))
				draw_arc(b.origin, r, 0, TAU, 32, Color(ink, light), 2, true)
				for i in 4:
					var d = Vector2.from_angle(i * PI / 2 + (b.age - b.hold) * 4)
					draw_line(
						b.origin + d * (r - 4),
						b.origin + d * (r + 3),
						Color(Color.WHITE, light),
						2,
						true
					)
				draw_circle(b.origin, 4, Color(Color.WHITE, light))
			if b.hold > 0:
				continue
		var angle = b.direction.angle() if b.sprite >= 2 else 0.0
		batch.set_instance_transform_2d(count, Transform2D(angle, b.pos))
		batch.set_instance_custom_data(count, Color(b.sprite / 6.0, 0.0, 0.0, 1.0))
		count += 1
	batch.visible_instance_count = count
