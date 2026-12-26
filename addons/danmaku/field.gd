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
	var hold := 0.0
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
		b.sprite = int(pink)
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
	b.sprite = 2 if ink == GOLD else (3 if ink == ICE else (4 if ink == LILAC else 5))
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
	for b in bullets:
		if not b.alive:
			continue
		var angle = b.direction.angle() if b.sprite >= 2 else 0.0
		batch.set_instance_transform_2d(count, Transform2D(angle, b.pos))
		batch.set_instance_custom_data(count, Color(b.sprite / 6.0, 0.0, 0.0, 1.0))
		count += 1
	batch.visible_instance_count = count
