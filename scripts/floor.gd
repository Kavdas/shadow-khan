class_name Floor
extends Sprite2D
## Земля арены (art/ground.png) и факелы. Один пиксель рисунка = 2 единицы мира.

const TEX := preload("res://art/ground.png")
const TORCH := preload("res://art/torch.png")
const TORCHES: Array[Vector2] = [Vector2(92, 128), Vector2(1188, 128), Vector2(92, 572), Vector2(1188, 572)]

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

func _init() -> void:
	texture = TEX
	centered = false
	position = Vector2(-40, -40)
	scale = Vector2(2, 2)
	z_index = -10

func _draw() -> void:
	for t in TORCHES:
		draw_texture(TORCH, (t - position) / 2.0 - Vector2(7, 9))
