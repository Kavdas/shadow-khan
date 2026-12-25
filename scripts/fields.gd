class_name Fields
extends RefCounted
## Долгоживущие способности: вихрь, дождь стрел, каменный балбал. Мир шагает и рисует их отсюда.

const IDOL := preload("res://art/idol.png")
const WIND: Array[Color] = [Color("12464f"), Color("1f8a84"), Color("5fd6b8"), Color("f5ecd8")]
const WIND_FIRE: Array[Color] = [Color("a32a35"), Color("e0523f"), Color("f2c14e"), Color("fff0a8")]
const WIND_ICE: Array[Color] = [Color("1f4f8a"), Color("4f9be0"), Color("bfe6ff"), Color("ffffff")]
const TORNADO_R := 95.0
const RAIN_R := 100.0
const IDOL_R := 24.0

var world: World
var tornadoes: Array[Dictionary] = []
var rains: Array[Dictionary] = []
var idols: Array[Dictionary] = []
var blizzards: Array[Dictionary] = []
var patches: Array[Dictionary] = []   # наледь: через неё всё становится ледяным

func _init(w: World) -> void:
	world = w

func clear() -> void:
	tornadoes.clear()
	rains.clear()
	idols.clear()
	blizzards.clear()
	patches.clear()

## great: супер-версия, огромный горящий смерч, который сам идёт за врагами.
func add_tornado(pos: Vector2, dir: Vector2, dmg: float, long := 1.0, great := false, wide := 1.0) -> void:
	# Чёрный смерч у того, кто владеет холодом, ледяной.
	var cold := great and "frost" in world.hero.slots
	tornadoes.append({"pos": pos + dir * 40.0, "dir": dir, "t": 2.6 * long * (1.4 if great else 1.0), "tick": 0.0, "fire": great and not cold, "ice": cold, "volt": false, "gust": false, "k": (1.35 if great else 1.0) * wide, "seek": great, "dmg": dmg, "khan": false})

func add_rain(pos: Vector2, dmg: float, wide := 1.0, long := 1.0, burning := false) -> void:
	rains.append({"pos": pos, "t": 2.7 * long, "r": RAIN_R * wide, "tick": 0.5, "fire": burning, "ice": false, "volley": false, "dmg": dmg, "khan": false})

## Каждая способность снимает с хана одно деление покрова, но не чаще раза за применение.
func _crack_once(o: Dictionary, e: Enemy) -> void:
	if e is Boss and not o.khan:
		o.khan = true
		e.strain(1)

func add_patch(pos: Vector2, r: float) -> void:
	patches.append({"pos": pos, "r": r, "t": 3.5})

func near_ice(pos: Vector2, reach: float) -> bool:
	for o in patches:
		if o.pos.distance_to(pos) < o.r + reach:
			return true
	for o in blizzards:
		if o.pos.distance_to(pos) < o.r + reach:
			return true
	return false

## Молния заряжает вихри и звенит в балбалах.
func lightning(pos: Vector2, dmg: float) -> void:
	for o in tornadoes:
		if not o.volt and o.pos.distance_to(pos) < TORNADO_R * o.k + 60.0:
			o.volt = true
			world.score_combo("THUNDER", o.pos, 25)
	for o in idols:
		if o.rung <= 0.0 and o.pos.distance_to(pos) < 190.0:
			o.rung = 1.5
			world.score_combo("ROD", o.pos, 20)
			world.bolts.append({"a": pos, "b": o.pos + Vector2(0, -40), "t": 0.22})
			world.ring(o.pos, 140.0, Color("c9a2ff"))
			world.area(o.pos, 140.0, dmg, world.daze.bind(0.8))

## Удар ветра раздувает вихрь и гонит его дальше.
func gust(dir: Vector2, reach: float, half: float) -> void:
	for o in tornadoes:
		var to: Vector2 = o.pos - world.hero.position
		if o.gust or to.length() > reach + 60.0 or absf(dir.angle_to(to)) > half + 0.3:
			continue
		o.gust = true
		o.k *= 1.3
		o.t += 1.2
		o.dir = dir
		world.score_combo("GUST", o.pos, 20)

## Балбалы повторяют удар бубна вокруг себя.
func resound(reach: float, dmg: float) -> void:
	for o in idols:
		if o.rung > 0.0 or o.pos.distance_to(world.hero.position) > reach + 60.0:
			continue
		o.rung = 1.5
		world.score_combo("RESOUND", o.pos, 20)
		world.ring(o.pos, 130.0, Color("e58a5a"))
		world.area(o.pos, 130.0, dmg * 0.7, world.daze.bind(0.8))

## Ледяная буря супер-мороза: стоит на месте, морозит и ранит.
func add_blizzard(pos: Vector2, r: float, dmg: float) -> void:
	blizzards.append({"pos": pos, "r": r, "t": 5.0, "tick": 0.5, "dmg": dmg})

## drums: круг предков, каждый балбал бьёт по земле вокруг себя.
func add_idol(pos: Vector2, dmg: float, long := 1.0, drums := false) -> void:
	idols.append({"pos": world.clamp_pos(pos, IDOL_R + 4.0), "t": 9.0 * long, "born": world.time, "tick": 1.0, "rung": 0.0, "dmg": dmg * 0.4 if drums else 0.0})
	for e in world.enemies:
		if not e.dead and e.position.distance_to(pos) < IDOL_R + e.radius + 35.0:
			world.hit(e, dmg)
			world.crack(e, 1)
			e.launch(pos.direction_to(e.position) * 420.0)

func step(delta: float) -> void:
	world.cause = "tornado"
	_step_tornadoes(delta)
	world.cause = "rain"
	_step_rains(delta)
	world.cause = "idol"
	_step_idols(delta)
	world.cause = "frost"
	for i in range(blizzards.size() - 1, -1, -1):
		var o := blizzards[i]
		o.t -= delta
		o.tick -= delta
		if o.t <= 0.0:
			blizzards.remove_at(i)
		elif o.tick <= 0.0:
			o.tick = 0.6
			world.area(o.pos, o.r, o.dmg, world.chill)
	for i in range(patches.size() - 1, -1, -1):
		patches[i].t -= delta
		if patches[i].t <= 0.0:
			patches.remove_at(i)
	if patches.is_empty() and blizzards.is_empty():
		return
	for e in world.enemies:
		if not e.dead and e.thrown() and e.chill_t <= 0.0 and near_ice(e.position, 0.0):
			if e.burn_t <= 0.0:
				world.score_combo("ICEHOOK", e.position, 15)
				world.crack(e, 1)
			world.chill(e)

func _near_fire(pos: Vector2, reach: float) -> bool:
	for w in world.walls:
		if world.dist_to_wall(w, pos) < reach:
			return true
	return false

func _step_tornadoes(delta: float) -> void:
	for i in range(tornadoes.size() - 1, -1, -1):
		var o := tornadoes[i]
		o.t -= delta
		o.tick -= delta
		if o.seek:
			var prey := world.nearest_enemy(o.pos + o.dir * 90.0, 420.0)
			if prey:
				o.dir = o.dir.slerp(o.pos.direction_to(prey.position), minf(delta * 3.0, 1.0)).normalized()
		o.pos = world.clamp_pos(o.pos + o.dir * 185.0 * delta, 20.0)
		if not o.fire and not o.ice:
			if _near_fire(o.pos, 45.0):
				o.fire = true
				world.score_combo("FIRESTORM", o.pos, 25)
			elif near_ice(o.pos, 30.0):
				o.ice = true
				world.score_combo("ICESTORM", o.pos, 25)
		var over: bool = o.t <= 0.0
		var at: Vector2 = o.pos
		var wide: float = TORNADO_R * o.k
		for e in world.enemies:
			if e.position.distance_to(at) > wide + e.radius or e.dead:
				continue
			var heavy: bool = e is Boss and e.shield > 0
			if over:
				# Вихрь распадается и разбрасывает всех: начинаются столкновения.
				var out: Vector2 = o.pos.direction_to(e.position)
				e.launch((out if out != Vector2.ZERO else o.dir) * 620.0)
				continue
			if not heavy and not e.hooked:
				e.stun_t = maxf(e.stun_t, 0.1)
				e.position = world.clamp_pos(e.position.move_toward(o.pos, 270.0 * delta) + o.dir * 120.0 * delta, e.radius)
			if o.tick <= 0.0:
				world.hit(e, o.dmg)
				_crack_once(o, e)
			if o.fire:
				world.ignite(e)
			elif o.ice:
				world.chill(e)
		if o.volt and o.tick <= 0.0:
			# Грозовой вихрь бьёт молнией тех, до кого не дотянулся.
			var hits := {}
			for n in 2:
				var e := world.nearest_enemy(o.pos, 280.0, hits)
				if e:
					hits[e] = true
					world.bolts.append({"a": o.pos + Vector2(0, -80), "b": e.position, "t": 0.22})
					world.hit(e, o.dmg * 1.5)
		if o.tick <= 0.0:
			o.tick = 0.45
		if over:
			tornadoes.remove_at(i)

func _step_rains(delta: float) -> void:
	for i in range(rains.size() - 1, -1, -1):
		var o := rains[i]
		o.t -= delta
		o.tick -= delta
		if o.t <= 0.0:
			rains.remove_at(i)
			continue
		if not o.fire and not o.ice:
			if _near_fire(o.pos, o.r):
				o.fire = true
				world.score_combo("FIRERAIN", o.pos, 20)
			elif near_ice(o.pos, o.r * 0.6):
				o.ice = true
				world.score_combo("HAIL", o.pos, 20)
		if o.tick > 0.0:
			continue
		o.tick = 0.3
		var prey: Enemy = null
		for e in world.enemies:
			if not e.dead and e.position.distance_to(o.pos) < o.r + e.radius * 0.5:
				world.hit(e, o.dmg)
				_crack_once(o, e)
				if o.fire:
					world.ignite(e)
				elif o.ice:
					world.chill(e)
				if e.mark_t > 0.0:
					prey = e
		if prey:
			# Стрелы ложатся вокруг помеченного кучнее.
			if not o.volley:
				o.volley = true
				world.score_combo("VOLLEY", prey.position, 20)
			world.ring(prey.position, 80.0, Color("ff6b6b"))
			world.area(prey.position, 80.0, o.dmg)

func _step_idols(delta: float) -> void:
	for i in range(idols.size() - 1, -1, -1):
		var o := idols[i]
		o.t -= delta
		if o.t <= 0.0:
			world.burst(o.pos, Color("8a8ca3"), 14)
			idols.remove_at(i)
			continue
		o.tick -= delta
		o.rung = maxf(o.rung - delta, 0.0)
		if o.dmg > 0.0 and o.tick <= 0.0:
			o.tick = 1.3
			world.ring(o.pos, 115.0, Color("a9abc4"))
			world.area(o.pos, 115.0, o.dmg)
		var at: Vector2 = o.pos
		for e in world.enemies:
			var gap := IDOL_R + e.radius
			if e.position.distance_to(at) >= gap or e.dead or e.hooked or e is Boss and e.shield > 0:
				continue
			var slam := e.push_vel.length() > 200.0
			var out: Vector2 = o.pos.direction_to(e.position)
			if out == Vector2.ZERO:
				out = Vector2.RIGHT
			# Чуть вбок, чтобы преследователи обтекали камень, а не застревали.
			e.position = world.clamp_pos(o.pos + out.rotated(0.04) * gap, e.radius)
			if slam:
				world.border_slam(e)
			elif e.act == "charge":
				e.act = ""
				e.stun_t = 1.4
				world.shake(5.0)
		for s in world.shots:
			if not s.ours and s.pos.distance_to(o.pos) < IDOL_R + 6.0:
				s.t = 0.0

func draw_ground(ci: CanvasItem) -> void:
	for o in patches:
		var a: float = clampf(o.t, 0.0, 1.0)
		ci.draw_circle(o.pos, o.r, Color(0.45, 0.75, 1.0, 0.16 * a))
		for i in 14:
			var at: Vector2 = (o.pos + Vector2.from_angle(i * 2.4) * o.r * sqrt((i + 0.5) / 14.0)) / 2.0
			at = at.round() * 2.0
			ci.draw_rect(Rect2(at, Vector2(14, 2)), Color(0.8, 0.95, 1.0, 0.5 * a))
			ci.draw_rect(Rect2(at + Vector2(4, 4), Vector2(6, 2)), Color(0.8, 0.95, 1.0, 0.35 * a))
	for o in blizzards:
		var a: float = clampf(o.t, 0.0, 1.0)
		ci.draw_circle(o.pos, o.r, Color(0.35, 0.65, 1.0, 0.2 * a))
		for i in 28:
			var turn := i * TAU / 28.0 - world.time * 0.7
			ci.draw_arc(o.pos, o.r, turn, turn + 0.12, 3, Color(0.75, 0.92, 1.0, a), 4.0)
		for i in 40:
			var f := fposmod(world.time * 0.55 + i * 0.137, 1.0)
			var at: Vector2 = o.pos + Vector2.from_angle(i * 2.4 + world.time * 1.6) * o.r * f
			ci.draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(4, 4)), Color(0.85, 0.96, 1.0, a * (1.0 - f * 0.5)))
	for o in rains:
		var c := Color("e0523f") if o.fire else Color("4f9be0") if o.ice else Color("8f8748")
		ci.draw_circle(o.pos, o.r, Color(c, 0.16))
		for i in 20:
			var a := i * TAU / 20.0 + world.time * 0.4
			ci.draw_arc(o.pos, o.r, a, a + 0.2, 4, Color(c, 0.9), 4.0)
	for o in idols:
		var rise := 60.0 * (1.0 - clampf((world.time - o.born) * 6.0, 0.0, 1.0))
		var a: float = clampf(o.t, 0.0, 1.0)
		ci.draw_circle(o.pos + Vector2(0, 14), 32, Color(0, 0, 0, 0.35 * a))
		ci.draw_texture_rect(IDOL, Rect2(((o.pos + Vector2(-32, -66 - rise)) / 2.0).round() * 2.0, Vector2(64, 88)), false, Color(1, 1, 1, a))

func draw_air(ci: CanvasItem) -> void:
	for o in tornadoes:
		var ramp := WIND_FIRE if o.fire else WIND_ICE if o.ice else WIND
		if o.volt:
			for i in 2:
				var a := randf() * TAU
				var from: Vector2 = o.pos + Vector2(cos(a) * 50.0, -30.0 - randf() * 70.0) * o.k
				ci.draw_polyline(PackedVector2Array([from, from + Vector2(randf_range(-20, 20), 14), from + Vector2(randf_range(-26, 26), 30)]), Color("d9c2ff"), 4.0)
		for k in 12:
			var h := k / 11.0
			var sway := sin(world.time * 6.0 + k * 0.55) * 8.0 * h
			ci.draw_set_transform(((o.pos + Vector2(sway, 14 - h * 104.0) * o.k) / 2.0).round() * 2.0, 0.0, Vector2(1.0, 0.36) * o.k)
			var r := lerpf(10.0, 54.0, h * h * 0.5 + h * 0.5)
			ci.draw_circle(Vector2.ZERO, r, Color(ramp[0], 0.28))
			for j in 3:
				var a := world.time * 13.0 + k * 1.1 + j * 2.1
				ci.draw_arc(Vector2.ZERO, r, a, a + 1.5, 10, ramp[1 + (j + k) % 3], 5.0)
		ci.draw_set_transform(Vector2.ZERO)
	for o in rains:
		var many := int(12.0 * pow(o.r / RAIN_R, 1.6))
		for k in many:
			var f := fposmod(world.time * 2.6 + k * 0.37, 1.0)
			var at: Vector2 = o.pos + Vector2.from_angle(k * 2.4) * o.r * sqrt((k + 0.5) / many)
			var dir := Vector2(60, 190).normalized()
			world.draw_arrow(ci, at - dir * 200.0 * (1.0 - f), dir, Color(1, 0.75, 0.45) if o.fire else Color(0.6, 0.9, 1.5) if o.ice else Color.WHITE)

func draw_glow(light: Callable) -> void:
	for o in tornadoes:
		if o.fire:
			light.call(o.pos + Vector2(0, -30), 150.0 * o.k, Color(1, 0.45, 0.12, 0.5))
		elif o.ice or o.volt:
			light.call(o.pos + Vector2(0, -30), 150.0 * o.k, Color(0.4, 0.6, 1, 0.45) if o.ice else Color(0.65, 0.45, 1, 0.45))
	for o in rains:
		if o.fire:
			light.call(o.pos, o.r * 1.4, Color(1, 0.45, 0.12, 0.35))
	for o in blizzards:
		light.call(o.pos, o.r * 1.3, Color(0.3, 0.6, 1, 0.3 * clampf(o.t, 0.0, 1.0)))
