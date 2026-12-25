class_name Weather
extends Node2D
## Погода девяти земель. Всё считается от времени и номера частицы, поэтому случайность боя не тратится.
## Вид: сколько частиц, цвета, скорость, покачивание, размер.

const SORTS := [
	{"n": 34, "c": ["9fd86b", "f2c14e"], "v": Vector2(46, 14), "sway": 16.0, "size": 2.0, "a": 0.5},
	{"n": 90, "c": ["f5ecd8", "bfe9ff"], "v": Vector2(-34, 74), "sway": 14.0, "size": 4.0, "a": 0.75},
	{"n": 40, "c": ["e0523f", "f2c14e"], "v": Vector2(26, -44), "sway": 12.0, "size": 2.0, "a": 0.7},
	{"n": 18, "c": ["5fd6b8", "8fdcff"], "v": Vector2(10, -10), "sway": 20.0, "size": 2.0, "a": 0.5, "fog": Color(0.55, 0.8, 0.85, 0.15)},
	{"n": 34, "c": ["d3b0ff", "9fd86b"], "v": Vector2(8, -9), "sway": 34.0, "size": 4.0, "a": 0.6, "blink": true},
	{"n": 60, "c": ["ff8a3d", "ffe08a"], "v": Vector2(38, -92), "sway": 12.0, "size": 4.0, "a": 0.85},
	{"n": 64, "c": ["6d6a85", "aaa6bd"], "v": Vector2(84, 40), "sway": 10.0, "size": 4.0, "a": 0.45},
	{"n": 34, "c": ["d3b0ff", "f5ecd8"], "v": Vector2(0, -26), "sway": 8.0, "size": 4.0, "a": 0.7, "blink": true},
	{"n": 56, "c": ["a32a35", "ff8a3d"], "v": Vector2(-22, -60), "sway": 16.0, "size": 4.0, "a": 0.7}]
const ROOM := Vector2(1340, 780)
var world: World
var tints: Array[Color] = []
var fog_tex := Floor.radial(Color.WHITE, Color(1, 1, 1, 0))

func _init(w: World) -> void:
	world = w
	z_index = 8

func _process(_d: float) -> void:
	visible = world.chapter >= 0
	if visible:
		queue_redraw()

func _draw() -> void:
	var o: Dictionary = SORTS[world.chapter]
	var t := world.time
	if tints.is_empty():
		for c: String in o.c:
			tints.append(Color(c))
	if o.has("fog"):
		for i in 7:
			var p := _wrap(Vector2(i * 431.0, i * 197.0) + Vector2(16.0 + i * 3.0, 3.0) * t, Vector2(1900, 1000)) - Vector2(280, 110)
			var s := Vector2(620, 230) * (1.0 + 0.12 * (i % 3))
			draw_texture_rect(fog_tex, Rect2(world.cam + p - s / 2.0, s), false, o.fog)
	var flow: Vector2 = o.v
	var sway: float = o.sway
	var blink: bool = o.has("blink")
	for i in int(o.n):
		var pace := 0.7 + 0.6 * fposmod(i * 0.618, 1.0)
		var p := _wrap(Vector2(i * 377.0, i * 211.0) + flow * pace * t + Vector2(sin(t * 1.3 + i) * sway, 0), ROOM) - Vector2(30, 30)
		var a: float = o.a * (0.5 + 0.5 * sin(t * 2.0 + i * 1.9) if blink else 0.55 + 0.45 * sin(i * 2.7))
		var s: float = o.size if i % 3 else maxf(o.size - 2.0, 2.0)
		draw_rect(Rect2(((world.cam + p) / 2.0).round() * 2.0, Vector2(s, s)), Color(tints[i % 2], a))

## Частица привязана к миру, а не к экрану: при беге погода не едет следом за камерой.
func _wrap(p: Vector2, room: Vector2) -> Vector2:
	return (p - world.cam).posmodv(room)
