class_name Icons
## Пиксельные значки. Порядок в art/icons.png такой же, как в Data: способности, затем награды.

const TEX := preload("res://art/icons.png")
const SIZE := 26

static func draw(ci: CanvasItem, id: String, c: Vector2, zoom: int) -> void:
	var i := Data.ABILITIES.keys().find(id)
	if i < 0:
		i = Data.ABILITIES.size() + Data.UPGRADES.keys().find(id)
	var s := Vector2(SIZE, SIZE) * zoom
	ci.draw_texture_rect_region(TEX, Rect2((c - s / 2.0).round(), s), Rect2(i * SIZE, 0, SIZE, SIZE))
