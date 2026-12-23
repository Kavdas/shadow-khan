class_name Enemy
extends Unit

const RAIDER := preload("res://art/raider.png")
const ARCHER := preload("res://art/archer.png")
const BRUTE := preload("res://art/brute.png")
const GUARD := preload("res://art/guard.png")
const SHAMAN := preload("res://art/shaman.png")
const IMP := preload("res://art/imp.png")
const WOLF := preload("res://art/wolf.png")
const SHADE := preload("res://art/shade.png")
const VIPER := preload("res://art/viper.png")
const MIRAGE := preload("res://art/mirage.png")
const IRONCLAD := preload("res://art/ironclad.png")
const MOTH := preload("res://art/moth.png")
const BONES := preload("res://art/bones.png")
const SHIELD := preload("res://art/shield.png")
const SPEAR := preload("res://art/spear.png")
const DRUM := preload("res://art/drum.png")
const SABER := preload("res://art/saber.png")
const BOW := preload("res://art/bow.png")
const ARROW := preload("res://art/arrow.png")

## Сколько длится замах и с какого расстояния враг начинает атаку.
const WINDUP := {"raider": 0.38, "archer": 0.65, "brute": 0.85, "wolf": 0.38, "imp": 0.75, "guard": 0.6, "shaman": 1.1, "viper": 0.65, "mirage": 0.42, "ironclad": 0.6}
const REACH := {"raider": 47.0, "archer": 340.0, "brute": 310.0, "wolf": 200.0, "imp": 58.0, "guard": 56.0, "shaman": 620.0, "viper": 330.0, "mirage": 54.0, "ironclad": 52.0}
## Простая толпа: идёт на героя и ранит касанием.
const TOUCH := {"shade": 5.0, "bones": 7.0, "moth": 4.0}
## Сквозь холодную броню железного воина проходит лишь такая доля удара оружием.
const PLATE := 0.3
const HEAL_R := 240.0
const BLAST_R := 95.0

var kind := "raider"
var elite := false   # вожак с сундуком
var fled := false    # рассеялся перед боссом: без добычи и очков
var bare := false    # щитоносец уже потерял щит
var gone := false    # исчез: его не видно и нельзя ранить
var blink := 2.0     # до следующего исчезновения морока
var primed := false  # порох шайтана подожжён способностью игрока
var blown := false   # порох уже взорвался
var turn := 1.0      # в какую сторону кружит волк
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
	speed = d.speed * randf_range(0.92, 1.08) * w.tune("speed")
	color = d.color
	rest = randf_range(0.2, 0.9)
	turn = [-1.0, 1.0].pick_random()
	blink = randf_range(1.5, 3.0)

func make_elite() -> void:
	elite = true
	max_hp *= 6.0
	hp = max_hp
	mass *= 1.5
	speed *= 1.08

func damage(amount: float) -> void:
	if not gone:
		super(amount)

func thrown() -> bool:
	return hooked or push_vel.length() > 200.0

func launch(impulse: Vector2) -> void:
	impacted.clear()
	cancel()
	drop_shield()
	shove(impulse)

func cancel() -> void:
	gone = false
	act = ""
	act_t = 0.0
	rest = maxf(rest, 0.35)

func start_hook() -> void:
	impacted.clear()
	cancel()
	drop_shield()
	hooked = true
	hook_t = 0.6
	push_vel = Vector2.ZERO

## Щит держится, пока щитоносец стоит на ногах: крюк и отбрасывание выбивают его из рук.
func drop_shield() -> void:
	if kind == "guard" and not bare:
		bare = true
		world.burst(position, Color("c98a2b"), 12)
		world.text(position + Vector2(0, -56), tr("SHIELD_OFF"), Color("fff0a8"), 20)

## Огонь, лёд и оглушение открывают железного воина для обычных ударов.
func plated() -> bool:
	return kind == "ironclad" and burn_t <= 0.0 and chill_t <= 0.0 and stun_t <= 0.0

func blocks(dir: Vector2) -> bool:
	return kind == "guard" and not bare and stun_t <= 0.0 and dir.normalized().dot(facing) < -0.35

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
	if kind == "mirage":
		blink -= delta
		if gone:
			if blink <= 0.0:
				# Возникает сбоку от героя и бьёт не сразу: есть время отойти.
				gone = false
				blink = randf_range(3.0, 4.5)
				rest = 0.45
				position = world.clamp_pos(hero.position + Vector2.from_angle(randf() * TAU) * 92.0, radius)
				last_pos = position
				world.burst(position, Color("9a5fe0"), 8)
			return
		if blink <= 0.0 and act == "" and dist > 140.0:
			gone = true
			blink = 0.7
			world.burst(position, Color("5b2f8f"), 8)
			return
	if act == "windup":
		act_t -= delta * world.tune("haste")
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
	if act == "lunge":
		act_t -= delta
		position += aim * 540.0 * delta
		if not charge_hit and position.distance_to(hero.position) < radius + hero.radius + 4.0:
			charge_hit = true
			world.hurt_hero(8.0)
		if act_t <= 0.0:
			act = ""
			rest = randf_range(1.5, 2.3)
			turn = -turn
		return
	var want := to.normalized()
	if TOUCH.has(kind):
		facing = want
		if dist < radius + hero.radius + 5.0:
			if rest <= 0.0:
				rest = 0.8
				world.hurt_hero(TOUCH[kind])
		else:
			# Мотыльки летят рваным зигзагом.
			var sway := sin(clock * 6.0 + turn * 3.0) * 0.9 if kind == "moth" else sin(clock * 1.7 + turn * mass) * 0.25
			position += want.rotated(sway) * speed * delta
		return
	# Щитоносец поворачивается медленно, его можно обойти сбоку.
	facing = Vector2.from_angle(rotate_toward(facing.angle(), want.angle(), 2.0 * delta)) if kind == "guard" and not bare else want
	if kind == "wolf" and rest > 0.0:
		# Кружит вокруг героя, выбирая момент.
		var dir := (want.orthogonal() * turn + want * clampf((dist - 165.0) / 60.0, -1.0, 1.0)).normalized()
		var next := position + dir * speed * delta
		position = world.clamp_pos(next, radius)
		if position.distance_to(next) > 0.5:
			turn = -turn
		facing = dir
		return
	var reach: float = REACH[kind]
	if dist <= reach and rest <= 0.0:
		act = "windup"
		act_t = WINDUP[kind]
		aim = facing
		return
	if kind in ["archer", "viper"] and dist < 210.0 or kind == "shaman" and dist < 300.0:
		position -= facing * speed * delta
	elif dist > {"brute": radius + hero.radius, "shaman": 380.0}.get(kind, reach):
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
		"wolf":
			act = "lunge"
			act_t = 0.42
			charge_hit = false
		"imp":
			world.blast(self, false)
		"guard":
			rest = 1.1
			if dist < radius + hero.radius + 32.0 and aim.dot(position.direction_to(hero.position)) > 0.5:
				world.hurt_hero(13.0)
		"viper":
			rest = 2.6
			world.venom(hero.position, 46.0, 0.75, 8.0, 2.5)
		"mirage":
			rest = 1.0
			if dist < radius + hero.radius + 26.0:
				world.hurt_hero(10.0)
		"ironclad":
			rest = 1.1
			if dist < radius + hero.radius + 28.0:
				world.hurt_hero(12.0)
		"shaman":
			rest = 2.4
			if not world.heal_pack(self):
				world.add_shot(position, position.direction_to(hero.position) * 290.0, 9.0, false)

func _windup() -> float:
	return 1.0 - act_t / float(WINDUP[kind]) if act == "windup" else 0.0

func _draw() -> void:
	if gone:
		return
	draw_shadow()
	if elite:
		draw_set_transform(Vector2(0, radius * 0.85), 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, radius + 14, clock, clock + TAU * 0.86, 30, Color("f2c14e"), 5.0)
		draw_set_transform(Vector2.ZERO)
	var k := _windup()
	if act == "windup":
		if kind == "brute":
			var o := aim.orthogonal() * radius
			var far := aim * 500.0
			draw_colored_polygon(PackedVector2Array([o, o + far, -o + far, -o]), Color(1, 0.2, 0.2, 0.12))
			draw_colored_polygon(PackedVector2Array([o, o + far * k, -o + far * k, -o]), Color(1, 0.25, 0.2, 0.22))
		elif kind == "archer":
			draw_line(aim * radius, aim * 340.0, Color(1, 0.3, 0.4, 0.15 + 0.4 * k), 2.0)
		elif kind == "wolf":
			draw_line(aim * radius, aim * 230.0, Color(1, 0.3, 0.3, 0.15 + 0.45 * k), 6.0)
		elif kind == "imp":
			draw_circle(Vector2.ZERO, BLAST_R, Color(1, 0.3, 0.15, 0.1 + 0.12 * k))
			draw_arc(Vector2.ZERO, BLAST_R, 0, TAU, 40, Color(1, 0.35, 0.2, 0.8), 3.0)
			draw_arc(Vector2.ZERO, BLAST_R * k, 0, TAU, 40, Color(1, 0.75, 0.3, 0.6), 3.0)
		elif kind == "viper":
			draw_arc(Vector2.ZERO, radius + 12, 0, TAU * k, 24, Color(0.5, 0.95, 0.5, 0.7), 4.0)
		elif kind == "shaman":
			for i in 24:
				var a := i * TAU / 24.0 + clock * 0.6
				draw_arc(Vector2.ZERO, HEAL_R * k, a, a + 0.16, 3, Color(0.6, 0.85, 0.4, 0.75), 4.0)
		else:
			draw_arc(Vector2.ZERO, radius + 24, aim.angle() - 0.9, aim.angle() + 0.9, 14, Color(1, 0.3, 0.3, 0.3 + 0.6 * k), 4.0)
	match kind:
		"shade": sprite(SHADE, 4, int(clock * 7.0) % 4, Vector2(0, -4.0 + 2.0 * roundf(sin(clock * 4.0))))
		"bones": sprite(BONES, 4, step_frame(), Vector2(0, bob()))
		"viper": sprite(VIPER, 4, int(clock * 6.0) % 4, Vector2(-aim.x * 4.0 * k, bob()))
		"mirage": sprite(MIRAGE, 4, int(clock * 6.0) % 4, Vector2(0, -2.0 + 2.0 * roundf(sin(clock * 4.0)) - 4.0 * k))
		"moth": sprite(MOTH, 4, int(clock * 14.0) % 4, Vector2(0, -10.0 + 4.0 * roundf(sin(clock * 5.0))))
		"ironclad":
			sprite(IRONCLAD, 4, step_frame(), Vector2(-aim.x * 4.0 * k, bob()))
			item(SABER, Vector2(side_sign() * 11, bob()), facing.angle() - side_sign() * (0.3 + k * 1.8), Vector2(3, 5))
		"raider": _draw_raider(k)
		"archer": _draw_archer(k)
		"brute": _draw_brute(k)
		"wolf": sprite(WOLF, 4, 1 if act == "lunge" else step_frame(), Vector2(0, (4.0 if act == "windup" else 0.0)))
		"imp": _draw_imp(k)
		"guard": _draw_guard(k)
		"shaman": _draw_shaman(k)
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

func _draw_imp(k: float) -> void:
	# Перед взрывом трясётся и вспыхивает.
	var hot := k > 0.0 and int(clock * (8.0 + 16.0 * k)) % 2 == 0
	var keep := flash
	flash = 0.1 if hot else flash
	sprite(IMP, 4, step_frame(), Vector2(2.0 if hot else 0.0, bob()))
	flash = keep

func _draw_guard(k: float) -> void:
	var f := side_sign()
	sprite(GUARD, 4, step_frame(), Vector2(0, bob()))
	item(SPEAR, Vector2(f * 6, 2 + bob()) + facing * (-10.0 * k), facing.angle(), Vector2(8, 3.5))
	if not bare:
		var at := ((facing * 16.0 + Vector2(-17, -22 + bob())) / 2.0).round() * 2.0
		draw_texture_rect(SHIELD, Rect2(at, SHIELD.get_size() * 2.0), false, tint())

func _draw_shaman(k: float) -> void:
	var f := side_sign()
	var beat := 4.0 if k > 0.0 and int(clock * 10.0) % 2 else 0.0
	sprite(SHAMAN, 4, step_frame(), Vector2(0, bob()))
	draw_texture_rect(DRUM, Rect2(Vector2(f * 18 - 17, -12 + bob() - beat), DRUM.get_size() * 2.0), false, tint())
