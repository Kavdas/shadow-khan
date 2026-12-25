class_name Unit
extends Node2D
## Общее для героя и врагов: здоровье, статусы, отбрасывание.

var world: World
var max_hp := 100.0
var hp := 100.0
var radius := 18.0
var mass := 1.0
var speed := 100.0
var color := Color.WHITE
var dead := false
var push_vel := Vector2.ZERO
var burn_t := 0.0
var chill_t := 0.0
var stun_t := 0.0
var mark_t := 0.0
var steam_t := 0.0   # до следующего парового взрыва
var flash := 0.0
var facing := Vector2.RIGHT
var clock := 0.0
var gait := 0.0
var last_pos := Vector2.ZERO
var walk_t := 0.0
## 1 - непрозрачен. Крупные враги тают, когда заслоняют героя.
var veil := 1.0
## Последний нарисованный кадр: на нём основан разлёт при гибели.
var seen_tex: Texture2D = null
var seen_cols := 1
var seen_i := 0
const OUTLINE := Color("0e0a16")
var stale := 0.0   # сколько секунд рисунку

func damage(amount: float) -> void:
	if dead or amount <= 0.0:
		return
	hp -= amount
	flash = 0.12
	if hp <= 0.0:
		hp = 0.0
		dead = true

func shove(impulse: Vector2) -> void:
	push_vel = impulse / mass

func step_status(delta: float) -> void:
	clock += delta
	flash = maxf(flash - delta, 0.0)
	chill_t = maxf(chill_t - delta, 0.0)
	stun_t = maxf(stun_t - delta, 0.0)
	mark_t = maxf(mark_t - delta, 0.0)
	steam_t = maxf(steam_t - delta, 0.0)
	if burn_t > 0.0:
		burn_t = maxf(burn_t - delta, 0.0)
		world.count_hit("burn", minf(world.burn_dps() * delta, hp))
		hp -= world.burn_dps() * delta
		if hp <= 0.0:
			hp = 0.0
			dead = true

# --- Рисование. Спрайты из art/: верхний ряд кадры, нижний те же кадры для вспышки. Пиксель = 2 единицы мира ---

const FIRE := preload("res://art/fire_small.png")

func _ready() -> void:
	last_pos = position

func _process(_d: float) -> void:
	visible = world == null or world.seen_by_cam(position, 140.0)
	var moved := position.distance_to(last_pos)
	gait += moved
	walk_t = 0.12 if moved > 0.2 else maxf(walk_t - _d, 0.0)
	last_pos = position
	veil = move_toward(veil, 0.3 if hides_hero() else 1.0, _d * 6.0)
	stale += _d
	if visible and stale >= pace():
		stale = 0.0
		queue_redraw()

## Как часто обновлять рисунок. Двигается узел каждый кадр, а кадры ходьбы у толпы меняются намного реже.
func pace() -> float:
	return 0.0

func hides_hero() -> bool:
	return false

func side_sign() -> float:
	return -1.0 if facing.x < 0.0 else 1.0

func step_frame() -> int:
	return int(gait / 13.0) % 4 if walk_t > 0.0 else 0

## Дыхание на месте: ровно один пиксель.
func bob() -> float:
	return 2.0 if walk_t <= 0.0 and sin(clock * 3.2) > 0.3 else 0.0

func tint() -> Color:
	return Color(Color(0.55, 0.85, 1.25) if chill_t > 0.0 and flash <= 0.0 else Color.WHITE, veil)

func sprite(tex: Texture2D, frames: int, i: int, at := Vector2.ZERO, alpha := 1.0) -> void:
	seen_tex = tex
	seen_cols = frames
	seen_i = i
	var s := tex.get_size() / Vector2(frames, 2.0)
	# Отрицательная ширина отражает рисунок на месте.
	var r := Rect2((at / 2.0).round() * 2.0 + Vector2(-s.x, roundf(radius * 0.45) * 2.0 - s.y * 2.0 + 2.0), Vector2(s.x * 2.0 * side_sign(), s.y * 2.0))
	draw_texture_rect_region(tex, r, Rect2(Vector2(i * s.x, s.y if flash > 0.0 and Save.flash > 0.3 else 0.0), s), Color(tint(), alpha * veil))

## Предмет в руке: grip - точка хвата в пикселях рисунка, остриё смотрит по углу.
func item(tex: Texture2D, at: Vector2, angle: float, grip: Vector2) -> void:
	draw_set_transform(at, angle, Vector2(2, 2 * (-1.0 if cos(angle) < 0.0 else 1.0)))
	draw_texture(tex, -grip, tint())
	draw_set_transform(Vector2.ZERO)

## Тень рисует готовая картинка круга: многоугольник на каждого врага дорог для видеокарты.
func draw_shadow() -> void:
	var half := Vector2(radius * 1.15, radius * 0.46)
	draw_texture_rect(disc(), Rect2(Vector2(0, radius * 0.85) - half, half * 2.0), false, Color(0, 0, 0, 0.4))

## Лёд у ног: пять клиньев. Одна картинка на каждый размер врага вместо пяти многоугольников в кадре.
static var _ice := {}
static func icicles(r: float) -> Texture2D:
	var key := roundi(r)
	if not _ice.has(key):
		var step := r * 0.225   # между клиньями, в пикселях рисунка
		var size := Vector2i(ceili(step * 4.0) + 6, ceili(r * 0.525))
		var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		for i in 5:
			var mid := size.x / 2.0 + (i - 2) * step
			var high := r * (0.35 if i % 2 else 0.525)
			for y in size.y:
				var k := 1.0 - (y + 0.5) / high   # от 1 у земли до 0 на острие
				for x in size.x:
					if k > 0.0 and x + 0.5 > mid + 0.5 - 2.5 * k and x + 0.5 < mid + 0.5 + 2.0 * k:
						img.set_pixel(x, size.y - 1 - y, Color.WHITE)
		_ice[key] = ImageTexture.create_from_image(img)
	return _ice[key]

static var _disc: ImageTexture
static func disc() -> Texture2D:
	if _disc == null:
		var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if Vector2(x - 31.5, y - 31.5).length() < 32.0 else 0.0))
		_disc = ImageTexture.create_from_image(img)
	return _disc

func draw_status() -> void:
	if burn_t > 0.0:
		var n := 3 if radius > 24.0 else 2
		for i in n:
			var f := (int(clock * 12.0) + i * 2) % 6
			draw_texture_rect_region(FIRE, Rect2(Vector2((i - (n - 1) / 2.0) * radius * 0.9 - 10.0, radius * 0.9 - 26.0 - (i % 2) * 8.0).round(), Vector2(20, 30)), Rect2(f * 10, 0, 10, 15), Color(1, 1, 1, 0.9))
	if chill_t > 0.0:
		var ice := icicles(radius)
		var s := ice.get_size() * 2.0
		draw_texture_rect(ice, Rect2((Vector2(-s.x / 2.0, radius * 0.85 - s.y) / 2.0).round() * 2.0, s), false, Color(0.7, 0.92, 1.0, 0.75))
	if mark_t > 0.0:
		var m := Color(1, 0.3, 0.3, 0.9)
		draw_arc(Vector2.ZERO, radius + 10, clock * 2.0, clock * 2.0 + TAU * 0.8, 28, m, 3.0)
		for i in 4:
			var d := Vector2.from_angle(clock * 2.0 + i * TAU / 4.0)
			draw_line(d * (radius + 5), d * (radius + 17), m, 3.0)
	if stun_t > 0.0:
		for i in 3:
			var a := clock * 5.0 + i * TAU / 3.0
			var p := (Vector2(cos(a) * radius * 0.9, -top() + sin(a) * 5) / 2.0).round() * 2.0
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), OUTLINE)
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("fff0a8"))

func top() -> float:
	return radius * 2.0 + 10.0

func draw_bar(c: Color, w: float) -> void:
	var y := roundf(-top() / 2.0) * 2.0 - 8.0
	w = roundf(w / 4.0) * 4.0
	draw_rect(Rect2(-w / 2 - 2, y - 2, w + 4, 8), OUTLINE)
	draw_rect(Rect2(-w / 2, y, w, 4), Color("3a2d55"))
	draw_rect(Rect2(-w / 2, y, ceilf(w / 2.0 * hp / max_hp) * 2.0, 4), c)
