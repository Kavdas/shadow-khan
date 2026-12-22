class_name World
extends Node2D
## Арена и все правила боя. Логика идёт только через step(), поэтому её можно тестировать без окна.

signal wave_cleared(wave: int)
signal hero_died
signal combo(id: String)

const ARENA := Rect2(50, 78, 1180, 520)
const WAVE_HEAL := 40.0
const FIRE := preload("res://art/fire.png")
const FIRE_SMALL := preload("res://art/fire_small.png")
const ARROW := preload("res://art/arrow.png")
const HOOK := preload("res://art/hookhead.png")

var hero: Hero
var enemies: Array[Enemy] = []
var boss: Boss = null
var pools: Array[Dictionary] = []   # тёмные лужи хана
var pool_tick := 0.0
var dark := 0.0
var dark_to := 0.0
var shots: Array[Dictionary] = []
var walls: Array[Dictionary] = []
var hooks: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var texts: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var queue: Array[String] = []
var spawn_t := 0.0
var wave := 0
var wave_t := 0.0
var running := false
var score := 0
var combos := 0
var shake_amt := 0.0
var hitstop := 0.0
var ended := false
## Тесты удаляют погибших сразу: так любая забытая ссылка на врага даёт ошибку, а не проскакивает.
var strict_free := false
var fx := Node2D.new()
var glow := Node2D.new()
var light_tex := Floor.radial(Color.WHITE, Color(1, 1, 1, 0))
var time := 0.0
var mods := {"dmg": 1.0, "cd": 1.0, "speed": 1.0, "hook": 1.0, "burn": 1.0, "wall": 1.0, "push": 1.0, "heal": 0.0,
	"atk": 1.0, "aim": 0.0, "armor": 1.0, "wall_len": 1.0, "slam": 1.0, "frost": 0.0, "leech": 0.0,
	"pierce": 0, "twin": 0, "steam": 1.0, "echo": 0.0, "catalyst": 0.0, "revive": 0}
## Взятые награды: id -> сколько раз.
var owned := {}
var fields := Fields.new(self)

func _ready() -> void:
	y_sort_enabled = true
	add_child(Floor.new())
	hero = Hero.new()
	hero.setup(self, ARENA.get_center())
	add_child(hero)
	fx.z_index = 10
	fx.draw.connect(_draw_fx)
	add_child(fx)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	glow.z_index = 5
	glow.draw.connect(_draw_glow)
	add_child(glow)

func _physics_process(delta: float) -> void:
	step_fx(delta)
	if hitstop > 0.0:
		hitstop -= delta
	elif running:
		step(delta)
	queue_redraw()
	fx.queue_redraw()
	glow.queue_redraw()

# --- Ход забега ---

func start_wave(n: int) -> void:
	wave = n
	queue.clear()
	pools.clear()
	fields.clear()
	if n == Data.BOSS_WAVE:
		_enter_boss()
		return
	var crowd: Dictionary = Data.WAVES[n - 1]
	for kind: String in crowd:
		for i: int in crowd[kind]:
			queue.append(kind)
	queue.shuffle()
	spawn_t = 0.6
	wave_t = 0.0
	running = true

func _enter_boss() -> void:
	var c := ARENA.get_center()
	hero.position = c + Vector2(0, 170)
	hero.stop()
	boss = spawn("khan", c + Vector2(0, -120)) as Boss
	ring(boss.position, 200.0, Color("7d5bd0"))
	text(c + Vector2(0, -20), tr("BOSS"), Color("c9b8ff"), 46, 1.8)
	Sfx.play("boom")
	running = true

## Вторая половина боя: факелы гаснут.
func darken() -> void:
	dark_to = 1.0
	text(ARENA.get_center(), tr("DARK"), Color("c9b8ff"), 38, 1.6)
	shake(10.0)
	Sfx.play("lose")

func crack(e: Enemy, n: int) -> void:
	if e is Boss:
		e.crack(n)

func _step_pools(delta: float) -> void:
	pool_tick -= delta
	for i in range(pools.size() - 1, -1, -1):
		var p := pools[i]
		p.t -= delta
		if p.t <= 0.0:
			pools.remove_at(i)
		elif pool_tick <= 0.0 and hero.position.distance_to(p.pos) < p.r:
			hurt_hero(5.0)
			pool_tick = 0.5

func step(delta: float) -> void:
	wave_t += delta
	_step_spawns(delta)
	_step_pools(delta)
	hero.step(delta)
	_step_walls(delta)
	_step_hooks(delta)
	fields.step(delta)
	for e in enemies.duplicate():
		e.step(delta)
	_step_collisions()
	_step_shots(delta)
	_step_powder()
	var khan_fell := boss != null and boss.dead
	_reap()
	if khan_fell:
		for e in enemies:
			e.dead = true
		_reap()
		boss = null
		pools.clear()
		dark_to = 0.0
	if hero.dead and not ended:
		ended = true
		running = false
		hero_died.emit()
	elif not ended and queue.is_empty() and enemies.is_empty():
		running = false
		shots.clear()
		hooks.clear()
		wave_cleared.emit(wave)

func spawn(kind: String, pos: Vector2) -> Enemy:
	var e: Enemy = Boss.new() if kind == "khan" else Enemy.new()
	e.setup(self, kind, pos, 1.0 if kind == "khan" else 1.0 + 0.07 * maxi(wave - 1, 0))
	enemies.append(e)
	add_child(e)
	return e

func _step_spawns(delta: float) -> void:
	if queue.is_empty():
		return
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	spawn_t = 0.75
	var pos := Vector2.ZERO
	for i in 12:
		pos = Vector2(randf_range(ARENA.position.x, ARENA.end.x), [ARENA.position.y, ARENA.end.y][randi() % 2])
		if randf() < 0.4:
			pos = Vector2([ARENA.position.x, ARENA.end.x][randi() % 2], randf_range(ARENA.position.y, ARENA.end.y))
		if pos.distance_to(hero.position) > 260.0:
			break
	pos = clamp_pos(pos, 30.0)
	spawn(queue.pop_back(), pos)
	ring(pos, 40.0, Color("7d5bd0"))

## Никто не должен помнить погибшего врага: его объект сейчас удалят.
func _forget(e: Enemy) -> void:
	hero.dash_hits.erase(e)
	hooks = hooks.filter(func(h: Dictionary) -> bool: return h.e != e)
	for s in shots:
		s.seen.erase(e)
	for other in enemies:
		other.impacted.erase(e)

func _reap() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.dead:
			score += int(Data.ENEMIES[e.kind].score)
			hero.hp = minf(hero.max_hp, hero.hp + mods.leech)
			if e.mark_t > 0.0:
				_hunt(e)
			burst(e.position, e.color, 16)
			Sfx.play("die")
			if hero.target == e:
				hero.stop()
			enemies.remove_at(i)
			_forget(e)
			if strict_free:
				e.free()
			else:
				e.queue_free()

# --- Помощники ---

func clamp_pos(p: Vector2, r: float) -> Vector2:
	return p.clamp(ARENA.position + Vector2(r, r), ARENA.end - Vector2(r, r))

## Перед ханом герой лечится полностью.
func heal_after(n: int) -> float:
	return hero.max_hp if n == Data.BOSS_WAVE - 1 else minf(hero.max_hp, hero.hp + WAVE_HEAL)

func burn_dps() -> float:
	return 8.0 * mods.burn

func nearest_enemy(p: Vector2, reach: float, skip := {}) -> Enemy:
	var best: Enemy = null
	var best_d := reach
	for e in enemies:
		var d := e.position.distance_to(p)
		if not e.dead and d < best_d and not skip.has(e):
			best = e
			best_d = d
	return best

func hit(e: Enemy, amount: float) -> void:
	var before := e.hp
	if e.mark_t > 0.0:
		amount *= 1.5
	if e.chill_t > 0.0:
		amount *= 1.0 + mods.frost
	e.damage(amount)
	text(e.position + Vector2(randf_range(-10, 10), -e.radius - 18), str(roundi(before - e.hp)), Color("fff1d0"), 16)

func hurt_hero(amount: float) -> void:
	if hero.dead or hero.dash_t > 0.0:
		return
	amount *= mods.armor
	hero.damage(amount)
	if hero.dead and mods.revive > 0:
		_revive()
	shake(7.0)
	Sfx.play("hurt")
	text(hero.position + Vector2(0, -40), "-%d" % roundi(amount), Color("ff6b6b"), 20)

## Один раз за забег: половина здоровья и круг пустоты вокруг.
func _revive() -> void:
	mods.revive -= 1
	hero.dead = false
	hero.hp = hero.max_hp * 0.5
	text(hero.position + Vector2(0, -80), tr("REVIVED"), Color("ffb347"), 28, 1.8)
	ring(hero.position, 260.0, Color("ffb347"))
	Sfx.play("win")
	for e in enemies:
		if not e.dead and e.position.distance_to(hero.position) < 260.0:
			e.launch(hero.position.direction_to(e.position) * 800.0)
	# Только помечаем: метод вызывается и во время обхода списка стрел.
	for s in shots:
		if not s.ours:
			s.t = 0.0

## Помеченный враг взрывается, делится огнём или льдом и передаёт метку.
func _hunt(src: Enemy) -> void:
	score_combo("HUNT", src.position, 15)
	ring(src.position, 115.0, Color("ff6b6b"))
	Sfx.play("boom")
	var next: Enemy = null
	for e in enemies:
		if e == src or e.dead or e.position.distance_to(src.position) > 115.0 + e.radius:
			continue
		hit(e, 26.0 * mods.dmg)
		if src.burn_t > 0.0:
			ignite(e)
		elif src.chill_t > 0.0:
			chill(e)
	next = nearest_enemy(src.position, 420.0, {src: true})
	if next:
		next.mark_t = 4.5
		bolts.append({"a": src.position, "b": next.position, "t": 0.22})

func score_combo(id: String, pos: Vector2, points: int) -> void:
	combos += 1
	score += points
	hero.hp = minf(hero.max_hp, hero.hp + mods.heal)
	for i in 4:
		hero.cds[i] = maxf(hero.cds[i] - mods.catalyst, 0.0)
	# Одновременные надписи складываются столбиком.
	var stack := texts.filter(func(t: Dictionary) -> bool: return t.size == 22 and t.t > 0.5).size()
	text(pos + Vector2(0, -46 - 25 * (stack % 4)), tr("C_" + id), Color("ffc94d"), 22, 1.0)
	hitstop = 0.045
	shake(5.0)
	Sfx.play("combo", 1.0 + 0.05 * (combos % 6))
	combo.emit(id)

# --- Реакции статусов ---

func ignite(e: Enemy) -> void:
	if e.kind == "imp":
		# Порох вспыхивает, даже если сам удар уже убил шайтана.
		e.primed = true
		return
	if e.dead:
		return
	if e.chill_t > 0.0:
		steam(e)
		return
	if e.burn_t <= 0.0 and e.thrown():
		score_combo("FIREHOOK", e.position, 15)
	if e.burn_t <= 0.0:
		crack(e, 1)
	e.burn_t = 4.0

func chill(e: Enemy) -> void:
	if e.dead:
		return
	if e.burn_t > 0.0:
		steam(e)
		return
	e.chill_t = 4.0

func steam(src: Enemy) -> void:
	src.burn_t = 0.0
	src.chill_t = 0.0
	score_combo("STEAM", src.position, 30)
	var reach: float = 130.0 * mods.steam
	ring(src.position, reach, Color("e6f6ff"))
	burst(src.position, Color("e6f6ff"), 22)
	Sfx.play("boom")
	for e in enemies:
		if not e.dead and e.position.distance_to(src.position) < reach + e.radius:
			hit(e, 34.0 * mods.dmg * mods.steam)
			crack(e, 2)
			if e != src:
				e.launch(src.position.direction_to(e.position) * 420.0)

func border_slam(e: Enemy) -> void:
	e.push_vel = Vector2.ZERO
	e.stun_t = 0.7
	hit(e, 16.0 * mods.dmg * mods.slam)
	burst(e.position, Color("d9b58a"), 10)
	score_combo("BORDER", e.position, 10)

func impact(a: Enemy, b: Enemy) -> void:
	a.impacted[b] = true
	b.impacted[a] = true
	var dmg: float = 20.0 * mods.dmg * mods.slam
	var id := "IMPACT"
	if a.chill_t > 0.0 or b.chill_t > 0.0:
		dmg *= 1.8
		id = "SHATTER"
	var spread := (a.burn_t > 0.0) != (b.burn_t > 0.0)
	hit(a, dmg)
	hit(b, dmg)
	crack(a, 2)
	crack(b, 2)
	Sfx.play("hit")
	burst((a.position + b.position) / 2.0, Color("fff1d0"), 8)
	if not b.hooked:
		b.cancel()
		b.shove(a.position.direction_to(b.position) * 260.0)
		b.stun_t = maxf(b.stun_t, 0.4)
	a.push_vel *= 0.6
	score_combo("SPREAD" if spread and id == "IMPACT" else id, b.position, 12)
	for e: Enemy in [a, b]:
		if e.kind == "imp":
			e.primed = true
	if spread:
		ignite(b if a.burn_t > 0.0 else a)

## Взрыв шайтана. Вызванный игроком бьёт только врагов, свой собственный ещё и героя.
func blast(src: Enemy, by_hero: bool) -> void:
	if src.blown:
		return
	src.blown = true
	src.dead = true
	ring(src.position, Enemy.BLAST_R * 1.2, Color("f2c14e"))
	burst(src.position, Color("e0523f"), 26)
	burst(src.position, Color("fff0a8"), 10)
	shake(6.0)
	Sfx.play("boom")
	if by_hero:
		score_combo("POWDER", src.position, 20)
	elif hero.position.distance_to(src.position) < Enemy.BLAST_R + hero.radius * 0.5:
		hurt_hero(15.0)
	for e in enemies:
		if e == src or e.dead or e.position.distance_to(src.position) > Enemy.BLAST_R + e.radius:
			continue
		hit(e, 34.0 * (mods.dmg if by_hero else 1.0))
		if by_hero:
			crack(e, 2)
			ignite(e)
			e.launch(src.position.direction_to(e.position) * 420.0)

## Подожжённые шайтаны взрываются по цепочке, пока есть кому.
func _step_powder() -> void:
	var again := true
	while again:
		again = false
		for e in enemies:
			if e.primed and not e.blown:
				blast(e, true)
				again = true

## Бубен шамана лечит раненых рядом. Возвращает false, если лечить некого.
func heal_pack(src: Enemy) -> bool:
	var any := false
	for e in enemies:
		if e.dead or e is Boss or e.hp >= e.max_hp or e.position.distance_to(src.position) > Enemy.HEAL_R:
			continue
		any = true
		e.hp = minf(e.max_hp, e.hp + 20.0)
		text(e.position + Vector2(0, -e.radius - 18), "+20", Color("9fd86b"), 16)
	if any:
		ring(src.position, Enemy.HEAL_R, Color("8fbf5a"))
		Sfx.play("drum", 1.5)
	return any

func trample(brute: Enemy) -> void:
	for e in enemies:
		if e != brute and not e.dead and not brute.impacted.has(e) and e.position.distance_to(brute.position) < e.radius + brute.radius:
			brute.impacted[e] = true
			hit(e, 18.0)
			e.launch(brute.aim.rotated(randf_range(-0.7, 0.7)) * 480.0)

# --- Способности ---

func cast_ability(id: String, dir: Vector2, at: Vector2) -> bool:
	var a: Dictionary = Data.ABILITIES[id]
	var reach: float = a.range
	var dmg: float = a.dmg * mods.dmg
	var point := clamp_pos(hero.position + (at - hero.position).limit_length(reach), 0.0)
	match id:
		"hook":
			hooks.append({"pos": hero.position, "dir": dir, "left": reach * mods.hook, "back": false, "e": null, "dmg": dmg})
		"wall":
			var o: Vector2 = dir.orthogonal() * 105.0 * mods.wall_len
			walls.append({"a": point - o, "b": point + o, "t": 5.0 * mods.wall})
		"push":
			for e in enemies:
				var to := e.position - hero.position
				if not e.dead and to.length() < reach + e.radius and (absf(dir.angle_to(to)) < 0.75 or to.length() < 50.0):
					e.launch(to.normalized().lerp(dir, 0.35).normalized() * 900.0 * mods.push)
					hit(e, dmg)
			for i in 26:
				particle(hero.position + dir * 20, dir.rotated(randf_range(-0.75, 0.75)) * randf_range(300, 750), Color("9be8d8"), 0.35)
			shake(4.0)
		"frost":
			ring(point, 115.0, Color("7cc7ff"))
			burst(point, Color("bfe6ff"), 26)
			for e in enemies.duplicate():
				if not e.dead and e.position.distance_to(point) < 115.0 + e.radius:
					hit(e, dmg)
					chill(e)
		"chain":
			var e := nearest_enemy(at, 170.0)
			if e == null or e.position.distance_to(hero.position) > reach + e.radius:
				return false
			_chain(e, dmg)
		"dash":
			hero.start_dash(dir)
		"tornado":
			fields.add_tornado(hero.position, dir, dmg)
		"rain":
			fields.add_rain(point, dmg)
		"idol":
			fields.add_idol(point, dmg)
			burst(point, Color("8a8ca3"), 14)
			shake(4.0)
		"drum":
			_drum(reach, dmg)
		"swap":
			var e := nearest_enemy(at, 170.0)
			if e == null or e.position.distance_to(hero.position) > reach + e.radius:
				return false
			if e is Boss and e.shield > 0:
				# Хана под покровом не сдвинуть, но духи рвут покров.
				hit(e, dmg)
				crack(e, 1)
				bolts.append({"a": hero.position, "b": e.position, "t": 0.22})
			else:
				_swap(e, dmg)
		"mark":
			var e := nearest_enemy(at, 170.0)
			if e == null or e.position.distance_to(hero.position) > reach + e.radius:
				return false
			hit(e, dmg)
			crack(e, 1)
			e.mark_t = 6.0
			ring(e.position, 60.0, Color("ff6b6b"))
	Sfx.play(id)
	return true

func _drum(reach: float, dmg: float) -> void:
	ring(hero.position, reach, Color("e58a5a"))
	shake(6.0)
	var lit: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.position.distance_to(hero.position) < reach + e.radius:
			hit(e, dmg)
			crack(e, 1)
			e.cancel()
			e.stun_t = maxf(e.stun_t, 1.0)
			if e.burn_t > 0.0:
				lit.append(e)
	for src in lit:
		src.burn_t = 0.0
		score_combo("DETONATE", src.position, 20)
		ring(src.position, 95.0, Color("ff8a3d"))
		burst(src.position, Color("ff8a3d"), 14)
		crack(src, 1)
		for e in enemies:
			if not e.dead and e.position.distance_to(src.position) < 95.0 + e.radius:
				hit(e, 26.0 * mods.dmg)

func _swap(e: Enemy, dmg: float) -> void:
	var here := hero.position
	hero.position = clamp_pos(e.position, hero.radius)
	hero.stop()
	e.position = clamp_pos(here, e.radius)
	e.push_vel = Vector2.ZERO
	e.cancel()
	e.stun_t = maxf(e.stun_t, 1.2)
	hit(e, dmg)
	bolts.append({"a": here, "b": hero.position, "t": 0.22})
	ring(hero.position, 120.0, Color("f08fd0"))
	ring(here, 50.0, Color("f08fd0"))
	for w in walls:
		if e.burn_t <= 0.0 and dist_to_wall(w, e.position) < 24.0 + e.radius:
			score_combo("FIREHOOK", e.position, 15)
			ignite(e)
	for o in enemies:
		if o != e and not o.dead and o.position.distance_to(hero.position) < 120.0 + o.radius:
			o.launch(hero.position.direction_to(o.position) * 700.0 * mods.push)
			hit(o, dmg * 0.5)

func _chain(first: Enemy, dmg: float) -> void:
	var seen := {}
	var from := hero.position
	var e := first
	var jumps := 4
	while e and jumps > 0:
		jumps -= 1
		seen[e] = true
		bolts.append({"a": from, "b": e.position, "t": 0.22})
		from = e.position
		hit(e, dmg)
		crack(e, 1)
		if e.chill_t > 0.0:
			# Замёрзшие проводят молнию: ещё два прыжка и оглушение.
			jumps += 2
			e.stun_t = maxf(e.stun_t, 0.8)
			score_combo("CONDUCT", e.position, 15)
			crack(e, 1)
		e = nearest_enemy(from, 230.0, seen)

func dash_contact() -> void:
	particle(hero.position, Vector2.ZERO, Color("ff8a3d") if hero.dash_fire else Color("ffe3a6"), 0.35, 9.0)
	for e in enemies:
		if not e.dead and not hero.dash_hits.has(e) and e.position.distance_to(hero.position) < e.radius + hero.radius + 10.0:
			hero.dash_hits.append(e)
			hit(e, Data.ABILITIES.dash.dmg * mods.dmg)
			crack(e, 1)
			if hero.dash_fire:
				ignite(e)
	if hero.dash_fire:
		return
	for w in walls:
		if dist_to_wall(w, hero.position) < 26.0 + hero.radius:
			hero.dash_fire = true
			score_combo("FIREDASH", hero.position, 10)
			for e in hero.dash_hits:
				ignite(e)
			return

func dist_to_wall(w: Dictionary, p: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, w.a, w.b).distance_to(p)

func _step_walls(delta: float) -> void:
	for i in range(walls.size() - 1, -1, -1):
		var w := walls[i]
		w.t -= delta
		if w.t <= 0.0:
			walls.remove_at(i)
			continue
		for e in enemies:
			if not e.dead and dist_to_wall(w, e.position) < 12.0 + e.radius:
				ignite(e)
		if randf() < 0.6:
			particle(w.a.lerp(w.b, randf()), Vector2(randf_range(-20, 20), -90), Color("ffb347"), 0.5)

func _step_hooks(delta: float) -> void:
	for i in range(hooks.size() - 1, -1, -1):
		var h := hooks[i]
		if h.e != null:
			if not is_instance_valid(h.e) or h.e.dead or not h.e.hooked:
				hooks.remove_at(i)
			else:
				h.pos = h.e.position
			continue
		var move := 1250.0 * delta
		if h.back:
			h.pos = h.pos.move_toward(hero.position, move * 1.4)
			if h.pos.distance_to(hero.position) < 20.0:
				hooks.remove_at(i)
			continue
		h.pos += h.dir * move
		h.left -= move
		for e in enemies:
			if not e.dead and e.position.distance_to(h.pos) < e.radius + 13.0:
				h.e = e
				hit(e, h.dmg)
				e.start_hook()
				Sfx.play("hit")
				break
		if h.e == null and (h.left <= 0.0 or not ARENA.has_point(h.pos)):
			h.back = true

func _step_collisions() -> void:
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a := enemies[i]
			var b := enemies[j]
			if a.dead or b.dead:
				continue
			var gap := a.radius + b.radius
			var d := a.position.distance_to(b.position)
			if d >= gap:
				continue
			if (a.thrown() or b.thrown()) and not a.impacted.has(b) and not b.impacted.has(a):
				if a.thrown():
					impact(a, b)
				else:
					impact(b, a)
			elif not a.thrown() and not b.thrown():
				var n := b.position.direction_to(a.position) if d > 0.01 else Vector2.RIGHT
				var fix := n * (gap - d) * 0.25
				a.position = clamp_pos(a.position + fix, a.radius)
				b.position = clamp_pos(b.position - fix, b.radius)

func add_shot(pos: Vector2, vel: Vector2, dmg: float, friendly: bool) -> void:
	shots.append({"pos": pos, "vel": vel, "dmg": dmg, "ours": friendly, "fire": false, "pierce": mods.pierce if friendly else 0, "seen": [], "t": 0.62 if friendly else 2.5})
	Sfx.play("shot", 1.0 if friendly else 0.7)

func _step_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]
		s.pos += s.vel * delta
		s.t -= delta
		var gone: bool = s.t <= 0.0 or not ARENA.has_point(s.pos)
		if s.ours:
			if not s.fire:
				for w in walls:
					if dist_to_wall(w, s.pos) < 14.0:
						# Стрела сквозь огонь загорается, летит дальше и бьёт сильнее.
						s.fire = true
						s.dmg *= 1.5
						s.t += 0.25
						break
			elif randf() < 0.7:
				particle(s.pos, Vector2(0, -30), Color("ff9a3d"), 0.3)
			for e in enemies:
				if not gone and not e.dead and e not in s.seen and e.position.distance_to(s.pos) < e.radius + 7.0:
					if e.blocks(s.vel):
						hit(e, s.dmg * 0.1)
						burst(s.pos, Color("f2c14e"), 4)
						gone = true
						continue
					hit(e, s.dmg)
					if s.fire:
						ignite(e)
					if s.pierce > 0:
						s.pierce -= 1
						s.seen.append(e)
					else:
						gone = true
		elif not gone and hero.position.distance_to(s.pos) < hero.radius + 5.0:
			hurt_hero(s.dmg)
			gone = true
		if gone:
			shots.remove_at(i)

# --- Награды ---

func roll_draft() -> Array[String]:
	var abilities: Array[String] = []
	for a: String in Data.ABILITIES:
		if a not in hero.slots:
			abilities.append(a)
	abilities.shuffle()
	# Пока есть пустой слот, предлагаем только способности: так комбо открываются раньше.
	if "" in hero.slots:
		return abilities.slice(0, 3)
	var out: Array[String] = [abilities[0]]
	while out.size() < 3:
		out.append(_roll_upgrade(out))
	return out

func _roll_upgrade(skip: Array[String]) -> String:
	var pool := {}
	var total := 0.0
	for id: String in Data.UPGRADES:
		var u: Array = Data.UPGRADES[id]
		if id in skip or int(owned.get(id, 0)) >= u[1] or not _useful(id):
			continue
		pool[id] = Data.RARITY_WEIGHT[u[0]]
		total += pool[id]
	var pick := randf() * total
	for id: String in pool:
		pick -= pool[id]
		if pick <= 0.0:
			return id
	return pool.keys()[-1]

## Не предлагаем усиления для способностей, которых нет.
func _useful(id: String) -> bool:
	match id:
		"long_hook": return "hook" in hero.slots
		"big_wall": return "wall" in hero.slots
		"gale": return "push" in hero.slots or "swap" in hero.slots
		"frostbite", "steam_heart": return "frost" in hero.slots
	return true

func take_reward(id: String, slot := -1) -> void:
	if Data.ABILITIES.has(id):
		if slot < 0:
			slot = hero.slots.find("")
		if slot < 0:
			slot = 3
		hero.slots[slot] = id
		hero.cds[slot] = 0.0
		return
	owned[id] = int(owned.get(id, 0)) + 1
	match id:
		"power": mods.dmg += 0.2
		"haste": mods.cd *= 0.85
		"vigor":
			hero.max_hp += 30.0
			hero.hp += 30.0
		"boots": mods.speed += 0.12
		"long_hook": mods.hook += 0.3
		"pyre":
			mods.burn += 0.5
			mods.wall += 0.3
		"gale": mods.push += 0.3
		"resonance": mods.heal += 2.0
		"rage": mods.atk += 0.2
		"sharp": mods.aim += 0.35
		"armor": mods.armor *= 0.85
		"big_wall": mods.wall_len += 0.4
		"slam": mods.slam += 0.4
		"frostbite": mods.frost += 0.25
		"leech": mods.leech += 3.0
		"pierce": mods.pierce += 1
		"twin": mods.twin = 1
		"steam_heart": mods.steam += 0.35
		"echo": mods.echo += 0.2
		"catalyst": mods.catalyst += 0.8
		"phoenix": mods.revive += 1

# --- Эффекты ---

func shake(amount: float) -> void:
	if Save.shake:
		shake_amt = maxf(shake_amt, amount)

func particle(pos: Vector2, vel: Vector2, c: Color, life: float, size := 4.0) -> void:
	if particles.size() < 500:
		particles.append({"pos": pos, "vel": vel, "c": c, "t": life, "life": life, "size": size})

func burst(pos: Vector2, c: Color, n: int) -> void:
	for i in n:
		particle(pos, Vector2.from_angle(randf() * TAU) * randf_range(60, 320), c, randf_range(0.25, 0.55))

func ring(pos: Vector2, r: float, c: Color) -> void:
	rings.append({"pos": pos, "r": r, "c": c, "t": 0.4})

func text(pos: Vector2, s: String, c: Color, size: int, life := 0.7) -> void:
	texts.append({"pos": pos, "s": s, "c": c, "size": size, "t": life})

func step_fx(delta: float) -> void:
	time += delta
	dark = move_toward(dark, dark_to, delta * 0.8)
	shake_amt = move_toward(shake_amt, 0.0, delta * 28.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	for p in particles:
		p.t -= delta
		p.pos += p.vel * delta
		p.vel *= 0.93
	for t in texts:
		t.t -= delta
		t.pos.y -= 38.0 * delta
	for b in bolts:
		b.t -= delta
	for r in rings:
		r.t -= delta
	var alive := func(d: Dictionary) -> bool: return d.t > 0.0
	particles = particles.filter(alive)
	texts = texts.filter(alive)
	bolts = bolts.filter(alive)
	rings = rings.filter(alive)

func _draw() -> void:
	if dark > 0.0:
		draw_rect(ARENA, Color(0.03, 0.01, 0.09, 0.36 * dark))
	for p in pools:
		var a: float = clampf(p.t, 0.0, 1.0)
		for k: float in [1.0, 0.8, 0.55]:
			draw_circle(p.pos, p.r * k * (0.97 + 0.03 * sin(time * 4.0 + k * 9.0)), Color(0.2, 0.06, 0.42, 0.42 * a))
		draw_arc(p.pos, p.r, 0, TAU, 48, Color(0.65, 0.4, 1, 0.75 * a), 3.0)
	fields.draw_ground(self)
	for w in walls:
		var a: float = clampf(w.t, 0.0, 1.0)
		var from: Vector2 = w.a if w.a.y < w.b.y else w.b
		var to: Vector2 = w.b if w.a.y < w.b.y else w.a
		var side := (to - from).orthogonal().normalized()
		draw_line(from, to, Color(Color("5e1a2b"), 0.8 * a), 14.0)
		draw_line(from, to, Color(Color("a32a35"), 0.7 * a), 8.0)
		# Сверху вниз: ближние языки перекрывают дальние.
		var n := maxi(int(from.distance_to(to) / 12.0), 2)
		for i in n:
			_flame(FIRE, from.lerp(to, i / float(n - 1)) + side * sin(i * 2.4) * 7.0, int(w.t * 12.0 + i * 2.3), a)
	for t in Floor.TORCHES:
		if dark < 0.5:
			_flame(FIRE_SMALL, t + Vector2(0, -12), int(time * 10.0 + t.x), 1.0)
	if hero.target and is_instance_valid(hero.target):
		draw_arc(hero.target.position, hero.target.radius + 9, 0, TAU, 28, Color(1, 0.35, 0.35, 0.8), 3.0)
	elif hero.wish == Vector2.ZERO and hero.position.distance_to(hero.goal) > 12.0:
		draw_arc(hero.goal, 9, 0, TAU, 20, Color(0.4, 1, 0.8, 0.6), 3.0)

func _flame(tex: Texture2D, p: Vector2, frame: int, a: float) -> void:
	var s := Vector2(tex.get_width() / 6.0, tex.get_height())
	draw_texture_rect_region(tex, Rect2(((p + Vector2(-s.x, 4.0 - s.y * 2.0)) / 2.0).round() * 2.0, s * 2.0), Rect2(posmod(frame, 6) * s.x, 0, s.x, s.y), Color(1, 1, 1, a))

func draw_arrow(ci: CanvasItem, tip: Vector2, dir: Vector2, c: Color) -> void:
	ci.draw_set_transform(tip, dir.angle(), Vector2(2, 2))
	ci.draw_texture(ARROW, Vector2(-16, -3.5), c)
	ci.draw_set_transform(Vector2.ZERO)

func _light(pos: Vector2, r: float, c: Color) -> void:
	glow.draw_texture_rect(light_tex, Rect2(pos - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _draw_glow() -> void:
	_light(hero.position, 200.0, Color(0.3, 0.42, 0.45, 0.2))
	for t in Floor.TORCHES:
		_light(t, 180.0 + 6.0 * sin(time * 9.0 + t.x), Color(1, 0.45, 0.18, 0.3 * (1.0 - 0.85 * dark)))
	fields.draw_glow(_light)
	if boss:
		_light(boss.position, 130.0, Color(Color(0.45, 0.25, 0.9) if boss.shield > 0 else Color(1, 0.75, 0.3), 0.4 * boss.veil))
	for w in walls:
		for i in 4:
			_light(w.a.lerp(w.b, i / 3.0), 105.0, Color(1, 0.42, 0.12, 0.26 * clampf(w.t, 0.0, 1.0)))
	for e in enemies:
		if e.burn_t > 0.0:
			_light(e.position, 75.0, Color(1, 0.45, 0.15, 0.4))
		elif e.chill_t > 0.0:
			_light(e.position, 60.0, Color(0.35, 0.65, 1, 0.35))
	for s in shots:
		_light(s.pos, 34.0 if s.fire else 22.0, Color(1, 0.5, 0.15, 0.9) if s.fire else (Color(0.4, 0.9, 0.8, 0.5) if s.ours else Color(1, 0.3, 0.45, 0.7)))
	for b in bolts:
		_light(b.b, 110.0, Color(0.65, 0.45, 1, b.t / 0.22 * 0.6))
	for r in rings:
		_light(r.pos, r.r * 1.4, Color(r.c, r.t * 1.1))

func _draw_fx() -> void:
	fields.draw_air(fx)
	for h in hooks:
		var span: Vector2 = h.pos - hero.position
		var links := int(span.length() / 10.0)
		for i in links:
			var p := ((hero.position + span * (i + 0.5) / links) / 2.0).round() * 2.0
			fx.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("120c1c"))
			fx.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("f2c14e") if i % 2 else Color("8a4b1e"))
		fx.draw_set_transform(h.pos, span.angle(), Vector2(3, 3))
		fx.draw_texture(HOOK, Vector2(-5, -5.5))
		fx.draw_set_transform(Vector2.ZERO)
	for s in shots:
		var c := Color("e0523f") if s.fire else (Color("5fd6b8") if s.ours else Color("9a5fe0"))
		var d: Vector2 = s.vel.normalized()
		for i in 3:
			fx.draw_line(s.pos - d * (26.0 + i * 9.0), s.pos - d * (35.0 + i * 9.0), Color(c, 0.6 - i * 0.18), 6.0 - i * 2.0)
		draw_arrow(fx, s.pos + d * 8.0, d, Color(1, 0.8, 0.5) if s.fire else (Color.WHITE if s.ours else Color(1.0, 0.65, 1.3)))
	for b in bolts:
		var pts := PackedVector2Array()
		for i in 9:
			var j := Vector2(randf_range(-9, 9), randf_range(-9, 9)) if i > 0 and i < 8 else Vector2.ZERO
			pts.append(b.a.lerp(b.b, i / 8.0) + j)
		fx.draw_polyline(pts, Color(0.8, 0.65, 1.0, b.t / 0.22), 4.0)
	for r in rings:
		var k: float = 1.0 - r.t / 0.4
		fx.draw_arc(r.pos, r.r * sqrt(k), 0, TAU, 48, Color(r.c, 1.0 - k), 5.0)
	for p in particles:
		var k: float = p.t / p.life
		var r := maxf(roundf(p.size * k), 1.0) * 2.0
		fx.draw_rect(Rect2((p.pos / 2.0).round() * 2.0 - Vector2(r, r) / 2.0, Vector2(r, r)), Color(p.c, minf(k * 2.0, 1.0)))
