class_name Hud
extends Control
## Полоса здоровья, способности, волна и очки.

const SLOT := 68.0
const PACE := 0.05
var world: World
## Интерфейс в два слоя. Быстрый рисует каждый кадр то, что движется вместе с миром: числа урона, стрелки, босса.
## Доска поверх него (карта, счёт, способности) обновляется 20 раз в секунду: глазу хватает, а работы втрое меньше.
var board: Hud = null
var is_board := false
var wait := 0.0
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

func _ready() -> void:
	if is_board:
		return
	board = Hud.new()
	board.is_board = true
	board.world = world
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(board)

func _process(_d: float) -> void:
	if is_board:
		wait -= _d
		if wait > 0.0:
			return
		wait = PACE
	else:
		step_lesson(_d)
	queue_redraw()

func _text(pos: Vector2, s: String, size_px: int, c: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if size_px == 18 and Save.big:
		size_px = 22
	var face: Font = SMALL if size_px == 18 else font
	draw_string_outline(face, pos, s, align, width, size_px, 8, INK)
	draw_string(face, pos, s, align, width, size_px, c)

func _draw() -> void:
	if world == null:
		return
	if is_board:
		_draw_board()
		return
	_floating()
	_intro()
	if world.bounds == World.ARENA:
		_edge_arrows()
	if world.boss and not world.boss.dead:
		_boss(world.boss)
	elif lesson < 4:
		_lesson(Binds.names())
	elif world.news_t > 0.0:
		_hint(tr("NEW_" + world.news) % world.news_args)

func _draw_board() -> void:
	var h := world.hero
	var names := Binds.names()
	var boss := world.boss
	_xp()
	_text(Vector2(24, 50), tr("LEVEL") % world.level, 22, CREAM)
	var top := 50.0
	if world.bounds == World.ARENA:
		_map(Rect2(1040, 28, 216, 125))
		top = 178.0
	_text(Vector2(956, top), tr("GOLD") % world.purse(), 18, GOLD, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(956, top + 22), tr("KILLS") % world.kills, 18, CREAM, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(956, top + 44), tr("SCORE") % world.score, 18, Color("aaa6bd"), 300, HORIZONTAL_ALIGNMENT_RIGHT)
	if world.chapter >= 0:
		_text(Vector2(24, 78), tr("ASCENT_HUD") % [world.ascent.stage, world.ascent.tier + 1, Data.TIERS] if world.ascent else tr("FOREVER") if world.forever else tr("CH_%d" % world.chapter), 18, Color("d3b0ff"))
		var row := 136.0 if boss else 102.0   # на поединке ниже подсказки
		if world.ascent and world.ascent.danger != "":
			_text(Vector2(24, row), tr("PERIL_" + world.ascent.danger), 18, Color("e0523f"))
		elif world.places.curse != "":
			_text(Vector2(24, row), tr("CURSE_" + world.places.curse), 18, Color("e0523f"))
			row += 24.0
		if not world.oaths.is_empty():
			_text(Vector2(24, row), tr("OATHS_HUD") % [world.oaths.size(), roundi((world.vow() - 1.0) * 100.0)], 18, Color("aaa6bd"))
		if world.ascent:
			if boss == null and world.farewell <= 0.0 and world.ascent.state == "fight":
				_task(world.ascent)
		elif boss == null and world.farewell <= 0.0:
			var left := maxf(world.boss_at - world.t, 0.0)
			var soon := left < 15.0 and sin(world.time * 8.0) > 0.0
			_text(Vector2(540, 54), clock(world.t), 33, Color("e0523f") if soon else CREAM, 200, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(440, 78), tr("BOSS_IN") % clock(left), 18, Color("aaa6bd"), 400, HORIZONTAL_ALIGNMENT_CENTER)
	var low := h.hp <= h.max_hp * 0.3
	_bar(Rect2(50, 640, 336, 36), h.hp / h.max_hp, Color("5e1a2b") if low else Color("12464f"), Color("a32a35") if low else Color("1f8a84"), Color("e0523f") if low else Color("5fd6b8"))
	_text(Vector2(50, 666), "%d / %d" % [ceili(h.hp), roundi(h.max_hp)], 22, CREAM, 336, HORIZONTAL_ALIGNMENT_CENTER)
	_buffs()
	for i in world.bag.size():
		var r := Rect2(50 + i * 58, 584, 52, 52)
		draw_style_box(lit if world.bag[i] in Data.RECIPES else plain, r)
		Icons.draw(self, world.bag[i], r.get_center() - Vector2(0, 2), 1)
		rank_pips(self, Vector2(r.get_center().x, r.end.y - 7), world.rank(world.bag[i]))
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
			need_badge(self, r, world, id)
			if world.is_super(id):
				draw_rect(r.grow(2), Color(Data.ABILITIES[id].color, 0.65 + 0.35 * sin(world.time * 5.0)), false, 4.0)
		else:
			# Свободное место: его займёт способность со следующего уровня.
			_text(r.position + Vector2(0, 48), "+", 33, Color("6d6a85"), SLOT, HORIZONTAL_ALIGNMENT_CENTER)
		_text(r.position + Vector2(7, 18), names[i], 18, GOLD if ready else Color("aaa6bd"))

## Действующие руны и друг рядом: значок и сколько секунд осталось.
func _buffs() -> void:
	var at := Vector2(50, 524 if not world.bag.is_empty() else 584)
	for id: String in world.places.buffs:
		var r := Rect2(at, Vector2(52, 52))
		draw_style_box(lit, r)
		Places.draw_rune(self, id, r.get_center() - Vector2(0, 2), 2.0)
		_left(r, world.places.buffs[id], Data.RUNES[id].color)
		at.x += 58.0
	if not world.places.ally.is_empty():
		var r := Rect2(at, Vector2(52, 52))
		draw_style_box(plain, r)
		var face: Texture2D = world.places.ally.node.texture
		draw_texture_rect_region(face, Rect2(r.position + Vector2(10, 6), Vector2(32, 34)), Rect2(6, 4, 16, 17))
		_left(r, world.places.ally.t, Color("5fd6b8"))

func _left(r: Rect2, sec: float, c: Color) -> void:
	_text(r.position + Vector2(0, 50), str(ceili(sec)), 18, c, r.size.x - 4.0, HORIZONTAL_ALIGNMENT_RIGHT)

## Уровень способности: ромбики под значком, у супер-версии все горят её цветом.
static func pips(ci: CanvasItem, at: Vector2, w: World, id: String) -> void:
	var level := w.skill_level(id)
	for k in Data.SKILL_MAX:
		var c := at + Vector2((k - (Data.SKILL_MAX - 1) / 2.0) * 13.0, 0)
		var on: Color = Data.ABILITIES[id].color if w.is_super(id) else GOLD
		ci.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), INK)
		ci.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), on if k < level else Color("3a2d55"))

## В углу значок предмета, которого не хватает до супер-версии.
static func need_badge(ci: CanvasItem, r: Rect2, w: World, id: String) -> void:
	if not w.lacks_key(id):
		return
	var b := Rect2(r.end.x - 26, r.position.y - 8, 32, 32)
	ci.draw_rect(b, INK)
	ci.draw_rect(b.grow(-2), Color("e0523f"), false, 2.0)
	Icons.draw(ci, Data.KEYS[id], b.get_center(), 1)

## Уровень предмета: до трёх ромбиков.
static func rank_pips(ci: CanvasItem, at: Vector2, rank: int) -> void:
	for k in Data.RANK_MAX:
		var c := at + Vector2((k - 1) * 12.0, 0)
		ci.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), INK)
		ci.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), Color("8fdcff") if k < rank else Color("3a2d55"))

## Мини-карта: герой, экран, враги точками, вожаки и сундуки золотом.
func _map(r: Rect2) -> void:
	draw_style_box(plain, r.grow(6))
	draw_rect(r, Color(INK, 0.72))
	var k := r.size / World.ARENA.size
	var put := func(p: Vector2) -> Vector2: return (r.position + (p - World.ARENA.position) * k).clamp(r.position, r.end).round()
	var a: Vector2 = put.call(world.cam)
	var b: Vector2 = put.call(world.cam + World.VIEW)
	draw_rect(Rect2(a, b - a), Color(CREAM, 0.35), false, 2.0)
	if world.scenery.on:
		for s in world.scenery.solids:
			if not s.off:
				draw_rect(Rect2(put.call(s.pos) - Vector2(2, 2), Vector2(4, 4)), Color("55447a"))
	for e in world.enemies:
		if not e.elite:
			draw_rect(Rect2(put.call(e.position) - Vector2(1, 1), Vector2(2, 2)), Color("b0486a"))
	if world.ascent:
		var hill := world.ascent
		if hill.state == "fight" and hill.road.task == "race":
			var x: float = put.call(Vector2(hill.wall_x, 0)).x
			draw_rect(Rect2(r.position.x, r.position.y, x - r.position.x, r.size.y) if hill.wall_dir > 0.0 else Rect2(x, r.position.y, r.end.x - x, r.size.y), Color(Color("5b2f8f"), 0.8))
		for p in hill.seals.slice(0, 1):
			_gem(put.call(p), 5.0, GOLD, GOLD)
		if hill.fire:
			_gem(put.call(hill.fire.position), 7.0, Color("ffb347"), CREAM)
	for s in world.places.spots:
		Places.draw_mark(self, s.id, put.call(s.pos))
	if not world.places.rune.is_empty() and sin(world.time * 8.0) > -0.6:
		_gem(put.call(world.places.rune.pos), 7.0, Data.RUNES[world.places.rune.id].color, CREAM)
	for d in world.drops:
		if d.what == "chest":
			draw_texture_rect(World.CHEST, Rect2(put.call(d.pos) - Vector2(8, 7), Vector2(16, 14)), false)
		elif d.what == "kazy":
			draw_texture_rect(World.KAZY, Rect2(put.call(d.pos) - Vector2(8, 6), Vector2(16, 11)), false)
		elif d.what == "kumis":
			draw_rect(Rect2(put.call(d.pos) - Vector2(2, 2), Vector2(4, 4)), Color("9fd86b"))
	var pulse := 1.0 + 0.25 * sin(world.time * 6.0)
	for e in world.enemies:
		if e.elite:
			_gem(put.call(e.position), 8.0 * pulse, GOLD, Color("a32a35"))
	_gem(put.call(world.hero.position), 6.0, Color("5fd6b8"), Color("5fd6b8"))

func _gem(c: Vector2, s: float, rim: Color, core: Color) -> void:
	for part: Array in [[s + 2.0, INK], [s, rim], [s * 0.5, core]]:
		var q: float = part[0]
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)]), part[1])

## Стрелки на краю экрана ведут к вожакам и сундукам, которых не видно.
func _edge_arrows() -> void:
	var goals: Array[Vector2] = []
	var looks: Array[Texture2D] = []
	var hurt := world.hero.hp < world.hero.max_hp * Data.FOOD_LOW
	var meal := {}
	for e in world.enemies:
		if e.elite:
			goals.append(e.position)
			looks.append(null)
	for d in world.drops:
		if d.what == "chest":
			goals.append(d.pos)
			looks.append(World.CHEST)
		elif d.what == "kazy" and hurt and (meal.is_empty() or d.pos.distance_to(world.hero.position) < meal.pos.distance_to(world.hero.position)):
			meal = d
	if not meal.is_empty():
		goals.append(meal.pos)
		looks.append(World.KAZY)
	var rune := world.places.rune
	if not rune.is_empty():
		goals.append(rune.pos)
		looks.append(Places.RUNE)
	if world.ascent:
		for p in world.ascent.goals():
			goals.append(p)
			looks.append(null)
	var mid := World.VIEW / 2.0
	for i in goals.size():
		var p := goals[i]
		if world.seen_by_cam(p, -10.0):
			continue
		var dir := (p - world.cam - mid).normalized()
		var span := Vector2(590, 236)
		var at := mid + Vector2(0, -20) + dir * minf(span.x / maxf(absf(dir.x), 0.001), span.y / maxf(absf(dir.y), 0.001))
		if at.y < 250.0:
			at.x = minf(at.x, 1006.0)   # не заезжаем на карту
		var side := dir.orthogonal()
		for part: Array in [[17.0, INK], [12.0, Color("9fd86b") if looks[i] == World.KAZY else Data.RUNES[rune.id].color if looks[i] == Places.RUNE else GOLD]]:
			var q: float = part[0]
			draw_colored_polygon(PackedVector2Array([at + dir * q * 1.2, at - dir * q * 0.7 + side * q, at - dir * q * 0.7 - side * q]), part[1])
		# Рядом со стрелкой то, к чему она ведёт.
		var back := at - dir * 34.0
		if looks[i] == Places.RUNE:
			Places.draw_rune(self, rune.id, back, 1.0)
		elif looks[i]:
			var s := looks[i].get_size() * 2.0
			draw_texture_rect(looks[i], Rect2((back - s / 2.0).round(), s), false)
		else:
			_gem(back, 9.0, GOLD, Color("a32a35"))

## Числа урона и названия комбо рисуются поверх мира в полном разрешении, чтобы их было легко читать.
func _floating() -> void:
	for t in world.texts:
		if not world.seen_by_cam(t.pos, 0.0):
			continue
		var a: float = clampf(t.t * 3.0, 0.0, 1.0)
		var px: int = (22 if t.size < 26 else 33) + (11 if Save.big else 0)
		var w := font.get_string_size(t.s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := Vector2(clampf(t.pos.x - world.cam.x - w / 2, 8, 1272 - w), t.pos.y - world.cam.y).round()
		if t.has("id"):
			# Комбо не закрывают таймер и карту.
			at.y = maxf(at.y, 116.0)
			if at.y < 250.0:
				at.x = minf(at.x, 1024.0 - w)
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
	if lesson == 1 and "wall" not in world.hero.slots:
		if world.hero.slots.count("") < 3:
			lesson = 4
			world.tell("mix")
		else:
			_hint(tr("LESSON_LEVEL") % names[world.hero.slots.find("hook")])
		return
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
	var face: Font = font if Save.big else SMALL
	var px := 22 if Save.big else 18
	var at := Vector2(836, 642)
	draw_multiline_string_outline(face, at, s, HORIZONTAL_ALIGNMENT_LEFT, 430, px, -1, 8, INK)
	draw_multiline_string(face, at, s, HORIZONTAL_ALIGNMENT_LEFT, 430, px, -1, Color("5fd6b8"))

static func clock(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

## Задача яруса: что делать, полоса и сколько осталось.
func _task(a: Ascent) -> void:
	var id: String = a.road.task
	Ascent.draw_icon(self, id, Vector2(424, 50), 2.0)
	_bar(Rect2(452, 34, 376, 28), a.progress(), Color("8a4b1e"), Color("c98a2b"), Color("fff0a8"))
	_text(Vector2(452, 55), tr("TASK_" + id), 18, CREAM, 376, HORIZONTAL_ALIGNMENT_CENTER)
	var line := tr("GOAL_" + id)
	match id:
		"hold": line = line % clock(ceilf(a.clock))
		"fire": line = line % [clock(ceilf(a.clock)), ceili(maxf(a.fire_hp, 0.0) * 100.0)]
		"seals": line = line % [Data.SEALS - a.seals.size(), Data.SEALS]
		"race": line = line % [Data.LAPS + 1 - a.laps, Data.LAPS]
	_text(Vector2(340, 84), line, 18, Color("ffe08a"), 600, HORIZONTAL_ALIGNMENT_CENTER)

## Имя босса во весь экран: полоса раскрывается, держится и гаснет.
func _intro() -> void:
	if world.intro_t <= 0.0:
		return
	var left := world.intro_t
	var open := clampf((World.INTRO - left) / 0.3, 0.0, 1.0)
	var a := clampf(left / 0.5, 0.0, 1.0)
	var y := 138.0 if Save.big else 122.0   # между полосой здоровья и самим боссом
	draw_rect(Rect2(0, y, 1280, 92), Color(INK, 0.72 * a * open))
	for line: float in [y, y + 88.0]:
		draw_rect(Rect2(640.0 - 640.0 * open, line, 1280.0 * open, 4), Color(GOLD, a))
	draw_string_outline(font, Vector2(0, y + 56), tr("BOSS_" + world.intro), HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, 10, Color(INK, a * open))
	draw_string(font, Vector2(0, y + 56), tr("BOSS_" + world.intro), HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, Color(Color("ffe08a"), a * open))
	draw_string(SMALL, Vector2(0, y + 78), tr("CH_%d" % maxi(world.chapter, 0)), HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Color(Color("d3b0ff"), a * open))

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
	# Монета на конце полосы: её заполняет собранное золото.
	draw_texture_rect(World.GOLD[2], Rect2(clampf(w - 8.0, 2, 1258), 0, 18, 18), false)

func _wide(s: String) -> float:
	return (font if Save.big else SMALL).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if Save.big else 18).x

func _boss(b: Boss) -> void:
	var open := b.shield <= 0
	_bar(Rect2(386, 24, 508, 32), b.hp / b.max_hp, Color("5e1a2b") if open else Color("2e1a52"), Color("e0523f") if open else Color("5b2f8f"), Color("fff0a8") if open else Color("9a5fe0"))
	draw_rect(Rect2(638, 26, 4, 28), GOLD)
	_text(Vector2(386, 47), tr("BOSS_" + b.kind), 18, CREAM, 508, HORIZONTAL_ALIGNMENT_CENTER)
	# Подсказка висит весь бой: узкая, в две строки, под полосой здоровья.
	var about := b
	if world.twin and fmod(world.time, 10.0) > 5.0:
		about = world.twin   # двое сразу: подсказки по очереди
	var tip := tr("BOSS_OPEN") if about.shield <= 0 else tr("HINT_" + about.kind)
	if world.twin:
		tip = tr("BOSS_" + about.kind) + ". " + tip
	var px := 22 if Save.big else 18
	var face: Font = font if Save.big else SMALL
	var size_of := face.get_multiline_string_size(tip, HORIZONTAL_ALIGNMENT_CENTER, 620, px)
	draw_rect(Rect2(640 - size_of.x / 2 - 14, 64, size_of.x + 28, size_of.y + 10), Color(INK, 0.78))
	draw_multiline_string(face, Vector2(330, 68 + face.get_ascent(px)), tip, HORIZONTAL_ALIGNMENT_CENTER, 620, px, -1, Color("ffe08a") if about.shield <= 0 else CREAM)
	if world.twin:
		# Второй босс: тонкая полоса под первой.
		var t := world.twin
		var bare := t.shield <= 0
		var y := 72.0 + size_of.y
		_bar(Rect2(436, y, 408, 26), t.hp / t.max_hp, Color("5e1a2b") if bare else Color("2e1a52"), Color("e0523f") if bare else Color("5b2f8f"), Color("fff0a8") if bare else Color("9a5fe0"))
		_text(Vector2(436, y + 19), tr("BOSS_" + t.kind), 18, CREAM, 408, HORIZONTAL_ALIGNMENT_CENTER)
		_shroud(t, Vector2(862, y + 13))
	if world.say_t > 0.0:
		# Реплика босса: выше способностей, чтобы не закрывать бой.
		var line := tr(world.say)
		var room := _wide(line) + 36.0
		var a := minf(world.say_t, 1.0)
		draw_rect(Rect2(640 - room / 2, 568, room, 34), Color(INK, 0.85 * a))
		draw_rect(Rect2(640 - room / 2, 568, 4, 34), Color(GOLD, a))
		_text(Vector2(20, 591), line, 18, Color(Color("ffe08a"), a), 1240, HORIZONTAL_ALIGNMENT_CENTER)
	_shroud(b, Vector2(912, 40))

## Деления покрова ромбами.
func _shroud(b: Boss, at: Vector2) -> void:
	for i in b.cap:
		var c := at + Vector2(i * 22, 0)
		for k: Array in [[12, INK], [9, (Color("f2c14e") if b.firm_t > 0.0 else Color("9a5fe0")) if i < b.shield else Color("3a2d55")], [4, (Color("fff0a8") if b.firm_t > 0.0 else Color("d3b0ff")) if i < b.shield else Color("221a33")]]:
			var s: float = k[0]
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), k[1])
