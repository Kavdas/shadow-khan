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
const BEAR := preload("res://art/bear.png")
const BOAR := preload("res://art/boar.png")
const EAGLE := preload("res://art/eagle.png")
const GIANT := preload("res://art/giant.png")
const MAGPIE := preload("res://art/magpie.png")
const CLAW := preload("res://art/claw.png")
const HORSEMAN := preload("res://art/horseman.png")
const BANNER := preload("res://art/banner.png")
const BONES := preload("res://art/bones.png")
const SHIELD := preload("res://art/shield.png")
const SPEAR := preload("res://art/spear.png")
const DRUM := preload("res://art/drum.png")
const SABER := preload("res://art/saber.png")
const BOW := preload("res://art/bow.png")
const ARROW := preload("res://art/arrow.png")

const SHEETS := {"shade": SHADE, "bones": BONES, "moth": MOTH, "raider": RAIDER, "archer": ARCHER, "wolf": WOLF, "imp": IMP, "guard": GUARD,
	"shaman": SHAMAN, "viper": VIPER, "mirage": MIRAGE, "ironclad": IRONCLAD, "brute": BRUTE, "bear": BEAR,
	"boar": BOAR, "eagle": EAGLE, "giant": GIANT, "magpie": MAGPIE, "claw": CLAW, "horseman": HORSEMAN, "banner": BANNER}

## Сколько длится замах и с какого расстояния враг начинает атаку.
const WINDUP := {"raider": 0.38, "archer": 0.65, "brute": 0.85, "wolf": 0.38, "imp": 0.75, "guard": 0.6, "shaman": 1.1, "viper": 0.65, "mirage": 0.42, "ironclad": 0.6, "bear": 0.75,
	"boar": 0.7, "eagle": 0.8, "giant": 0.95, "claw": 0.75, "horseman": 0.6}
const REACH := {"raider": 47.0, "archer": 340.0, "brute": 310.0, "wolf": 200.0, "imp": 58.0, "guard": 56.0, "shaman": 620.0, "viper": 330.0, "mirage": 54.0, "ironclad": 52.0, "bear": 330.0,
	"boar": 360.0, "eagle": 430.0, "giant": 460.0, "claw": 290.0, "horseman": 370.0}
## Простая толпа: идёт на героя и ранит касанием.
const TOUCH := {"shade": 5.0, "bones": 7.0, "moth": 4.0}
## Сквозь холодную броню железного воина проходит лишь такая доля удара оружием.
const PLATE := 0.3
const HEAL_R := 240.0
const BLAST_R := 95.0
## Прыжок: радиус удара, урон и сколько прыгун потом стоит открытым.
const POUNCE := {"claw": [58.0, 14.0, 1.0], "eagle": [100.0, 22.0, 1.3]}
const POUNCE_SEC := 0.42
## Бросок по прямой: скорость, сколько длится и урон. Между бросками зверь кружит на расстоянии ORBIT.
const LUNGE := {"wolf": [540.0, 0.42, 8.0], "horseman": [500.0, 1.15, 13.0]}
const ORBIT := {"wolf": 165.0, "horseman": 280.0}
## Знамя торопит всех рядом: насколько далеко и во сколько раз.
const RALLY_R := 230.0
const RALLY := 1.25
const STOMP_R := 150.0
const GREED := 5     # столько бляшек сорока уносит за раз

var kind := "raider"
var elite := false   # вожак с сундуком
var poor := false    # вожак без сундука
var hollow := false  # пустая подмога затянувшегося поединка: ни опыта, ни золота, ни счёта
var asleep := false  # зверь в логове спит, пока его не тронут
var post := 0        # номер места, которое он охраняет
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
var swung := 0.0     # сколько ещё держится кадр удара
var hint: Node2D = null
var num := {}        # число урона над головой: частые удары складываются в него
var siege := false   # идёт гасить костёр на горе, а не за героем
var dive := Vector2.ZERO   # куда прыгнет жезтырнак или беркут
var leapt := Vector2.ZERO
var near := false    # великан бьёт вокруг себя, а не бросает камни
var runs := 0        # сколько раз подряд ещё разгонится вепрь
var haul := 0        # золото, которое утащила сорока
var took := 0
var wish := Vector2.ZERO   # ближайшая бляшка
var mire_t := 0.0    # вязнет в песчаной буре
var rally_t := 0.0   # рядом знамя хана
var hoof_t := 0.0    # до этого времени копыта его уже не бьют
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
		wake()
		super(amount)

func wake() -> void:
	if asleep:
		asleep = false
		rest = 0.6
		world.text(position + Vector2(0, -90), tr("WAKE"), Color("e0523f"), 30, 1.4)
		world.shake(6.0)
		Sfx.play("lose", 0.8)

func thrown() -> bool:
	return hooked or push_vel.length() > 200.0

func launch(impulse: Vector2) -> void:
	impacted.clear()
	wake()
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
	wake()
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
	if asleep:
		# Огонь и холод тоже будят: спящего нельзя сжечь безнаказанно.
		if position.distance_to(hero.position) >= 110.0 and hp >= max_hp and burn_t <= 0.0 and chill_t <= 0.0:
			return
		wake()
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
	if world.places.on("shade") and self is not Boss:
		# Руна тени: враги потеряли героя и бредут куда глаза глядят.
		cancel()
		position = world.clamp_pos(position + facing.rotated(sin(clock + turn * 2.0) * 1.2) * speed * 0.35 * delta, radius)
		return
	mire_t = maxf(mire_t - delta, 0.0)
	rally_t = maxf(rally_t - delta, 0.0)
	# Холод и песок почти не держат босса.
	var slow := (0.8 if self is Boss else 0.45) if chill_t > 0.0 else 1.0
	if mire_t > 0.0 and self is not Boss:
		slow *= Snares.MIRE
	if rally_t > 0.0:
		slow *= RALLY
	if siege and world.ascent and world.ascent.besiege(self, delta * slow):
		return
	var was := position
	_think(delta * slow, hero)
	position = world.walk(was, position, radius)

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
	if kind == "magpie":
		_steal(delta, hero, dist)
		return
	if kind == "banner":
		_lead(delta, to, dist)
		return
	if act == "pounce":
		act_t -= delta
		position = world.keep_in(leapt.lerp(dive, 1.0 - maxf(act_t, 0.0) / POUNCE_SEC), radius)
		if act_t <= 0.0:
			_land(hero)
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
			Sfx.play("rock")
			act = ""
		elif act_t <= 0.0:
			cancel()
			rest = 1.6
			if runs > 0:
				# Вепрь разворачивается и сразу несётся снова.
				runs -= 1
				facing = position.direction_to(hero.position)
				_wind(hero, 0.6)
		return
	if act == "lunge":
		act_t -= delta
		position += aim * float(LUNGE[kind][0]) * delta
		if not charge_hit and position.distance_to(hero.position) < radius + hero.radius + 4.0:
			charge_hit = true
			world.hurt_hero(LUNGE[kind][2])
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
	if ORBIT.has(kind) and rest > 0.0:
		# Кружит вокруг героя, выбирая момент.
		var dir := (want.orthogonal() * turn + want * clampf((dist - float(ORBIT[kind])) / 60.0, -1.0, 1.0)).normalized()
		var next := position + dir * speed * delta
		position = world.clamp_pos(next, radius)
		if position.distance_to(next) > 0.5:
			turn = -turn
		facing = dir
		return
	var reach: float = REACH[kind]
	if dist <= reach and rest <= 0.0:
		runs = 2 if kind == "boar" else 0
		_wind(hero, 1.0)
		return
	if kind in ["archer", "viper"] and dist < 210.0 or kind == "shaman" and dist < 300.0:
		position -= facing * speed * delta
	elif dist > {"brute": radius + hero.radius, "bear": radius + hero.radius, "boar": radius + hero.radius, "giant": radius + hero.radius, "claw": 110.0, "eagle": 170.0, "shaman": 380.0}.get(kind, reach):
		position += facing * speed * delta

func _wind(hero: Hero, k: float) -> void:
	act = "windup"
	act_t = float(WINDUP[kind]) * k
	aim = facing
	dive = hero.position + hero.vel * 0.25
	near = kind == "giant" and position.distance_to(hero.position) < STOMP_R

## Прыгун приземляется: бьёт круг и на миг застревает.
func _land(hero: Hero) -> void:
	var p: Array = POUNCE[kind]
	act = ""
	swung = 0.18
	position = world.clamp_pos(position, radius)
	world.ring(position, p[0], Color("f2c14e"))
	world.burst(position, Color("d9b58a"), 10)
	Sfx.play("rock", 1.2)
	if position.distance_to(hero.position) < p[0] + hero.radius * 0.5:
		world.hurt_hero(p[1])
	rest = p[2] + 0.9
	stun_t = p[2]
	if kind == "eagle":
		for i in 6:
			world.add_shot(position, Vector2.from_angle(TAU * i / 6.0 + aim.angle()) * 300.0, 9.0, false)

## Знаменосец держится за спинами и торопит всех вокруг себя.
func _lead(delta: float, to: Vector2, dist: float) -> void:
	facing = to.normalized()
	if rest <= 0.0:
		rest = 0.4
		for e in world.enemies:
			if e != self and not e is Boss and e.kind != "banner" and e.position.distance_to(position) < RALLY_R:
				e.rally_t = 0.7
	if dist < 230.0:
		position -= facing * speed * 0.9 * delta
	elif dist > 300.0:
		position += facing * speed * delta

## Сорока собирает золото с земли и улетает с добычей. Пустая клюёт героя.
func _steal(delta: float, hero: Hero, dist: float) -> void:
	if took >= GREED:
		facing = hero.position.direction_to(position)
		position += facing.rotated(sin(clock * 5.0) * 0.5) * speed * delta
		if dist > 780.0:
			world.text(hero.position + Vector2(0, -110), tr("STOLEN") % haul, Color("ff6b6b"), 20, 1.4)
			fled = true
			dead = true
		return
	if rest <= 0.0:
		rest = 0.25
		wish = Vector2.ZERO
		var best := 620.0
		for d in world.drops:
			var gap := position.distance_to(d.pos)
			if d.what == "gold" and not d.pull and gap < best:
				best = gap
				wish = d.pos
	if wish == Vector2.ZERO:
		facing = position.direction_to(hero.position)
		if dist > radius + hero.radius + 5.0:
			position += facing.rotated(sin(clock * 4.0 + turn) * 0.8) * speed * 0.8 * delta
		elif rest <= 0.05:
			rest = 0.9
			world.hurt_hero(3.0)
		return
	facing = position.direction_to(wish)
	position = position.move_toward(wish, speed * delta)
	if position.distance_to(wish) < 14.0:
		wish = Vector2.ZERO
		for i in range(world.drops.size() - 1, -1, -1):
			var d := world.drops[i]
			if d.what == "gold" and not d.pull and d.pos.distance_to(position) < 26.0 and took < GREED:
				took += 1
				haul += int(d.value)
				world.drops.remove_at(i)
				world.burst(position, Color("f2c14e"), 3)

func _strike(hero: Hero, dist: float) -> void:
	act = ""
	swung = 0.18
	match kind:
		"raider":
			rest = 0.8
			if dist < radius + hero.radius + 24.0:
				world.hurt_hero(9.0)
		"archer":
			rest = 1.9
			world.add_shot(position, aim * 370.0, 10.0, false)
		"claw", "eagle":
			act = "pounce"
			act_t = POUNCE_SEC
			leapt = position
			impacted.clear()
		"giant":
			rest = 1.5
			if near:
				world.ring(position, STOMP_R, Color("e0523f"))
				world.shake(8.0)
				Sfx.play("rock", 0.8)
				if dist < STOMP_R + hero.radius * 0.5:
					world.hurt_hero(20.0)
			else:
				for i in 3:
					world.strike(hero.position + (hero.vel * 0.45 if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(80, 170)), 62.0, 0.7 + 0.18 * i, 17.0)
		"brute", "bear", "boar":
			act = "charge"
			act_t = 0.8
			charge_hit = false
			impacted.clear()
		"wolf", "horseman":
			act = "lunge"
			act_t = LUNGE[kind][1]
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

## В большой толпе рисунок обновляется 20 раз в секунду, в малой 30. Замах и вспышка от этого не страдают.
func pace() -> float:
	return 0.045 if world and world.enemies.size() > 40 else 0.028

## Опасная зона рисуется отдельным слоем поверх огня и вспышек.
func _process(delta: float) -> void:
	super(delta)
	swung = maxf(swung - delta, 0.0)
	var warns := visible and not gone and act != ""
	if warns and hint == null:
		hint = Node2D.new()
		hint.z_index = 11
		hint.draw.connect(_draw_hint)
		add_child(hint)
	if hint:
		hint.visible = warns
		hint.queue_redraw()

func _draw_hint() -> void:
	var k := _windup()
	if act == "windup":
		if POUNCE.has(kind):
			var r: float = POUNCE[kind][0]
			hint.draw_circle(dive - position, r, Color(1, 0.3, 0.15, 0.08 + 0.12 * k))
			hint.draw_arc(dive - position, r, 0, TAU, 40, Color(1, 0.35, 0.2, 0.85), 3.0)
			hint.draw_arc(dive - position, r * k, 0, TAU, 40, Color(1, 0.75, 0.3, 0.7), 3.0)
		elif kind == "giant":
			if near:
				hint.draw_circle(Vector2.ZERO, STOMP_R, Color(1, 0.3, 0.15, 0.08 + 0.12 * k))
				hint.draw_arc(Vector2.ZERO, STOMP_R, 0, TAU, 48, Color(1, 0.35, 0.2, 0.85), 3.0)
				hint.draw_arc(Vector2.ZERO, STOMP_R * k, 0, TAU, 48, Color(1, 0.75, 0.3, 0.7), 3.0)
			else:
				hint.draw_arc(Vector2.ZERO, radius + 16, 0, TAU * k, 32, Color(1, 0.6, 0.3, 0.8), 5.0)
		elif kind in ["brute", "bear", "boar"]:
			var o := aim.orthogonal() * radius
			var far := aim * 500.0
			hint.draw_colored_polygon(PackedVector2Array([o, o + far, -o + far, -o]), Color(1, 0.2, 0.2, 0.12))
			hint.draw_colored_polygon(PackedVector2Array([o, o + far * k, -o + far * k, -o]), Color(1, 0.25, 0.2, 0.22))
		elif kind == "archer":
			hint.draw_line(aim * radius, aim * 340.0, Color(1, 0.3, 0.4, 0.15 + 0.4 * k), 2.0)
		elif kind == "wolf":
			hint.draw_line(aim * radius, aim * 230.0, Color(1, 0.3, 0.3, 0.15 + 0.45 * k), 6.0)
		elif kind == "horseman":
			hint.draw_line(aim * radius, aim * 540.0, Color(1, 0.3, 0.3, 0.1 + 0.2 * k), radius * 1.6)
			hint.draw_line(aim * radius, aim * 540.0 * k, Color(1, 0.35, 0.3, 0.3), radius * 1.6)
		elif kind == "imp":
			hint.draw_circle(Vector2.ZERO, BLAST_R, Color(1, 0.3, 0.15, 0.1 + 0.12 * k))
			hint.draw_arc(Vector2.ZERO, BLAST_R, 0, TAU, 40, Color(1, 0.35, 0.2, 0.8), 3.0)
			hint.draw_arc(Vector2.ZERO, BLAST_R * k, 0, TAU, 40, Color(1, 0.75, 0.3, 0.6), 3.0)
		elif kind == "viper":
			hint.draw_arc(Vector2.ZERO, radius + 12, 0, TAU * k, 24, Color(0.5, 0.95, 0.5, 0.7), 4.0)
		elif kind == "shaman":
			for i in 24:
				var a := i * TAU / 24.0 + clock * 0.6
				hint.draw_arc(Vector2.ZERO, HEAL_R * k, a, a + 0.16, 3, Color(0.6, 0.85, 0.4, 0.75), 4.0)
		else:
			hint.draw_arc(Vector2.ZERO, radius + 24, aim.angle() - 0.9, aim.angle() + 0.9, 14, Color(1, 0.3, 0.3, 0.3 + 0.6 * k), 4.0)

static func cols(what: String) -> int:
	return 7 if what in Data.LAIR else 6

## Кадр тела: замах, удар или шаг.
func pose(walk := -1) -> int:
	var first := cols(kind) - 2
	if act == "windup" and _windup() > 0.12:
		return first
	if swung > 0.0 or act in ["charge", "lunge", "pounce"]:
		return first + 1
	return step_frame() if walk < 0 else walk

func _draw() -> void:
	if gone:
		return
	draw_shadow()
	if elite:
		draw_set_transform(Vector2(0, radius * 0.85), 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, radius + 14, clock, clock + TAU * 0.86, 30, Color("f2c14e"), 5.0)
		draw_set_transform(Vector2.ZERO)
	var k := _windup()
	match kind:
		"bear", "boar", "giant": sprite(SHEETS[kind], 7, 4 if asleep else pose(), Vector2(-aim.x * 6.0 * k, bob()))
		"eagle": sprite(EAGLE, 7, 4 if asleep else pose(int(clock * 7.0) % 4), Vector2(0, 0.0 if asleep else -10.0 - _hop(70.0)))
		"claw": sprite(CLAW, 6, pose(), Vector2(-aim.x * 4.0 * k, bob() - _hop(52.0)))
		"magpie":
			sprite(MAGPIE, 6, int(clock * 12.0) % 4, Vector2(0, -14.0 + 3.0 * roundf(sin(clock * 6.0))))
			if took > 0:
				draw_texture_rect(World.GOLD[2], Rect2(Vector2(side_sign() * 12 - 7, -16), Vector2(14, 14)), false)
		"horseman":
			# Конь перебирает ногами и в броске.
			sprite(HORSEMAN, 6, pose() if act == "windup" else step_frame(), Vector2(-aim.x * 5.0 * k, bob()))
			var ready := act != ""
			item(SPEAR, Vector2(side_sign() * 6, -8 + bob()) + facing * (14.0 if act == "lunge" else -8.0 * k), aim.angle() if ready else -PI / 2.0 + side_sign() * 0.5, Vector2(8, 3.5))
		"banner": _draw_banner()
		"shade": sprite(SHADE, 6, int(clock * 7.0) % 4, Vector2(0, -4.0 + 2.0 * roundf(sin(clock * 4.0))))
		"bones": sprite(BONES, 6, pose(), Vector2(0, bob()))
		"viper": sprite(VIPER, 6, pose(int(clock * 6.0) % 4), Vector2(-aim.x * 4.0 * k, bob()))
		"mirage": sprite(MIRAGE, 6, pose(int(clock * 6.0) % 4), Vector2(0, -2.0 + 2.0 * roundf(sin(clock * 4.0)) - 4.0 * k))
		"moth": sprite(MOTH, 6, int(clock * 14.0) % 4, Vector2(0, -10.0 + 4.0 * roundf(sin(clock * 5.0))))
		"ironclad":
			sprite(IRONCLAD, 6, pose(), Vector2(-aim.x * 4.0 * k, bob()))
			item(SABER, Vector2(side_sign() * 11, bob()), facing.angle() - side_sign() * (0.3 + k * 1.8 - swung * 9.0), Vector2(3, 5))
		"raider": _draw_raider(k)
		"archer": _draw_archer(k)
		"brute": _draw_brute(k)
		"wolf": sprite(WOLF, 6, pose(), Vector2(0, (4.0 if act == "windup" else 0.0)))
		"imp": _draw_imp(k)
		"guard": _draw_guard(k)
		"shaman": _draw_shaman(k)
	if rally_t > 0.0:
		# Красная стрелка вверх: этого врага торопит знамя.
		var at := Vector2(radius + 6.0, -radius - 6.0 - 2.0 * roundf(sin(clock * 8.0)))
		for i in 2:
			draw_polyline(PackedVector2Array([at + Vector2(-5, i * 7), at + Vector2(0, i * 7 - 5), at + Vector2(5, i * 7)]), Color("ff6b4a"), 3.0)
	draw_status()
	if hp < max_hp or kind in Data.LAIR and not asleep:
		draw_bar(Color("e0523f"), radius * 2.0)

## Высота прыжка над землёй.
func _hop(high: float) -> float:
	return sin(clampf(1.0 - act_t / POUNCE_SEC, 0.0, 1.0) * PI) * high if act == "pounce" else 0.0

## Герой стоит позади крупной фигуры: её рисунок накрывает его.
func hides_hero() -> bool:
	if radius < 25.0 or world == null:
		return false
	var d := world.hero.position - position
	return d.y < 6.0 and d.y > -top() - 14.0 and absf(d.x) < radius * 1.9 + 14.0

func top() -> float:
	return radius * 2.0 + ({"brute": 18.0, "horseman": 34.0, "banner": 50.0}.get(kind, 12.0))

func step_frame() -> int:
	return int(gait / 26.0) % 4 if kind == "horseman" and walk_t > 0.0 else super()

func _draw_banner() -> void:
	draw_set_transform(Vector2(0, radius * 0.85))
	for i in 18:
		var a := i * TAU / 18.0 + clock * 0.5
		draw_arc(Vector2.ZERO, RALLY_R, a, a + 0.2, 4, Color("e0523f", 0.4), 4.0)
	draw_set_transform(Vector2.ZERO)
	sprite(BANNER, 6, pose(int(clock * 5.0) % 4 if walk_t <= 0.0 else -1), Vector2(0, bob()))

func _draw_raider(k: float) -> void:
	var f := side_sign()
	sprite(RAIDER, 6, pose(), Vector2(-aim.x * 4.0 * k, bob()))
	# Сабля: замах назад, затем удар.
	item(SABER, Vector2(f * 11, 0 + bob()), facing.angle() - f * (0.3 + k * 1.6 - swung * 9.0), Vector2(3, 5))

func _draw_archer(k: float) -> void:
	sprite(ARCHER, 6, pose(), Vector2(0, bob()))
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
	sprite(BRUTE, 6, pose(), Vector2(lean + shiver, bob()))

func _draw_imp(k: float) -> void:
	# Перед взрывом трясётся и вспыхивает.
	var hot := k > 0.0 and int(clock * (8.0 + 16.0 * k)) % 2 == 0
	var keep := flash
	flash = 0.1 if hot else flash
	sprite(IMP, 6, pose(), Vector2(2.0 if hot else 0.0, bob()))
	flash = keep

func _draw_guard(k: float) -> void:
	var f := side_sign()
	sprite(GUARD, 6, pose(), Vector2(0, bob()))
	item(SPEAR, Vector2(f * 6, 2 + bob()) + facing * (-10.0 * k + 90.0 * swung), facing.angle(), Vector2(8, 3.5))
	if not bare:
		var at := ((facing * 16.0 + Vector2(-17, -22 + bob())) / 2.0).round() * 2.0
		draw_texture_rect(SHIELD, Rect2(at, SHIELD.get_size() * 2.0), false, tint())

func _draw_shaman(k: float) -> void:
	var f := side_sign()
	var beat := 4.0 if k > 0.0 and int(clock * 10.0) % 2 else 0.0
	sprite(SHAMAN, 6, pose(), Vector2(0, bob()))
	draw_texture_rect(DRUM, Rect2(Vector2(f * 18 - 17, -12 + bob() - beat), DRUM.get_size() * 2.0), false, tint())
