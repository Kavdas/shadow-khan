class_name Fields
extends RefCounted
## Долгоживущие способности: вихрь, дождь стрел, каменный балбал. Мир шагает и рисует их отсюда.

const IDOL := preload("res://art/idol.png")
const WIND: Array[Color] = [Color("12464f"), Color("1f8a84"), Color("5fd6b8"), Color("f5ecd8")]
const WIND_FIRE: Array[Color] = [Color("a32a35"), Color("e0523f"), Color("f2c14e"), Color("fff0a8")]
const TORNADO_R := 95.0
const RAIN_R := 100.0
const IDOL_R := 24.0

var world: World
var tornadoes: Array[Dictionary] = []
var rains: Array[Dictionary] = []
var idols: Array[Dictionary] = []

func _init(w: World) -> void:
	world = w

func clear() -> void:
	tornadoes.clear()
	rains.clear()
	idols.clear()

func add_tornado(pos: Vector2, dir: Vector2, dmg: float) -> void:
	tornadoes.append({"pos": pos + dir * 40.0, "dir": dir, "t": 2.6, "tick": 0.0, "fire": false, "dmg": dmg, "khan": false})

func add_rain(pos: Vector2, dmg: float) -> void:
	rains.append({"pos": pos, "t": 2.7, "tick": 0.5, "fire": false, "dmg": dmg, "khan": false})

## Каждая способность снимает с хана одно деление покрова, но не чаще раза за применение.
func _crack_once(o: Dictionary, e: Enemy) -> void:
	if e is Boss and not o.khan:
		o.khan = true
		e.crack(1)

func add_idol(pos: Vector2, dmg: float) -> void:
	idols.append({"pos": world.clamp_pos(pos, IDOL_R + 4.0), "t": 9.0, "born": world.time})
	for e in world.enemies:
		if not e.dead and e.position.distance_to(pos) < IDOL_R + e.radius + 35.0:
			world.hit(e, dmg)
			world.crack(e, 1)
			e.launch(pos.direction_to(e.position) * 420.0)

func step(delta: float) -> void:
	_step_tornadoes(delta)
	_step_rains(delta)
	_step_idols(delta)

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
		o.pos = world.clamp_pos(o.pos + o.dir * 185.0 * delta, 20.0)
		if not o.fire and _near_fire(o.pos, 45.0):
			o.fire = true
			world.score_combo("FIRESTORM", o.pos, 25)
		var over: bool = o.t <= 0.0
		for e in world.enemies:
			if e.dead or e.position.distance_to(o.pos) > TORNADO_R + e.radius:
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
		if not o.fire and _near_fire(o.pos, RAIN_R):
			o.fire = true
			world.score_combo("FIRERAIN", o.pos, 20)
		if o.tick > 0.0:
			continue
		o.tick = 0.3
		for e in world.enemies:
			if not e.dead and e.position.distance_to(o.pos) < RAIN_R + e.radius * 0.5:
				world.hit(e, o.dmg)
				_crack_once(o, e)
				if o.fire:
					world.ignite(e)

func _step_idols(delta: float) -> void:
	for i in range(idols.size() - 1, -1, -1):
		var o := idols[i]
		o.t -= delta
		if o.t <= 0.0:
			world.burst(o.pos, Color("8a8ca3"), 14)
			idols.remove_at(i)
			continue
		for e in world.enemies:
			var gap := IDOL_R + e.radius
			if e.dead or e.hooked or e is Boss and e.shield > 0 or e.position.distance_to(o.pos) >= gap:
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
	for o in rains:
		var c := Color("e0523f") if o.fire else Color("8f8748")
		ci.draw_circle(o.pos, RAIN_R, Color(c, 0.16))
		for i in 20:
			var a := i * TAU / 20.0 + world.time * 0.4
			ci.draw_arc(o.pos, RAIN_R, a, a + 0.2, 4, Color(c, 0.9), 4.0)
	for o in idols:
		var rise := 60.0 * (1.0 - clampf((world.time - o.born) * 6.0, 0.0, 1.0))
		var a: float = clampf(o.t, 0.0, 1.0)
		ci.draw_circle(o.pos + Vector2(0, 14), 32, Color(0, 0, 0, 0.35 * a))
		ci.draw_texture_rect(IDOL, Rect2(((o.pos + Vector2(-32, -66 - rise)) / 2.0).round() * 2.0, Vector2(64, 88)), false, Color(1, 1, 1, a))

func draw_air(ci: CanvasItem) -> void:
	for o in tornadoes:
		var ramp := WIND_FIRE if o.fire else WIND
		for k in 12:
			var h := k / 11.0
			var sway := sin(world.time * 6.0 + k * 0.55) * 8.0 * h
			ci.draw_set_transform(((o.pos + Vector2(sway, 14 - h * 104.0)) / 2.0).round() * 2.0, 0.0, Vector2(1.0, 0.36))
			var r := lerpf(10.0, 54.0, h * h * 0.5 + h * 0.5)
			ci.draw_circle(Vector2.ZERO, r, Color(ramp[0], 0.28))
			for j in 3:
				var a := world.time * 13.0 + k * 1.1 + j * 2.1
				ci.draw_arc(Vector2.ZERO, r, a, a + 1.5, 10, ramp[1 + (j + k) % 3], 5.0)
		ci.draw_set_transform(Vector2.ZERO)
	for o in rains:
		for k in 12:
			var f := fposmod(world.time * 2.6 + k * 0.37, 1.0)
			var at: Vector2 = o.pos + Vector2.from_angle(k * 2.4) * RAIN_R * sqrt((k + 0.5) / 12.0)
			var dir := Vector2(60, 190).normalized()
			world.draw_arrow(ci, at - dir * 200.0 * (1.0 - f), dir, Color(1, 0.75, 0.45) if o.fire else Color.WHITE)

func draw_glow(light: Callable) -> void:
	for o in tornadoes:
		if o.fire:
			light.call(o.pos + Vector2(0, -30), 150.0, Color(1, 0.45, 0.12, 0.5))
	for o in rains:
		if o.fire:
			light.call(o.pos, 140.0, Color(1, 0.45, 0.12, 0.35))
