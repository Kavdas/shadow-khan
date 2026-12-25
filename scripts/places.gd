class_name Places
extends RefCounted
## Руны, места на карте и проклятия. Мир шагает их отсюда. Всё включается само, когда герой подходит: лишних клавиш нет.

const RUNE := preload("res://art/rune.png")
const MARKS := preload("res://art/marks.png")   # значки мини-карты, порядок как в Data.PLACES
const TEX := {
	"shrine": preload("res://art/place_shrine.png"), "trader": preload("res://art/place_trader.png"), "barrow": preload("res://art/place_barrow.png"),
	"captive": preload("res://art/place_captive.png"), "lair": preload("res://art/place_lair.png"), "fire": preload("res://art/place_fire.png"),
}
const SHRINE_R := 125.0
const SHRINE_SEC := 12.0
const FIRE_R := 200.0
const FIRE_SEC := 5.0
const DOOR := 62.0        # с такого расстояния открывается торговец и курган
const ALLY_SEC := 60.0

var world: World
var spots: Array[Dictionary] = []
var rune := {}
var rune_t := Data.RUNE_FIRST
var last := ""
var buffs := {}           # руна -> сколько секунд ещё действует
var curse := ""
var ally := {}
var here := {}            # у какого торговца или кургана герой стоит: окно не открывается дважды
var numbers := 0

func _init(w: World) -> void:
	world = w

func on(id: String) -> bool:
	return buffs.get(id, 0.0) > 0.0

## Расставляет два-три места подальше от героя и друг от друга. Новичку в первой главе только простые.
func scatter() -> void:
	leave()
	var pool: Array = Data.PLACES.filter(func(id: String) -> bool: return id != "barrow" or curse == "")
	if world.chapter == 0 and not world.endless:
		pool = ["shrine", "captive", "fire"]
	pool.shuffle()
	for id: String in pool.slice(0, 2 + randi() % 2):
		for i in 60:
			var room := World.ARENA.grow(-170.0)
			var at := Vector2(randf_range(room.position.x, room.end.x), randf_range(room.position.y, room.end.y)).round()
			if at.distance_to(world.hero.position) > 520.0 and spots.all(func(s: Dictionary) -> bool: return s.pos.distance_to(at) > 640.0):
				_put(id, at)
				break

func _put(id: String, at: Vector2) -> Dictionary:
	numbers += 1
	var pic := Sprite2D.new()
	pic.texture = TEX[id]
	pic.scale = Vector2(2, 2)
	pic.hframes = 6 if id == "fire" else 1
	pic.position = at
	pic.offset = Vector2(0, -TEX[id].get_height() / 2.0 + 8.0)
	world.add_child(pic)
	var s := {"id": id, "pos": at, "n": numbers, "k": 0.0, "awake": false, "node": pic, "tick": 0.0}
	if id == "barrow":
		s.curse = Data.CURSES.pick_random()
		s.gift = Data.GIFTS.pick_random()
	spots.append(s)
	return s

func _drop(s: Dictionary) -> void:
	s.node.queue_free()
	spots.erase(s)
	if here == s:
		here = {}

## Перед поединком карта пустеет, а руны в руках и друг остаются.
func leave() -> void:
	for s in spots.duplicate():
		_drop(s)
	rune = {}

func step(delta: float) -> void:
	for id: String in buffs.keys():
		buffs[id] -= delta
		if buffs[id] <= 0.0:
			buffs.erase(id)
	if not ally.is_empty():
		_step_ally(delta)
	if world.chapter < 0 or world.boss != null:
		return
	_step_rune(delta)
	for s in spots.duplicate():
		var d: float = s.pos.distance_to(world.hero.position)
		# Герой зашёл за постройку: она становится прозрачной и не закрывает его.
		var off: Vector2 = world.hero.position - s.pos
		var behind: bool = off.y < 8.0 and off.y > -TEX[s.id].get_height() * 2.0 - 10.0 and absf(off.x) < s.node.get_rect().size.x + 16.0
		s.node.modulate.a = move_toward(s.node.modulate.a, 0.4 if behind else 1.0, delta * 6.0)
		if d < 430.0 and Save.trained:
			world.tell(s.id)
		match s.id:
			"shrine": _shrine(s, d, delta)
			"fire": _fire(s, d, delta)
			"captive": _captive(s, d)
			"lair": _lair(s, d)
			"trader", "barrow": _door(s, d)

# --- Руны ---

func _step_rune(delta: float) -> void:
	rune_t -= delta
	if rune.is_empty():
		if rune_t > 0.0 or world.boss_at - world.t < 12.0:
			return
		# На высокой сложности руны реже, как и казы.
		rune_t = Data.RUNE_STEP * Data.DIFFICULTY[world.difficulty].food
		var ids: Array = Data.RUNES.keys().filter(func(a: String) -> bool: return a != last)
		var at := world.hero.position
		for i in 30:
			at = world.hero.position + Vector2.from_angle(randf() * TAU) * randf_range(420, 760)
			if World.ARENA.grow(-90.0).has_point(at):
				break
		place_rune(ids.pick_random(), at.clamp(World.ARENA.position + Vector2(90, 90), World.ARENA.end - Vector2(90, 90)))
		return
	rune.t -= delta
	if rune.pos.distance_to(world.hero.position) < 40.0:
		take_rune(rune.id)
		rune = {}
	elif rune.t <= 0.0:
		rune = {}

func place_rune(id: String, at: Vector2) -> void:
	last = id
	rune = {"id": id, "pos": world.clamp_pos(at, 16.0).round(), "t": Data.RUNE_LIFE}
	world.ring(at, 120.0, Data.RUNES[id].color)
	Sfx.play("combo", 1.5)
	if Save.trained:
		world.tell("rune")

func take_rune(id: String) -> void:
	var c: Color = Data.RUNES[id].color
	var hero := world.hero
	if Data.RUNES[id].sec > 0.0:
		buffs[id] = Data.RUNES[id].sec * (world.by_rank("plume", [1.4, 1.6, 1.8]) if world.gear("plume") else 1.0)
	if world.gear("plume"):
		hero.hp = minf(hero.max_hp, hero.hp + hero.max_hp * 0.15)
	if id == "spirit":
		hero.cds.fill(0.0)
	if id == "bounty":
		world._take({"what": "gold", "value": 8 + 3 * world.level})
	world.text(hero.position + Vector2(0, -80), tr("RUNE_" + id), c, 30, 1.8)
	world.ring(hero.position, 200.0, c)
	world.burst(hero.position, c, 26)
	Sfx.play("win", 1.4)
	world.deed.emit("rune", id)

# --- Места ---

## Святилище: стой в круге, пока предки слушают. Тени пытаются выгнать.
func _shrine(s: Dictionary, d: float, delta: float) -> void:
	if d > SHRINE_R:
		s.k = maxf(s.k - delta * 0.5, 0.0)
		return
	if not s.awake:
		s.awake = true
		world.text(s.pos + Vector2(0, -130), tr("SHRINE"), Color("f2c14e"), 30, 1.8)
		Sfx.play("lose", 1.3)
		_wave(s.pos, 10)
	s.k += delta
	s.tick -= delta
	if s.tick <= 0.0:
		s.tick = 3.0
		_wave(s.pos, 5)
	if s.k >= SHRINE_SEC:
		world.drafts += 1
		_joy(s.pos, "SHRINE_DONE", Color("f2c14e"))
		world.deed.emit("place", "shrine")
		_drop(s)

func _wave(at: Vector2, n: int) -> void:
	var turn := randf() * TAU
	for i in n:
		var p := world.clamp_pos(at + Vector2.from_angle(turn + TAU * i / n) * 380.0, 30.0)
		world.spawn(world._pick_kind(), p)
		world.ring(p, 26.0, Color("7d5bd0"))

func _joy(at: Vector2, key: String, c: Color) -> void:
	world.text(at + Vector2(0, -110), world.tr(key), c, 30, 1.8)
	world.ring(at, 240.0, c)
	world.burst(at, c, 30)
	Sfx.play("win", 1.2)

## Костёр: один раз греет раненого и не подпускает врагов.
func _fire(s: Dictionary, d: float, delta: float) -> void:
	var hero := world.hero
	s.node.frame = int(world.time * 9.0) % 6
	if not s.awake:
		if d < 90.0 and hero.hp < hero.max_hp * 0.9:
			s.awake = true
			s.k = FIRE_SEC
			world.text(s.pos + Vector2(0, -110), tr("FIRE"), Color("ffb347"), 30, 1.6)
			Sfx.play("wall")
		return
	s.k -= delta
	s.tick -= delta
	if d < FIRE_R:
		hero.hp = minf(hero.max_hp, hero.hp + hero.max_hp * 0.1 * delta * (0.5 if curse == "thirst" else 1.0))
	if s.tick <= 0.0:
		s.tick = 0.4
		world.ring(s.pos, FIRE_R, Color("ffb347"))
		for e in world.enemies:
			if not e.asleep and e.position.distance_to(s.pos) < FIRE_R + e.radius:
				e.shove(s.pos.direction_to(e.position) * 430.0)
	if s.k <= 0.0:
		world.deed.emit("place", "fire")
		_drop(s)

## Пленный воин: охрана выходит навстречу, после неё он минуту сражается рядом.
func _captive(s: Dictionary, d: float) -> void:
	if not s.awake:
		if d < 480.0:
			s.awake = true
			for kind: Array in [["raider", -70, 20], ["raider", 70, 20], ["raider", 0, 60], ["archer", -40, -50], ["guard" if world.chapter > 0 else "raider", 50, -40]]:
				world.spawn(kind[0], world.clamp_pos(s.pos + Vector2(kind[1], kind[2]), 30.0)).post = s.n
		return
	if world.enemies.any(func(e: Enemy) -> bool: return e.post == s.n and not e.dead):
		return
	var others: Array = Hero.SKINS.values().filter(func(t: Texture2D) -> bool: return t != world.hero.skin)
	free_ally()
	var pic := Sprite2D.new()
	pic.texture = others.pick_random()
	pic.hframes = Hero.COLS
	pic.vframes = 2
	pic.scale = Vector2(2, 2)
	pic.offset = Vector2(0, 5.5 - pic.texture.get_height() / 4.0)
	pic.position = s.pos
	world.add_child(pic)
	ally = {"t": ALLY_SEC, "cd": 0.0, "node": pic, "walk": 0.0}
	_joy(s.pos, "CAPTIVE_DONE", Color("5fd6b8"))
	world.deed.emit("place", "captive")
	_drop(s)

func free_ally() -> void:
	if not ally.is_empty():
		ally.node.queue_free()
		ally = {}

func _step_ally(delta: float) -> void:
	ally.t -= delta
	var pic: Sprite2D = ally.node
	var goal := world.hero.position + Vector2(-58, 26)
	var far := pic.position.distance_to(goal)
	if far > 700.0:
		pic.position = goal
	elif far > 24.0:
		pic.flip_h = goal.x < pic.position.x
		pic.position = pic.position.move_toward(goal, 290.0 * delta)
		ally.walk += delta * 9.0
		pic.frame = int(ally.walk) % 4
	else:
		pic.frame = 0
	ally.cd -= delta
	if ally.cd <= 0.0:
		var e := world.nearest_enemy(pic.position, 360.0)
		if e:
			ally.cd = 0.5
			pic.flip_h = e.position.x < pic.position.x
			world.add_shot(pic.position, pic.position.direction_to(e.position) * 760.0, (10.0 + 0.7 * world.level) * world.mods.dmg, true)
			world.shots[-1].cause = "ally"
	if ally.t <= 0.0:
		world.text(pic.position + Vector2(0, -60), tr("CAPTIVE_GONE"), Color("5fd6b8"), 20, 1.6)
		world.burst(pic.position, Color("5fd6b8"), 16)
		free_ally()

## Логово: зверь спит, пока его не тронут. В его берлоге два сундука.
func _lair(s: Dictionary, d: float) -> void:
	if not s.awake:
		if d < 900.0:
			s.awake = true
			var e := world.spawn(Data.LAIR_ACT[clampi(world.chapter / Data.ACT_SIZE, 0, 2)].pick_random(), s.pos + Vector2(0, 34))
			e.post = s.n
			e.asleep = true
		return
	if not world.enemies.any(func(e: Enemy) -> bool: return e.post == s.n and not e.dead):
		world.deed.emit("place", "lair")
		_drop(s)

func _stock(s: Dictionary) -> void:
	s.stock = []
	for id: String in world.roll_finds().slice(0, 2) + ["spare", "meal"]:
		s.stock.append({"id": id, "price": Data.price(id, world.level), "sold": false})

## Торговец на привале: стоит не на карте, товар каждый раз новый.
func open_shop() -> void:
	here = {"id": "trader", "pos": world.hero.position}
	_stock(here)

## Торговец и курган открывают окно, когда герой подходит вплотную.
func _door(s: Dictionary, d: float) -> void:
	if here == s:
		if d > DOOR + 40.0:
			here = {}
		return
	if d > DOOR or world.visited.get_connections().is_empty():
		return
	here = s
	if s.id == "trader" and not s.has("stock"):
		_stock(s)
	world.running = false
	world.visited.emit(s.id)

func pay(price: int) -> bool:
	if world.gold < price:
		return false
	world.gold -= price
	if not here.has("paid"):
		here.paid = true
		world.deed.emit("place", "trader")
	return true

## Проклятый курган: дар сразу, проклятие до конца ночи.
func accept() -> void:
	var s := here
	curse = s.curse
	match s.gift:
		"chests": world.finds += 2
		"wisdom": world.drafts += 3
		"might":
			world.mods.dmg += 0.25
			world.mods.atk += 0.25
	_joy(s.pos, "CURSED", Color("e0523f"))
	world.deed.emit("place", "barrow")
	_drop(s)

# --- Рисунок ---

func draw_ground(ci: World) -> void:
	for s in spots:
		if not ci.seen_by_cam(s.pos, 220.0):
			continue
		if s.id == "shrine":
			ci.draw_circle(s.pos, SHRINE_R, Color(0.95, 0.76, 0.3, 0.07))
			ci.draw_arc(s.pos, SHRINE_R, 0, TAU, 64, Color("c98a2b", 0.7), 4.0)
			if s.k > 0.0:
				ci.draw_arc(s.pos, SHRINE_R, -PI / 2.0, -PI / 2.0 + TAU * s.k / SHRINE_SEC, 64, Color("fff0a8"), 8.0)
		elif s.id == "fire" and s.awake:
			ci.draw_circle(s.pos, FIRE_R, Color(1.0, 0.6, 0.2, 0.09))
			ci.draw_arc(s.pos, FIRE_R, -PI / 2.0, -PI / 2.0 + TAU * s.k / FIRE_SEC, 64, Color("ffb347", 0.8), 5.0)
	if not rune.is_empty() and ci.seen_by_cam(rune.pos, 60.0):
		var c: Color = Data.RUNES[rune.id].color
		var shown: bool = rune.t > 5.0 or sin(ci.time * 14.0) > -0.3
		ci.draw_arc(rune.pos, 34.0, -PI / 2.0, -PI / 2.0 + TAU * rune.t / Data.RUNE_LIFE, 32, Color(c, 0.9), 4.0)
		if shown:
			draw_rune(ci, rune.id, rune.pos + Vector2(0, -10.0 + 4.0 * roundf(sin(ci.time * 3.0))), 2.0)
	if on("shade"):
		ci.draw_arc(ci.hero.position, 36.0, 0, TAU, 32, Color(Data.RUNES.shade.color, 0.6), 4.0)

static func draw_rune(ci: CanvasItem, id: String, at: Vector2, zoom: float) -> void:
	var s := Vector2(RUNE.get_width() / 5.0, RUNE.get_height())
	ci.draw_texture_rect_region(RUNE, Rect2((at - s * zoom / 2.0).round(), s * zoom), Rect2(Data.RUNES.keys().find(id) * s.x, 0, s.x, s.y))

static func draw_mark(ci: CanvasItem, id: String, at: Vector2) -> void:
	var s := Vector2(MARKS.get_width() / 6.0, MARKS.get_height())
	ci.draw_texture_rect_region(MARKS, Rect2((at - s).round(), s * 2.0), Rect2(Data.PLACES.find(id) * s.x, 0, s.x, s.y))

func draw_glow(light: Callable) -> void:
	for s in spots:
		if s.id == "fire":
			light.call(s.pos, 260.0 if s.awake else 170.0, Color(1, 0.55, 0.2, 0.45))
		elif s.id in ["shrine", "trader"]:
			light.call(s.pos, 170.0, Color(1, 0.75, 0.3, 0.28))
		elif s.id == "barrow":
			light.call(s.pos, 130.0, Color(0.9, 0.15, 0.25, 0.32))
	if not rune.is_empty():
		light.call(rune.pos, 130.0, Color(Data.RUNES[rune.id].color, 0.3))
	for id: String in buffs:
		light.call(world.hero.position, 110.0, Color(Data.RUNES[id].color, 0.35))
