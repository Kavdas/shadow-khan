class_name Floor
extends Sprite2D
## Земля главы (art/ground_N.png) и факелы. Один пиксель рисунка = 2 единицы мира.

const TEX: Array[Texture2D] = [preload("res://art/ground_1.png"), preload("res://art/ground_2.png"), preload("res://art/ground_3.png"),
	preload("res://art/ground_4.png"), preload("res://art/ground_5.png"), preload("res://art/ground_6.png"),
	preload("res://art/ground_7.png"), preload("res://art/ground_8.png"), preload("res://art/ground_9.png")]
const TORCH := preload("res://art/torch.png")
const TORCHES: Array[Vector2] = [
	Vector2(92, 128), Vector2(2708, 128), Vector2(92, 1610), Vector2(2708, 1610),
	Vector2(1180, 700), Vector2(1620, 700), Vector2(1180, 1020), Vector2(1620, 1020),
	Vector2(540, 250), Vector2(540, 590), Vector2(2240, 1150), Vector2(2240, 1480),
	Vector2(2280, 270), Vector2(2280, 610), Vector2(560, 1170), Vector2(560, 1500),
	Vector2(1400, 128), Vector2(1400, 1610)]

## Круг света для костров, факелов и магии.
static func radial(inner: Color, outer: Color, steps := 24) -> GradientTexture2D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var at := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in steps + 1:
		at.append(i / float(steps))
		cols.append(inner.lerp(outer, smoothstep(0.0, 1.0, i / float(steps))))
	g.offsets = at
	g.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t

## Факелы, которые горят сейчас. На поединке те, что внутри, переходят на углы круга.
var torches: Array[Vector2] = TORCHES

func fence(r: Rect2) -> void:
	torches = TORCHES
	if r.has_area():
		torches = TORCHES.filter(func(at: Vector2) -> bool: return not r.grow(60.0).has_point(at))
		var o := r.grow(-34.0)
		torches.append_array([o.position, Vector2(o.end.x, o.position.y), Vector2(o.position.x, o.end.y), o.end] as Array[Vector2])
	queue_redraw()

func _init(chapter := 0) -> void:
	texture = TEX[chapter]
	centered = false
	position = Vector2(-40, -40)
	scale = Vector2(2, 2)
	z_index = -10

func _draw() -> void:
	for at in torches:
		draw_texture(TORCH, (at - position) / 2.0 - Vector2(7, 9))
