class_name Ascent
extends RefCounted
## Восхождение: гора из коротких ярусов с разными задачами. Мир шагает его из step(), выбор дорог и привал показывает main.gd.

const FIRE := preload("res://art/place_fire.png")
const SEAL := preload("res://art/seal.png")
const ICONS := preload("res://art/tasks.png")   # порядок как в Data.TRIALS
const REST := 1.5          # передышка после яруса: золото слетается к герою
const FIRE_FEED := 95.0    # с такого расстояния враг гасит костёр
const SEAL_R := 58.0
const GATE := 150.0        # столько не дойти до края, и ворота открыты

var world: World
var stage := 1
var tier := 0              # сейчас идёт ярус tier, счёт с нуля
var state := ""            # fight, calm (передышка), rest (ждём выбора)
var road := {}             # задача, награда и опасность этого яруса
var roads: Array[Dictionary] = []
var camped := false
var danger := ""
var clock := 0.0
var tick := 0.0
var wave := 0
var failed := false        # костёр погас: ярус пройден без награды
## Костёр, который защищаем.
var fire: Sprite2D = null
var fire_hp := 1.0
var seals: Array[Vector2] = []
## Стена теней: где стоит, куда идёт и сколько проходов осталось.
var wall_x := 0.0
var wall_dir := 1.0
var laps := 0
var chief: Enemy = null

func _init(w: World, n: int) -> void:
	world = w
	stage = clampi(n, 1, Data.STAGES)

## Действует ли усложнение этой ступени: каждая добавляет своё к прежним.
func has(n: int) -> bool:
	return stage >= n

func last() -> bool:
	return tier == Data.TIERS - 1

func duel() -> bool:
	return road.get("task", "") in ["boss", "pair"]

# --- Числа ---

func foe_hp() -> float:
	return (0.9 + 0.27 * tier) * (1.15 if has(2) else 1.0)

func bite() -> float:
	return (1.0 + 0.07 * tier) * (1.2 if has(9) else 1.0)

## Все боссы горы одной силы, с какой бы главы они ни пришли.
func boss_hp(kind: String) -> float:
	var pool := 4200.0 if tier < Data.TIERS - 1 else 8000.0
	if road.get("task") == "pair":
		pool *= 0.65 if last() else 0.5
	return pool * (1.15 if has(2) else 1.0) / float(Data.ENEMIES[kind].hp)

func plan() -> Dictionary:
	var size: float = Data.TRIALS.get(road.get("task", ""), {}).get("crowd", 0.0) if state == "fight" else 0.0
	var mixes: Array = Data.CHAPTERS[world.chapter].mix
	return {"time": INF, "scale": 1.0, "events": [], "rate": [1.3 + 0.2 * tier, 1.3 + 0.2 * tier],
		"crowd": [size * (24.0 + 4.0 * tier), size * (24.0 + 4.0 * tier)], "mix": [[0, mixes[clampi(1 + tier / 3, 1, mixes.size() - 1)][1]]]}

# --- Дороги ---

## Две дороги наверх: спокойная с одной наградой и опасная с двойной.
func fork() -> void:
	roads.clear()
	var next := tier + 1 if state != "" else 0   # до начала горы готовим первый ярус
	var gifts: Array = Data.ASCENT_GIFTS.duplicate()
	gifts.shuffle()
	var perils: Array = Data.PERILS.duplicate()
	perils.shuffle()
	var known: Array = Data.BOSSES.slice(0, world.reached)
	known.shuffle()
	var tasks: Array = Data.TRIALS.keys().filter(func(id: String) -> bool: return id not in ["boss", "pair"] and id != road.get("task", ""))
	tasks.shuffle()
	for i in 2:
		var r := {"for": next, "task": tasks[i], "gift": gifts[i], "rich": i == 1, "danger": perils[i] if i == 1 or has(8) else "", "land": randi() % world.reached, "bosses": []}
		if next in Data.BOSS_TIERS:
			r.task = "pair" if next == Data.TIERS - 1 or has(10) else "boss"
			r.bosses = [known[i]] if r.task == "boss" else [known[i], known[2]]
			r.land = Data.BOSSES.find(known[i])
			if r.danger != "":
				r.danger = ["frail", "heavy"][i]   # остальные опасности поединку не мешают
		roads.append(r)

func start() -> void:
	fork()
	roads[0].task = "hold"   # первый ярус всегда простой
	roads[0].land = 0
	roads[0].danger = ""
	_begin(roads[0])

func go(i: int) -> void:
	tier += 1
	_begin(roads[i])

func _begin(r: Dictionary) -> void:
	road = r
	state = "fight"
	camped = false
	failed = false
	clock = float(Data.TRIALS[r.task].get("time", 0.0))
	tick = 2.0
	wave = 0
	danger = r.danger
	world.places.curse = danger if danger in Data.CURSES else ""
	world.chapter = r.land
	world.places.leave()
	world._lay_ground()
	world.scenery.build(r.land)
	world.scenery.make_room([])
	world.spawn_t = 0.8
	var hero := world.hero
	var c := World.ARENA.get_center()
	hero.stop()
	match r.task:
		"boss", "pair":
			world.enter_boss(r.bosses[0])
			if r.task == "pair":
				world.add_twin(r.bosses[1])
			return
		"leader":
			hero.position = c
			_call_chief()
		"fire":
			hero.position = c + Vector2(0, 90)
			_light_fire(c)
		"seals":
			hero.position = Vector2(World.ARENA.position.x + 260.0, c.y)
			_lay_seals()
		"race":
			hero.position = Vector2(World.ARENA.position.x + 330.0, c.y)
			laps = Data.LAPS
			wall_dir = 1.0
			wall_x = World.ARENA.position.x - 60.0
		_:
			hero.position = c
	world.scenery.make_room([{"pos": hero.position}] + seals.map(func(p: Vector2) -> Dictionary: return {"pos": p}))
	hero.goal = hero.position
	world.cam_was = world._cam_goal()
	world.slip = Vector2.ZERO
	Sfx.music(world.theme())
	Sfx.play("lose", 1.3)

func _call_chief() -> void:
	var kinds := ["raider", "wolf", "guard", "brute", "ironclad"]
	chief = world.spawn(kinds[mini(tier / 2 + randi() % 2, kinds.size() - 1)], world.clamp_pos(world.hero.position + Vector2([-1.0, 1.0].pick_random() * 620.0, randf_range(-200, 200)), 40.0))
	chief.make_elite()
	chief.poor = true
	chief.max_hp *= 2.2
	chief.hp = chief.max_hp

func _light_fire(at: Vector2) -> void:
	fire_hp = 1.0
	fire = Sprite2D.new()
	fire.texture = FIRE
	fire.hframes = 6
	fire.scale = Vector2(2, 2)
	fire.position = at
	fire.offset = Vector2(0, -FIRE.get_height() / 2.0 + 8.0)
	world.add_child(fire)

## Печати загораются по одной, каждая далеко от прежней: бежать приходится через всю карту.
func _lay_seals() -> void:
	seals.clear()
	var room := World.ARENA.grow(-190.0)
	var was := world.hero.position
	while seals.size() < Data.SEALS:
		var at := Vector2(randf_range(room.position.x, room.end.x), randf_range(room.position.y, room.end.y)).round()
		if at.distance_to(was) > 720.0 and at.distance_to(was) < 1100.0:
			seals.append(at)
			was = at

# --- Ход яруса ---

func step(delta: float) -> void:
	if state == "calm":
		clock -= delta
		for d in world.drops:
			d.pull = d.pull or d.what != "kazy"
		if clock <= 0.0:
			state = "rest"
		return
	if state != "fight" or duel():
		return
	var hero := world.hero
	match road.task:
		"hold":
			clock -= delta
			tick -= delta
			if tick <= 0.0:
				tick = 14.0
				if wave > 0:
					world._event([0, "ring", ["shade", "bones", "wolf"].pick_random(), 8 + tier])
				wave += 1
			if clock <= 0.0:
				clear()
		"leader":
			if chief == null or not is_instance_valid(chief) or chief.dead:
				chief = null
				clear()
		"fire":
			clock -= delta
			fire.frame = int(world.time * 9.0) % 6
			if fire_hp <= 0.0:
				failed = true
				world.actor = ""
				hero.hp = maxf(hero.hp - hero.max_hp * 0.25, 1.0)
				world.text(fire.position + Vector2(0, -110), world.tr("FIRE_OUT"), Color("e0523f"), 30, 2.0)
				clear()
			elif clock <= 0.0:
				clear()
		"seals": _step_seals(delta)
		"race": _step_race(delta)

func _step_seals(delta: float) -> void:
	var hero := world.hero
	for p in seals.slice(0, 1):
		if hero.position.distance_to(p) < SEAL_R:
			seals.remove_at(0)
			world.ring(p, 170.0, Color("f2c14e"))
			world.burst(p, Color("f2c14e"), 22)
			world.text(p + Vector2(0, -80), "%d / %d" % [Data.SEALS - seals.size(), Data.SEALS], Color("f2c14e"), 30, 1.4)
			Sfx.play("combo", 1.0 + 0.1 * (Data.SEALS - seals.size()))
	if seals.is_empty():
		clear()
		return
	tick -= delta
	if tick > 0.0:
		return
	# Три узора по очереди. В каждом есть куда отступить.
	tick = maxf(1.9 - 0.05 * tier, 1.35)
	wave += 1
	world.actor = "traps"
	var at := hero.position
	var hurt := 13.0
	match wave % 3:
		0:
			var turn := randf() * TAU
			for i in 7:
				world.strike(at + Vector2.from_angle(turn + TAU * i / 8.0) * 170.0, 52.0, 1.05, hurt)
		1:
			var dir := Vector2.from_angle(randf() * TAU)
			for i in range(-4, 5):
				world.strike(at + dir * i * 105.0, 50.0, 0.95 + 0.05 * absi(i), hurt)
		2:
			for i in 6:
				world.strike(at + hero.vel * 0.25 * i + Vector2(randf_range(-60, 60), randf_range(-60, 60)), 50.0, 0.8 + 0.16 * i, hurt)
	Sfx.play("rock", 1.3)

## Стена идёт медленнее героя, но толпа не даёт бежать прямо.
func _step_race(delta: float) -> void:
	var hero := world.hero
	wall_x += wall_dir * hero.speed * (0.6 + 0.012 * tier) * delta
	tick -= delta
	for e in world.enemies:
		if (wall_x - e.position.x) * wall_dir > 40.0:
			# Отставших стена глотает и выпускает впереди.
			e.position = world.clamp_pos(Vector2(hero.position.x + wall_dir * randf_range(420, 760), hero.position.y + randf_range(-320, 320)), e.radius)
			e.last_pos = e.position
	if (wall_x - hero.position.x) * wall_dir > -20.0:
		world.drift(Vector2(wall_dir * 150.0 * delta, 0))
		if tick <= 0.0:
			tick = 0.5
			world.actor = "wall"
			world.hurt_hero(11.0)
	var end := World.ARENA.end.x - GATE if wall_dir > 0.0 else World.ARENA.position.x + GATE
	if (hero.position.x - end) * wall_dir < 0.0:
		return
	laps -= 1
	world.ring(hero.position, 240.0, Color("5fd6b8"))
	Sfx.play("win", 1.2)
	if laps <= 0:
		clear()
		return
	world.text(hero.position + Vector2(0, -120), world.tr("WALL_TURN"), Color("d3b0ff"), 30, 1.8)
	wall_dir = -wall_dir
	wall_x = hero.position.x - wall_dir * 420.0
	tick = 0.0

## Осаждающий враг идёт к костру, а не к герою, пока герой не встанет рядом.
func besiege(e: Enemy, delta: float) -> bool:
	if fire == null or not e.siege or e.position.distance_to(world.hero.position) < 130.0:
		return false
	var gap := e.position.distance_to(fire.position)
	e.facing = e.position.direction_to(fire.position)
	e.cancel()
	if gap > FIRE_FEED:
		e.position = world.walk(e.position, e.position + e.facing * e.speed * delta, e.radius)
	else:
		fire_hp -= delta * 0.007 * minf(world.bite(), 2.0)
		if randf() < delta * 2.0:
			world.burst(fire.position + Vector2(0, -20), Color("9a5fe0"), 4)
	return true

## Ярус пройден: враги бегут, награда сразу в руках.
func clear() -> void:
	state = "calm"
	clock = REST
	danger = ""
	world.places.curse = ""
	seals.clear()
	chief = null
	world.strikes.clear()
	world.pools.clear()
	world.shots.clear()
	for e in world.enemies:
		if e.haul > 0:
			world._take({"what": "gold", "value": e.haul})
		e.fled = true
		e.dead = true
	if fire:
		fire.queue_free()
		fire = null
	world.places.leave()
	var hero := world.hero
	if not failed:
		world.text(hero.position + Vector2(0, -120), world.tr("TIER_DONE"), Color("5fd6b8"), 38, 1.8)
		world.ring(hero.position, 260.0, Color("f2c14e"))
		_give(road.gift, 2 if road.rich else 1)
		Sfx.play("win")
	else:
		Sfx.play("lose")

func _give(gift: String, n: int) -> void:
	match gift:
		"skill": world.drafts += n
		"item": world.finds += n
		"gold": world._take({"what": "gold", "value": n * (18 + 7 * tier)})
		"life":
			world.hero.max_hp += 20.0 * n
			world.hero.hp = minf(world.hero.max_hp, world.hero.hp + 40.0 * n)

# --- Привал ---

func heal_share() -> float:
	return 0.3 if has(5) else 0.5

func rest(what: String) -> void:
	camped = true
	var hero := world.hero
	match what:
		"heal": hero.hp = minf(hero.max_hp, hero.hp + hero.max_hp * heal_share())
		"craft": world.drafts += 1
		"trader": world.places.open_shop()

# --- Рисунок ---

## Куда вести игрока стрелкой и меткой на карте.
func goals() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if state == "fight":
		match road.task:
			"fire": out.append(fire.position)
			"seals": out.append(seals[0])
			"race": out.append(Vector2(World.ARENA.end.x - 60.0 if wall_dir > 0.0 else World.ARENA.position.x + 60.0, world.hero.position.y))
	return out

## Доля пройденного для полосы сверху.
func progress() -> float:
	if state != "fight":
		return 1.0
	match road.task:
		"hold", "fire": return 1.0 - clock / float(Data.TRIALS[road.task].time)
		"leader": return 1.0 - chief.hp / chief.max_hp if is_instance_valid(chief) else 1.0
		"seals": return 1.0 - seals.size() / float(Data.SEALS)
		"race":
			var a := World.ARENA
			var gone := (world.hero.position.x - a.position.x) / a.size.x
			return (Data.LAPS - laps + (gone if wall_dir > 0.0 else 1.0 - gone)) / float(Data.LAPS)
	return 0.0

func draw(ci: World) -> void:
	if state != "fight":
		return
	if fire:
		ci.draw_arc(fire.position, FIRE_FEED, 0, TAU, 48, Color("ffb347", 0.5), 4.0)
		ci.draw_arc(fire.position, FIRE_FEED, -PI / 2.0, -PI / 2.0 + TAU * clampf(fire_hp, 0.0, 1.0), 48, Color("ffb347") if fire_hp > 0.4 or sin(ci.time * 10.0) > 0.0 else Color("e0523f"), 8.0)
	for i in mini(seals.size(), 1):
		var p := seals[i]
		if not ci.seen_by_cam(p, 120.0):
			continue
		ci.draw_arc(p, SEAL_R, 0, TAU, 40, Color("f2c14e", 0.45 + 0.3 * sin(ci.time * 4.0)), 4.0)
		var s := SEAL.get_size() * 2.0
		ci.draw_texture_rect(SEAL, Rect2((p - Vector2(s.x / 2.0, s.y - 16.0) + Vector2(0, 2.0 * roundf(sin(ci.time * 3.0)))).round(), s), false)
	if road.task == "race":
		var view := Rect2(ci.cam, World.VIEW)
		if wall_dir > 0.0 and wall_x > view.position.x or wall_dir < 0.0 and wall_x < view.end.x:
			var from := view.position.x if wall_dir > 0.0 else maxf(wall_x, view.position.x)
			var to := minf(wall_x, view.end.x) if wall_dir > 0.0 else view.end.x
			ci.draw_rect(Rect2(from, view.position.y, to - from, view.size.y), Color(0.05, 0.02, 0.12, 0.8))
			for i in 28:
				ci._flame(World.FIRE, Vector2(wall_x + 10.0 * sin(i * 2.3), view.position.y + 10.0 + i * 27.0), int(ci.time * 9.0 + i * 1.7), 1.0, World.SHADE_FIRE)
		var end := World.ARENA.end.x - GATE if wall_dir > 0.0 else World.ARENA.position.x + GATE
		ci.draw_rect(Rect2(end - 4.0, view.position.y, 8.0, view.size.y), Color("5fd6b8", 0.35 + 0.2 * sin(ci.time * 5.0)))

func draw_glow(light: Callable) -> void:
	if fire:
		light.call(fire.position, 280.0, Color(1, 0.55, 0.2, 0.2 + 0.35 * clampf(fire_hp, 0.0, 1.0)))
	for p in seals.slice(0, 1):
		light.call(p, 120.0, Color(1, 0.8, 0.35, 0.16))

static func draw_icon(ci: CanvasItem, task: String, at: Vector2, zoom: float) -> void:
	var s := Vector2(ICONS.get_width() / float(Data.TRIALS.size()), ICONS.get_height())
	ci.draw_texture_rect_region(ICONS, Rect2((at - s * zoom / 2.0).round(), s * zoom), Rect2(Data.TRIALS.keys().find(task) * s.x, 0, s.x, s.y))
