class_name Finale
extends Node2D
## Гибель босса: он дрожит, сквозь трещины бьёт свет, затем рассыпается целиком.

const BREAK := 1.35
const LENGTH := 2.0
var world: World
var tex: Texture2D
var cols := 7
var side := 1.0
var foot := 0.0
var kind := ""
var t := 0.0
var spill := 0.0
var broken := false

func _init(w: World, b: Boss) -> void:
	world = w
	tex = b.seen_tex if b.seen_tex else Boss.look(b.kind, w.hero.weapon)
	side = b.side_sign()
	foot = b.radius * 0.9
	kind = b.kind
	position = b.position

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if not broken:
		spill -= delta
		if spill <= 0.0:
			spill = 0.11
			world.shake(2.0 + 5.0 * t)
			world.shards.pour(tex, cols, 4, position + Vector2(0, foot), side, 6, Vector2.ZERO, 0.8)
		if t >= BREAK:
			broken = true
			world.shards.pour(tex, cols, 4, position + Vector2(0, foot), side, 330, Vector2.ZERO, 1.9, 1.5)
			world.ring(position, 300.0, Color("f2c14e"))
			world.ring(position, 180.0, Color("fff0a8"))
			world.shake(14.0)
			Sfx.play("fall")
	elif t >= LENGTH:
		queue_free()

func _draw() -> void:
	if broken:
		var k := clampf((t - BREAK) / (LENGTH - BREAK), 0.0, 1.0)
		# Свет гаснет ступенями от белой середины к золотому краю.
		for ring: Array in [[190.0, Color("c98a2b"), 0.16], [120.0, Color("f2c14e"), 0.3], [62.0, Color("fff6d8"), 0.7]]:
			draw_circle(Vector2(0, -20), ring[0] * (0.5 + 0.5 * sqrt(k)), Color(ring[1], ring[2] * pow(1.0 - k, 1.6) * Save.flash))
		return
	var k := t / BREAK
	var s := Vector2(tex.get_width() / float(cols), tex.get_height() / 2.0)
	var jerk := Vector2(2.0 * (1.0 if int(t * 26.0) % 2 else -1.0), 0) if k > 0.15 else Vector2.ZERO
	var lit := Save.flash > 0.3 and fposmod(t * (3.0 + 7.0 * k), 1.0) > 0.6
	for i in 9:
		# Лучи растут один за другим.
		var on := clampf(k * 9.0 - i, 0.0, 1.0)
		if on > 0.0:
			var d := Vector2.from_angle(i * 2.4 + t * 0.3)
			var o := d.orthogonal() * 9.0 * on
			var far := d * (60.0 + 130.0 * on)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -24), Vector2(0, -24) + far + o, Vector2(0, -24) + far - o]), Color(1, 0.86, 0.45, 0.34 * on * (0.4 + 0.6 * Save.flash)))
	draw_set_transform(jerk, 0.0, Vector2(side, 1))
	draw_texture_rect_region(tex, Rect2(Vector2(-s.x, roundf(foot / 2.0) * 2.0 - s.y * 2.0 + 2.0), s * 2.0), Rect2(Vector2(4 * s.x, s.y if lit else 0.0), s))
	draw_set_transform(Vector2.ZERO)
