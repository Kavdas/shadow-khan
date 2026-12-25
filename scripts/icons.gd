class_name Icons
## Пиксельные значки. Порядок в art/icons.png такой же, как в Data: способности, награды, предметы, легендарные предметы, трофеи.

const TEX := preload("res://art/icons.png")
const SIZE := 26
static var order: Array = Data.ABILITIES.keys() + Data.UPGRADES.keys() + Data.ITEMS + Data.RECIPES.keys() + Data.TROPHIES

static func draw(ci: CanvasItem, id: String, c: Vector2, zoom: int) -> void:
	var i := order.find(Data.FILLERS.get(id, id))
	var s := Vector2(SIZE, SIZE) * zoom
	ci.draw_texture_rect_region(TEX, Rect2((c - s / 2.0).round(), s), Rect2(i * SIZE, 0, SIZE, SIZE))
