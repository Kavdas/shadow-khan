class_name Shards
extends RefCounted
## Гибель врага: его рисунок рассыпается на пиксели, они падают на землю и гаснут.

const LIMIT := 420
static var cache := {}   # лист и кадр -> где какой цвет
var list: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var off := DisplayServer.get_name() == "headless"   # без экрана рассыпать нечего

static func grains(tex: Texture2D, cols: int, i: int) -> Array:
	var key := "%s:%d" % [tex.resource_path, i]
	if not cache.has(key):
		var out: Array = []
		var img := tex.get_image()
		if img and img.is_compressed():
			img.decompress()
		if img:
			var s := Vector2i(img.get_width() / cols, img.get_height() / 2)
			for y in range(0, s.y, 2):
				for x in range(0, s.x, 2):
					var c := img.get_pixel(i * s.x + x, y)
					if c.a > 0.5 and c.get_luminance() > 0.07:
						out.append([Vector2(x - s.x / 2.0, y - s.y) * 2.0, c])
		cache[key] = out
	return cache[key]

func shatter(e: Unit, n: int, blow := Vector2.ZERO) -> void:
	if off or e.seen_tex == null:
		return
	pour(e.seen_tex, e.seen_cols, e.seen_i, e.position + Vector2(0, e.radius * 0.9), e.side_sign(), n, blow)

func pour(tex: Texture2D, cols: int, i: int, foot: Vector2, side: float, n: int, blow: Vector2, force := 1.0, last := 1.0) -> void:
	if off:
		return
	var all := grains(tex, cols, i)
	for k in mini(n, mini(all.size(), LIMIT - list.size())):
		var g: Array = all[rng.randi() % all.size()]
		var life := rng.randf_range(0.5, 1.0) * last
		list.append({"p": foot + Vector2(g[0].x * side, rng.randf_range(-5, 5)), "z": -g[0].y, "c": g[1], "t": life, "life": life,
			"v": (Vector2(g[0].x * side * 2.6, 0) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10, 90)) * force + blow * rng.randf_range(0.25, 0.6), "up": rng.randf_range(60, 230) * force})

func step(delta: float) -> void:
	if list.is_empty():
		return
	for o in list:
		o.t -= delta
		o.p += o.v * delta
		o.z += o.up * delta
		o.up -= 760.0 * delta
		if o.z < 0.0:
			o.z = 0.0
			o.up *= -0.35
			o.v *= 0.5
	list = list.filter(func(o: Dictionary) -> bool: return o.t > 0.0)

func draw(ci: CanvasItem) -> void:
	for o in list:
		ci.draw_rect(Rect2(((o.p - Vector2(0, o.z)) / 2.0).round() * 2.0 - Vector2(2, 2), Vector2(4, 4)), Color(o.c, minf(o.t / o.life * 2.0, 1.0)))
