class_name Hero
extends Unit

## Кадры листа: 4 шага, те же шаги в ударе, те же в замахе.
const COLS := 12
const SKINS := {
	"mergen": preload("res://art/hero.png"), "aisulu": preload("res://art/hero_aisulu.png"), "baksy": preload("res://art/hero_baksy.png"),
	"batyr": preload("res://art/hero_batyr.png"), "otshy": preload("res://art/hero_otshy.png"), "barys": preload("res://art/hero_barys.png"),
	"kobyz": preload("res://art/hero_kobyz.png"), "tomiris": preload("res://art/hero_tomiris.png"),
}
## Облики за мастерство: второй и третий.
const LOOKS := {
	"mergen": [preload("res://art/hero_mergen_2.png"), preload("res://art/hero_mergen_3.png"), preload("res://art/hero_mergen_4.png")],
	"aisulu": [preload("res://art/hero_aisulu_2.png"), preload("res://art/hero_aisulu_3.png"), preload("res://art/hero_aisulu_4.png")],
	"baksy": [preload("res://art/hero_baksy_2.png"), preload("res://art/hero_baksy_3.png"), preload("res://art/hero_baksy_4.png")],
	"batyr": [preload("res://art/hero_batyr_2.png"), preload("res://art/hero_batyr_3.png"), preload("res://art/hero_batyr_4.png")],
	"otshy": [preload("res://art/hero_otshy_2.png"), preload("res://art/hero_otshy_3.png"), preload("res://art/hero_otshy_4.png")],
	"barys": [preload("res://art/hero_barys_2.png"), preload("res://art/hero_barys_3.png"), preload("res://art/hero_barys_4.png")],
	"kobyz": [preload("res://art/hero_kobyz_2.png"), preload("res://art/hero_kobyz_3.png"), preload("res://art/hero_kobyz_4.png")],
	"tomiris": [preload("res://art/hero_tomiris_2.png"), preload("res://art/hero_tomiris_3.png"), preload("res://art/hero_tomiris_4.png")],
}
const WEAPON := {
	"bow": preload("res://art/w_bow.png"), "knives": preload("res://art/w_knife.png"), "staff": preload("res://art/w_staff.png"),
	"mace": preload("res://art/w_mace.png"), "pot": preload("res://art/w_pot.png"), "claws": preload("res://art/w_claws.png"),
	"kobyz": preload("res://art/w_kobyz.png"), "lance": preload("res://art/w_lance.png"),
}
const ARROW := preload("res://art/arrow.png")

const DASH_SPEED := 1500.0
const ACCEL := 3000.0
## Конь тяжелее на поворотах. Полный разгон набирается за столько секунд и теряется вдвое быстрее.
const HORSE_ACCEL := 1700.0
const GALLOP_SEC := 1.1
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
var rush_t := 0.0   # ускоренная стрельба после способности
var skin: Texture2D = SKINS.mergen
var weapon := "bow"
var swing_side := 1.0   # удары ближнего боя идут то слева, то справа
var face_t := 0.0
var gallop := 0.0       # разгон коня от 0 до 1
var dash_t := 0.0
var dash_dir := Vector2.ZERO
var dash_hits: Array[Enemy] = []
var dash_fire := false
var dash_ice := false
## Запас ускорений: бонусы вместе не могут торопить способности быстрее, чем он копится.
var zeal := 1.0
var dash_from := Vector2.ZERO

static func look(id: String, n: int) -> Texture2D:
	return SKINS[id] if n <= 0 else LOOKS[id][n - 1]

## Во сколько раз увеличить портрет: всадница крупнее остальных и рисуется мельче.
static func fit(tex: Texture2D, zoom: int) -> float:
	return float(zoom if tex.get_height() <= 64 else zoom - maxi(zoom / 4, 1))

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
	var k := 1.0 - 0.2 * world.tal(slots[i] + "_cd")
	return float(Data.ABILITIES[slots[i]].cd) * maxf(world.mods.cd * k, Data.CD_FLOOR)

## Приближает готовность всех способностей, кроме skip.
func hurry(sec: float, skip := -1) -> void:
	sec = minf(sec, zeal)
	zeal -= sec
	for i in 4:
		if i != skip:
			cds[i] = maxf(cds[i] - sec, 0.0)

## Меняет две способности местами вместе с их перезарядкой.
func swap_slots(a: int, b: int) -> void:
	var id := slots[a]
	slots[a] = slots[b]
	slots[b] = id
	var cd := cds[a]
	cds[a] = cds[b]
	cds[b] = cd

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
		cds[i] *= 0.5
		world.text(position + Vector2(0, -62), tr("ECHO"), Color("c9b8ff"), 20)
	if world.places.on("spirit"):
		cds[i] = minf(cds[i], 0.35)
	world.cast_done(i, slots[i], dir, aim)
	return true

func start_dash(dir: Vector2) -> void:
	dash_dir = dir
	dash_t = float(Data.ABILITIES.dash.range) / DASH_SPEED
	dash_hits.clear()
	dash_from = position
	dash_ice = false
	dash_fire = world.tal("dash_fire") > 0 or world.is_super("dash")

func step(delta: float) -> void:
	step_status(delta)
	attack_cd = maxf(attack_cd - delta, 0.0)
	face_t = maxf(face_t - delta, 0.0)
	rush_t = maxf(rush_t - delta, 0.0)
	zeal = minf(zeal + 0.25 * delta, 1.0)
	# Кровавая чаша: раненый герой колдует чаще.
	var pace := world.by_rank("bowl", [1.2, 1.35, 1.5]) if hp < max_hp * 0.4 and world.gear("bowl") else 1.0
	for i in 4:
		cds[i] = maxf(cds[i] - delta * pace, 0.0)
	if dash_t > 0.0:
		dash_t -= delta
		# Рывок перелетает камни, держит только край карты.
		position = world.keep_in(position + dash_dir * DASH_SPEED * delta, radius)
		goal = position
		world.dash_contact()
		if dash_t <= 0.0:
			world.dash_done(dash_from)
		return
	if target and (not is_instance_valid(target) or target.dead):
		stop()
	_move(delta)
	_shoot()

func _move(delta: float) -> void:
	var top: float = speed * world.mods.speed * (1.45 if world.places.on("wind") else 1.0) * (0.85 if world.places.curse == "heavy" else 1.0) * (1.1 if "tulpar" in world.bag else 1.0)
	var want := Vector2.ZERO
	if wish != Vector2.ZERO:
		target = null
		coasting = true
		want = wish.normalized() * top
	elif target:
		if position.distance_to(target.position) > reach() * 0.9:
			want = position.direction_to(target.position) * top
	elif not coasting:
		var d := position.distance_to(goal)
		if d > 2.0:
			want = position.direction_to(goal) * minf(top, d * 16.0)
	vel = vel.move_toward(want, (HORSE_ACCEL if weapon == "lance" else ACCEL) * delta)
	position = world.walk(position, position + vel * delta, radius)
	if weapon == "lance":
		_ride(delta, vel.length() > top * 0.8)
	if coasting or target:
		goal = position
	if face_t <= 0.0 and vel.length() > 20.0:
		facing = vel.normalized()

## Разгон коня. На полном скаку копыта раздают удары и расталкивают мелких врагов.
func _ride(delta: float, fast: bool) -> void:
	gallop = move_toward(gallop, 1.0 if fast else 0.0, delta / (GALLOP_SEC if fast else GALLOP_SEC * 0.5))
	if gallop < 1.0:
		return
	world.particle(position + Vector2(0, 14) - vel * 0.06, -vel * 0.1 + Vector2(0, -20), Color("b08a5a", 0.7), 0.3, 6.0)
	for e in world.enemies:
		if e.dead or e.gone or e.asleep or e.elite or e is Boss or e.mass > 1.6 or clock < e.hoof_t or e.position.distance_to(position) > radius + e.radius + 8.0:
			continue
		e.hoof_t = clock + 1.0
		world.hit(e, float(Data.WEAPONS.lance.hoof) * world.mods.dmg * world.plate(e))
		# В сторону от пути коня, чтобы дорога впереди очищалась.
		var side := signf(vel.cross(e.position - position))
		e.launch(vel.normalized().rotated((side if side != 0.0 else 1.0) * 1.0) * 380.0 * world.mods.push)

func reach() -> float:
	var r: float = Data.WEAPONS[weapon].reach
	return r * grown() if weapon in Data.MELEE else r

## «Острая сталь» луку и посоху даёт лишнюю цель, а остальным размах.
func grown() -> float:
	return 1.0 + 0.15 * world.mods.pierce

## Атака не мешает бегу: сначала ручной прицел, затем выбранная цель, затем автоатака.
func _shoot() -> void:
	if attack_cd > 0.0:
		return
	if firing:
		var dir := position.direction_to(aim_point)
		_loose(dir if dir != Vector2.ZERO else facing, AIM_BONUS + world.mods.aim, aim_point)
		return
	var e := target
	var far := reach() + (12.0 if weapon in Data.MELEE else 0.0)
	if e == null or position.distance_to(e.position) > far:
		e = world.nearest_enemy(position, far) if Save.auto_attack else null
	if e:
		_loose(position.direction_to(e.position), 1.0, e.position)

func _loose(dir: Vector2, power: float, at: Vector2) -> void:
	var arm: Dictionary = Data.WEAPONS[weapon]
	attack_cd = arm.gap / world.mods.atk / (1.6 if rush_t > 0.0 else 1.0)
	volley += 1
	_face(dir)
	var triple: bool = world.mods.twin > 0 and volley % 3 == 0
	var spread: Array[float] = [0.0]
	if triple:
		spread = [-0.16, 0.0, 0.16]
	# Лишние стрелы персонажа ложатся веером между остальными.
	for i in int(world.mods.arrows):
		spread.append(0.09 * (1 if i % 2 == 0 else -1) * (i / 2 + 1))
	var hot: bool = world.mods.ember > 0 and volley % int(world.mods.ember) == 0
	if world.gear("string") and volley % int(world.by_rank("string", [8, 6, 5])) == 0:
		var e := world.nearest_enemy(position + dir * 150.0, 330.0)
		if e:
			world._chain(e, 10.0 * world.spell(), 3, false)
	var dmg: float = arm.dmg * power
	if world.gear("spur") and vel.length() > 120.0:
		dmg *= world.by_rank("spur", [1.12, 1.18, 1.25])
	match weapon:
		"mace":
			swing_side = -swing_side
			world.swing(dir, reach(), TAU if triple else arm.arc, dmg, volley % 3 == 0, hot)
		"claws":
			swing_side = -swing_side
			world.swing(dir, reach(), arm.arc, dmg, false, hot)
			if volley % 4 == 0:
				for a: float in ([-0.35, 0.0, 0.35] if world.mods.twin > 0 else [0.0]):
					world.throw("wave", dir.rotated(a), dmg * 1.4, hot, at)
		"lance":
			var hard := gallop >= 1.0 and volley % 3 == 0
			for a: float in ([-0.42, 0.0, 0.42] if triple else [0.0]):
				world.swing(dir.rotated(a), reach(), arm.half, dmg * lerpf(arm.walk, arm.ride, gallop), hard, hot)
		"kobyz":
			world.throw("note", dir, dmg, hot, at)
			if volley % 4 == 0:
				world.spirits.raise_ghost(arm.ghost * power * (1.0 + 0.2 * world.mods.pierce))
		"pot":
			for a in spread:
				world.throw("pot", dir.rotated(a * 1.8), dmg, hot, at)
		"knives", "staff":
			for a in spread:
				world.throw(weapon, dir.rotated(a * (1.0 if weapon == "knives" else 3.0)), dmg, hot, at)
		_:
			for a in spread:
				world.throw("arrow", dir.rotated(a), dmg, hot, at)

func _face(dir: Vector2) -> void:
	facing = dir
	face_t = 0.22

func top() -> float:
	return 70.0 if weapon == "lance" else 46.0

## Шаг коня длиннее человеческого.
func step_frame() -> int:
	return int(gait / 26.0) % 4 if weapon == "lance" and walk_t > 0.0 else super()

func _draw() -> void:
	draw_shadow()
	draw_set_transform(Vector2(0, radius * 0.85), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, radius + 8, 0, TAU, 36, Color("5fd6b8", 0.55), 3.0)
	if gallop > 0.0:
		# Золотая дуга показывает разгон коня.
		draw_arc(Vector2.ZERO, radius + 13, PI / 2.0 - PI * gallop, PI / 2.0 + PI * gallop, 36, Color("f2c14e", 0.95 if gallop >= 1.0 else 0.6), 4.0)
	draw_set_transform(Vector2.ZERO)
	if dash_t > 0.0:
		for i in 3:
			sprite(skin, COLS, 5, -dash_dir * (3 - i) * 22.0, 0.2 + 0.15 * i)
	var k := clampf(attack_cd * world.mods.atk / float(Data.WEAPONS[weapon].gap), 0.0, 1.0)
	var lean := _kick(k)
	sprite(skin, COLS, step_frame() + (4 if lean > 0.0 else 8 if lean < 0.0 else 0), Vector2(facing.x * lean * 4.0, bob()))
	_draw_weapon(Vector2(0, -4 + bob()) + facing * lean * 3.0, k)
	draw_status()
	draw_bar(Color("5fd6b8"), 48)

## Тело в ударе: больше нуля подалось вперёд, меньше отклонилось. Лук и посох отдают назад, остальное оружие тянет за собой.
func _kick(k: float) -> float:
	if k <= 0.0 or dash_t > 0.0:
		return 0.0
	var back := weapon in ["bow", "staff", "kobyz"]
	if k > 0.62:
		return -1.0 if back else 1.0
	return (0.5 if back else -0.5) if k < 0.2 else 0.0

## k: 1 сразу после атаки, 0 когда оружие снова готово.
func _draw_weapon(at: Vector2, k: float) -> void:
	var tex: Texture2D = WEAPON[weapon]
	var f := side_sign()
	match weapon:
		"bow":
			_draw_bow(at, k)
		"mace", "claws":
			# Замах через спину, удар за первую треть, затем возврат.
			var hit := clampf((1.0 - k) / 0.35, 0.0, 1.0)
			var turn := lerpf(-1.5, 1.4, hit) * swing_side if k > 0.0 else -0.7 * f
			var hand := at + Vector2(0, 6) + facing.rotated(turn * 0.6) * (13.0 if weapon == "mace" else 16.0)
			item(tex, hand, facing.angle() + turn, Vector2(4, 5.5) if weapon == "mace" else Vector2(3, 6.5))
			if weapon == "claws":
				item(tex, at + Vector2(0, 8) - facing.rotated(turn * 0.5) * 6.0 + facing * 8.0, facing.angle() - turn * 0.5, Vector2(3, 6.5))
		"knives":
			# Пока кинжал в полёте, рука пуста.
			if k < 0.45:
				item(tex, at + Vector2(0, 6) + facing * 15.0, facing.angle(), Vector2(3, 3.5))
			item(tex, at + Vector2(-f * 12, 10), PI / 2.0 + f * 0.5, Vector2(3, 3.5))
		"staff":
			item(tex, at + Vector2(f * 15, 12) + facing * 4.0 * k, -PI / 2.0 + f * (0.12 + 0.5 * k), Vector2(8, 5.5))
		"lance":
			# Копьё под мышкой: выпад вперёд за первую четверть, затем назад.
			var out := 34.0 * clampf((1.0 - k) / 0.2, 0.0, 1.0) * clampf(k / 0.6, 0.0, 1.0)
			item(tex, at + Vector2(f * 2, -2) + facing * (out - 6.0), facing.angle(), Vector2(11, 4))
		"kobyz":
			# Инструмент у груди, смычок ходит поперёк струн.
			item(tex, at + Vector2(f * 9, 12), -PI / 2.0 + f * 0.25, Vector2(8, 5.5))
			var bow := at + Vector2(f * 9, 15) + Vector2((k - 0.5) * 16.0 * swing_side, 0)
			draw_line(bow + Vector2(-14, 5), bow + Vector2(14, -3), Color("120c1c"), 6.0)
			draw_line(bow + Vector2(-14, 5), bow + Vector2(14, -3), Color("f5ecd8"), 2.0)
		"pot":
			if k < 0.5:
				item(tex, at + Vector2(f * 14, -4.0 - 6.0 * (0.5 - k)), 0.0 if f > 0 else PI, Vector2(6, 7))

func _draw_bow(at: Vector2, recoil: float) -> void:
	var c := at + facing * (17.0 - recoil * 5.0)
	var a := facing.angle()
	var side := facing.orthogonal() * 13.0
	var nock := c - facing * (5.0 + 8.0 * (1.0 - recoil))
	draw_polyline(PackedVector2Array([c - facing * 5.0 + side, nock, c - facing * 5.0 - side]), Color("f5ecd8"), 2.0)
	item(WEAPON.bow, c, a, Vector2(9, 9.5))
	if recoil < 0.6:
		item(ARROW, nock, a, Vector2(1, 3.5))
