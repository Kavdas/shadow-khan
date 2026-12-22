class_name Enemy
extends Unit

const RAIDER := preload("res://art/raider.png")
const ARCHER := preload("res://art/archer.png")
const BRUTE := preload("res://art/brute.png")
const SABER := preload("res://art/saber.png")
const BOW := preload("res://art/bow.png")
const ARROW := preload("res://art/arrow.png")

var kind := "raider"
var hooked := false
var hook_t := 0.0
var act := ""        # "", "windup", "charge"
var act_t := 0.0
var rest := 0.0
var aim := Vector2.RIGHT
var charge_hit := false
var impacted := {}   # с кем уже столкнулся в этом броске

func setup(w: World, k: String, pos: Vector2, hp_scale: float) -> void:
	world = w
	kind = k
	position = pos
	var d: Dictionary = Data.ENEMIES[k]
	max_hp = d.hp * hp_scale
	hp = max_hp
	radius = d.radius
	mass = d.mass
	speed = d.speed * randf_range(0.92, 1.08)
	color = d.color
	rest = randf_range(0.2, 0.9)

func thrown() -> bool:
	return hooked or push_vel.length() > 200.0

func launch(impulse: Vector2) -> void:
	impacted.clear()
	cancel()
	shove(impulse)

func cancel() -> void:
	act = ""
	act_t = 0.0
	rest = maxf(rest, 0.35)

func start_hook() -> void:
	impacted.clear()
	cancel()
	hooked = true
	hook_t = 0.6
	push_vel = Vector2.ZERO

func step(delta: float) -> void:
	step_status(delta)
	if dead:
		return
	var hero := world.hero
	if hooked:
		hook_t -= delta
		var stop_at := radius + hero.radius + 10.0
		position = position.move_toward(hero.position, 1050.0 * delta)
		if position.distance_to(hero.position) <= stop_at or hook_t <= 0.0:
			hooked = false
			stun_t = maxf(stun_t, 0.45)
		return
	if push_vel != Vector2.ZERO:
		var fast := thrown()
		var next := position + push_vel * delta
		position = world.clamp_pos(next, radius)
		if fast and position.distance_to(next) > 0.5:
			world.border_slam(self)
		push_vel = push_vel.move_toward(Vector2.ZERO, 1500.0 * delta)
		if fast:
			return
	if stun_t > 0.0:
		cancel()
		return
	var slow := 0.45 if chill_t > 0.0 else 1.0
	_think(delta * slow, hero)
	position = world.clamp_pos(position, radius)

func _think(delta: float, hero: Hero) -> void:
	var to := hero.position - position
	var dist := to.length()
	rest = maxf(rest - delta, 0.0)
	if act == "windup":
		act_t -= delta
		if kind == "archer":
			aim = to.normalized()
		if act_t <= 0.0:
			_strike(hero, dist)
		return
	if act == "charge":
		act_t -= delta
		var next := position + aim * 620.0 * delta
		position = world.clamp_pos(next, radius)
		if not charge_hit and position.distance_to(hero.position) < radius + hero.radius:
			charge_hit = true
			world.hurt_hero(24.0)
		world.trample(self)
		if position.distance_to(next) > 0.5:
			stun_t = 1.4
			world.shake(5.0)
			world.burst(position, Color("d9b58a"), 10)
			act = ""
		elif act_t <= 0.0:
			cancel()
			rest = 1.6
		return
	facing = to.normalized()
	var reach := 0.0
	match kind:
		"raider": reach = radius + hero.radius + 12.0
		"archer": reach = 340.0
		"brute": reach = 310.0
	if dist <= reach and rest <= 0.0:
		act = "windup"
		act_t = {"raider": 0.38, "archer": 0.65, "brute": 0.85}[kind]
		aim = facing
		return
	if kind == "archer" and dist < 210.0:
		position -= facing * speed * delta
	elif dist > (reach if kind != "brute" else radius + hero.radius):
		position += facing * speed * delta

func _strike(hero: Hero, dist: float) -> void:
	act = ""
	match kind:
		"raider":
			rest = 0.8
			if dist < radius + hero.radius + 24.0:
				world.hurt_hero(9.0)
		"archer":
			rest = 1.9
			world.add_shot(position, aim * 370.0, 10.0, false)
		"brute":
			act = "charge"
			act_t = 0.8
			charge_hit = false
			impacted.clear()

func _windup() -> float:
	return 1.0 - act_t / {"raider": 0.38, "archer": 0.65, "brute": 0.85}[kind] if act == "windup" else 0.0

func _draw() -> void:
	draw_shadow()
	var k := _windup()
	if act == "windup":
		if kind == "brute":
			var o := aim.orthogonal() * radius
			var far := aim * 500.0
			draw_colored_polygon(PackedVector2Array([o, o + far, -o + far, -o]), Color(1, 0.2, 0.2, 0.12))
			draw_colored_polygon(PackedVector2Array([o, o + far * k, -o + far * k, -o]), Color(1, 0.25, 0.2, 0.22))
		elif kind == "archer":
			draw_line(aim * radius, aim * 340.0, Color(1, 0.3, 0.4, 0.15 + 0.4 * k), 2.0)
		else:
			draw_arc(Vector2.ZERO, radius + 24, aim.angle() - 0.9, aim.angle() + 0.9, 14, Color(1, 0.3, 0.3, 0.3 + 0.6 * k), 4.0)
	match kind:
		"raider": _draw_raider(k)
		"archer": _draw_archer(k)
		"brute": _draw_brute(k)
	draw_status()
	if hp < max_hp:
		draw_bar(Color("e0523f"), radius * 2.0)

## Герой стоит позади крупной фигуры: её рисунок накрывает его.
func hides_hero() -> bool:
	if radius < 25.0 or world == null:
		return false
	var d := world.hero.position - position
	return d.y < 6.0 and d.y > -top() - 14.0 and absf(d.x) < radius * 1.9 + 14.0

func top() -> float:
	return radius * 2.0 + (18.0 if kind == "brute" else 12.0)

func _draw_raider(k: float) -> void:
	var f := side_sign()
	sprite(RAIDER, 4, step_frame(), Vector2(-aim.x * 4.0 * k, bob()))
	# Сабля: замах назад, затем удар.
	item(SABER, Vector2(f * 11, 0 + bob()), facing.angle() - f * (0.3 + k * 1.6), Vector2(3, 5))

func _draw_archer(k: float) -> void:
	sprite(ARCHER, 4, step_frame(), Vector2(0, bob()))
	var a := facing.angle()
	var c := Vector2(0, -2 + bob()) + facing * 15.0
	var side := facing.orthogonal() * 13.0
	var nock := c - facing * (5.0 + 9.0 * k)
	draw_polyline(PackedVector2Array([c - facing * 5.0 + side, nock, c - facing * 5.0 - side]), Color("d3b0ff"), 2.0)
	item(BOW, c, a, Vector2(8, 8))
	if k > 0.0:
		item(ARROW, nock, a, Vector2(1, 3.5))

func _draw_brute(k: float) -> void:
	var lean := aim.x * 8.0 if act == "charge" else -aim.x * 6.0 * k
	var shiver := 2.0 if k > 0.4 and int(clock * 20.0) % 2 else 0.0
	sprite(BRUTE, 4, step_frame(), Vector2(lean + shiver, bob()))
