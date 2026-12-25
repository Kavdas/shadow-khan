class_name Toast
extends Control
## Плашка о подвиге, поручении или новом звании. Показывает новости летописи по одной.

const SEC := 3.4
var now := {}
var t := 0.0
## Идёт ли бой: тогда плашка стоит под мини-картой, иначе в верхнем углу.
var low := false
var box := Hud.box(Hud.SLOT_ON, 8)

func _process(d: float) -> void:
	if now.is_empty():
		if Chronicle.fresh.is_empty():
			return
		now = Chronicle.fresh.pop_front()
		t = SEC
		Sfx.play("win", 1.5)
	t -= d
	if t <= 0.0:
		now = {}
	queue_redraw()

func _draw() -> void:
	if now.is_empty():
		return
	var slide := clampf(minf(SEC - t, t) * 5.0, 0.0, 1.0)
	var wide := maxf(Hud.SMALL.get_string_size(now.what, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 36.0, 300.0)
	var r := Rect2(1268 - wide * slide, 254 if low else 12, wide, 66)
	r.position = r.position.round()
	draw_style_box(box, r)
	draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(5, r.size.y - 12)), {"FEAT": Color("f2c14e"), "TASK": Color("5fd6b8"), "RANK": Color("d3b0ff"), "GIFT": Color("8fdcff")}[now.kind])
	draw_string(Hud.SMALL, r.position + Vector2(22, 27), tr("TOAST_" + now.kind), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("aaa6bd"))
	draw_string(Hud.SMALL, r.position + Vector2(22, 51), now.what, HORIZONTAL_ALIGNMENT_LEFT, 398, 18, Color("f5ecd8"))
	if now.gold > 0:
		draw_string(Hud.SMALL, r.position + Vector2(r.size.x - 114, 27), "+%d" % now.gold, HORIZONTAL_ALIGNMENT_RIGHT, 76, 18, Color("f2c14e"))
		draw_texture_rect(World.GOLD[2], Rect2(r.position + Vector2(r.size.x - 32, 11), Vector2(18, 18)), false)
