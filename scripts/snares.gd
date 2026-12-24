class_name Snares
extends RefCounted
## Ловушки на земле и песчаная буря вокруг героя. Мир шагает и рисует их отсюда.

const TRAP := preload("res://art/trap.png")
const TRAP_MAX := 10
const TRAP_SEC := 18.0
const ARM_SEC := 0.35       # столько ловушка раскрывается после броска
const TRAP_R := 72.0
const STUN := 1.3
const PULL_R := 180.0       # откуда затягивают зыбучие пески
const STORM_SEC := 5.5
const TICK := 0.45
const MIRE := 0.65          # во столько раз медленнее враги в песке
const SAND: Array[Color] = [Color("80583a"), Color("c98a2b"), Color("e8c98a"), Color("fff0c8")]
const HOT: Array[Color] = [Color("a32a35"), Color("e0523f"), Color("ffb066"), Color("fff0a8")]
const COLD: Array[Color] = [Color("3f5d7a"), Color("86a9bd"), Color("cfeaff"), Color("ffffff")]

var world: World
var traps: Array[Dictionary] = []
var storm := {}

func _init(w: World) -> void:
	world = w

func clear() -> void:
	traps.clear()
	storm = {}

func step(delta: float) -> void:
	world.cause = "trap"
	_step_traps(delta)
	world.cause = "sand"
	_step_storm(delta)

func _near_fire(pos: Vector2, reach: float) -> bool:
	return world.walls.any(func(w: Dictionary) -> bool: return world.dist_to_wall(w, pos) < reach)

# --- Ловушки ---

## bites: сколько раз ловушка сработает, прежде чем сломается.
func set_trap(pos: Vector2, dmg: float, wide := 1.0, bites := 1) -> void:
	if traps.size() >= TRAP_MAX:
		traps.pop_front()
	traps.append({"pos": world.clamp_pos(pos, 16.0), "t": TRAP_SEC, "arm": ARM_SEC, "dmg": dmg, "r": TRAP_R * wide, "bites": bites, "shut": 0.0})

func _step_traps(delta: float) -> void:
	for i in range(traps.size() - 1, -1, -1):
		var o := traps[i]
		o.t -= delta
		o.arm = maxf(o.arm - delta, 0.0)
		o.shut = maxf(o.shut - delta, 0.0)
		if o.t <= 0.0 or o.bites <= 0 and o.shut <= 0.0:
			traps.remove_at(i)
			continue
		if o.arm > 0.0 or o.bites <= 0:
			continue
		for e in world.enemies:
			if not e.dead and not e.gone and not e.asleep and e.position.distance_to(o.pos) < e.radius + 20.0:
				_snap(o, e)
				break

func _snap(o: Dictionary, victim: Enemy) -> void:
	o.bites -= 1
	o.shut = 0.5
	o.arm = 1.1
	var fire := _near_fire(o.pos, 70.0)
	var ice := not fire and world.fields.near_ice(o.pos, 0.0)
	var r: float = o.r * (1.4 if fire else 1.0)
	var c := Color("ff8a3d") if fire else Color("8fdcff") if ice else Color("f5ecd8")
	world.ring(o.pos, r, c)
	world.burst(o.pos, c, 12)
	Sfx.play("snap")
	if victim.thrown():
		# Враг, которого бросили в ловушку, сам захлопывает её всем весом.
		world.score_combo("BAIT", o.pos, 20)
		world.crack(victim, 1)
		world.hit(victim, o.dmg)
	if fire:
		world.score_combo("FIRETRAP", o.pos, 20)
	elif ice:
		world.score_combo("ICETRAP", o.pos, 20)
		world.fields.add_patch(o.pos, r)
	world.area(o.pos, r, o.dmg, func(e: Enemy) -> void:
		world.crack(e, 1)
		world.daze(e, STUN)
		if fire:
			world.ignite(e)
		elif ice:
			world.chill(e))
	if not storm.is_empty() and o.pos.distance_to(world.hero.position) < storm.r:
		# Зыбучие пески: ловушка тянет к себе всех вокруг.
		world.score_combo("QUICKSAND", o.pos, 25)
		world.ring(o.pos, PULL_R, SAND[1])
		for e in world.enemies:
			var gap := e.position.distance_to(o.pos)
			if not e.dead and not e is Boss and gap < PULL_R + e.radius and gap > 30.0:
				e.launch(e.position.direction_to(o.pos) * minf(gap * 3.4, 560.0))

# --- Песчаная буря ---

## great: чёрная буря, шире обычной и в конце расшвыривает всех.
func raise_storm(dmg: float, r: float, sec: float, great: bool) -> void:
	storm = {"t": sec, "full": sec, "tick": 0.1, "dmg": dmg, "r": r, "great": great, "sort": "", "volt": false, "cracked": false}
	world.ring(world.hero.position, r, SAND[1])

## Стрелы толпы вязнут в песке. Снаряды боссов буря не держит.
func _swallow() -> void:
	for s in world.shots:
		if not s.ours and s.by not in Data.BOSSES and s.pos.distance_to(world.hero.position) < storm.r:
			s.t = 0.0

## Молния рядом бьёт сразу по нескольким врагам в песке.
func lightning(at: Vector2, dmg: float) -> void:
	if storm.is_empty() or storm.volt or at.distance_to(world.hero.position) > storm.r + 60.0:
		return
	storm.volt = true
	world.score_combo("DRYSTORM", world.hero.position, 25)
	var left := 6
	for e in world.enemies:
		if left > 0 and not e.dead and e.position.distance_to(world.hero.position) < storm.r + e.radius:
			left -= 1
			world.bolts.append({"a": e.position + Vector2(0, -320), "b": e.position, "t": 0.22})
			world.hit(e, dmg * 0.8)
			world.daze(e, 0.6)

func _step_storm(delta: float) -> void:
	if storm.is_empty():
		return
	var at := world.hero.position
	storm.t -= delta
	storm.tick -= delta
	_swallow()
	if storm.sort == "":
		if _near_fire(at, storm.r * 0.6):
			storm.sort = "fire"
			storm.dmg *= 1.5
			world.score_combo("GLASS", at, 25)
			# Песок спекается в стекло и разлетается осколками.
			world.ring(at, storm.r, HOT[2])
			world.area(at, storm.r, storm.dmg * 3.0, world.crack.bind(1))
		elif world.fields.near_ice(at, storm.r * 0.4):
			storm.sort = "ice"
			world.score_combo("BURAN", at, 25)
	for e in world.enemies:
		if not e.dead and not e is Boss and e.position.distance_to(at) < storm.r + e.radius:
			e.mire_t = 0.15
	if storm.tick <= 0.0:
		storm.tick = TICK
		world.area(at, storm.r, storm.dmg, func(e: Enemy) -> void:
			if storm.sort == "ice":
				world.chill(e)
			if e is Boss and not storm.cracked:
				storm.cracked = true
				world.crack(e, 1))
	if storm.t <= 0.0:
		var s := storm
		storm = {}
		if s.great:
			world.ring(at, s.r, SAND[2])
			world.shake(7.0)
			Sfx.play("boom", 0.9)
			world.area(at, s.r, s.dmg * 6.0, func(e: Enemy) -> void:
				e.launch(at.direction_to(e.position) * 700.0 * world.mods.push))

# --- Рисунок ---

func _ramp() -> Array[Color]:
	return HOT if storm.sort == "fire" else COLD if storm.sort == "ice" else SAND

func draw_ground(ci: CanvasItem) -> void:
	for o in traps:
		var shut: bool = o.shut > 0.0
		var a: float = clampf(o.t, 0.0, 1.0) * (1.0 if o.arm <= 0.0 or shut else 0.6)
		if not shut and o.arm <= 0.0:
			ci.draw_arc(o.pos, o.r, 0, TAU, 40, Color(0.96, 0.92, 0.85, 0.16 * a), 2.0)
		ci.draw_texture_rect_region(TRAP, Rect2(((o.pos + Vector2(-28, -20)) / 2.0).round() * 2.0, Vector2(56, 36)), Rect2(28 if shut else 0, 0, 28, 18), Color(1, 1, 1, a))
	if not storm.is_empty():
		var a: float = clampf(storm.t * 2.0, 0.0, 1.0)
		var ramp := _ramp()
		ci.draw_circle(world.hero.position, storm.r, Color(ramp[0], 0.26 * a))
		ci.draw_arc(world.hero.position, storm.r, 0, TAU, 56, Color(ramp[1], 0.5 * a), 3.0)

func draw_air(ci: CanvasItem) -> void:
	if storm.is_empty():
		return
	var at := world.hero.position
	var a: float = clampf(storm.t * 2.0, 0.0, 1.0)
	var ramp := _ramp()
	# Середина чище края: героя должно быть видно.
	for i in 14:
		var far: float = storm.r * (0.5 + 0.5 * fposmod(i * 0.37, 1.0))
		var turn: float = world.time * (2.6 - far / storm.r) + i * 2.4
		ci.draw_arc(at, far, turn, turn + 0.7, 12, Color(ramp[i % 3], 0.5 * a), 6.0 if i % 3 else 10.0)
	for i in 70:
		var far: float = storm.r * sqrt(0.12 + 0.88 * fposmod(i * 0.618, 1.0))
		var turn: float = world.time * (3.6 - 1.8 * far / storm.r) + i * 2.4
		var p := at + Vector2.from_angle(turn) * far + Vector2(0, 6.0 * sin(world.time * 5.0 + i))
		var s := 6.0 if i % 5 == 0 else 4.0
		ci.draw_rect(Rect2((p / 2.0).round() * 2.0, Vector2(s, s)), Color(ramp[1 + i % 3], 0.85 * a))

func draw_glow(light: Callable) -> void:
	if not storm.is_empty():
		light.call(world.hero.position, storm.r * 1.2, Color(_ramp()[1], 0.28))
