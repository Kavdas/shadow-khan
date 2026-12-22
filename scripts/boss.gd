class_name Boss
extends Enemy
## Хан Теней. Пока цел Покров тьмы, урон по нему слабый и он не сбивается.
## Покров снимают только комбо и огонь; без него хан падает на колено и открыт для урона.

const BODY := preload("res://art/khan.png")
const GLAIVE := preload("res://art/glaive.png")
const SHIELD_MAX := 4
const STAGGER := 4.0
const SWEEP := 135.0
const SLAM := 115.0
const LENGTH := {"sweep": 0.7, "fan": 0.75, "ring": 0.95, "leap": 1.15, "summon": 0.9}

var shield := SHIELD_MAX
var stagger := 0.0
var phase := 1
var spot := Vector2.ZERO
var last_act := ""
var volleys := 0
var summon_cd := 3.0

func setup(w: World, k: String, pos: Vector2, hp_scale: float) -> void:
	super(w, k, pos, hp_scale)
	rest = 1.6

func damage(amount: float) -> void:
	super(amount * (0.45 if shield > 0 else 1.4))

func crack(n: int) -> void:
	if dead or shield <= 0:
		return
	shield = maxi(shield - n, 0)
	world.burst(position, Color("a884ff"), 14)
	if shield == 0:
		stagger = STAGGER
		act = ""
		push_vel = Vector2.ZERO
		world.text(position + Vector2(0, -95), tr("BROKEN"), Color("ffe08a"), 30, 1.4)
		world.ring(position, 170.0, Color("a884ff"))
		world.shake(10.0)
		Sfx.play("boom")

func cancel() -> void:
	if shield <= 0:
		super()

func launch(impulse: Vector2) -> void:
	if shield > 0:
		# Под покровом хан лишь сдвигается: он не "летит" и не ломает сам себя о скалы.
		push_vel = impulse.limit_length(900.0) / mass
	else:
		super(impulse * 1.8)

func start_hook() -> void:
	if shield > 0:
		push_vel = position.direction_to(world.hero.position) * 190.0
	else:
		super()

func step(delta: float) -> void:
	if shield > 0:
		stun_t = 0.0
	else:
		stagger -= delta
		stun_t = maxf(stun_t, 0.05)
		if stagger <= 0.0:
			shield = SHIELD_MAX
			stun_t = 0.0
			hooked = false
			rest = 0.7
			world.ring(position, 90.0, Color("6a3fd0"))
	super(delta)
	_push_hero()
	if phase == 1 and not dead and hp < max_hp * 0.5:
		phase = 2
		world.darken()

## Хан не закрывает героя собой: тот выскальзывает из-под него.
func _push_hero() -> void:
	var hero := world.hero
	var gap := radius + hero.radius + 6.0
	if dead or hooked or hero.dash_t > 0.0 or position.distance_to(hero.position) >= gap:
		return
	var out := position.direction_to(hero.position)
	if out == Vector2.ZERO:
		out = position.direction_to(World.ARENA.get_center())
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	var spot_out := world.clamp_pos(position + out * gap, hero.radius)
	if spot_out.distance_to(position) < gap - 1.0:
		# Прижат к скале: выходим в сторону центра арены.
		spot_out = world.clamp_pos(position + position.direction_to(World.ARENA.get_center()) * gap, hero.radius)
	hero.position = hero.position.move_toward(spot_out, 14.0)

func _think(delta: float, hero: Hero) -> void:
	var haste := 1.25 if phase == 2 else 1.0
	var d := delta * haste
	summon_cd -= delta
	if act != "":
		act_t -= d
		if act == "leap" and act_t > 0.5:
			spot = world.clamp_pos(hero.position, radius)
		elif act == "fan" and act_t > 0.25:
			aim = position.direction_to(hero.position)
			facing = aim
		if act_t <= 0.0:
			_release(hero)
		return
	var to := hero.position - position
	facing = to.normalized()
	rest -= d
	if to.length() > 95.0:
		position += facing * speed * d
	if rest <= 0.0:
		_begin(_choose(to.length()))

func _choose(dist: float) -> String:
	if summon_cd <= 0.0 and world.enemies.size() <= 3:
		return "summon"
	if dist < SWEEP and last_act != "sweep":
		return "sweep"
	var pool: Array[String] = ["fan", "leap"]
	if phase == 2:
		pool.append("ring")
	pool.erase(last_act)
	return pool.pick_random()

func _begin(what: String) -> void:
	act = what
	last_act = what
	act_t = LENGTH[what]
	aim = facing
	spot = world.hero.position
	volleys = phase if what == "fan" else 1

func _release(hero: Hero) -> void:
	var what := act
	act = ""
	rest = 1.15
	match what:
		"sweep":
			var to := hero.position - position
			if to.length() < SWEEP + hero.radius and absf(aim.angle_to(to)) < 1.1:
				world.hurt_hero(18.0)
			world.burst(position + aim * 80.0, Color("a884ff"), 16)
			world.shake(4.0)
		"fan":
			for i in 7:
				world.add_shot(position, aim.rotated((i - 3) * 0.17) * 340.0, 11.0, false)
			volleys -= 1
			if volleys > 0:
				act = "fan"
				act_t = 0.4
		"ring":
			var turn := randf() * TAU
			for i in 18:
				if i % 6 != 0:
					world.add_shot(position, Vector2.from_angle(turn + i * TAU / 18.0) * 260.0, 11.0, false)
		"leap":
			world.burst(position, Color("4b2a90"), 24)
			position = spot
			last_pos = spot
			world.ring(spot, SLAM, Color("a884ff"))
			world.burst(spot, Color("a884ff"), 26)
			world.shake(9.0)
			Sfx.play("boom")
			if hero.position.distance_to(spot) < SLAM + hero.radius * 0.5:
				world.hurt_hero(24.0)
			if phase == 2:
				world.pools.append({"pos": spot, "r": 85.0, "t": 6.0})
		"summon":
			summon_cd = 11.0
			var kinds: Array[String] = ["raider", "imp" if phase == 2 else "raider", "archer" if phase == 2 else "raider"]
			for i in kinds.size():
				var p := world.clamp_pos(position + Vector2.from_angle(TAU * i / 3.0 + 0.5) * 120.0, 20.0)
				world.spawn(kinds[i], p)
				world.ring(p, 45.0, Color("7d5bd0"))

func _draw() -> void:
	var k: float = clampf(1.0 - act_t / float(LENGTH[act]), 0.0, 1.0) if act != "" else 0.0
	_telegraph(k)
	draw_shadow()
	var f := side_sign()
	var fade: float = 1.0 - 0.6 * k if act == "leap" else 1.0
	if shield > 0:
		# Покров: клочья тьмы кружат у ног и поднимаются вверх.
		for i in 14:
			var a := clock * 1.3 + i * TAU / 14.0
			var up := fposmod(clock * 0.7 + i * 0.37, 1.0)
			var r := roundf(5.0 + 5.0 * (1.0 - up)) * 2.0
			var p := (Vector2(cos(a) * 54, sin(a) * 20 + 14 - up * 60) / 2.0).round() * 2.0
			draw_rect(Rect2(p - Vector2(r, r) / 2.0, Vector2(r, r)), Color(Color("5b2f8f") if i % 3 else Color("9a5fe0"), 0.55 * (1.0 - up) * veil))
	sprite(BODY, 5, 4 if shield <= 0 else step_frame(), Vector2(0, bob()), fade)
	# Глефа поднимается на замахе.
	var ang := facing.angle() - f * (0.5 + (k * 1.7 if act == "sweep" else 0.0))
	item(GLAIVE, Vector2(f * 34, (6.0 if shield <= 0 else -10.0) + bob()), ang, Vector2(18, 8))
	draw_status()

func top() -> float:
	return 112.0

func _telegraph(k: float) -> void:
	var c := Color(1, 0.25, 0.35)
	match act:
		"sweep":
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 17:
				pts.append(Vector2.from_angle(aim.angle() - 1.1 + 2.2 * i / 16.0) * SWEEP)
			draw_colored_polygon(pts, Color(c, 0.1 + 0.25 * k))
		"fan":
			for i in 7:
				var d := aim.rotated((i - 3) * 0.17)
				draw_line(d * 45, d * 330, Color(c, 0.1 + 0.3 * k), 4.0)
		"ring":
			draw_arc(Vector2.ZERO, 60 + 60 * k, 0, TAU, 48, Color(c, 0.3 + 0.5 * k), 6.0)
		"leap":
			var at := spot - position
			draw_circle(at, SLAM, Color(c, 0.1 + 0.12 * k))
			draw_circle(at, SLAM * k, Color(c, 0.22))
			draw_arc(at, SLAM, 0, TAU, 48, Color(c, 0.85), 4.0)
		"summon":
			draw_arc(Vector2.ZERO, 120, 0, TAU * k, 48, Color(0.65, 0.5, 1, 0.8), 4.0)
