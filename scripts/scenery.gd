class_name Scenery
extends RefCounted
## Камни, деревья, руины и вода. У каждой земли своя постоянная расстановка, её можно запомнить.
## Твёрдое описано кругом: в него упирается толпа, о него разбивается брошенный враг.

const COUNT := 26
const PONDS := 4
const APART := 215.0
const CELL := 128.0
const BODY := 70.0   # самый крупный, кто ходит по карте
## Рисунок -> радиус препятствия. Чаще встречается то, что стоит в списке земли дважды.
const SOLID := {"rock": 32.0, "tree": 14.0, "slab": 20.0, "totem": 13.0, "ore": 33.0, "spike": 27.0, "mirror": 23.0, "ribs": 36.0, "tooth": 21.0}
const LANDS := [["rock_1", "tree_1", "tree_1"], ["rock_2", "slab_2", "rock_2"], ["rock_3", "totem_3"], ["rock_4", "slab_4", "rock_4"], ["tree_5", "tree_5", "rock_5"],
	["rock_6", "ore_6"], ["rock_7", "spike_7"], ["rock_8", "mirror_8"], ["ribs_9", "tooth_9"]]
const WET := {0: "pond_1", 3: "pond_4", 4: "pond_5"}
const TEX := {
	"rock_1": preload("res://art/prop_rock_1.png"), "tree_1": preload("res://art/prop_tree_1.png"), "rock_2": preload("res://art/prop_rock_2.png"), "slab_2": preload("res://art/prop_slab_2.png"),
	"rock_3": preload("res://art/prop_rock_3.png"), "totem_3": preload("res://art/prop_totem_3.png"), "rock_4": preload("res://art/prop_rock_4.png"), "slab_4": preload("res://art/prop_slab_4.png"),
	"tree_5": preload("res://art/prop_tree_5.png"), "rock_5": preload("res://art/prop_rock_5.png"), "rock_6": preload("res://art/prop_rock_6.png"), "ore_6": preload("res://art/prop_ore_6.png"),
	"rock_7": preload("res://art/prop_rock_7.png"), "spike_7": preload("res://art/prop_spike_7.png"), "rock_8": preload("res://art/prop_rock_8.png"), "mirror_8": preload("res://art/prop_mirror_8.png"),
	"ribs_9": preload("res://art/prop_ribs_9.png"), "tooth_9": preload("res://art/prop_tooth_9.png"),
	"pond_1": preload("res://art/prop_pond_1.png"), "pond_4": preload("res://art/prop_pond_4.png"), "pond_5": preload("res://art/prop_pond_5.png")}

const NONE := {}
const EMPTY := []

var world: World
var solids: Array[Dictionary] = []
var ponds: Array[Dictionary] = []
var cells := {}   # клетка карты -> препятствия рядом
var on := false

func _init(w: World) -> void:
	world = w

func clear() -> void:
	for s in solids + ponds:
		s.node.queue_free()
	solids.clear()
	ponds.clear()
	cells.clear()
	on = false

## Расставляет землю главы. Свой генератор: случайность боя от неё не зависит.
func build(land: int) -> void:
	clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + land * 17
	var room := World.ARENA.grow(-120.0)
	var spot := func(gap: float) -> Vector2:
		for i in 80:
			var p := Vector2(rng.randf_range(room.position.x, room.end.x), rng.randf_range(room.position.y, room.end.y)).round()
			if p.distance_to(World.ARENA.get_center()) < 210.0 or Floor.TORCHES.any(func(q: Vector2) -> bool: return q.distance_to(p) < 95.0):
				continue
			if (solids + ponds).all(func(s: Dictionary) -> bool: return s.pos.distance_to(p) > gap):
				return p
		return Vector2.INF
	if WET.has(land):
		for i in PONDS:
			var p: Vector2 = spot.call(430.0)
			if p != Vector2.INF:
				ponds.append({"pos": p, "node": _picture(WET[land], p, 0.0)})
	for i in COUNT:
		var p: Vector2 = spot.call(APART)
		if p == Vector2.INF:
			continue
		var id: String = LANDS[land][rng.randi() % LANDS[land].size()]
		var r: float = SOLID[id.get_slice("_", 0)]
		var pic := _picture(id, p, r)
		pic.flip_h = rng.randf() < 0.5
		solids.append({"pos": p, "r": r, "node": pic, "off": false, "wide": pic.texture.get_width() + 8.0, "tall": pic.texture.get_height() * 2.0 + 6.0, "fade": 1.0})
	on = true
	_index()

func _picture(id: String, p: Vector2, r: float) -> Sprite2D:
	var pic := Sprite2D.new()
	pic.texture = TEX[id]
	pic.scale = Vector2(2, 2)
	pic.position = p
	if r > 0.0:
		pic.offset = Vector2(0, roundf(r * 0.3) - TEX[id].get_height() / 2.0)
	else:
		pic.z_index = -9
	world.add_child(pic)
	return pic

func _index() -> void:
	cells.clear()
	for s in solids:
		if s.off:
			continue
		var far: float = s.r + BODY
		for x in range(floori((s.pos.x - far) / CELL), floori((s.pos.x + far) / CELL) + 1):
			for y in range(floori((s.pos.y - far) / CELL), floori((s.pos.y + far) / CELL) + 1):
				cells.get_or_add(Vector2i(x, y), []).append(s)

## Места карты важнее камней: рядом с ними чисто.
func make_room(spots: Array) -> void:
	for s in solids:
		s.off = spots.any(func(o: Dictionary) -> bool: return o.pos.distance_to(s.pos) < 175.0)
	_index()
	show_all(true)

## На поединке круг пустой: вихрь теней сносит всё, что внутри.
func show_all(yes: bool, inside := Rect2()) -> void:
	on = yes and not solids.is_empty()
	for s in solids + ponds:
		s.node.visible = not s.get("off", false) and (yes or not inside.has_point(s.pos))

func at(p: Vector2, r: float) -> Dictionary:
	if on:
		for s: Dictionary in cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), EMPTY):
			if p.distance_squared_to(s.pos) < (s.r + r) * (s.r + r):
				return s
	return NONE

## Выталкивает точку из камня наружу по кратчайшему пути.
func push(p: Vector2, r: float) -> Vector2:
	var s := at(p, r)
	if s.is_empty():
		return p
	var out: Vector2 = s.pos.direction_to(p)
	return s.pos + (out if out != Vector2.ZERO else Vector2.DOWN) * (s.r + r)

## Шаг, который упёрся в камень, продолжается вдоль него с той же скоростью.
func slide(was: Vector2, next: Vector2, r: float) -> Vector2:
	var s := at(next, r)
	if s.is_empty():
		return next
	var step := was.distance_to(next)
	if step > 40.0:
		return push(next, r)
	var side: Vector2 = s.pos.direction_to(was).orthogonal()
	var turn := 1.0 if side.dot(next - was) >= 0.0 else -1.0
	return s.pos + s.pos.direction_to(was + side * turn * step) * (s.r + r)

## Дерево или камень перед героем тает, чтобы его было видно.
func step(delta: float) -> void:
	var me := world.hero.position
	for s in solids:
		var d: Vector2 = me - s.pos
		var hides: bool = absf(d.x) < s.wide and d.y < 4.0 and d.y > -s.tall
		if hides or s.fade < 1.0:
			s.fade = move_toward(s.fade, 0.4 if hides else 1.0, delta * 5.0)
			s.node.modulate.a = s.fade
