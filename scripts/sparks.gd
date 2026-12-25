class_name Sparks
extends RefCounted
## Искры, пыль и брызги. Их сотни, поэтому каждое свойство лежит в своём плотном массиве, а не в словаре.

const LIMIT := 500
var count := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var tint := PackedColorArray()
var left := PackedFloat32Array()
var life := PackedFloat32Array()
var size := PackedFloat32Array()

func _init() -> void:
	pos.resize(LIMIT)
	vel.resize(LIMIT)
	tint.resize(LIMIT)
	left.resize(LIMIT)
	life.resize(LIMIT)
	size.resize(LIMIT)

func add(at: Vector2, v: Vector2, c: Color, sec: float, wide: float) -> void:
	if count >= LIMIT:
		return
	pos[count] = at
	vel[count] = v
	tint[count] = c
	left[count] = sec
	life[count] = sec
	size[count] = wide
	count += 1

func step(delta: float) -> void:
	var i := 0
	while i < count:
		var t := left[i] - delta
		if t <= 0.0:
			# На место погасшей встаёт последняя: её очередь сейчас же.
			count -= 1
			pos[i] = pos[count]
			vel[i] = vel[count]
			tint[i] = tint[count]
			left[i] = left[count]
			life[i] = life[count]
			size[i] = size[count]
			continue
		left[i] = t
		var v := vel[i]
		pos[i] += v * delta
		vel[i] = v * 0.93
		i += 1

func draw(ci: CanvasItem, seen: Rect2) -> void:
	for i in count:
		var p := pos[i]
		if not seen.has_point(p):
			continue
		var k := left[i] / life[i]
		var r := maxf(roundf(size[i] * k), 1.0) * 2.0
		var c := tint[i]
		c.a = minf(k * 2.0, 1.0)
		ci.draw_rect(Rect2((p / 2.0).round() * 2.0 - Vector2(r, r) / 2.0, Vector2(r, r)), c)
