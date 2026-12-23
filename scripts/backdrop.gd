class_name Backdrop
extends Control
## Картина главного меню (art/menu.png) и то, что на ней живёт: искры, звёзды, окна юрт, глаза хана.

const TEX := preload("res://art/menu.png")
const DAWN := preload("res://art/menu_dawn.png")
var t := 0.0
## На экранах поверх картины фон притушен.
var dim := 0.0

## Кто прошёл историю, видит в меню рассвет.
static func dawn() -> bool:
	return Save.cleared >= Data.STORY_LENGTH

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(roundf(x) * 2.0, roundf(y) * 2.0, w * 2.0, h * 2.0), c)

func _draw() -> void:
	if dawn():
		_dawn()
	else:
		_night()
	if dim > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(Color("120c1c"), dim))

## Птицы над степью и пылинки в тёплом воздухе.
func _dawn() -> void:
	draw_texture_rect(DAWN, Rect2(0, 0, 1280, 720), false)
	# Тёмная полоса под золотом и подсказками, чтобы их было видно на траве.
	_px(0, 314, 640, 46, Color(Color("120c1c"), 0.6))
	for i in 7:
		var x := fposmod(i * 113.0 + t * (9.0 + i % 3 * 2.0), 760.0) - 60.0
		var y := 70.0 + (i * 37) % 90 + sin(t * 0.6 + i) * 5.0
		var up := roundf(sin(t * 6.0 + i * 1.7) * 2.0)
		for s: float in [-1.0, 1.0]:
			_px(x + s * 2.0, y - up * 0.5, 2, 1, Color("2b1a33"))
			_px(x + s * 4.0, y - up, 2, 1, Color("2b1a33"))
		_px(x, y, 1, 1, Color("2b1a33"))
	for i in 30:
		var life := fposmod(t * (0.05 + (i % 5) * 0.01) + i * 0.137, 1.0)
		var x := fposmod(i * 73.0, 640.0) + sin(t * 0.5 + i) * 14.0 + life * 30.0
		_px(x, 345.0 - life * 200.0, 1, 1, Color(Color("fff0a8"), sin(life * PI) * 0.8))

func _night() -> void:
	draw_texture_rect(TEX, Rect2(0, 0, 1280, 720), false)
	for i in 14:
		var tw := sin(t * 1.7 + i * 2.1)
		if tw > 0.55:
			var p := Vector2(fposmod(i * 97.0 + 23.0, 300.0), fposmod(i * 61.0 + 9.0, 180.0))
			_px(p.x, p.y, 1, 1, Color("fff0a8"))
			if tw > 0.9:
				_px(p.x - 1, p.y, 3, 1, Color("d3b0ff"))
				_px(p.x, p.y - 1, 1, 3, Color("d3b0ff"))
	# Туман ползёт у подножия гор.
	for i in 9:
		var x := fposmod(i * 131.0 + t * (5.0 + i % 3 * 3.0), 820.0) - 140.0
		_px(x, 262 + (i * 7) % 22, 90 + (i * 37) % 60, 1 + i % 2, Color(Color("5b2f8f"), 0.35))
	# Глаза хана разгораются.
	var e := 0.5 + 0.5 * sin(t * 1.3)
	for s: float in [-1.0, 1.0]:
		_px(455 + s * 7 - 2, 142, 4, 2, Color(Color("fff0a8"), e))
		_px(455 + s * 7 - 4, 141, 8, 4, Color(Color("e0523f"), e * 0.35))
	for p: Vector2 in [Vector2(56, 299), Vector2(116, 303), Vector2(570, 297)]:
		_px(p.x, p.y, 6, 8, Color(Color("e0523f"), 0.25 + 0.25 * sin(t * 7.0 + p.x) * sin(t * 3.1)))
	for i in 34:
		var life := fposmod(t * (0.09 + (i % 5) * 0.02) + i * 0.137, 1.0)
		var x := fposmod(i * 73.0, 640.0) + sin(t * 0.8 + i) * 10.0 + life * 40.0
		var c := Color("fff0a8") if life < 0.25 else (Color("f2c14e") if life < 0.5 else (Color("e0523f") if life < 0.75 else Color("a32a35")))
		var s := 2.0 if i % 4 == 0 and life < 0.6 else 1.0
		_px(x, 345.0 - life * 260.0, s, s, Color(c, 1.0 - life * 0.6))
