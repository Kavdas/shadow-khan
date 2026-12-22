class_name Hero
extends Unit

const BODY := preload("res://art/hero.png")
const BOW := preload("res://art/bow.png")
const ARROW := preload("res://art/arrow.png")

const ATTACK_RANGE := 300.0
const DASH_SPEED := 1500.0
const ACCEL := 3000.0
## Прицельный выстрел сильнее автоатаки: награда за точность.
const AIM_BONUS := 1.35

var slots: Array[String] = ["hook", "wall", "push", ""]
var cds: Array[float] = [0.0, 0.0, 0.0, 0.0]
var goal := Vector2.ZERO
var vel := Vector2.ZERO
var wish := Vector2.ZERO      # направление с WASD
var coasting := false         # тормозим после WASD, не возвращаясь к старой точке
var target: Enemy = null
var firing := false           # игрок держит кнопку атаки
var aim_point := Vector2.ZERO
var attack_cd := 0.0
var volley := 0
var face_t := 0.0
var dash_t := 0.0
var dash_dir := Vector2.ZERO
var dash_hits: Array[Enemy] = []
var dash_fire := false

func setup(w: World, pos: Vector2) -> void:
	world = w
	position = pos
	goal = pos
	max_hp = 140.0
	hp = max_hp
	speed = 245.0
	color = Color("35c4b5")

func damage(amount: float) -> void:
	if dash_t <= 0.0:
		super(amount)

func order_move(p: Vector2) -> void:
	target = null
	coasting = false
	goal = p

func stop() -> void:
	target = null
	vel = Vector2.ZERO
	goal = position

func cooldown_of(i: int) -> float:
	return float(Data.ABILITIES[slots[i]].cd) * world.mods.cd

func cast(i: int, aim: Vector2) -> bool:
	if dead or slots[i] == "" or cds[i] > 0.0 or dash_t > 0.0:
		return false
	var dir := position.direction_to(aim)
	if dir == Vector2.ZERO:
		dir = facing
	_face(dir)
	if not world.cast_ability(slots[i], dir, aim):
		return false
	cds[i] = cooldown_of(i)
	if randf() < world.mods.echo:
		cds[i] = minf(cds[i], 0.4)
		world.text(position + Vector2(0, -62), tr("ECHO"), Color("c9b8ff"), 20)
	return true

func start_dash(dir: Vector2) -> void:
	dash_dir = dir
	dash_t = float(Data.ABILITIES.dash.range) / DASH_SPEED
	dash_hits.clear()
	dash_fire = false

func step(delta: float) -> void:
	step_status(delta)
	attack_cd = maxf(attack_cd - delta, 0.0)
	face_t = maxf(face_t - delta, 0.0)
	for i in 4:
		cds[i] = maxf(cds[i] - delta, 0.0)
	if dash_t > 0.0:
		dash_t -= delta
		position = world.clamp_pos(position + dash_dir * DASH_SPEED * delta, radius)
		goal = position
		world.dash_contact()
		return
	if target and (not is_instance_valid(target) or target.dead):
		stop()
	_move(delta)
	_shoot()

func _move(delta: float) -> void:
	var top: float = speed * world.mods.speed
	var want := Vector2.ZERO
	if wish != Vector2.ZERO:
		target = null
		coasting = true
		want = wish.normalized() * top
	elif target:
		if position.distance_to(target.position) > ATTACK_RANGE * 0.9:
			want = position.direction_to(target.position) * top
	elif not coasting:
		var d := position.distance_to(goal)
		if d > 2.0:
			want = position.direction_to(goal) * minf(top, d * 16.0)
	vel = vel.move_toward(want, ACCEL * delta)
	position = world.clamp_pos(position + vel * delta, radius)
	if coasting or target:
		goal = position
	if face_t <= 0.0 and vel.length() > 20.0:
		facing = vel.normalized()

## Стрельба не мешает бегу: сначала ручной прицел, затем выбранная цель, затем автоатака.
func _shoot() -> void:
	if attack_cd > 0.0:
		return
	if firing:
		var dir := position.direction_to(aim_point)
		_loose(dir if dir != Vector2.ZERO else facing, AIM_BONUS + world.mods.aim)
		return
	var e := target
	if e == null or position.distance_to(e.position) > ATTACK_RANGE:
		e = world.nearest_enemy(position, ATTACK_RANGE) if Save.auto_attack else null
	if e:
		_loose(position.direction_to(e.position), 1.0)

func _loose(dir: Vector2, power: float) -> void:
	attack_cd = 0.6 / world.mods.atk
	volley += 1
	_face(dir)
	var spread: Array[float] = [0.0]
	if world.mods.twin > 0 and volley % 3 == 0:
		spread = [-0.16, 0.0, 0.16]
	for a in spread:
		var d := dir.rotated(a)
		world.add_shot(position + d * 14.0, d * 760.0, 10.0 * power, true)

func _face(dir: Vector2) -> void:
	facing = dir
	face_t = 0.22

func top() -> float:
	return 46.0

func _draw() -> void:
	draw_shadow()
	draw_set_transform(Vector2(0, radius * 0.85), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, radius + 8, 0, TAU, 36, Color("5fd6b8", 0.55), 3.0)
	draw_set_transform(Vector2.ZERO)
	if dash_t > 0.0:
		for i in 3:
			sprite(BODY, 4, 1, -dash_dir * (3 - i) * 22.0, 0.2 + 0.15 * i)
	sprite(BODY, 4, step_frame(), Vector2(0, bob()))
	_draw_bow(Vector2(0, -4 + bob()), clampf(attack_cd / 0.6, 0.0, 1.0))
	draw_status()
	draw_bar(Color("5fd6b8"), 48)

func _draw_bow(at: Vector2, recoil: float) -> void:
	var c := at + facing * (17.0 - recoil * 5.0)
	var a := facing.angle()
	var side := facing.orthogonal() * 13.0
	var nock := c - facing * (5.0 + 8.0 * (1.0 - recoil))
	draw_polyline(PackedVector2Array([c - facing * 5.0 + side, nock, c - facing * 5.0 - side]), Color("f5ecd8"), 2.0)
	item(BOW, c, a, Vector2(8, 8))
	if recoil < 0.6:
		item(ARROW, nock, a, Vector2(1, 3.5))
