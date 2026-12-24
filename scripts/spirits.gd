class_name Spirits
extends RefCounted
## Призванные помощники и щит: волки, духи кобыза, щит предков. Мир шагает и рисует их отсюда.

const WOLF := preload("res://art/spirit_wolf.png")
const GHOST := preload("res://art/spirit_ghost.png")
const COLS := 4
const WOLF_SEC := 8.0
const WOLF_MAX := 9
const GHOST_SEC := 7.0
const GHOST_MAX := 3
const LEASH := 430.0       # дальше от героя помощники не уходят
const SHIELD_SEC := 5.0
const SHIELD_R := 46.0
const BLUE := Color("8fdcff")
const HOT := Color("ff8a3d")
const PLAIN := Color("5fd6b8")

var world: World
## kind: wolf или ghost, sort: "", fire или ice, by: кому засчитать урон, pack: общий счёт одного призыва.
var pack: Array[Dictionary] = []
var shield := {}
var blood := 0             # убитые, которых ждёт охотничий рог

func _init(w: World) -> void:
	world = w

func clear() -> void:
	pack.clear()
	shield = {}

func count(kind: String) -> int:
	return pack.filter(func(o: Dictionary) -> bool: return o.kind == kind).size()

func strength() -> float:
	return world.mods.spirit

# --- Волки и духи ---

func _add(kind: String, at: Vector2, dmg: float, sec: float, by: String, great := false, shared := {}) -> void:
	pack.append({"kind": kind, "pos": world.clamp_pos(at, 14.0), "dir": world.hero.facing, "dmg": dmg, "t": sec, "cd": 0.15 * pack.size(), "walk": 0.0, "bite": 0.0,
		"sort": "", "by": by, "great": great, "shared": shared, "wild": 0.0})
	world.burst(at, BLUE if kind == "wolf" else PLAIN, 10)

## Призыв волка. great: стая Кокбори, пять волков, укус валит с ног.
func call_wolves(n: int, dmg: float, long: float, great: bool) -> void:
	var shared := {"cracked": false}
	var dir := world.hero.facing
	for i in n:
		_room()
		_add("wolf", world.hero.position + dir.rotated(TAU * i / n + 0.6) * 46.0, dmg, WOLF_SEC * long, "call", great, shared)

## Больше WOLF_MAX волков не бывает: место уступает самый старый.
func _room() -> void:
	if count("wolf") >= WOLF_MAX:
		pack.remove_at(pack.find_custom(func(o: Dictionary) -> bool: return o.kind == "wolf"))

## Дух, которого поднимает мелодия кобыза.
func raise_ghost(dmg: float) -> void:
	var top := GHOST_MAX + (2 if world.mods.twin > 0 else 0)
	if count("ghost") >= top:
		pack.remove_at(pack.find_custom(func(o: Dictionary) -> bool: return o.kind == "ghost"))
	_add("ghost", world.hero.position + world.hero.facing.orthogonal() * 40.0 * (1.0 if world.hero.volley % 8 == 0 else -1.0), dmg, GHOST_SEC, "weapon")

## Охотничий рог: каждый N-й убитый враг превращается в волка.
func smell_blood(at: Vector2) -> void:
	if not world.gear("horn"):
		return
	blood += 1
	if blood < int(world.by_rank("horn", [18, 14, 10])):
		return
	blood = 0
	for i in 2 if "clan" in world.bag else 1:
		_room()
		_add("wolf", at + Vector2(24 * i, 0), 9.0 * world.mods.dmg, 6.0, "gear")

## Бубен будит в волках зверя: они бьют вдвое чаще.
func howl() -> void:
	var wolves := pack.filter(func(o: Dictionary) -> bool: return o.kind == "wolf" and o.wild <= 0.0)
	if wolves.is_empty():
		return
	for o: Dictionary in wolves:
		o.wild = 4.0
		world.ring(o.pos, 46.0, Color("e58a5a"))
	world.score_combo("HOWL", wolves[0].pos, 20)

func step(delta: float) -> void:
	_step_pack(delta)
	_step_shield(delta)

func _step_pack(delta: float) -> void:
	var hero := world.hero
	# Метка охотника ведёт всю стаю на одну добычу.
	var marked: Enemy = null
	if not pack.is_empty():
		for e in world.enemies:
			if e.mark_t > 0.0 and not e.dead and not e.gone and e.position.distance_to(hero.position) < LEASH * 1.4:
				marked = e
				break
	var taken := {}
	for i in range(pack.size() - 1, -1, -1):
		var o := pack[i]
		o.t -= delta
		o.wild = maxf(o.wild - delta, 0.0)
		o.bite = maxf(o.bite - delta, 0.0)
		o.cd -= delta * (2.0 if o.wild > 0.0 else 1.0)
		if o.t <= 0.0:
			world.burst(o.pos, BLUE if o.kind == "wolf" else PLAIN, 8)
			pack.remove_at(i)
			continue
		var prey := marked if o.kind == "wolf" and marked else _prey(o, taken)
		if o.pos.distance_to(hero.position) > LEASH * 1.7:
			o.pos = hero.position + Vector2.from_angle(i * 2.4) * 50.0
			prey = null
		var goal: Vector2 = prey.position if prey else hero.position + Vector2.from_angle(i * 2.4 + 0.6) * 58.0
		var near: float = prey.radius + 16.0 if prey else 14.0
		var gap: float = o.pos.distance_to(goal)
		if prey:
			taken[prey] = true
		if gap > near:
			o.dir = o.pos.direction_to(goal)
			var pace := (430.0 if o.kind == "wolf" else 330.0) * (1.25 if o.wild > 0.0 else 1.0)
			var next: Vector2 = o.pos + o.dir * minf(pace * delta, gap - near + 1.0)
			# Духи пролетают сквозь камни, волки их обегают.
			o.pos = world.walk(o.pos, next, 12.0) if o.kind == "wolf" else world.keep_in(next, 12.0)
			o.walk += delta * 11.0
		elif prey and o.cd <= 0.0:
			_bite(o, prey, marked == prey)
		if o.kind == "wolf" and o.sort == "":
			_dip(o)

## Ближайший к помощнику враг, которого ещё не взял другой; если все заняты, просто ближайший.
func _prey(o: Dictionary, taken: Dictionary) -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e in world.enemies:
		if e.dead or e.gone or e.asleep or e.position.distance_to(world.hero.position) > LEASH:
			continue
		var d: float = e.position.distance_to(o.pos) + (160.0 if taken.has(e) else 0.0)
		if d < best_d:
			best = e
			best_d = d
	return best

## Волк, пробежавший через огонь или наледь, берёт их силу.
func _dip(o: Dictionary) -> void:
	for w in world.walls:
		if world.dist_to_wall(w, o.pos) < 24.0:
			o.sort = "fire"
			world.score_combo("FIREWOLF", o.pos, 15)
			return
	if world.fields.near_ice(o.pos, 0.0):
		o.sort = "ice"
		world.score_combo("ICEWOLF", o.pos, 15)

func _bite(o: Dictionary, e: Enemy, hunted: bool) -> void:
	world.cause = o.by
	o.cd = 0.55 if o.kind == "wolf" else 0.7
	o.bite = 0.16
	o.dir = o.pos.direction_to(e.position)
	if hunted and not o.shared.has("prey"):
		o.shared.prey = true
		world.score_combo("PREY", e.position, 20)
	world.hit(e, o.dmg * strength() * (1.4 if hunted else 1.0) * (world.plate(e) if o.by == "weapon" else 1.0))
	if o.shared.has("cracked") and not o.shared.cracked:
		o.shared.cracked = true
		world.crack(e, 1)
	if o.great and not e is Boss:
		e.launch(o.dir * 430.0)
	if o.sort == "fire":
		world.ignite(e)
	elif o.sort == "ice":
		world.chill(e)

# --- Щит предков ---

## Поднимает щит. Он держит удары на power здоровья, а потом лопается и бьёт вокруг.
func raise_shield(power: float, dmg: float, reach: float, sec: float, great: bool) -> void:
	shield = {"left": power, "full": power, "t": sec, "dmg": dmg, "r": reach, "great": great, "sort": "", "volt": false, "tick": 0.0}
	world.ring(world.hero.position, SHIELD_R * 1.6, Color("f2c14e"))

## Удар по герою: возвращает ту часть, что прошла сквозь щит.
func absorb(amount: float) -> float:
	if shield.is_empty():
		return amount
	var held := minf(amount, shield.left)
	shield.left -= held
	world.burst(world.hero.position, Color("f2c14e"), 6)
	Sfx.play("rock", 1.5)
	if shield.left <= 0.0:
		# Щит лопнет на своём шаге: удар мог прийти посреди обхода врагов.
		shield.t = 0.0
	return amount - held

## Молния рядом заряжает щит.
func lightning(at: Vector2) -> void:
	if not shield.is_empty() and not shield.volt and at.distance_to(world.hero.position) < 260.0:
		shield.volt = true
		world.score_combo("VOLTWARD", world.hero.position, 20)

func _step_shield(delta: float) -> void:
	if shield.is_empty():
		return
	world.cause = "ward"
	var at := world.hero.position
	shield.t -= delta
	shield.tick -= delta
	if shield.sort == "":
		for w in world.walls:
			if world.dist_to_wall(w, at) < 40.0:
				shield.sort = "fire"
				world.score_combo("FIREWARD", at, 20)
				break
		if shield.sort == "" and world.fields.near_ice(at, 10.0):
			shield.sort = "ice"
			world.score_combo("ICEWARD", at, 20)
	if shield.tick <= 0.0:
		shield.tick = 0.4
		if shield.sort != "":
			world.area(at, SHIELD_R + 26.0, 0.0, world.ignite if shield.sort == "fire" else world.chill)
	if shield.t <= 0.0:
		_burst_shield()

func _burst_shield() -> void:
	var s := shield
	shield = {}
	var at := world.hero.position
	var c := _tone(s.sort, s.volt)
	world.ring(at, s.r, c)
	world.burst(at, c, 26)
	world.shake(5.0)
	Sfx.play("boom", 1.2)
	world.deflect(s.r)
	world.area(at, s.r, s.dmg, func(e: Enemy) -> void:
		world.crack(e, 1)
		e.launch(at.direction_to(e.position) * 620.0 * world.mods.push))
	if s.volt:
		var e := world.nearest_enemy(at, 420.0)
		if e:
			world._chain(e, s.dmg * 0.7, 5, false)
	if s.great:
		# Предки встают кругом: остаток щита лечит, удар повторяется.
		world.hero.hp = minf(world.hero.max_hp, world.hero.hp + 6.0 + 0.25 * maxf(s.left, 0.0))
		world.after(0.45, func() -> void:
			world.ring(world.hero.position, s.r * 1.3, c)
			world.area(world.hero.position, s.r * 1.3, s.dmg, world.daze.bind(0.8)))

static func _tone(sort: String, volt := false) -> Color:
	return HOT if sort == "fire" else BLUE if sort == "ice" else Color("c9a2ff") if volt else Color("f2c14e")

# --- Рисунок ---

func draw_ground(ci: CanvasItem) -> void:
	for o in pack:
		ci.draw_set_transform(o.pos + Vector2(0, 10), 0.0, Vector2(1.0, 0.45))
		ci.draw_circle(Vector2.ZERO, 15.0, Color(0, 0, 0, 0.35))
		ci.draw_set_transform(Vector2.ZERO)

func draw_air(ci: CanvasItem) -> void:
	for o in pack:
		var tex: Texture2D = WOLF if o.kind == "wolf" else GHOST
		var s := Vector2(tex.get_width() / float(COLS), tex.get_height())
		var a: float = clampf(o.t, 0.0, 1.0) * 0.88
		var c := Color(1.5, 0.75, 0.4, a) if o.sort == "fire" else Color(0.75, 1.0, 1.35, a) if o.sort == "ice" else Color(1, 1, 1, a)
		var lift := 0.0 if o.kind == "wolf" else -8.0 + 3.0 * roundf(sin(world.time * 4.0 + o.walk))
		var zoom := 2.6 if o.great else 2.0
		var at: Vector2 = (((o.pos + o.dir * o.bite * 70.0 + Vector2(0, lift)) / 2.0).round() * 2.0)
		ci.draw_set_transform(at, 0.0, Vector2(-zoom if o.dir.x < 0.0 else zoom, zoom))
		ci.draw_texture_rect_region(tex, Rect2(Vector2(-s.x / 2.0, 6.0 - s.y), s), Rect2(int(o.walk) % COLS * s.x, 0, s.x, s.y), c)
		ci.draw_set_transform(Vector2.ZERO)
	if not shield.is_empty():
		var at := world.hero.position + Vector2(0, -6)
		var c := _tone(shield.sort, shield.volt)
		# За секунду до конца щит мигает.
		var a: float = 1.0 if shield.t > 1.0 or sin(world.time * 22.0) > 0.0 else 0.45
		ci.draw_circle(at, SHIELD_R, Color(c, 0.13 * a))
		var n := 8
		for i in n:
			var turn := world.time * 1.3 + TAU * i / n
			ci.draw_arc(at, SHIELD_R, turn, turn + TAU / n * 0.66, 6, Color(c, 0.95 * a), 5.0)
		ci.draw_arc(at, SHIELD_R + 7.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(shield.left, 0.0) / shield.full, 40, Color("fff0a8", 0.9 * a), 3.0)

func draw_glow(light: Callable) -> void:
	for o in pack:
		light.call(o.pos, 62.0, Color(HOT if o.sort == "fire" else BLUE if o.kind == "wolf" else PLAIN, 0.3))
	if not shield.is_empty():
		light.call(world.hero.position, 120.0, Color(_tone(shield.sort, shield.volt), 0.4))
