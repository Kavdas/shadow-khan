class_name Boss
extends Enemy
## Боссы глав: волк Кокжал, каменный Страж, Хан Теней, змей Айдахар, Албасты, одноглазый дэв, Шойынкулак, тень героя и Жалмауыз Кемпир. Пока цел покров, урон слабый и босса не сбить.
## Покров снимают комбо и огонь; без него босс падает и открыт для урона. Поднявшись, он закаляет покров:
## способности его не берут, пока не выйдет время, а ошибка самого босса рвёт покров всегда.
## Кто долго бежит по одной дуге, того босс бьёт на опережение: стоит свернуть, и он снова целится в героя.

const BODY := preload("res://art/khan.png")
const GLAIVE := preload("res://art/glaive.png")
const ALPHA := preload("res://art/alpha.png")
const STONE := preload("res://art/stone.png")
const TEX := {"alpha": ALPHA, "stone": STONE, "khan": BODY, "aidahar": preload("res://art/aidahar.png"),
	"albasty": preload("res://art/albasty.png"), "dev": preload("res://art/dev.png"),
	"iron": preload("res://art/iron.png"), "shadow": preload("res://art/shadow_bow.png"), "kempir": preload("res://art/kempir.png")}
## Тень повторяет выбранного героя, а у Кемпир с каждой фазой гаснут головы.
const SHADOWS := {"bow": preload("res://art/shadow_bow.png"), "knives": preload("res://art/shadow_knives.png"), "staff": preload("res://art/shadow_staff.png"),
	"mace": preload("res://art/shadow_mace.png"), "pot": preload("res://art/shadow_pot.png"), "claws": preload("res://art/shadow_claws.png"), "kobyz": preload("res://art/shadow_kobyz.png"), "lance": preload("res://art/shadow_lance.png")}
const HEADS: Array[Texture2D] = [preload("res://art/kempir.png"), preload("res://art/kempir_2.png"), preload("res://art/kempir_3.png")]
const HAMMER := preload("res://art/hammer.png")
const SHIELD_MAX := 4
const STAGGER := 3.8
## Какая доля урона проходит сквозь покров и какая без него.
const SHROUD := 0.6
const OPEN := 1.4
## Каждое следующее падение короче на столько, но не короче доли TIRED_MIN.
const TIRED := 0.08
const TIRED_MIN := 0.7
const SWEEP := 135.0
const SLAM := 115.0
const QUAKE := 185.0
const BREATH := 330.0
const BREATH_HALF := 0.42
const APPEAR := 118.0
## Какая доля здоровья змея, снятая за один выдох, заставит его подавиться.
const CHOKE := 0.014
const GUST_PUSH := 205.0
const PULL := 165.0
const MAW := 92.0
## Ближе к стене этого расстояния кулак Шойынкулака застревает в скале.
const STUCK := 92.0
const RAY := 620.0
const RAY_HALF := 26.0
const LENGTH := {"sweep": 0.7, "fan": 0.75, "ring": 0.95, "leap": 1.15, "summon": 0.9,
	"rush": 0.7, "rushing": 0.5, "howl": 0.9, "quake": 1.0, "rocks": 0.7, "raise": 0.9,
	"breath": 0.9, "breathing": 1.2, "spit": 0.7, "hiss": 0.9, "vanish": 0.5, "gone": 0.75, "appear": 0.62, "wail": 0.9, "boulder": 0.9, "forge": 0.9,
	"gust": 0.9, "gusting": 1.5, "pound": 1.15, "muster": 0.9, "volley": 0.6, "lunge": 0.6, "lunging": 0.42, "call": 0.9,
	"suck": 0.8, "sucking": 2.0, "spew": 0.7, "spewing": 1.5, "rays": 1.15, "brood": 0.9}
## Приёмы: near вблизи, far издалека, rage добавляется на половине здоровья, call зовёт подмогу pack.
const KITS := {
	"alpha": {"near": "sweep", "far": ["rush", "rush"], "rage": "ring", "call": "howl", "pack": [["wolf", "wolf", "wolf"], ["wolf", "wolf", "wolf", "wolf"]]},
	"stone": {"near": "quake", "far": ["rocks", "fan"], "rage": "ring", "call": "raise", "pack": [["bones", "bones", "bones", "bones"], ["bones", "bones", "bones", "bones", "guard"]]},
	"khan": {"near": "sweep", "far": ["fan", "leap"], "rage": "ring", "call": "summon", "pack": [["raider", "raider", "raider"], ["raider", "imp", "archer"]]},
	"aidahar": {"near": "sweep", "far": ["breath", "spit", "breath"], "rage": "ring", "call": "hiss", "pack": [["viper", "viper"], ["viper", "viper", "viper"]]},
	"albasty": {"near": "sweep", "far": ["vanish", "fan", "vanish"], "rage": "ring", "call": "wail", "pack": [["mirage", "mirage"], ["mirage", "mirage", "mirage"]]},
	"dev": {"near": "quake", "far": ["boulder", "rocks", "leap", "boulder"], "rage": "ring", "call": "forge", "pack": [["imp", "imp", "imp"], ["imp", "imp", "imp", "guard"]]},
	"iron": {"near": "quake", "far": ["gust", "pound", "rocks", "pound"], "rage": "ring", "call": "muster", "pack": [["ironclad", "ironclad"], ["ironclad", "ironclad", "ironclad"]]},
	"shadow": {"near": "sweep", "far": ["volley", "lunge", "volley", "lunge"], "rage": "ring", "call": "call", "pack": [["mirage", "shade", "shade"], ["mirage", "mirage", "shade", "shade"]]},
	"kempir": {"near": "sweep", "far": ["suck", "spew", "rays"], "rage": "ring", "call": "brood", "pack": [["moth", "moth", "moth", "moth", "raider"], ["moth", "moth", "moth", "moth", "moth", "raider", "raider"], ["moth", "moth", "moth", "moth", "moth", "moth", "ironclad", "raider"]]},
}

## Клятва покрова добавляет пятое деление.
var cap := SHIELD_MAX
var shield := SHIELD_MAX
var stagger := 0.0
var firm_t := 0.0    # сколько ещё закалён покров
var falls := 0       # сколько раз босс уже падал
var said_firm := 0.0
var phase := 1
var spot := Vector2.ZERO
var last_act := ""
var volleys := 0
var age := 0.0
## Кадры листа: 4 шага, на коленях, замах, удар.
const COLS := 7
var summon_cd := 3.0
var calls := 0       # сколько раз звал подмогу
## После стольких призывов подмога приходит пустой: тянуть поединок ради опыта незачем.
const CALLS := 4
var trail := Vector2.ZERO   # куда герой бежал только что
var steady := 0.0           # сколько секунд он не сворачивает
var said_read := 0.0
const STEADY := 1.4
var gulp := 0.0      # урон, полученный за один выдох
var breath_t := 0.0

## Облик босса: у тени он зависит от оружия героя.
static func look(what: String, arm: String) -> Texture2D:
	return SHADOWS[arm] if what == "shadow" else TEX[what]

func setup(w: World, k: String, pos: Vector2, hp_scale: float) -> void:
	super(w, k, pos, hp_scale)
	rest = 1.6
	if "veil" in w.oaths or w.ascent and w.ascent.has(6):
		cap += 1
		shield = cap

func damage(amount: float) -> void:
	if act in ["breath", "breathing"] and shield > 0 and not gone:
		gulp += amount
		if gulp > max_hp * CHOKE:
			act = ""
			rest = 1.5
			world.text(position + Vector2(0, -125), tr("CHOKED"), Color("9fd86b"), 27, 1.0)
			crack(2)
	super(amount * (SHROUD if shield > 0 else OPEN))

## Удар способностью или комбо. Закалённый покров его выдерживает.
func strain(n: int) -> void:
	if gone:
		return   # исчезнувшую Албасты вслепую не достать
	if firm_t <= 0.0:
		crack(n)
	elif said_firm <= 0.0 and not dead:
		said_firm = 1.6
		world.text(position + Vector2(0, -95), tr("FIRM"), Color("f2c14e"), 20)

## Покров рвётся, даже закалённый: босс ошибся сам.
func crack(n: int) -> void:
	if dead or shield <= 0:
		return
	shield = maxi(shield - n, 0)
	world.burst(position, Color("a884ff"), 14)
	if shield == 0:
		stagger = STAGGER * world.tune("stagger") * maxf(1.0 - TIRED * falls, TIRED_MIN)
		falls += 1
		firm_t = 0.0
		act = ""
		gone = false
		push_vel = Vector2.ZERO
		world.text(position + Vector2(0, -95), tr("BROKEN"), Color("ffe08a"), 30, 1.4)
		world.ring(position, 170.0, Color("a884ff"))
		world.shake(10.0)
		Sfx.play("boom")

func cancel() -> void:
	if shield <= 0:
		super()

## Кемпир втягивает всё вокруг: брошенный враг застревает в горле.
func gag() -> bool:
	if act not in ["suck", "sucking"] or shield <= 0:
		return false
	act = ""
	rest = 1.5
	world.text(position + Vector2(0, -125), tr("CHOKED"), Color("9fd86b"), 27, 1.0)
	crack(cap)
	return true

## Лучи солнца, рвущиеся из живота Кемпир.
func rays() -> Array[float]:
	var out: Array[float] = []
	for i in 3 + phase:
		out.append(aim.angle() + i * TAU / (3 + phase))
	return out

## Дорожки валунов: во второй половине боя дэв катит три сразу.
func lanes() -> Array:
	return [0.0] if phase == 1 else [-0.42, 0.0, 0.42]

## Албасты ловят в тот миг, когда она появляется.
func _caught() -> bool:
	if act != "appear" or shield <= 0:
		return false
	act = ""
	rest = 1.6
	volleys = 0
	world.text(position + Vector2(0, -125), tr("CAUGHT"), Color("ffe08a"), 27, 1.0)
	crack(2)
	return true

func launch(impulse: Vector2) -> void:
	if gone or _caught():
		return
	if shield > 0:
		# Под покровом хан лишь сдвигается: он не "летит" и не ломает сам себя о скалы.
		push_vel = impulse.limit_length(900.0) / mass
	else:
		super(impulse * 1.8)

## Под покровом его не швырнуть, как бы сильно ни толкали.
func thrown() -> bool:
	return shield <= 0 and super()

## Запоминает, как бежит герой. Поворот или остановка сбивают прицел на опережение.
func _watch(delta: float) -> void:
	var v := world.hero.vel
	trail = trail.lerp(v, minf(delta * 3.0, 1.0))
	said_read = maxf(said_read - delta, 0.0)
	if v.length() > 120.0 and v.dot(trail) > 0.8 * v.length() * trail.length():
		steady = minf(steady + delta, STEADY)
		if steady == STEADY and said_read <= 0.0 and not gone:
			said_read = 14.0
			world.text(position + Vector2(0, -120), tr("READS"), Color("ffb347"), 20, 1.6)
	else:
		steady = maxf(steady - delta * 6.0, 0.0)

## Где герой окажется через sec секунд, если так и не свернёт.
func foresee(sec: float) -> Vector2:
	var hero := world.hero
	var k := clampf((steady - 0.7) / (STEADY - 0.7), 0.0, 1.0) * world.tune("lead")
	var bend := clampf(trail.angle_to(hero.vel) * 1.5 * sec, -0.8, 0.8) if hero.vel != Vector2.ZERO else 0.0
	return world.clamp_pos(hero.position + hero.vel.rotated(bend) * sec * k, hero.radius)

## Куда целиться, чтобы снаряд с такой скоростью встретил бегущего.
func _ahead(speed_to: float, delay := 0.0) -> Vector2:
	return foresee(delay + minf(position.distance_to(world.hero.position) / speed_to, 1.0))

func start_hook() -> void:
	if gone or _caught():
		return
	if shield > 0:
		push_vel = position.direction_to(world.hero.position) * 190.0
	else:
		super()

func step(delta: float) -> void:
	said_firm = maxf(said_firm - delta, 0.0)
	_watch(delta)
	if shield > 0:
		stun_t = 0.0
		firm_t = maxf(firm_t - delta, 0.0)
	else:
		stagger -= delta
		stun_t = maxf(stun_t, 0.05)
		if stagger <= 0.0:
			shield = cap
			stun_t = 0.0
			hooked = false
			_rise()
	super(delta)
	_push_hero()
	if not dead and (phase == 1 and hp < max_hp * (maxf(world.tune("rage"), 0.66) if kind == "kempir" else world.tune("rage")) or kind == "kempir" and phase == 2 and hp < max_hp * 0.33):
		phase += 1
		if kind == "kempir":
			world.text(position + Vector2(0, -130), tr("HEADS_%d" % phase), Color("ff8a3d"), 34, 1.8)
			world.burst(position + Vector2(0, -50), Color("ff8a3d"), 34)
			world.shake(12.0)
			Sfx.play("voice_" + kind, 1.12)
			if phase == 3:
				world.dark_to = 1.0
		elif kind == "khan":
			world.darken()
		else:
			world.text(position + Vector2(0, -110), tr("RAGE"), Color("ff6b6b"), 38, 1.6)
			world.shake(10.0)
			Sfx.play("voice_" + kind, 1.12)

## Поднялся: закаляет покров и сразу отвечает. На лёгкой сложности сначала даёт отойти.
func _rise() -> void:
	firm_t = world.tune("firm")
	push_vel = Vector2.ZERO
	world.ring(position, 120.0, Color("f2c14e"))
	world.text(position + Vector2(0, -95), tr("RISEN"), Color("f2c14e"), 27, 1.2)
	Sfx.play("voice_" + kind, 1.05)
	act = ""
	act_t = 0.0
	rest = 0.7
	if world.difficulty != "easy":
		var hero := world.hero
		facing = position.direction_to(hero.position)
		_begin(KITS[kind].near if position.distance_to(hero.position) < SWEEP else KITS[kind].rage)

## Хан не закрывает героя собой: тот выскальзывает из-под него.
func _push_hero() -> void:
	var hero := world.hero
	var gap := radius + hero.radius + 6.0
	if dead or gone or hooked or hero.dash_t > 0.0 or position.distance_to(hero.position) >= gap:
		return
	var out := position.direction_to(hero.position)
	if out == Vector2.ZERO:
		out = position.direction_to(world.bounds.get_center())
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	var spot_out := world.clamp_pos(position + out * gap, hero.radius)
	if spot_out.distance_to(position) < gap - 1.0:
		# Прижат к скале: выходим в сторону центра арены.
		spot_out = world.clamp_pos(position + position.direction_to(world.bounds.get_center()) * gap, hero.radius)
	hero.position = hero.position.move_toward(spot_out, 14.0)

func _think(delta: float, hero: Hero) -> void:
	var haste := (1.25 if phase >= 2 else 1.0) * world.tune("pace")
	var d := delta * haste
	summon_cd -= delta
	if act == "rushing":
		_rush(delta, hero)
		return
	if act == "breathing":
		_breathe(delta, hero)
		return
	if act == "gusting":
		_gust(delta, hero)
		return
	if act == "lunging":
		_lunge(delta, hero)
		return
	if act == "sucking":
		_suck(delta, hero)
		return
	if act == "spewing":
		_spew(delta, hero)
		return
	if act != "":
		act_t -= d
		if act == "appear" and act_t > 0.45:
			facing = position.direction_to(hero.position)
		if act in ["leap", "pound"] and act_t > 0.5:
			spot = world.clamp_pos(foresee(0.5 / haste), radius)
		elif act in ["fan", "breath", "boulder", "gust", "volley", "spew"] and act_t > 0.25 or act in ["rush", "lunge"] and act_t > 0.16:
			# Волк целится с упреждением: от броска уходят в последний миг, а не заранее.
			aim = position.direction_to(_target(hero))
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

## Точка прицела: с какой скоростью летит удар и сколько ещё длится замах.
func _target(hero: Hero) -> Vector2:
	match act:
		"rush": return hero.position + hero.vel * 0.22 if steady < 0.7 else _ahead(880.0, 0.16)
		"lunge": return hero.position + hero.vel * 0.22 if steady < 0.7 else _ahead(1150.0, 0.16)
		"fan": return _ahead(340.0, 0.25)
		"volley": return _ahead({"knives": 380.0, "staff": 225.0, "kobyz": 300.0, "lance": 540.0, "mace": 330.0}.get(hero.weapon, 480.0), 0.25)
		"boulder": return _ahead(540.0, 0.25)
		"breath": return foresee(0.7)
	return hero.position

## Выдох змея: конус медленно ползёт за героем, на земле остаются лужи яда.
func _breathe(delta: float, hero: Hero) -> void:
	act_t -= delta
	breath_t -= delta
	aim = Vector2.from_angle(rotate_toward(aim.angle(), position.angle_to_point(foresee(0.5)), 0.55 * delta))
	facing = aim
	for i in 2:
		var d := aim.rotated(randf_range(-BREATH_HALF, BREATH_HALF))
		world.particle(position + d * 45.0, d * randf_range(380, 620), Color("9fd86b") if randf() < 0.6 else Color("5fd6b8"), 0.5, 6.0)
	if breath_t <= 0.0:
		breath_t = 0.3
		var to := hero.position - position
		if to.length() < BREATH + hero.radius and absf(aim.angle_to(to)) < BREATH_HALF:
			world.hurt_hero(9.0)
		world.puddle(position + aim.rotated(randf_range(-0.3, 0.3)) * randf_range(120, 300), 48.0, 4.0)
	if act_t <= 0.0:
		act = ""
		rest = 1.0

## Порыв ветра сносит героя к шипам за его спиной. Если идти навстречу, устоишь.
func _gust(delta: float, hero: Hero) -> void:
	act_t -= delta
	world.drift(aim * GUST_PUSH * delta)
	for i in 2:
		var at := hero.position - aim * randf_range(120, 420) + aim.orthogonal() * randf_range(-200, 200)
		world.particle(at, aim * 760.0, Color("aaa6bd") if randf() < 0.6 else Color("f5ecd8"), 0.4, 4.0)
	if act_t <= 0.0:
		act = ""
		rest = 0.2

## Рывок тени. Промахнувшись всеми рывками подряд, она теряет половину покрова.
func _lunge(delta: float, hero: Hero) -> void:
	act_t -= delta
	var next := position + aim * 1150.0 * delta
	position = world.clamp_pos(next, radius)
	if not charge_hit and hero.dash_t <= 0.0 and position.distance_to(hero.position) < radius + hero.radius + 4.0:
		charge_hit = true
		world.hurt_hero(24.0)
	world.particle(position, Vector2.ZERO, Color("5b2f8f"), 0.4, 9.0)
	if act_t > 0.0 and position.distance_to(next) < 0.5:
		return
	act = ""
	rest = 0.8
	volleys -= 1
	if volleys > 0 and not charge_hit:
		act = "lunge"
		act_t = 0.34
	elif not charge_hit:
		rest = 1.8
		world.text(position + Vector2(0, -110), tr("MISSED"), Color("ffe08a"), 27, 1.0)
		crack(2)

## Кемпир втягивает героя и врагов: у самой пасти больно.
func _suck(delta: float, hero: Hero) -> void:
	act_t -= delta
	breath_t -= delta
	var to := position - hero.position
	if to.length() > radius + hero.radius:
		world.drift(to.normalized() * PULL * delta)
	for e in world.enemies:
		if e != self and not e.thrown() and not e.dead and e.position.distance_to(position) > radius + e.radius + 40.0:
			e.position += e.position.direction_to(position) * PULL * 0.8 * delta
	for i in 3:
		var d := Vector2.from_angle(randf() * TAU)
		world.particle(position + d * randf_range(220, 420), -d * 560.0, Color("ff8a3d") if randf() < 0.4 else Color("9a5fe0"), 0.45, 5.0)
	if breath_t <= 0.0:
		breath_t = 0.4
		if to.length() < MAW + hero.radius:
			world.hurt_hero(12.0)
	if act_t <= 0.0:
		act = ""
		rest = 0.7

## Головы по очереди плюют огнём.
func _spew(delta: float, hero: Hero) -> void:
	act_t -= delta
	breath_t -= delta
	facing = position.direction_to(hero.position)
	if breath_t <= 0.0:
		breath_t = 0.17 - 0.03 * phase
		var from := position + Vector2(randf_range(-60, 60), randf_range(-60, -20))
		world.add_shot(from, from.direction_to(hero.position + hero.vel * randf_range(0.0, 0.5) if steady < 0.7 or randf() < 0.4 else _ahead(380.0)).rotated(randf_range(-0.12, 0.12)) * 380.0, 10.0, false, true)
	if act_t <= 0.0:
		act = ""
		rest = 0.7

## Тень бьёт оружием самого героя.
func _volley(hero: Hero) -> void:
	var shot := func(dir: Vector2, speed: float, dmg: float, look_as: String) -> void:
		world.add_shot(position + dir * 20.0, dir * speed, dmg, false)
		world.shots.back().kind = look_as
	match hero.weapon:
		"knives":
			for i in 7:
				shot.call(aim.rotated((i - 3) * 0.2), 380.0, 12.0, "knives")
		"staff":
			for i in 3:
				shot.call(aim.rotated((i - 1) * 0.6), 225.0, 13.0, "staff")
				world.shots.back().seek = 1.5
		"kobyz":
			for i in 5:
				shot.call(aim.rotated((i - 2) * 0.26), 300.0, 13.0, "note")
		"lance":
			# Две пары быстрых выпадов, между ними можно проскочить.
			for i in 4:
				shot.call(aim.rotated((i - 1.5) * 0.17), 540.0, 13.0, "wave")
		"mace":
			for i in 5:
				shot.call(aim.rotated((i - 2) * 0.32), 330.0, 17.0, "wave")
		"pot":
			for i in 2 + phase:
				world.strike(foresee(0.75) + (hero.vel * 0.4 if i == 0 and steady < 0.7 else Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(90, 220)), 66.0, 0.75 + 0.1 * i, 18.0)
				world.strikes.back().ember = 3.0
		"claws":
			for i in 3:
				shot.call(aim.rotated((i - 1) * 0.24), 470.0, 13.0, "wave")
		_:
			for i in 3:
				shot.call(aim.rotated((i - 1) * 0.13), 490.0, 13.0, "arrow")

## Бросок волка. Если он влетает в стену теней, то сам рвёт свой покров.
func _rush(delta: float, hero: Hero) -> void:
	act_t -= delta
	var next := position + aim * 880.0 * delta
	position = world.clamp_pos(next, radius)
	if not charge_hit and position.distance_to(hero.position) < radius + hero.radius + 6.0:
		charge_hit = true
		world.hurt_hero(24.0)
	world.particle(position - aim * 30.0, Vector2.ZERO, Color("8fdcff"), 0.3, 6.0)
	var bumped := position.distance_to(next) > 0.5
	if bumped:
		world.shake(8.0)
		world.burst(position + aim * radius, Color("8fdcff"), 18)
		Sfx.play("boom")
	if not bumped and act_t > 0.0:
		return
	act = ""
	rest = 1.0
	if bumped:
		volleys = 0
		rest = 1.7
		crack(1)
	elif volleys > 1:
		volleys -= 1
		act = "rush"
		act_t = 0.42

func _choose(dist: float) -> String:
	var kit: Dictionary = KITS[kind]
	if summon_cd <= 0.0 and world.enemies.size() <= 3:
		return kit.call
	if kit.near != "" and dist < SWEEP and last_act != kit.near:
		return kit.near
	var pool: Array = kit.far.duplicate()
	if phase >= 2:
		pool.append(kit.rage)
	# Бегущего по дальнему кругу не затянуть и не достать дыханием: бьёт тем, что долетит.
	if steady >= STEADY and dist > 250.0:
		pool = pool.filter(func(what: String) -> bool: return what not in ["suck", "breath"])
	if pool.size() > 1:
		pool.erase(last_act)
	return pool.pick_random()

func _begin(what: String) -> void:
	act = what
	last_act = what
	act_t = LENGTH[what]
	aim = position.direction_to(foresee(act_t)) if what == "rays" else facing
	spot = world.hero.position
	gulp = 0.0
	volleys = phase + 1 if what == "rush" else phase if what == "fan" else phase + 1 if what in ["vanish", "lunge", "volley"] else phase if what == "rays" else phase + 1 if what == "pound" else 1

func _release(hero: Hero) -> void:
	var what := act
	act = ""
	swung = 0.24
	# Боссы нижнего мира дают меньше времени между приёмами.
	rest = 0.35 if kind in ["iron", "shadow", "kempir"] else 0.6 if kind in ["albasty", "dev"] else 0.9
	match what:
		"sweep":
			var to := hero.position - position
			if to.length() < SWEEP + hero.radius and absf(aim.angle_to(to)) < 1.1:
				world.hurt_hero(22.0)
			world.burst(position + aim * 80.0, Color("a884ff"), 16)
			world.shake(4.0)
		"rush":
			act = "rushing"
			act_t = 0.5
			charge_hit = false
			Sfx.play("dash")
		"breath":
			act = "breathing"
			act_t = LENGTH.breathing
			breath_t = 0.0
			Sfx.play("dash", 0.5)
		"gust":
			act = "gusting"
			act_t = LENGTH.gusting
			Sfx.play("push", 0.6)
			# Вместе с ветром летят камни.
			for i in 2 + phase:
				world.strike(foresee(0.8) + aim * 60.0 + Vector2.from_angle(randf() * TAU) * randf_range(0, 170), 70.0, 0.7 + 0.25 * i, 22.0)
			# Шипы вырастают за спиной героя, поперёк ветра.
			for i in 5 + 2 * phase:
				var row := i - (4 + 2 * phase) / 2.0
				world.spikes(hero.position + aim * randf_range(150, 185) + aim.orthogonal() * row * 78.0, 44.0, 0.45, 3.4)
		"pound":
			world.burst(position, Color("6d6a85"), 20)
			position = spot
			last_pos = spot
			world.ring(spot, SLAM, Color("aaa6bd"))
			world.burst(spot, Color("aaa6bd"), 26)
			world.shake(10.0)
			Sfx.play("boom", 0.8)
			if hero.position.distance_to(spot) < SLAM + hero.radius * 0.5:
				world.hurt_hero(26.0)
			volleys -= 1
			if not world.bounds.grow(-STUCK).has_point(spot):
				rest = 1.9
				world.text(position + Vector2(0, -125), tr("STUCK"), Color("ffe08a"), 27, 1.0)
				crack(2)
			elif volleys > 0:
				# Прыгает снова, пока не застрянет или не выдохнется.
				act = "pound"
				act_t = 0.95
		"lunge":
			act = "lunging"
			act_t = LENGTH.lunging
			charge_hit = false
			Sfx.play("dash", 0.8)
		"volley":
			_volley(hero)
			volleys -= 1
			if volleys > 0:
				act = "volley"
				act_t = 0.38
		"suck":
			act = "sucking"
			act_t = LENGTH.sucking
			breath_t = 0.3
			Sfx.play("tornado", 0.6)
			# Рядом всегда есть кого швырнуть ей в пасть.
			for i in maxi(3 - world.enemies.size(), 0):
				world.spawn("raider", world.clamp_pos(position + Vector2.from_angle(randf() * TAU) * 230.0, 20.0)).hollow = calls > CALLS
		"spew":
			act = "spewing"
			act_t = LENGTH.spewing
			breath_t = 0.0
		"rays":
			for a in rays():
				var d := Vector2.from_angle(a)
				world.beam(position, position + d * RAY)
				var to := hero.position - position
				if to.dot(d) > 0.0 and absf(to.dot(d.orthogonal())) < RAY_HALF + hero.radius * 0.5:
					world.hurt_hero(26.0)
			world.shake(7.0)
			Sfx.play("boom", 1.3)
			volleys -= 1
			if volleys > 0:
				# Следующие лучи ложатся ровно между прежними.
				act = "rays"
				act_t = 0.75
				aim = aim.rotated(PI / (3 + phase)) if steady < STEADY else position.direction_to(foresee(0.75))
		"spit":
			var mark := foresee(0.8)
			world.venom(mark, 62.0, 0.8, 16.0, 5.0)
			for i in 2 + 2 * phase:
				world.venom(mark + Vector2.from_angle(randf() * TAU) * randf_range(110, 280), 62.0, 0.9 + 0.12 * i, 16.0, 5.0)
		"vanish":
			act = "gone"
			act_t = LENGTH.gone
			gone = true
			world.burst(position, Color("9a5fe0"), 26)
			Sfx.play("frost", 0.7)
		"gone":
			# Возникает за спиной: круг показывает, откуда уходить и куда бить.
			gone = false
			var back := -hero.facing if hero.facing != Vector2.ZERO else Vector2.DOWN
			# Бегущему по кругу она заступает дорогу.
			position = world.clamp_pos(hero.position + back * 86.0 if steady < STEADY else foresee(0.55), radius)
			last_pos = position
			act = "appear"
			act_t = LENGTH.appear
			world.burst(position, Color("9a5fe0"), 18)
		"appear":
			world.ring(position, APPEAR, Color("f2c14e"))
			world.shake(6.0)
			Sfx.play("hit", 0.7)
			if hero.position.distance_to(position) < APPEAR + hero.radius * 0.4:
				world.hurt_hero(30.0)
			# Пряди волос разлетаются во все стороны: одного шага назад мало.
			var turn_by := randf() * TAU
			for i in 5 + 4 * phase:
				world.add_shot(position, Vector2.from_angle(turn_by + i * TAU / (5 + 4 * phase)) * 270.0, 13.0, false)
			volleys -= 1
			if volleys > 0:
				act = "vanish"
				act_t = 0.35
		"boulder":
			for a: float in lanes():
				world.roll(position + aim.rotated(a) * 40.0, aim.rotated(a) * 540.0)
			world.shake(5.0)
			Sfx.play("boom", 0.8)
		"quake":
			world.ring(position, QUAKE, Color("d9b58a"))
			world.burst(position, Color("6d6a85"), 30)
			world.shake(10.0)
			Sfx.play("boom")
			if hero.position.distance_to(position) < QUAKE + hero.radius * 0.5:
				world.hurt_hero(30.0)
		"rocks":
			# Первый камень точно в героя, остальные закрывают пути отхода.
			var mark := foresee(0.8)
			world.strike(mark, 78.0, 0.8, 24.0)
			for i in 3 + 2 * phase:
				world.strike(mark + Vector2.from_angle(randf() * TAU) * randf_range(120, 300), 78.0, 0.95 + 0.13 * i, 24.0)
		"fan":
			for i in 7:
				world.add_shot(position, aim.rotated((i - 3) * 0.17) * 340.0, 13.0, false)
			volleys -= 1
			if volleys > 0:
				act = "fan"
				act_t = 0.4
		"ring":
			var turn_by := randf() * TAU
			for i in 18:
				if i % 6 != 0:
					world.add_shot(position, Vector2.from_angle(turn_by + i * TAU / 18.0) * 260.0, 13.0, false)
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
			if phase == 2 and kind == "khan":
				world.pools.append({"pos": spot, "r": 85.0, "t": 6.0})
		"howl", "raise", "summon", "hiss", "wail", "forge", "muster", "call", "brood":
			summon_cd = 11.0
			calls += 1
			var pack: Array = KITS[kind].pack[phase - 1]
			for i in pack.size():
				var p := world.clamp_pos(position + Vector2.from_angle(TAU * i / pack.size() + 0.5) * 120.0, 20.0)
				world.spawn(pack[i], p).hollow = calls > CALLS
				world.ring(p, 45.0, Color("7d5bd0"))
			Sfx.play("lose", 1.3)

func _process(delta: float) -> void:
	super(delta)
	age += delta
	# Босс проступает из темноты, пока на экране его имя.
	modulate.a = clampf(age / 0.8, 0.0, 1.0)

func _draw_hint() -> void:
	if act != "" and not dead:
		_telegraph(clampf(1.0 - act_t / float(LENGTH[act]), 0.0, 1.0))

## Кадр тела: на коленях, замах, удар или шаг.
func stance(k: float) -> int:
	if shield <= 0:
		return 4
	if swung > 0.0 or act.ends_with("ing") and act != "ring":
		return 6
	return 5 if act not in ["", "vanish", "appear", "gone"] and k > 0.1 else step_frame()

## Босс один, его рисунок всегда свежий.
func pace() -> float:
	return 0.0

func _draw() -> void:
	var k: float = clampf(1.0 - act_t / float(LENGTH[act]), 0.0, 1.0) if act != "" else 0.0
	if gone:
		return
	draw_shadow()
	var f := side_sign()
	var fade: float = 1.0 - 0.6 * k if act == "leap" and kind == "khan" else 1.0 - k if act == "vanish" else 0.35 + 0.65 * k if act == "appear" else 1.0
	if shield > 0:
		# Покров: клочья тьмы кружат у ног и поднимаются вверх.
		for i in 14:
			var a := clock * 1.3 + i * TAU / 14.0
			var up := fposmod(clock * 0.7 + i * 0.37, 1.0)
			var r := roundf(5.0 + 5.0 * (1.0 - up)) * 2.0
			var p := (Vector2(cos(a) * radius * 1.6, sin(a) * 20 + 14 - up * 60) / 2.0).round() * 2.0
			draw_rect(Rect2(p - Vector2(r, r) / 2.0, Vector2(r, r)), Color((Color("c98a2b") if i % 3 else Color("f2c14e")) if firm_t > 0.0 else Color("5b2f8f") if i % 3 else Color("9a5fe0"), 0.55 * (1.0 - up) * veil))
	var body := stance(k)
	match kind:
		"alpha":
			# Перед броском приседает и дрожит, в броске вытягивается.
			var crouch := act == "rush"
			var shiver := 2.0 if crouch and int(clock * 24.0) % 2 else 0.0
			sprite(ALPHA, COLS, body, Vector2(shiver, bob() - (6.0 if act == "sweep" and k > 0.6 else 0.0)))
		"stone":
			var lift := -roundf(10.0 * k) if act in ["quake", "rocks"] else 0.0
			sprite(STONE, COLS, body, Vector2(0, bob() + lift))
		"aidahar":
			# Перед выдохом отводит голову, на выдохе тянется вперёд.
			var lean := -aim.x * 8.0 * k if act == "breath" else aim.x * 8.0 if act == "breathing" else 0.0
			sprite(TEX.aidahar, COLS, body, Vector2(lean, bob()))
		"albasty":
			sprite(TEX.albasty, COLS, body, Vector2(0, bob() - 4.0 + 2.0 * roundf(sin(clock * 3.0))), fade)
		"dev":
			var raised := k if act in ["quake", "rocks", "boulder", "forge"] else 0.0
			var hop := -70.0 * sin(clampf(k * 1.4 - 0.4, 0.0, 1.0) * PI) if act == "leap" else 0.0
			sprite(TEX.dev, COLS, body, Vector2(0, bob() + hop))
			item(HAMMER, Vector2(f * 46, hop + (14.0 if shield <= 0 else 0.0) - 26.0 * raised + bob()), (-PI / 2.0 + f * (0.35 - 0.9 * raised)), Vector2(8, 10))
		"iron":
			var up := k if act in ["quake", "rocks", "muster"] else 0.0
			var jump := -80.0 * sin(clampf(k * 1.4 - 0.4, 0.0, 1.0) * PI) if act == "pound" else 0.0
			var blow := aim.x * 8.0 if act == "gusting" else -aim.x * 8.0 * k if act == "gust" else 0.0
			sprite(TEX.iron, COLS, body, Vector2(blow, bob() + jump - roundf(8.0 * up)))
		"shadow":
			if act == "lunging":
				for i in 3:
					sprite(SHADOWS[world.hero.weapon], COLS, 6, -aim * (3 - i) * 26.0, 0.2 + 0.15 * i)
			sprite(SHADOWS[world.hero.weapon], COLS, body, Vector2(-aim.x * 6.0 * k if act == "lunge" else 0.0, bob()))
			var tex: Texture2D = Hero.WEAPON[world.hero.weapon]
			item(tex, Vector2(f * 34, 8.0 + bob()) + (aim * 14.0 * k if act == "volley" else Vector2.ZERO), facing.angle(), tex.get_size() / 2.0)
		"kempir":
			var shiver := 2.0 if act in ["suck", "sucking", "spewing"] and int(clock * 22.0) % 2 else 0.0
			sprite(HEADS[phase - 1], COLS, body, Vector2(shiver, bob() - 4.0 + 2.0 * roundf(sin(clock * 2.4))))
		_:
			sprite(BODY, COLS, body, Vector2(0, bob()), fade)
			# Глефа поднимается на замахе.
			var ang := facing.angle() - f * (0.5 + (k * 1.7 if act == "sweep" else 0.0))
			item(GLAIVE, Vector2(f * 34, (6.0 if shield <= 0 else -10.0) + bob()), ang, Vector2(18, 8))
	draw_status()

func top() -> float:
	return 150.0 if kind == "kempir" else 112.0

func _telegraph(k: float) -> void:
	var c := Color(1, 0.25, 0.35)
	match act:
		"sweep":
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 17:
				pts.append(Vector2.from_angle(aim.angle() - 1.1 + 2.2 * i / 16.0) * SWEEP)
			hint.draw_colored_polygon(pts, Color(c, 0.1 + 0.25 * k))
		"fan":
			for i in 7:
				var d := aim.rotated((i - 3) * 0.17)
				hint.draw_line(d * 45, d * 330, Color(c, 0.1 + 0.3 * k), 4.0)
		"ring":
			hint.draw_arc(Vector2.ZERO, 60 + 60 * k, 0, TAU, 48, Color(c, 0.3 + 0.5 * k), 6.0)
		"leap", "pound":
			var at := spot - position
			hint.draw_circle(at, SLAM, Color(c, 0.1 + 0.12 * k))
			hint.draw_circle(at, SLAM * k, Color(c, 0.22))
			hint.draw_arc(at, SLAM, 0, TAU, 48, Color(c, 0.85), 4.0)
		"gust", "gusting":
			for i in 5:
				var side := aim.orthogonal() * (i - 2) * 46.0
				var from := side + aim * (60.0 + fposmod(clock * 420.0 + i * 70.0, 220.0))
				hint.draw_line(from, from + aim * 90.0, Color(0.85, 0.85, 0.95, 0.2 + 0.4 * k), 4.0)
		"volley":
			hint.draw_line(aim * 45, aim * 420, Color(c, 0.15 + 0.4 * k), 4.0)
			hint.draw_arc(Vector2.ZERO, 60, aim.angle() - 0.6, aim.angle() + 0.6, 14, Color(c, 0.3 + 0.5 * k), 5.0)
		"suck", "sucking":
			hint.draw_circle(Vector2.ZERO, MAW, Color(c, 0.16))
			hint.draw_arc(Vector2.ZERO, MAW, 0, TAU, 48, Color(c, 0.85), 4.0)
			for i in 3:
				hint.draw_arc(Vector2.ZERO, MAW + 260.0 * (1.0 - fposmod(clock * 0.9 + i / 3.0, 1.0)), 0, TAU, 48, Color(1, 0.55, 0.25, 0.35), 4.0)
		"spew":
			hint.draw_arc(Vector2.ZERO, 80, 0, TAU * k, 40, Color("ff8a3d"), 6.0)
		"rays":
			for a in rays():
				var d := Vector2.from_angle(a)
				var o := d.orthogonal() * RAY_HALF
				hint.draw_colored_polygon(PackedVector2Array([o, o + d * RAY, d * RAY - o, -o]), Color(1, 0.6, 0.2, 0.12))
				hint.draw_colored_polygon(PackedVector2Array([o * k, o * k + d * RAY, d * RAY - o * k, -o * k]), Color(1, 0.7, 0.25, 0.25))
		"lunge":
			var o := aim.orthogonal() * radius * 0.8
			hint.draw_colored_polygon(PackedVector2Array([o, o + aim * 440.0, aim * 440.0 - o, -o]), Color(c, 0.1))
			hint.draw_colored_polygon(PackedVector2Array([o, o + aim * 440.0 * k, aim * 440.0 * k - o, -o]), Color(c, 0.22))
		"rush":
			var side := aim.orthogonal() * radius * 0.8
			var far := aim * 440.0
			hint.draw_colored_polygon(PackedVector2Array([side, side + far, far - side, -side]), Color(c, 0.1))
			hint.draw_colored_polygon(PackedVector2Array([side, side + far * k, far * k - side, -side]), Color(c, 0.22))
		"quake":
			hint.draw_circle(Vector2.ZERO, QUAKE, Color(c, 0.1 + 0.1 * k))
			hint.draw_circle(Vector2.ZERO, QUAKE * k, Color(c, 0.2))
			hint.draw_arc(Vector2.ZERO, QUAKE, 0, TAU, 48, Color(c, 0.85), 4.0)
		"rocks":
			hint.draw_arc(Vector2.ZERO, 70, 0, TAU * k, 40, Color("d9b58a"), 6.0)
		"breath", "breathing":
			var cone := PackedVector2Array([Vector2.ZERO])
			for i in 13:
				cone.append(Vector2.from_angle(aim.angle() + BREATH_HALF * (i / 6.0 - 1.0)) * BREATH)
			hint.draw_colored_polygon(cone, Color(c, 0.1 + 0.16 * k) if act == "breath" else Color(0.5, 0.95, 0.45, 0.2))
			hint.draw_polyline(cone + PackedVector2Array([Vector2.ZERO]), Color(c, 0.6), 3.0)
		"appear":
			hint.draw_circle(Vector2.ZERO, APPEAR, Color(c, 0.1 + 0.1 * k))
			hint.draw_circle(Vector2.ZERO, APPEAR * k, Color(c, 0.2))
			hint.draw_arc(Vector2.ZERO, APPEAR, 0, TAU, 48, Color(c, 0.85), 4.0)
		"boulder":
			for a: float in lanes():
				var d := aim.rotated(a)
				var o := d.orthogonal() * World.ROLL_R
				hint.draw_colored_polygon(PackedVector2Array([o, o + d * 560.0, d * 560.0 - o, -o]), Color(c, 0.1))
				hint.draw_colored_polygon(PackedVector2Array([o, o + d * 560.0 * k, d * 560.0 * k - o, -o]), Color(c, 0.2))
		"spit":
			hint.draw_arc(Vector2.ZERO, 70, 0, TAU * k, 40, Color("9fd86b"), 6.0)
		"summon", "howl", "raise", "hiss", "wail", "forge", "muster", "call", "brood":
			hint.draw_arc(Vector2.ZERO, 120, 0, TAU * k, 48, Color(0.65, 0.5, 1, 0.8), 4.0)
