class_name Hud
extends Control
## Полоса здоровья, способности, волна и очки.

const SLOT := 68.0
var world: World
## Обучение: 0 бег, 1 стена, 2 крюк, 3 похвала, 4 пройдено. Показывается, пока игрок не сделал первое комбо.
var lesson := 4
var praise := 0.0
const SLOT_ON := preload("res://art/ui_slot.png")
const SLOT_OFF := preload("res://art/ui_slot_off.png")
const INK := Color("120c1c")
const CREAM := Color("f5ecd8")
const GOLD := Color("f2c14e")
var font := ThemeDB.fallback_font
const SMALL := preload("res://fonts/small.ttf")

static func box(tex: Texture2D, margin: float, pad := 10.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(pad)
	return sb

var lit := box(SLOT_ON, 8)
var plain := box(SLOT_OFF, 8)

## Полоса из делений: каждое деление ровно в несколько пикселей.
func _bar(r: Rect2, k: float, dark: Color, mid: Color, light: Color) -> void:
	draw_style_box(lit, r)
	var inner := r.grow(-6)
	draw_rect(inner, INK)
	var w := floorf(inner.size.x * k / 2.0) * 2.0
	draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), mid)
	draw_rect(Rect2(inner.position, Vector2(w, 4)), light)
	draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 4), Vector2(w, 4)), dark)
	for x in range(20, int(inner.size.x), 20):
		draw_rect(Rect2(inner.position + Vector2(x, 0), Vector2(2, inner.size.y)), Color(INK, 0.45))

func _process(_d: float) -> void:
	step_lesson(_d)
	queue_redraw()

func _text(pos: Vector2, s: String, size_px: int, c: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face: Font = SMALL if size_px == 18 else font
	draw_string_outline(face, pos, s, align, width, size_px, 8, INK)
	draw_string(face, pos, s, align, width, size_px, c)

func _draw() -> void:
	if world == null:
		return
	var h := world.hero
	_floating()
	var names := Binds.names()
	var boss := world.boss
	_xp()
	_text(Vector2(24, 50), tr("LEVEL") % world.level, 22, CREAM)
	_text(Vector2(956, 50), tr("KILLS") % world.kills, 22, GOLD, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(956, 78), tr("SCORE") % world.score, 18, CREAM, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	if world.chapter >= 0:
		_text(Vector2(24, 78), tr("FOREVER") if world.forever else tr("CH_%d" % world.chapter), 18, Color("d3b0ff"))
		if boss == null:
			var left := maxf(world.boss_at - world.t, 0.0)
			var soon := left < 15.0 and sin(world.time * 8.0) > 0.0
			_text(Vector2(540, 54), clock(world.t), 33, Color("e0523f") if soon else CREAM, 200, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(440, 78), tr("BOSS_IN") % clock(left), 18, Color("aaa6bd"), 400, HORIZONTAL_ALIGNMENT_CENTER)
	if boss and not boss.dead:
		_boss(boss)
	elif lesson < 4:
		_lesson(names)
	elif world.news_t > 0.0:
		_hint(tr("NEW_" + world.news))
	var low := h.hp <= h.max_hp * 0.3
	_bar(Rect2(50, 640, 336, 36), h.hp / h.max_hp, Color("5e1a2b") if low else Color("12464f"), Color("a32a35") if low else Color("1f8a84"), Color("e0523f") if low else Color("5fd6b8"))
	_text(Vector2(50, 666), "%d / %d" % [ceili(h.hp), roundi(h.max_hp)], 22, CREAM, 336, HORIZONTAL_ALIGNMENT_CENTER)
	for i in world.bag.size():
		var r := Rect2(50 + i * 58, 584, 52, 52)
		draw_style_box(lit if world.bag[i] in Data.RECIPES else plain, r)
		Icons.draw(self, world.bag[i], r.get_center(), 1)
	for i in 4:
		var r := Rect2(480 + i * 82, 624, SLOT, SLOT)
		var id := h.slots[i]
		var ready := id != "" and h.cds[i] <= 0.0
		draw_style_box(lit if ready else plain, r)
		if id != "":
			Icons.draw(self, id, r.get_center() + Vector2(2, 4), 2)
			if h.cds[i] > 0.0:
				var k := h.cds[i] / h.cooldown_of(i)
				draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(SLOT - 12, roundf((SLOT - 12) * k / 2.0) * 2.0)), Color(INK, 0.78))
				_text(r.position + Vector2(0, 44), "%.1f" % h.cds[i], 22, CREAM, SLOT, HORIZONTAL_ALIGNMENT_CENTER)
			pips(self, Vector2(r.get_center().x, r.end.y + 8), world, id)
			if world.is_super(id):
				draw_rect(r.grow(2), Color(Data.ABILITIES[id].color, 0.65 + 0.35 * sin(world.time * 5.0)), false, 4.0)
		_text(r.position + Vector2(7, 18), names[i], 18, GOLD if ready else Color("aaa6bd"))

## Уровень способности: ромбики под значком, у супер-версии все горят её цветом.
static func pips(ci: CanvasItem, at: Vector2, w: World, id: String) -> void:
	var level := w.skill_level(id)
	for k in Data.SKILL_MAX:
		var c := at + Vector2((k - (Data.SKILL_MAX - 1) / 2.0) * 13.0, 0)
		var on: Color = Data.ABILITIES[id].color if w.is_super(id) else GOLD
		ci.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), INK)
		ci.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), on if k < level else Color("3a2d55"))

## Числа урона и названия комбо рисуются поверх мира в полном разрешении, чтобы их было легко читать.
func _floating() -> void:
	for t in world.texts:
		if not world.seen_by_cam(t.pos, 0.0):
			continue
		var a: float = clampf(t.t * 3.0, 0.0, 1.0)
		var px: int = 22 if t.size < 26 else 33
		var w := font.get_string_size(t.s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := Vector2(clampf(t.pos.x - world.cam.x - w / 2, 8, 1272 - w), t.pos.y - world.cam.y).round()
		draw_string_outline(font, at, t.s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(INK, a))
		draw_string(font, at, t.s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(t.c, a))

func step_lesson(d: float) -> void:
	if world == null or not world.running:
		return
	if lesson == 0 and world.hero.gait > 150.0:
		lesson = 1
	if lesson == 1 and not world.walls.is_empty():
		lesson = 2
	if lesson == 3:
		praise -= d
		if praise <= 0.0:
			lesson = 4

func combo_done() -> void:
	if lesson < 3:
		lesson = 3
		praise = 5.0

func _lesson(names: Array) -> void:
	var slot := -1
	match lesson:
		0: _hint(tr("LESSON_MOVE_" + Save.scheme))
		1: slot = world.hero.slots.find("wall")
		2: slot = world.hero.slots.find("hook")
		3: _hint(tr("LESSON_DONE"))
	if slot >= 0:
		_hint(tr("LESSON_WALL" if lesson == 1 else "LESSON_HOOK") % names[slot])
		if sin(world.time * 7.0) > 0.0:
			draw_rect(Rect2(476 + slot * 82, 620, SLOT + 8, SLOT + 8), Color("fff0a8"), false, 4.0)

## Подсказка справа от способностей.
func _hint(s: String) -> void:
	var at := Vector2(836, 642)
	draw_multiline_string_outline(SMALL, at, s, HORIZONTAL_ALIGNMENT_LEFT, 400, 18, -1, 8, INK)
	draw_multiline_string(SMALL, at, s, HORIZONTAL_ALIGNMENT_LEFT, 400, 18, -1, Color("5fd6b8"))

static func clock(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

## Опыт: тонкая полоса во всю ширину сверху.
func _xp() -> void:
	var k := clampf(world.xp / Data.xp_need(world.level), 0.0, 1.0)
	draw_rect(Rect2(0, 0, 1280, 18), INK)
	draw_rect(Rect2(2, 2, 1276, 14), Color("2e1a52"))
	var w := floorf(1276 * k / 2.0) * 2.0
	draw_rect(Rect2(2, 2, w, 14), Color("c98a2b"))
	draw_rect(Rect2(2, 2, w, 4), Color("fff0a8"))
	for i in range(1, 20):
		draw_rect(Rect2(i * 64, 2, 2, 14), Color(INK, 0.5))

func _boss(b: Boss) -> void:
	var open := b.shield <= 0
	_text(Vector2(240, 40), tr("BOSS_OPEN") if open else tr("HINT_" + b.kind), 18, Color("ffe08a") if open else Color("c9b8ff"), 800, HORIZONTAL_ALIGNMENT_CENTER)
	_bar(Rect2(386, 50, 508, 32), b.hp / b.max_hp, Color("5e1a2b") if open else Color("2e1a52"), Color("e0523f") if open else Color("5b2f8f"), Color("fff0a8") if open else Color("9a5fe0"))
	draw_rect(Rect2(638, 52, 4, 28), GOLD)
	for i in Boss.SHIELD_MAX:
		var c := Vector2(912 + i * 22, 66)
		for k: Array in [[12, INK], [9, Color("9a5fe0") if i < b.shield else Color("3a2d55")], [4, Color("d3b0ff") if i < b.shield else Color("221a33")]]:
			var s: float = k[0]
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), k[1])
