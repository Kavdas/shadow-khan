extends Node
## Экраны и ход забега: меню -> карта глав -> ночь с наградами за уровни -> босс -> итог.

## Короткий клик по врагу выбирает цель, удержание всегда ведёт героя за курсором.
const HOLD_TO_MOVE := 0.2
const UI_BUTTON := preload("res://art/ui_button.png")
const UI_HOVER := preload("res://art/ui_button_hover.png")
const UI_PRESS := preload("res://art/ui_button_press.png")
const UI_PANEL := preload("res://art/ui_panel.png")
const UI_CARD := preload("res://art/ui_card.png")
const UI_CARD_HOVER := preload("res://art/ui_card_hover.png")
const UI_ON := preload("res://art/ui_on.png")
const UI_OFF := preload("res://art/ui_off.png")
const UI_GRAB := preload("res://art/ui_grab.png")
const SMALL := preload("res://fonts/small.ttf")
const RIBBON := preload("res://art/ribbon.png")
const STAG := preload("res://art/stag.png")
const LOGO := {"ru": preload("res://art/logo_ru.png"), "en": preload("res://art/logo_en.png")}

var world: World
var stage: Node = null
var hud: Hud
var layer := CanvasLayer.new()
var screen: Control = null
var screen_name := ""
var offers: Array[String] = []
var pending := ""
var rerolls := 0
var moving := false
var hold := 0.0
var firing := false
## Игра на стрелках без мыши: способности сами наводятся на ближайшего врага. Движение мыши возвращает прицел курсору.
var no_mouse := false
var practice := false
var forever := false
## Восхождение: на какой ступени идёт забег (0: не гора) и какая выбрана в меню.
var climb := 0
var counted := false   # забег уже засчитан в летописи
var stage_pick := 0
## Способность, которую игрок взял, чтобы переставить. -1: ничего не взято.
var lifted := -1
var chapter := 0
var page := 0        # какой акт открыт на экране глав
var losses := 0      # поражений подряд в этой главе
var story: Story = null
## Какой товар торговца ждёт места в полной сумке. -1: предмет из сундука.
var bargain := -1
var from_oaths := Callable()
## Испытание дня, если идёт оно. Пусто: обычный забег.
var trial := {}
var toast := Toast.new()
var book := "tasks"      # открытая страница летописи
var to_end := Callable() # вернуться к итогу забега
var minute := 0
## Карточки не реагируют первые мгновения: в бою игрок часто щёлкает мышью.
var guard_until := 0
var banked := 0
var rebinding := -1
var key_note: Label = null
var back := Callable()
var pause_on_blur := true
var th := Theme.new()

func _ready() -> void:
	for state: Array in [["normal", UI_BUTTON], ["hover", UI_HOVER], ["pressed", UI_PRESS], ["focus", UI_HOVER], ["disabled", UI_PRESS]]:
		th.set_stylebox(state[0], "Button", Hud.box(state[1], 8))
	th.set_stylebox("panel", "PanelContainer", Hud.box(UI_PANEL, 24, 34))
	for icon: Array in [["checked", UI_ON], ["unchecked", UI_OFF]]:
		th.set_icon(icon[0], "CheckButton", icon[1])
	for part: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var line := StyleBoxFlat.new()
		line.bg_color = Color(Color("5b2f8f"), 0.35 if part in ["hover", "hover_pressed", "focus"] else 0.0)
		line.set_content_margin_all(6)
		th.set_stylebox(part, "CheckButton", line)
	for part: Array in [["slider", Color("120c1c")], ["grabber_area", Color("c98a2b")], ["grabber_area_highlight", Color("f2c14e")]]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = part[1]
		bar.border_color = Color("120c1c")
		bar.set_border_width_all(2)
		bar.set_content_margin_all(5)
		th.set_stylebox(part[0], "HSlider", bar)
	for part: String in ["grabber", "grabber_highlight"]:
		th.set_icon(part, "HSlider", UI_GRAB)
	for k: String in ["font_hover_color", "font_focus_color"]:
		th.set_color(k, "Button", Color("fff0a8"))
	th.set_color("font_color", "Button", Color("f5ecd8"))
	th.set_color("font_color", "CheckButton", Color("f5ecd8"))
	th.set_font_size("font_size", "Button", 22)
	th.set_font_size("font_size", "Label", 22)
	th.set_font_size("font_size", "CheckButton", 22)
	th.set_color("font_color", "Label", Color("f3dfb5"))
	add_child(layer)
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(toast)
	Chronicle.catch_up()
	show_menu()

# --- Ввод ---

## Экран клавиш перехватывает нажатие раньше кнопок интерфейса.
func _input(ev: InputEvent) -> void:
	if rebinding < 0:
		return
	var c := Binds.code(ev)
	if c == 0:
		return
	if c == -MOUSE_BUTTON_LEFT:
		show_keys()
		return
	get_viewport().set_input_as_handled()
	if c == KEY_ESCAPE:
		show_keys()
	elif Binds.assign(rebinding, c):
		Sfx.play("ui")
		show_keys()
	else:
		key_note.text = tr("KEYS_TAKEN") % Binds.label(c)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.relative.length() > 2.0 or ev is InputEventMouseButton:
		no_mouse = false
	if ev is InputEventMouseButton and not ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			firing = false
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			moving = false
		return
	var c := Binds.code(ev)
	if c == 0:
		return
	if c == KEY_ESCAPE:
		if screen_name == "pause":
			resume()
		elif screen_name == "settings":
			back.call()
		elif screen_name == "slots":
			show_draft()
		elif screen_name in ["keys", "about"]:
			show_settings(back)
		elif screen_name == "bag":
			_leave_bag()
		elif screen_name in ["trader", "barrow"]:
			resume()
		elif screen_name == "oaths":
			from_oaths.call()
		elif screen_name == "story":
			story.ended.emit()
		elif screen_name == "hero":
			show_heroes()
		elif screen_name in ["report", "feedback"]:
			to_end.call()
		elif screen_name in ["chapters", "camp", "heroes", "night", "chronicle", "daily", "ascent"]:
			show_menu()
		elif world and screen == null:
			show_pause()
	elif screen_name == "story":
		if c in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, -MOUSE_BUTTON_LEFT] and Time.get_ticks_msec() >= guard_until:
			Sfx.play("ui")
			story.next()
	elif screen_name == "draft" and c >= KEY_1 and c <= KEY_3 and c - KEY_1 < offers.size():
		pick(offers[c - KEY_1])
	elif screen_name == "draft" and c == KEY_4:
		reroll()
	elif screen_name == "find" and c >= KEY_1 and c <= KEY_3 and c - KEY_1 < offers.size():
		pick_item(offers[c - KEY_1])
	elif screen_name == "find" and c == KEY_4:
		skip_item()
	elif screen_name == "bag" and c >= KEY_1 and c <= KEY_4:
		_put_item(c - KEY_1)
	elif screen_name == "trader" and c >= KEY_1 and c <= KEY_4:
		buy(c - KEY_1)
	elif screen_name == "trader" and c == KEY_5:
		resume()
	elif screen_name == "halt" and c >= KEY_1 and c <= KEY_3:
		halt(["heal", "trader", "craft"][c - KEY_1])
	elif screen_name == "fork" and c >= KEY_1 and c <= KEY_2:
		choose_road(c - KEY_1)
	elif screen_name == "barrow" and c == KEY_1:
		take_curse()
	elif screen_name == "barrow" and c == KEY_2:
		resume()
	elif screen_name == "chapters" and c >= KEY_1 and c <= KEY_3:
		_enter(page * Data.ACT_SIZE + c - KEY_1)
	elif screen_name == "slots" and c >= KEY_1 and c <= KEY_4:
		pick_slot(c - KEY_1)
	elif world and world.running and screen == null:
		var slot := Binds.current().find(c)
		if slot >= 0:
			if no_mouse:
				world.hero.cast(slot, auto_aim(world.hero.slots[slot]))
			else:
				world.hero.cast(slot, world.cam + (ev.position if ev is InputEventMouseButton else get_viewport().get_mouse_position()))
		elif c == KEY_S and Save.scheme == "mouse":
			world.hero.stop()
		elif c == -MOUSE_BUTTON_LEFT:
			firing = true
		elif c == -MOUSE_BUTTON_RIGHT and Save.scheme == "mouse":
			_order(world.cam + ev.position)

func _order(p: Vector2) -> void:
	moving = true
	hold = 0.0
	var e := world.nearest_enemy(p, 30.0)
	for b: Boss in [world.boss, world.twin]:
		if b and b.position.distance_to(p) < 60.0:
			e = b
	for o in world.enemies:
		# Спящего зверя выбирают только нарочно.
		if o.asleep and o.position.distance_to(p) < 50.0:
			e = o
	if e:
		world.hero.target = e
	else:
		world.hero.order_move(world.clamp_pos(p, world.hero.radius))

func _process(d: float) -> void:
	toast.low = world != null and screen == null
	if world == null or not world.running:
		return
	var h := world.hero
	var mouse := world.cam + get_viewport().get_mouse_position()
	h.firing = firing
	if forever and int(world.t / 60.0) != minute:
		minute = int(world.t / 60.0)
		Chronicle.reach("time", minute)
	h.aim_point = mouse
	var arrows := _held(KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN)
	if arrows != Vector2.ZERO:
		no_mouse = true
	h.wish = arrows + (_held(KEY_A, KEY_D, KEY_W, KEY_S) if Save.scheme == "wasd" else Vector2.ZERO)
	world.focus = _nearest() if no_mouse else null
	if moving:
		hold += d
		if h.target == null or hold > HOLD_TO_MOVE:
			h.order_move(world.clamp_pos(mouse, h.radius))

func _held(left: Key, right: Key, up: Key, down: Key) -> Vector2:
	var on := func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0
	return Vector2(on.call(right) - on.call(left), on.call(down) - on.call(up))

func _nearest() -> Enemy:
	return world.nearest_enemy(world.hero.position, 520.0)

## Куда применить способность без мыши.
func auto_aim(id: String) -> Vector2:
	var h := world.hero
	var ahead := h.position + (h.wish.normalized() if h.wish != Vector2.ZERO else h.facing) * 200.0
	var e := _nearest()
	if e == null or id == "dash":
		return ahead
	# Стена встаёт между героем и врагом, чтобы протащить его сквозь огонь.
	return h.position.lerp(e.position, 0.55) if id == "wall" else e.position

func release_input() -> void:
	moving = false
	firing = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_on_blur and world and world.running and screen == null:
		show_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		give_up()

# --- Забег ---

func start_run(n := chapter) -> void:
	trial = {}
	if n != chapter:
		losses = 0
	chapter = n
	_new_world()
	practice = false
	Sfx.music(world.theme())
	_swear()
	world.start_chapter(n)

## Бесконечная ночь: отдельный режим, открыт с самого начала.
func start_forever() -> void:
	trial = {}
	chapter = 0
	_new_world()
	practice = false
	forever = true
	Sfx.music("battle")
	_swear()
	world.start_forever()

## Тренировка: босс последней открытой главы, типичный набор наград и выбор четвёртой способности.
func start_practice() -> void:
	trial = {}
	chapter = mini(Save.cleared, Data.CHAPTERS.size() - 1)
	_new_world()
	practice = true
	world.practice_kit(chapter)
	offers = world.roll_draft()
	show_draft()

## Испытание дня: герой, глава, набор и клятвы зависят только от даты, юрта у всех одинаковая.
func start_daily() -> void:
	trial = Chronicle.trial(Chronicle.today(), Save.cleared)
	chapter = trial.chapter
	_new_world()
	practice = false
	world.take_reward(trial.skill)
	for id: String in trial.items:
		world.take_item(id)
	world.swear(trial.oaths)
	rerolls = 0 if "silent" in trial.oaths else Chronicle.DAILY_REROLLS
	Sfx.music(world.theme())
	seed(trial.seed)
	world.start_chapter(chapter)

## Восхождение: двенадцать коротких ярусов, после каждого привал и развилка.
func start_ascent(n := stage_pick) -> void:
	trial = {}
	chapter = 0
	stage_pick = clampi(n, 1, mini(Save.ascent + 1, Data.STAGES))
	_new_world()
	practice = false
	climb = stage_pick
	world.rested.connect(_on_rested)
	world.start_ascent(climb)
	Sfx.music(world.theme())

func _on_rested() -> void:
	release_input()
	guard_until = Time.get_ticks_msec() + 300
	if world.ascent.camped or world.ascent.tier in Data.NO_HALT:
		if world.ascent.roads.is_empty() or world.ascent.roads[0].get("for", -1) != world.ascent.tier + 1:
			world.ascent.fork()
		show_fork()
	else:
		show_halt()

func halt(what: String) -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("ui")
	world.ascent.rest(what)
	guard_until = Time.get_ticks_msec() + 300
	if what == "trader":
		show_trader()
	else:
		resume()

func choose_road(i: int) -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("ui")
	world.ascent.go(i)
	resume()

func _swear() -> void:
	world.swear(Save.oaths if Save.cleared >= Data.OATH_FROM else [])
	if "silent" in world.oaths:
		rerolls = 0

func _new_world() -> void:
	clear_run()
	forever = false
	climb = 0
	counted = false
	bargain = -1
	minute = 0
	Chronicle.begin()
	rerolls = Data.REROLLS + int(Save.camp.get("camp_reroll", 0))
	close_screen()
	world = World.new()
	world.chapter = chapter
	world.difficulty = Save.difficulty if trial.is_empty() else "normal"
	world.rated = world.difficulty
	world.reached = clampi(Save.cleared, Data.ACT_SIZE, Data.CHAPTERS.size())
	stage = _pixel_stage(world)
	add_child(stage)
	move_child(stage, 0)
	world.trophies = trial.is_empty()   # испытание дня у всех одинаковое
	if trial.is_empty():
		world.apply_hero(Save.hero)
		world.apply_camp(Save.camp)
		world.hero.slots.assign(Save.slots())
		world.hero.skin = Hero.look(Save.hero, Save.looks.get(Save.hero, 0))
	else:
		world.apply_hero(trial.hero)
		var yurt := {}
		for id: String in Data.CAMP:
			yurt[id] = 0 if id == "camp_reroll" else Chronicle.DAILY_CAMP
		world.apply_camp(yurt)
	world.deed.connect(_on_deed)
	# Тренировка раздаёт предметы и уровни сама: подвигом это не считается.
	world.forged.connect(func(_item: String) -> void: _deserve("FORGE"))
	world.mastered.connect(func(_skill: String) -> void: _deserve("SUPER"))
	hud = Hud.new()
	hud.world = world
	hud.lesson = 4 if Save.trained or Save.hero != "mergen" else 0
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	world.leveled.connect(_on_leveled)
	world.visited.connect(_on_visited)
	world.chapter_cleared.connect(finish.bind(true))
	world.hero_died.connect(finish.bind(false))
	world.combo.connect(_on_combo)

## Мир рисуется в 640x360 и увеличивается без сглаживания: у всего одна пиксельная сетка.
func _pixel_stage(w: World) -> Node:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.snap_2d_transforms_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var zoom := Node2D.new()
	zoom.scale = Vector2(0.5, 0.5)
	zoom.add_child(w)
	vp.add_child(zoom)
	var pic := Sprite2D.new()
	pic.centered = false
	pic.scale = Vector2(2, 2)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.texture = vp.get_texture()
	pic.add_child(vp)
	return pic

func clear_run() -> void:
	release_input()
	if world:
		if not trial.is_empty():
			randomize()
		Save.store()
		stage.queue_free()
		hud.queue_free()
		world = null
		hud = null

## Тренировка в летопись не идёт: там легко набрать что угодно.
func _on_deed(what: String, arg: String) -> void:
	if not practice:
		Chronicle.note(what, arg)
		if what == "boss":
			Chronicle.felled(trial.get("hero", Save.hero), arg)

func _deserve(feat: String) -> void:
	if not practice:
		Platform.unlock(feat)

func _on_combo(id: String) -> void:
	_on_deed("combo", id)
	hud.combo_done()
	if not Save.trained:
		Save.trained = true
		Save.store()
	Platform.unlock("COMBO_" + id)

func _on_leveled() -> void:
	release_input()
	if not practice:
		Chronicle.reach("level", world.level)
	guard_until = Time.get_ticks_msec() + 300
	if world.finds > 0:
		offers = world.roll_finds()
		show_find()
	else:
		offers = world.roll_draft()
		show_draft()

func pick_item(id: String) -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("ui")
	if not world.fits(id):
		pending = id
		show_bag()
		return
	pending = id
	_put_item(-1)

func _put_item(slot: int) -> void:
	if slot >= 0 and Time.get_ticks_msec() < guard_until:
		return   # второй щелчок двойного: место ещё не выбирали
	if bargain >= 0:
		var goods: Dictionary = world.places.here.stock[bargain]
		bargain = -1
		if world.places.pay(goods.price):
			goods.sold = true
			world.take_item(pending, slot)
		show_trader()
		return
	world.take_item(pending, slot)
	world.finds -= 1
	resume()

func _leave_bag() -> void:
	if bargain >= 0:
		bargain = -1
		show_trader()
	else:
		show_find()

func _on_visited(place: String) -> void:
	release_input()
	guard_until = Time.get_ticks_msec() + 300
	if place == "trader":
		show_trader()
	else:
		show_barrow()

func buy(i: int) -> void:
	var goods: Dictionary = world.places.here.stock[i]
	if goods.sold or world.gold < goods.price or Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("coin")
	match goods.id:
		"spare", "meal":
			world.places.pay(goods.price)
			goods.sold = true
			if goods.id == "spare":
				rerolls += 1
			else:
				world.hero.hp = minf(world.hero.max_hp, world.hero.hp + world.hero.max_hp * 0.5)
			show_trader()
		_:
			pending = goods.id
			bargain = i
			if world.fits(pending):
				_put_item(-1)
			else:
				show_bag()

func take_curse() -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	world.places.accept()
	resume()

func skip_item() -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("drum", 1.8)
	world.hero.hp = minf(world.hero.max_hp, world.hero.hp + Data.SKIP_HEAL)
	world.finds -= 1
	resume()

func pick(id: String) -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("ui")
	if Data.ABILITIES.has(id) and "" not in world.hero.slots:
		pending = id
		show_slots()
		return
	world.take_reward(id)
	_picked()

func pick_slot(slot: int) -> void:
	if Time.get_ticks_msec() < guard_until:
		return
	Sfx.play("ui")
	world.take_reward(pending, slot)
	_picked()

func _picked() -> void:
	if practice and world.boss == null:
		close_screen()
		world.enter_boss(Data.CHAPTERS[chapter].boss)
		return
	world.drafts = maxi(world.drafts - 1, 0)
	resume()

func reroll() -> void:
	if rerolls <= 0 or Time.get_ticks_msec() < guard_until:
		return
	rerolls -= 1
	Sfx.play("ui")
	offers = world.roll_draft()
	show_draft()

func finish(won: bool) -> void:
	release_input()
	var opened := false
	var record := false
	if won:
		world.score += 500 * (chapter + 1)
		if chapter == 2 and climb == 0 and not practice and trial.is_empty():
			Platform.unlock("FIRST_WIN")
		if chapter == Data.STORY_LENGTH - 1 and climb == 0 and not practice and trial.is_empty():
			Platform.unlock("STORY_END")
	if not trial.is_empty():
		banked = Chronicle.close_trial(trial.date, won, world.score)
		_learn(won)
		Save.submit_score(world.score)
	elif climb > 0:
		# Главы гора не открывает, зато открывает следующую ступень.
		opened = won and Save.ascent < climb
		if opened:
			Save.ascent = climb
		_bank(Data.stage_gold(climb, opened) if won else 0)
		if won:
			Platform.unlock("ASCENT")
			if climb >= Data.STAGES:
				Platform.unlock("SUMMIT")
		Save.submit_score(world.score)
		_learn(won)
		Sfx.play("win" if won else "lose")
		_show_end(won, opened, false)
		return
	elif not practice:
		opened = won and Save.cleared == chapter
		if opened:
			Save.cleared = chapter + 1
		if won and Data.grade(world.rated) > Data.grade(Save.done.get(chapter, "")):
			Save.done[chapter] = world.rated
		losses = 0 if won or world.endless else losses + 1
		_bank(Data.WIN_GOLD[world.chapter] if won and world.chapter >= 0 else 0)
		record = _record()
		Save.submit_score(world.score)
		_learn(won)
	Sfx.play("win" if won else "lose")
	tell_story("out_%d" % chapter if won and not practice and trial.is_empty() else "", _show_end.bind(won, opened, record))

## Время бесконечной ночи: побит ли рекорд этой сложности.
func _record() -> bool:
	if not forever or int(world.t) <= int(Save.best_times.get(world.rated, 0)):
		return false
	Save.best_times[world.rated] = int(world.t)
	Save.store()
	return true

## Игрок уходит посреди забега: собранное золото, рекорд и опыт героя остаются с ним, как при поражении.
func give_up() -> void:
	if world == null or practice:
		return
	if trial.is_empty():
		_bank(0)
		_record()
	else:
		Chronicle.close_trial(trial.date, false, world.score)
	Save.submit_score(world.score)
	_learn(false)

## Забег закончен: опыт герою, победа в летопись и новая замена поручения.
func _learn(won: bool) -> void:
	if not counted:
		counted = true
		Save.tally["run"] = Chronicle.count("run") + 1
	var who: String = trial.get("hero", Save.hero)
	if won and climb == 0:
		Chronicle.won(world)
	if who in Save.heroes:
		var xp := maxi(Chronicle.lesson(world, won) - world.schooled, 0)
		world.schooled += xp
		Chronicle.train(who, xp)
	Save.swaps = 1
	Save.store()

func _show_end(won: bool, opened: bool, record: bool) -> void:
	to_end = _show_end.bind(won, opened, record)
	var day := not trial.is_empty()
	var box := open_screen("end")
	box.add_child(picture(STAG, 2))
	title(box, ("SUMMIT_WON" if won else "LOSE") if climb > 0 else "DAILY_WON" if day and won else "FOREVER" if forever else "DAWN" if won and not practice and chapter == Data.STORY_LENGTH - 1 else "WIN" if won else "LOSE")
	if forever:
		label(box, tr("NEW_RECORD") if record else tr("BEST_TIME") % Hud.clock(Save.best_times.get(world.rated, 0)), 22, Color("5fd6b8"))
	if climb > 0 and not won:
		label(box, tr("CLIMBED") % [climb, world.ascent.tier + 1, Data.TIERS], 22, Color("5fd6b8"))
	label(box, tr("RESULT") % [Hud.clock(world.t), world.level, world.kills], 22)
	if not won and Loc.TEXT.has("E_" + world.slayer) or world.slayer in Data.BOSSES and not won:
		label(box, tr("SLAIN") % tr(("BOSS_" if world.slayer in Data.BOSSES else "E_") + world.slayer), 18, Color("e0523f"))
	if practice:
		label(box, tr("PRACTICE_NOTE"), 18, Color("aaa6bd"))
	elif day:
		label(box, tr("DAILY_PAID") % banked if banked > 0 else tr("DAILY_BEST") % Chronicle.daily_best(trial.date), 22, Color("f2c14e"))
	else:
		label(box, tr("BANKED") % [banked, Save.gold], 33, Color("f2c14e"))
	if climb == 0 or not won:
		label(box, tr("RESULT2") % [world.score, world.combos] + "    " + tr("DIFF") % tr("DIFF_" + world.rated), 18, Color("aaa6bd"))
	if not world.oaths.is_empty():
		label(box, _vow_line(world.oaths), 18, Color("d3b0ff"))
	if not practice and trial.get("hero", Save.hero) in Save.heroes:
		label(box, _rank_line(trial.get("hero", Save.hero)), 18, Color("9be8d8"))
	if climb > 0:
		if opened and climb < Data.STAGES:
			label(box, tr("STAGE_OPENED") % (climb + 1), 22, Color("5fd6b8"))
	elif opened and chapter + 1 < Data.CHAPTERS.size():
		label(box, tr("OPENED") % tr("CH_%d" % (chapter + 1)), 22, Color("5fd6b8"))
	if climb > 0:
		if won and climb < Data.STAGES:
			button(box, "NEXT_STAGE", start_ascent.bind(climb + 1))
	elif won and not practice and not day:
		if chapter + 1 < Data.CHAPTERS.size():
			button(box, "NEXT_CHAPTER", _enter.bind(chapter + 1))
		else:
			label(box, tr("STORY_END"), 18, Color("d3b0ff"))
			if opened:
				label(box, tr("NIGHTMARE_OPEN"), 18, Color("5fd6b8"))
		button(box, "ENDLESS", _stay)
	button(box, "AGAIN", start_ascent.bind(climb) if climb > 0 else start_practice if practice else start_daily if day else start_forever if forever else start_run)
	# Не получается второй раз подряд: предлагаем сложность полегче.
	var softer := Data.grade(Save.difficulty) - 1
	if losses >= 2 and climb == 0 and softer >= 0 and not practice and not forever and not day:
		button(box, "EASIER", func() -> void:
			Save.difficulty = Data.DIFFICULTY.keys()[softer]
			Save.store()
			losses = 0
			start_run())
	if practice:
		button(box, "REPORT", show_report)
	else:
		_pair(box, ["REPORT", show_report], ["CAMP_SHORT", show_camp])
	if Feedback.allowed():
		_pair(box, ["FEEDBACK", show_feedback.bind(won)], ["MENU_SHORT", show_menu])
	else:
		button(box, "TO_MENU", show_menu)
	for c in box.get_children():
		if c is Button:
			c.grab_focus()
			break

## Два коротких пункта в одном ряду.
func _pair(box: Control, a: Array, b: Array) -> Array[Button]:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var out: Array[Button] = [button(row, a[0], a[1]), button(row, b[0], b[1])]
	for one in out:
		one.custom_minimum_size.x = 166
	return out

func _rank_line(id: String) -> String:
	var rank := Chronicle.rank_of(id)
	if rank >= Chronicle.RANKS.size():
		return tr("RANK_TOP") % [tr("H_" + id), rank]
	return tr("RANK") % [tr("H_" + id), rank, int(Save.mastery.get(id, 0)) - Chronicle.RANKS[rank - 1], Chronicle.RANKS[rank] - Chronicle.RANKS[rank - 1]]

## Итоги забега: чем герой наносил урон.
func show_report() -> void:
	var box := open_screen("report")
	title(box, "REPORT")
	var total: float = world.dealt.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	var ids: Array = world.dealt.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return world.dealt[a] > world.dealt[b])
	var best := ""
	for c: String in world.combo_count:
		if best == "" or world.combo_count[c] > world.combo_count[best]:
			best = c
	label(box, tr("DEALT") % roundi(total), 22, Color("f2c14e"))
	for id: String in ids.slice(0, 9):
		var part: float = world.dealt[id] / maxf(total, 1.0)
		var row := Control.new()
		row.custom_minimum_size = Vector2(860, 36)
		row.draw.connect(func() -> void:
			var c: Color = Data.ABILITIES[id].color if Data.ABILITIES.has(id) else {"weapon": Color("f5ecd8"), "burn": Color("ff8a3d"), "clash": Color("d9b58a"), "combo": Color("ffc94d"), "gear": Color("8fdcff")}.get(id, Color("5fd6b8"))
			if id == "weapon":
				var arm: Texture2D = Hero.WEAPON[world.hero.weapon]
				row.draw_texture(arm, (Vector2(18, 18) - arm.get_size() / 2.0).round())
			else:
				Icons.draw(row, {"burn": "pyre", "clash": "slam", "combo": "resonance", "gear": "magnet", "ally": "twin"}.get(id, id), Vector2(18, 18), 1)
			row.draw_string(SMALL, Vector2(44, 25), tr(id if Data.ABILITIES.has(id) else "SRC_" + id), HORIZONTAL_ALIGNMENT_LEFT, 250, 18, Color("f5ecd8"))
			row.draw_rect(Rect2(300, 8, 380, 20), Color("120c1c"))
			row.draw_rect(Rect2(302, 10, maxf(roundf(376.0 * world.dealt[id] / world.dealt[ids[0]] / 2.0) * 2.0, 2.0), 16), c)
			row.draw_string(SMALL, Vector2(690, 25), "%d" % roundi(world.dealt[id]), HORIZONTAL_ALIGNMENT_RIGHT, 90, 18, Color("f5ecd8"))
			row.draw_string(SMALL, Vector2(790, 25), "%d%%" % roundi(part * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 60, 18, Color("aaa6bd")))
		box.add_child(row)
	if best != "":
		label(box, tr("BEST_COMBO") % [tr("C_" + best).to_lower(), world.combo_count[best]], 18, Color("ffc94d"))
	button(box, "BACK", to_end).grab_focus()

## Отзыв: три вопроса и готовая строка о забеге. Отправляет её сам игрок, комментарием на странице игры.
func show_feedback(won: bool) -> void:
	var box := open_screen("feedback")
	title(box, "FEEDBACK")
	label(box, tr("FB_ASK"), 22)
	label(box, tr("FB_QUESTIONS"), 18, Color("9be8d8")).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var about := Feedback.line(self, won)
	var line := label(box, about, 18, Color("f2c14e"))
	line.name = "Line"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = 820
	var note := label(box, tr("FB_NOTE"), 18, Color("aaa6bd"))
	button(box, "FB_OPEN", func() -> void:
		note.text = tr("FB_COPIED" if Feedback.copy(about) else "FB_BY_HAND")
		OS.shell_open(Feedback.PAGE)).grab_focus()
	button(box, "BACK", to_end)

## Золото забега уходит в юрту. За уже оплаченное второй раз не платим.
func _bank(bonus: int) -> void:
	var total := world.purse()
	banked = maxi(total - world.paid, 0) + int(bonus * Data.DIFFICULTY[world.rated].gold * world.vow())
	world.paid = maxi(total, world.paid)
	Save.gold += banked
	Save.store()

func _stay() -> void:
	close_screen()
	Sfx.music(world.theme())
	world.go_endless()
	_hold_buttons()

func resume() -> void:
	close_screen()
	world.running = true
	_hold_buttons()

## Кнопка мыши могла остаться зажатой, пока был открыт выбор: герой продолжает бежать.
func _hold_buttons() -> void:
	moving = Save.scheme == "mouse" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	hold = HOLD_TO_MOVE

# --- Экраны ---

func open_screen(id: String) -> VBoxContainer:
	close_screen()
	screen_name = id
	lifted = -1
	if hud:
		hud.hide()
	Sfx.duck(id != "menu" and world != null)
	var bg := ColorRect.new()
	bg.theme = th
	bg.color = Color(Color("120c1c"), 0.8)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	screen = bg
	if world == null:
		bg.color = Color.BLACK
		var art := Backdrop.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.dim = 0.0 if id == "menu" else 0.6
		bg.add_child(art)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if id in ["pause", "settings", "keys", "about", "end", "feedback", "camp", "ascent"]:
		var panel := PanelContainer.new()
		center.add_child(panel)
		panel.add_child(box)
	else:
		center.add_child(box)
	return box

func close_screen() -> void:
	if screen_name == "settings":
		Save.store()   # ползунки двигают и стрелками, а не только мышью
	if screen:
		# Скрытый экран не перерисовывается: мира, на который он смотрел, может уже не быть.
		screen.hide()
		screen.queue_free()
		Sfx.duck(false)
	screen = null
	screen_name = ""
	if hud:
		hud.show()
	rebinding = -1

func label(box: Control, s: String, px: int, c := Color("f5ecd8")) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	if px == 18:
		l.add_theme_font_override("font", SMALL)
	l.add_theme_color_override("font_color", c)
	box.add_child(l)
	return l

func title(box: Control, key: String) -> void:
	var l := label(box, tr(key), 44, Color("f2c14e"))
	l.add_theme_color_override("font_shadow_color", Color("5e1a2b"))
	l.add_theme_constant_override("shadow_offset_x", 4)
	l.add_theme_constant_override("shadow_offset_y", 4)
	box.add_child(picture(RIBBON, 2))

func picture(tex: Texture2D, zoom: int) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_SCALE
	p.custom_minimum_size = tex.get_size() * zoom
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func button(box: Control, key: String, act: Callable) -> Button:
	var b := Button.new()
	if key != "":
		b.name = key
	b.text = tr(key)
	b.custom_minimum_size = Vector2(340, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		Sfx.play("ui")
		act.call())
	box.add_child(b)
	return b

func show_settings(from: Callable) -> void:
	back = from
	var reopen := show_settings.bind(from)
	var box := open_screen("settings")
	title(box, "SETTINGS")
	button(box, "LANG", func() -> void:
		Save.lang = "en" if Save.lang == "ru" else "ru"
		Save.apply()
		Save.store()
		reopen.call())
	_slider(box, "VOLUME", Save.volume, func(v: float) -> void: Save.volume = v)
	_slider(box, "MUSIC", Save.music, func(v: float) -> void: Save.music = v)
	_slider(box, "FLASH", Save.flash, func(v: float) -> void: Save.flash = v)
	button(box, "SCHEME_" + Save.scheme, func() -> void:
		Save.scheme = "wasd" if Save.scheme == "mouse" else "mouse"
		Save.store()
		reopen.call())
	# Переключатели в два столбца: иначе экран не помещается по высоте.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	box.add_child(grid)
	_toggle(grid, "AUTO", Save.auto_attack, func(on: bool) -> void: Save.auto_attack = on)
	_toggle(grid, "SHAKE", Save.shake, func(on: bool) -> void: Save.shake = on)
	_toggle(grid, "NUMBERS", Save.numbers, func(on: bool) -> void: Save.numbers = on)
	_toggle(grid, "BIG", Save.big, func(on: bool) -> void: Save.big = on)
	_toggle(grid, "FULLSCREEN", Save.fullscreen, func(on: bool) -> void:
		Save.fullscreen = on
		Save.set_window(on))
	button(grid, "ABOUT", show_about)
	button(box, "KEYS", show_keys)
	button(box, "BACK", back).grab_focus()
	_controls(box)

func _slider(box: Control, key: String, value: float, act: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var name_label := label(row, tr(key), 22)
	name_label.custom_minimum_size.x = 146
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(176, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float) -> void:
		act.call(v)
		Save.apply())
	s.drag_ended.connect(func(_c: bool) -> void: Save.store())
	row.add_child(s)

func show_keys() -> void:
	var box := open_screen("keys")
	title(box, "KEYS")
	label(box, tr("SCHEME_" + Save.scheme), 18, Color("aaa6bd"))
	var ids: Array[String] = world.hero.slots.duplicate() if world else Save.slots()
	for i in 4:
		if ids[i] == "":
			ids[i] = "SLOT_N"
	for i in 4:
		var b := button(box, "", _wait_key.bind(i))
		b.name = "Key%d" % i
		b.custom_minimum_size.x = 420
		b.text = "%s:  %s" % [tr(ids[i]) % (i + 1) if ids[i] == "SLOT_N" else tr(ids[i]), Binds.names()[i]]
	key_note = label(box, tr("KEYS_INFO"), 18, Color("9be8d8"))
	button(box, "KEYS_RESET", func() -> void:
		Binds.reset()
		show_keys())
	button(box, "BACK", func() -> void: show_settings(back)).grab_focus()

## О игре и лицензии: движок и его части просят указывать авторов. Полные тексты лежат рядом с игрой в LICENSES.txt.
func show_about() -> void:
	var box := open_screen("about")
	title(box, "ABOUT")
	label(box, tr("ABOUT_INFO") % ProjectSettings.get_setting("application/config/version"), 18, Color("9be8d8"))
	var page := RichTextLabel.new()
	page.name = "Page"
	page.custom_minimum_size = Vector2(860, 380)
	page.focus_mode = Control.FOCUS_ALL
	page.add_theme_font_override("normal_font", Hud.SMALL)
	page.add_theme_font_size_override("normal_font_size", 18)
	page.add_theme_color_override("default_color", Color("d8cfc0"))
	page.text = licenses()
	box.add_child(page)
	button(box, "BACK", func() -> void: show_settings(back)).grab_focus()

static func licenses() -> String:
	var out := "Godot Engine\n\n" + Engine.get_license_text().strip_edges() + "\n\nThird-party components:\n"
	for part in Engine.get_copyright_info():
		var kinds := {}
		for file in part.parts:
			kinds[file.license] = true
		out += "- %s (%s)\n" % [part.name, ", ".join(kinds.keys())]
	return out + "\nFonts: DejaVu Sans (Bitstream Vera License), Pixelify Sans (SIL Open Font License 1.1)"

func _wait_key(slot: int) -> void:
	rebinding = slot
	key_note.text = tr("KEYS_WAIT")

func _controls(box: Control) -> void:
	var l := label(box, tr("CONTROLS_" + Save.scheme) % "/".join(Binds.names()), 18, Color("aaa6bd"))
	if screen_name != "menu":
		l.custom_minimum_size.x = 620
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _toggle(box: Control, key: String, value: bool, act: Callable) -> void:
	var c := CheckButton.new()
	c.text = tr(key)
	c.button_pressed = value
	c.custom_minimum_size = Vector2(340, 0)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.toggled.connect(func(on: bool) -> void:
		act.call(on)
		Save.store())
	box.add_child(c)

func show_menu() -> void:
	Sfx.music("menu")
	clear_run()
	open_screen("menu")
	var box := VBoxContainer.new()
	box.position = Vector2(64, 44)
	box.add_theme_constant_override("separation", 4)
	screen.add_child(box)
	var logo := picture(LOGO[Save.lang], 2)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(logo)
	label(box, tr("SUBTITLE_DAWN" if Backdrop.dawn() else "SUBTITLE"), 18, Color("d3b0ff")).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	box.add_child(gap)
	var buttons: Array[Button] = [button(box, "PLAY", show_chapters), button(box, "FOREVER", show_night), button(box, "HERO", show_heroes)]
	buttons[2].text = tr("HERO") % tr("H_" + Save.hero)
	if Save.cleared >= Data.OATH_FROM:
		buttons.append(button(box, "DAILY", show_daily))
		if not Chronicle.daily_won(Chronicle.today()):
			buttons[3].add_theme_color_override("font_color", Color("5fd6b8"))
		var pick := button(box, "ASCENT", show_ascent)
		if Save.ascent == 0:
			pick.add_theme_color_override("font_color", Color("5fd6b8"))
		buttons.append(pick)
	buttons.append_array(_pair(box, ["CAMP_SHORT", show_camp], ["CHRONICLE", show_chronicle]))
	buttons.append(button(box, "PRACTICE", start_practice))
	if OS.has_feature("web"):
		buttons.append(button(box, "SETTINGS", show_settings.bind(show_menu)))
	else:
		buttons.append_array(_pair(box, ["SETTINGS", show_settings.bind(show_menu)], ["QUIT_SHORT", func() -> void: get_tree().quit()]))
	for b in buttons:
		b.custom_minimum_size.y = 40 if buttons.size() < 11 else 38
		for state: Array in [["normal", UI_BUTTON], ["hover", UI_HOVER], ["pressed", UI_PRESS], ["focus", UI_HOVER]]:
			b.add_theme_stylebox_override(state[0], Hud.box(state[1], 8, 6))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if b.get_parent() is HBoxContainer:
			b.get_parent().alignment = BoxContainer.ALIGNMENT_BEGIN
		# Золотой ромб у выбранного пункта.
		b.draw.connect(func() -> void:
			if (b.has_focus() or b.is_hovered()) and b.position.x < 10.0:
				b.draw_texture(UI_GRAB, Vector2(-34, 7)))
	buttons[0].grab_focus()
	var foot := VBoxContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -40
	screen.add_child(foot)
	_controls(foot)
	var best := HBoxContainer.new()
	best.position = Vector2(64, 638)
	best.add_theme_constant_override("separation", 14)
	screen.add_child(best)
	var coin := picture(World.GOLD[2], 2)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	best.add_child(coin)
	label(best, tr("GOLD") % Save.gold, 22, Color("f2c14e"))
	label(best, tr("BEST") % Save.best, 18, Color("aaa6bd"))
	if not Save.best_times.is_empty():
		label(best, tr("BEST_NIGHT") % Hud.clock(Save.best_times.values().max()), 18, Color("d3b0ff"))

## Карта глав: следующая открывается после победы над боссом.
func show_chapters(act := -1) -> void:
	var last := mini(Save.cleared, Data.CHAPTERS.size() - 1)
	var acts := ceili(Data.CHAPTERS.size() / float(Data.ACT_SIZE))
	page = clampi(act if act >= 0 else last / Data.ACT_SIZE, 0, acts - 1)
	var box := open_screen("chapters")
	box.add_theme_constant_override("separation", 6)
	title(box, "ACT_%d" % page)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	if acts > 1:
		_page_button(row, "<", page - 1, page > 0)
	for i in range(page * Data.ACT_SIZE, mini((page + 1) * Data.ACT_SIZE, Data.CHAPTERS.size())):
		var card := _chapter_card(i)
		row.add_child(card)
		if i == last or i == page * Data.ACT_SIZE:
			card.grab_focus()
	if acts > 1:
		_page_button(row, ">", page + 1, page + 1 < acts)
	_difficulty_row(box, show_chapters.bind(page))
	_oath_row(box, show_chapters.bind(page))

func _page_button(row: Control, sign: String, to: int, on: bool) -> void:
	var b := button(row, sign, show_chapters.bind(to))
	b.name = "Prev" if sign == "<" else "Next"
	b.custom_minimum_size = Vector2(52, 90)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not on

## Выбор сложности: кнопки в ряд и строка с пояснением.
func _difficulty_row(box: Control, reopen: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	label(row, tr("DIFF_TITLE"), 22, Color("d3b0ff"))
	for id: String in Data.difficulties(Save.cleared):
		var b := button(row, "DIFF_" + id, func() -> void:
			Save.difficulty = id
			Save.store()
			reopen.call()
			screen.find_child("Diff_" + id, true, false).grab_focus())
		b.name = "Diff_" + id
		b.custom_minimum_size = Vector2(170, 42)
		if id == Save.difficulty:
			b.add_theme_color_override("font_color", Color("f2c14e"))
			b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2(4, 4), b.size - Vector2(8, 8)), Color("f2c14e"), false, 4.0))
	label(box, tr("DIFF_%s_d" % Save.difficulty), 18, Color("aaa6bd"))

## Бесконечная ночь: сложность и рекорд перед началом.
func show_night() -> void:
	var box := open_screen("night")
	title(box, "FOREVER")
	var about := label(box, tr("FOREVER_d"), 22)
	about.custom_minimum_size.x = 860
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_difficulty_row(box, show_night)
	var record: int = Save.best_times.get(Save.difficulty, 0)
	label(box, tr("BEST_TIME") % Hud.clock(record) if record > 0 else tr("NO_RECORD"), 22, Color("5fd6b8"))
	button(box, "BEGIN", start_forever).grab_focus()
	_oath_row(box, show_night)

## Нижний ряд: клятвы, если они уже открыты, и выход в меню.
func _oath_row(box: Control, reopen: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	if Save.cleared >= Data.OATH_FROM:
		var b := button(row, "OATHS", show_oaths.bind(reopen))
		b.name = "Oaths"
		if not Save.oaths.is_empty():
			b.text = tr("OATHS_ON") % [Save.oaths.size(), _vow_gain(Save.oaths)]
			b.add_theme_color_override("font_color", Color("d3b0ff"))
	button(row, "BACK", show_menu)

func _vow_gain(list: Array) -> int:
	return roundi(list.reduce(func(sum: float, id: String) -> float: return sum + Data.OATHS[id], 0.0) * 100.0)

func _vow_line(list: Array) -> String:
	return tr("VOWED") % [", ".join(list.map(func(id: String) -> String: return tr("O_" + id))), _vow_gain(list)]

## Клятвы: до трёх усложнений за прибавку к золоту.
func show_oaths(from: Callable) -> void:
	from_oaths = from
	var box := open_screen("oaths")
	title(box, "OATHS")
	label(box, tr("OATHS_d") % Data.OATH_MAX, 18)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for id: String in Data.OATHS:
		var on := id in Save.oaths
		var b := _line("O_" + id, "+%d%%" % roundi(Data.OATHS[id] * 100.0), Color("d3b0ff") if on else Color("f2c14e"), func() -> void:
			if Save.vow(id):
				Sfx.play("combo" if id in Save.oaths else "ui")
				show_oaths(from)
				screen.find_child("Oath_" + id, true, false).grab_focus())
		b.name = "Oath_" + id
		b.disabled = not on and Save.oaths.size() >= Data.OATH_MAX
		b.draw.connect(func() -> void:
			b.draw_rect(Rect2(18, 25, 26, 26), Color("120c1c"))
			b.draw_rect(Rect2(20, 27, 22, 22), Color("9a5fe0") if on else Color("3a2d55"), on, -1.0 if on else 2.0)
			if on:
				b.draw_rect(Rect2(Vector2(4, 4), b.size - Vector2(8, 8)), Color("9a5fe0"), false, 4.0))
		grid.add_child(b)
	label(box, tr("OATHS_SUM") % _vow_gain(Save.oaths), 22, Color("f2c14e"))
	button(box, "BACK", from).grab_focus()

## Строка с названием, пояснением и ценой справа.
func _line(key: String, price: String, col: Color, act: Callable, mark := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(560, 76)
	b.pressed.connect(act)
	b.draw.connect(func() -> void:
		var dim := Color("aaa6bd")
		b.draw_string(SMALL, Vector2(64, 30), mark + tr(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, dim if b.disabled else col)
		b.draw_string(SMALL, Vector2(64, 58), tr(key + "_d"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, dim if b.disabled else Color("f5ecd8"))
		b.draw_string(SMALL, Vector2(b.size.x - 116, 30), price, HORIZONTAL_ALIGNMENT_RIGHT, 100, 18, dim if b.disabled else Color("5fd6b8")))
	return b

## Чёрный торговец: золото этого забега меняется на предметы. Можно вернуться, пока он на карте.
func show_trader() -> void:
	var box := open_screen("trader")
	title(box, "TRADER")
	label(box, tr("PURSE") % int(world.gold), 22, Color("f2c14e"))
	var stock: Array = world.places.here.stock
	for i in stock.size():
		var goods: Dictionary = stock[i]
		var id: String = goods.id
		var key: String = {"spare": "T_SPARE", "meal": "T_MEAL"}.get(id, id)
		var price := tr("SOLD") if goods.sold else str(goods.price)
		var b := _line(key, price, Color("8fdcff") if Data.is_thing(id) else Color("f2c14e"), buy.bind(i), "%d. " % (i + 1))
		b.custom_minimum_size.x = 860
		b.name = "Goods%d" % i
		b.disabled = goods.sold or world.gold < goods.price
		b.draw.connect(func() -> void:
			if id == "meal":
				b.draw_texture_rect(World.KAZY, Rect2(16, 26, 32, 22), false)
			else:
				Icons.draw(b, "echo" if id == "spare" else id, Vector2(34, 38), 1))
		box.add_child(b)
	button(box, "LEAVE", resume).grab_focus()
	_skill_row(box, show_trader)

## Проклятый курган: дар сразу, проклятие до конца ночи.
func show_barrow() -> void:
	var s: Dictionary = world.places.here
	var box := open_screen("barrow")
	title(box, "BARROW")
	box.add_child(picture(Places.TEX.barrow, 3))
	label(box, tr("GIFT_" + s.gift), 22, Color("5fd6b8"))
	label(box, tr("CURSE_" + s.curse), 22, Color("e0523f"))
	label(box, tr("BARROW_d"), 18, Color("aaa6bd"))
	button(box, "ACCEPT", take_curse)
	button(box, "REFUSE", resume).grab_focus()

## Показывает сцену, если игрок её ещё не видел, и идёт дальше.
func tell_story(id: String, then: Callable) -> void:
	if not Story.SCENES.has(id) or id in Save.seen:
		then.call()
		return
	open_screen("story")
	guard_until = Time.get_ticks_msec() + 300
	story = Story.new(id)
	screen.add_child(story)
	story.ended.connect(func() -> void:
		Save.seen.append(id)
		Save.store()
		then.call(), CONNECT_ONE_SHOT)

func _enter(i: int) -> void:
	if i > Save.cleared or i >= Data.CHAPTERS.size():
		return
	Sfx.play("ui")
	tell_story("in_%d" % i, start_run.bind(i))

func _chapter_card(i: int) -> Button:
	var open := i <= Save.cleared
	var boss: String = Data.CHAPTERS[i].boss
	var tex: Texture2D = Boss.look(boss, Data.HEROES[Save.hero].weapon)
	var b := Button.new()
	b.custom_minimum_size = Vector2(340, 380)
	b.disabled = not open
	for state: Array in [["normal", UI_CARD], ["hover", UI_CARD_HOVER], ["focus", UI_CARD_HOVER], ["pressed", UI_CARD], ["disabled", UI_CARD]]:
		b.add_theme_stylebox_override(state[0], Hud.box(state[1], 24))
	b.pressed.connect(_enter.bind(i))
	b.draw.connect(func() -> void:
		var view := Rect2(22, 22, 296, 160)
		b.draw_texture_rect_region(Floor.TEX[i], view, Rect2(660, 385, 148, 80), Color.WHITE if open else Color(0.3, 0.28, 0.38))
		var s := Vector2(tex.get_width() / float(Boss.COLS), tex.get_height() / 2.0)
		# Неизвестный босс виден только силуэтом.
		b.draw_texture_rect_region(tex, Rect2((view.get_center() - s + Vector2(0, 6)).round(), s * 2.0), Rect2(Vector2.ZERO, s), Color.WHITE if open else Color(0.06, 0.03, 0.1))
		b.draw_rect(view, Color("c98a2b") if open else Color("3a2d55"), false, 4.0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	v.offset_top = 190
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	_grow(b, v)
	var status := tr("CH_LOCKED") % tr("BOSS_" + String(Data.CHAPTERS[i - 1].boss)) if not open else tr("CH_DONE") % tr("DIFF_" + String(Save.done.get(i, "normal"))) if i < Save.cleared else tr("CH_OPEN")
	var info := tr("CH_INFO") % [tr("BOSS_" + boss) if open else "???", Hud.clock(Data.CHAPTERS[i].time)]
	for line: Array in [["%d. %s" % [i + 1, tr("CH_%d" % i)], 22, Color("f2c14e") if open else Color("6d6a85")], [tr("CH_%d_d" % i), 18, Color("f5ecd8") if open else Color("6d6a85")], [info, 18, Color("d3b0ff") if open else Color("6d6a85")], [status, 18, Color("5fd6b8") if open else Color("aaa6bd")]]:
		var l := label(v, line[0], line[1], line[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

## Описание награды: у каждого оружия «Тройная атака» и «Острая сталь» работают по-своему.
func about(id: String) -> String:
	var own := "%s_d_%s" % [id, world.hero.weapon] if world else ""
	return tr(own if Loc.TEXT.has(own) else id + "_d")

## Карточка растёт вслед за текстом: длинное имя или перевод не вылезают за рамку.
func _grow(card: Control, v: Control) -> void:
	var base := card.custom_minimum_size.y
	var fit := func() -> void:
		# Пока ширина неизвестна, перенос строк даёт ложную высоту.
		if v.size.x > 100.0:
			card.custom_minimum_size.y = maxf(base, ceilf(v.offset_top + v.get_combined_minimum_size().y + 22.0))
	v.minimum_size_changed.connect(fit)
	v.sort_children.connect(fit)

## Персонажи: щелчок выбирает купленного или покупает нового.
func show_heroes() -> void:
	var box := open_screen("heroes")
	title(box, "HEROES")
	label(box, tr("GOLD") % Save.gold + "    " + tr("HERO_TIP"), 22, Color("f2c14e"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for id: String in Data.HEROES:
		var card := _hero_card(id)
		grid.add_child(card)
		if id == Save.hero:
			card.grab_focus()
	button(box, "BACK", show_menu)

func _hero_card(id: String) -> Button:
	var h: Dictionary = Data.HEROES[id]
	var own := id in Save.heroes
	var chosen := id == Save.hero
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = Vector2(300, 250)
	b.disabled = not own and Save.gold < h.cost
	for state: Array in [["normal", UI_CARD], ["hover", UI_CARD_HOVER], ["focus", UI_CARD_HOVER], ["pressed", UI_CARD], ["disabled", UI_CARD]]:
		b.add_theme_stylebox_override(state[0], Hud.box(state[1], 24))
	b.pressed.connect(func() -> void:
		if id == Save.hero:
			Sfx.play("ui")
			show_hero()
			return
		var bought := id not in Save.heroes
		if Save.take_hero(id):
			if Save.heroes.size() == Data.HEROES.size():
				Platform.unlock("HEROES")
			Sfx.play("combo" if bought else "ui")
			show_heroes())
	b.draw.connect(func() -> void:
		var tex: Texture2D = Hero.look(id, Save.looks.get(id, 0))
		var s := Vector2(tex.get_width() / float(Hero.COLS), tex.get_height() / 2.0)
		b.draw_circle(Vector2(62, 60), 40, Color("120c1c"))
		b.draw_arc(Vector2(62, 60), 40, 0, TAU, 40, Color("f2c14e") if chosen else Color("55447a"), 4.0)
		b.draw_texture_rect_region(tex, Rect2((Vector2(62, 57) - s * Hero.fit(tex, 3) / 2.0).round(), s * Hero.fit(tex, 3)), Rect2(Vector2.ZERO, s), Color.WHITE if own else Color(0.62, 0.6, 0.72))
		var arm: Texture2D = Hero.WEAPON[h.weapon]
		b.draw_set_transform(Vector2(90, 80), -PI / 4.0, Vector2(2, 2))
		b.draw_texture(arm, -arm.get_size() / 2.0, Color.WHITE if own else Color(0.62, 0.6, 0.72))
		b.draw_set_transform(Vector2.ZERO)
		# Первая способность в рамке, остальные из набора открываются в забеге.
		for i in h.pool.size():
			Icons.draw(b, h.pool[i] if i > 0 or not own else Save.opening(id), Vector2(34 + i * 34 + (6 if i > 0 else 0), 198), 1)
		b.draw_rect(Rect2(18, 182, 32, 32), Color("f2c14e") if own else Color("55447a"), false, 2.0)
		var state := tr("HERO_ON") if chosen else tr("HERO_PICK") if own else str(h.cost)
		if own:
			b.draw_string(SMALL, Vector2(140, 231), tr("RANK_N") % Chronicle.rank_of(id), HORIZONTAL_ALIGNMENT_RIGHT, 130, 18, Color("d3b0ff"))
		else:
			b.draw_texture_rect(preload("res://art/gold_3.png"), Rect2(30, 217, 18, 18), false)
		b.draw_string(SMALL, Vector2(30 if own else 54, 231), state, HORIZONTAL_ALIGNMENT_LEFT, 130, 18, Color("5fd6b8") if own else Color("f2c14e") if not b.disabled else Color("aaa6bd"))
		if chosen:
			b.draw_rect(Rect2(Vector2(8, 8), b.size - Vector2(16, 16)), Color("f2c14e"), false, 4.0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	v.offset_left = 18
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	# Имя и оружие справа от портрета, описание под ним во всю ширину.
	var head := VBoxContainer.new()
	head.custom_minimum_size.y = 84
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := MarginContainer.new()
	side.add_theme_constant_override("margin_left", 98)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(head)
	v.add_child(side)
	for line: Array in [[tr("H_" + id), 22, Color("f2c14e")], [tr("W_" + String(h.weapon)), 18, Color("5fd6b8")], [tr("H_" + id + "_d"), 18, Color("f5ecd8")]]:
		var l := label(v if line[0] == tr("H_" + id + "_d") else head, line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

## Мастерство выбранного героя: звание, облик и способность, с которой он начинает.
func show_hero() -> void:
	var id := Save.hero
	var rank := Chronicle.rank_of(id)
	var box := open_screen("hero")
	title(box, "H_" + id)
	label(box, _rank_line(id), 22, Color("d3b0ff"))
	var steps := Control.new()
	steps.custom_minimum_size = Vector2(754, 26)
	steps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	steps.draw.connect(func() -> void:
		var last := Chronicle.RANKS.size()
		for i in last:
			var r := Rect2(i * 76, 4, 70, 18)
			steps.draw_rect(r, Color("120c1c"))
			var k: float = 1.0 if i < rank - 1 or rank == last else 0.0 if i >= rank else (int(Save.mastery.get(id, 0)) - Chronicle.RANKS[i]) / float(Chronicle.RANKS[i + 1] - Chronicle.RANKS[i])
			steps.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(roundf(33.0 * k) * 2.0, 14)), Color("9a5fe0")))
	box.add_child(steps)
	label(box, tr("RANK_d"), 18, Color("aaa6bd"))
	label(box, tr("LOOKS"), 22, Color("f2c14e"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for i in 4:
		var tex := Hero.look(id, i)
		var s := Vector2(tex.get_width() / float(Hero.COLS), tex.get_height() / 2.0)
		_choice(row, "Look%d" % i, Chronicle.look_open(id, i), tr("NEED_RANK") % Chronicle.LOOK_RANK[i] if i < 3 else tr("BY_FEAT") % Chronicle.feat_name(Chronicle.LOOK_FEAT[id]), i == Save.looks.get(id, 0), func() -> void: Save.looks[id] = i,
			func(b: Button, on: bool) -> void: b.draw_texture_rect_region(tex, Rect2((Vector2(b.size.x / 2.0, 58) - s * Hero.fit(tex, 3) / 2.0).round(), s * Hero.fit(tex, 3)), Rect2(Vector2.ZERO, s), Color.WHITE if on else Color(0.1, 0.07, 0.15)))
	label(box, tr("OPENS_WITH"), 22, Color("f2c14e"))
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for i in 3:
		var skill: String = Data.HEROES[id].pool[i]
		_choice(row, "Open%d" % i, rank >= Chronicle.OPEN_RANK[i], tr("NEED_RANK") % Chronicle.OPEN_RANK[i], skill == Save.opening(id), func() -> void: Save.opens[id] = skill,
			func(b: Button, _on: bool) -> void:
				Icons.draw(b, skill, Vector2(b.size.x / 2.0, 40), 2)
				b.draw_string(SMALL, Vector2(0, 86), tr(skill), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 18, Data.ABILITIES[skill].color))
	button(box, "BACK", show_heroes).grab_focus()

## Плитка выбора: закрытая показывает, какое звание или подвиг её откроет.
func _choice(row: Control, id: String, open: bool, need: String, chosen: bool, act: Callable, paint: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = Vector2(244, 134)
	b.disabled = not open
	b.pressed.connect(func() -> void:
		act.call()
		Save.store()
		Sfx.play("ui")
		show_hero()
		screen.find_child(id, true, false).grab_focus())
	b.draw.connect(func() -> void:
		paint.call(b, open)
		b.draw_string(SMALL, Vector2(0, 120), tr("CHOSEN") if chosen else tr("CHOOSE") if open else need, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 18, Color("f2c14e") if chosen else Color("5fd6b8") if open else Color("aaa6bd"))
		if chosen:
			b.draw_rect(Rect2(Vector2(4, 4), b.size - Vector2(8, 8)), Color("f2c14e"), false, 4.0))
	row.add_child(b)

# --- Восхождение ---

## Гора: десять ступеней, каждая следующая добавляет усложнение к прежним.
func show_ascent() -> void:
	var box := open_screen("ascent")
	title(box, "ASCENT")
	label(box, tr("ASCENT_d"), 18)
	var top := mini(Save.ascent + 1, Data.STAGES)
	stage_pick = clampi(stage_pick if stage_pick > 0 else top, 1, top)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for n in range(1, Data.STAGES + 1):
		var b := button(row, "", func() -> void:
			stage_pick = n
			show_ascent()
			screen.find_child("Stage%d" % n, true, false).grab_focus())
		b.name = "Stage%d" % n
		b.text = str(n)
		b.custom_minimum_size = Vector2(76, 52)
		b.disabled = n > top
		if n <= Save.ascent:
			b.add_theme_color_override("font_color", Color("5fd6b8"))
		if n == stage_pick:
			b.add_theme_color_override("font_color", Color("f2c14e"))
			b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2(4, 4), b.size - Vector2(8, 8)), Color("f2c14e"), false, 4.0))
	# Список усложнений всегда в две колонки одной высоты: кнопки не прыгают.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for n in range(1, Data.STAGES + 1):
		var l := label(grid, "%d. %s" % [n, tr("STAGE_%d" % n)], 18, Color("f5ecd8") if n <= stage_pick else Color("6d6a85"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var first := stage_pick > Save.ascent
	label(box, tr("STAGE_GOLD" if first else "STAGE_AGAIN") % Data.stage_gold(stage_pick, first), 22, Color("f2c14e"))
	_difficulty_row(box, show_ascent)
	var go := _pair(box, ["BEGIN", func() -> void: start_ascent(stage_pick)], ["BACK", show_menu])
	go[0].grab_focus()

## Сколько горы позади: пройденные ярусы золотые, боссы крупнее.
func _slope(box: Control, now: int) -> void:
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(620, 44)
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	strip.draw.connect(func() -> void:
		var spot := func(i: int) -> Vector2: return Vector2(24 + i * 52, 34 - i * 2)
		for i in Data.TIERS - 1:
			strip.draw_line(spot.call(i), spot.call(i + 1), Color("c98a2b") if i < now - 1 else Color("3a2d55"), 4.0)
		for i in Data.TIERS:
			var c: Vector2 = spot.call(i)
			var s := 14.0 if i in Data.BOSS_TIERS else 9.0
			var col := Color("f2c14e") if i < now else Color("5fd6b8") if i == now else Color("a32a35") if i in Data.BOSS_TIERS else Color("55447a")
			for part: Array in [[s + 3.0, Color("120c1c")], [s, col]]:
				var q: float = part[0]
				strip.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)]), part[1]))
	box.add_child(strip)

## Карточка из значка и строк: для привала и развилки.
func _plate(i: int, size: Vector2, col: Color, lines: Array, paint: Callable, act: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	for state: Array in [["normal", UI_CARD], ["hover", UI_CARD_HOVER], ["focus", UI_CARD_HOVER], ["pressed", UI_CARD]]:
		b.add_theme_stylebox_override(state[0], Hud.box(state[1], 24))
	b.pressed.connect(act)
	b.draw.connect(func() -> void:
		var c := Vector2(size.x / 2, 70)
		b.draw_circle(c, 44, Color("120c1c"))
		b.draw_arc(c, 44, 0, TAU, 40, Color(col, 0.8), 4.0)
		paint.call(b, c))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	v.offset_top = 124
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	_grow(b, v)
	for k in lines.size():
		var l := label(v, ("%d. " % (i + 1) if k == 0 else "") + String(lines[k][0]), 22 if k == 0 else 18, lines[k][1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _health_line(box: Control) -> void:
	label(box, tr("HEALTH") % [ceili(world.hero.hp), roundi(world.hero.max_hp), int(world.gold)], 22, Color("5fd6b8"))

## Привал: лечение, торговец или улучшение, только одно.
func show_halt() -> void:
	var a := world.ascent
	var box := open_screen("halt")
	title(box, "HALT")
	_slope(box, a.tier + 1)
	_health_line(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	var cream := Color("f5ecd8")
	var heal := roundi(minf(world.hero.max_hp * a.heal_share(), world.hero.max_hp - world.hero.hp))
	var cards := [
		["heal", Color("9fd86b"), tr("HALT_HEAL_d") % heal, func(b: Button, c: Vector2) -> void: b.draw_texture_rect(World.KAZY, Rect2(c - Vector2(32, 22), Vector2(64, 44)), false)],
		["trader", Color("f2c14e"), tr("HALT_TRADER_d"), func(b: Button, c: Vector2) -> void: b.draw_texture_rect(World.CHEST, Rect2(c - Vector2(32, 24), Vector2(64, 48)), false)],
		["craft", Color("8fdcff"), tr("HALT_CRAFT_d"), func(b: Button, c: Vector2) -> void: Icons.draw(b, "power", c, 2)]]
	for i in cards.size():
		var it: Array = cards[i]
		var card := _plate(i, Vector2(320, 236), it[1], [[tr("HALT_" + String(it[0]).to_upper()), it[1]], [it[2], cream]], it[3], halt.bind(it[0]))
		row.add_child(card)
		if i == 0 and no_mouse:
			card.grab_focus()
	_skill_row(box, show_halt)

## Развилка: на каждой дороге видно задачу, награду и опасность.
func show_fork() -> void:
	var a := world.ascent
	var box := open_screen("fork")
	title(box, "FORK")
	_slope(box, a.tier + 1)
	_health_line(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for i in a.roads.size():
		var r := a.roads[i]
		var lines := [[tr("TASK_" + r.task), Color("ffe08a")], [tr("TASK_%s_d" % r.task), Color("f5ecd8")]]
		if not r.bosses.is_empty():
			lines[1] = [", ".join(r.bosses.map(func(id: String) -> String: return tr("BOSS_" + id))), Color("f5ecd8")]
		lines.append([tr("GIFT_ON") % (tr("AG_" + r.gift) + (" ×2" if r.rich else "")), Color("5fd6b8")])
		lines.append([tr("PERIL_" + r.danger) if r.danger != "" else tr("PERIL_none"), Color("e0523f") if r.danger != "" else Color("aaa6bd")])
		lines.append([tr("CH_%d" % r.land), Color("d3b0ff")])
		var card := _plate(i, Vector2(420, 316), Color("e0523f") if r.danger != "" else Color("c98a2b"), lines, func(b: Button, c: Vector2) -> void: Ascent.draw_icon(b, r.task, c, 4.0), choose_road.bind(i))
		row.add_child(card)
		if i == 0 and no_mouse:
			card.grab_focus()
	_skill_row(box, show_fork)

## Испытание дня: что выпало сегодня и лучший счёт.
func show_daily() -> void:
	var day := Chronicle.today()
	var now := Chronicle.trial(day, Save.cleared)
	var box := open_screen("daily")
	title(box, "DAILY")
	label(box, tr("DAILY_d"), 18)
	label(box, tr("DAILY_WHO") % [tr("H_" + now.hero), now.chapter + 1, tr("CH_%d" % now.chapter)], 22, Color("f2c14e"))
	var kit := Control.new()
	kit.custom_minimum_size = Vector2(620, 116)
	kit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kit.draw.connect(func() -> void:
		var tex: Texture2D = Hero.SKINS[now.hero]
		var s := Vector2(tex.get_width() / float(Hero.COLS), tex.get_height() / 2.0)
		kit.draw_texture_rect_region(tex, Rect2((Vector2(60, 58) - s * Hero.fit(tex, 4) / 2.0).round(), s * Hero.fit(tex, 4)), Rect2(Vector2.ZERO, s))
		var things: Array = [Data.HEROES[now.hero].start[0], now.skill] + now.items
		for i in things.size():
			var c := Vector2(186 + i * 124, 36)
			Icons.draw(kit, things[i], c, 2)
			kit.draw_multiline_string(SMALL, c + Vector2(-60, 48), tr(things[i]), HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 2, Color("aaa6bd")))
	box.add_child(kit)
	for id: String in now.oaths:
		label(box, tr("O_" + id) + ". " + tr("O_" + id + "_d"), 18, Color("d3b0ff"))
	var best := Chronicle.daily_best(day)
	label(box, tr("DAILY_DONE") if Chronicle.daily_won(day) else tr("DAILY_GOLD") % Chronicle.DAILY_GOLD, 22, Color("5fd6b8"))
	label(box, tr("DAILY_BEST") % best if best > 0 else tr("DAILY_NEW"), 18, Color("aaa6bd"))
	button(box, "BEGIN", start_daily).grab_focus()
	button(box, "BACK", show_menu)

# --- Летопись ---

func show_chronicle(page_id := book) -> void:
	book = page_id
	var box := open_screen("chronicle")
	title(box, "CHRONICLE")
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	for id: String in ["tasks", "feats", "beasts", "combos"]:
		var b := button(tabs, "BOOK_" + id, show_chronicle.bind(id))
		b.name = "Book_" + id
		b.custom_minimum_size = Vector2(230, 42)
		if id == book:
			b.add_theme_color_override("font_color", Color("f2c14e"))
			b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2(4, 4), b.size - Vector2(8, 8)), Color("f2c14e"), false, 4.0))
	match book:
		"tasks": _book_tasks(box)
		"feats": _book_feats(box)
		"beasts": _book_beasts(box)
		"combos": _book_combos(box)
	button(box, "BACK", show_menu)
	tabs.find_child("Book_" + book, true, false).grab_focus()

func _book_tasks(box: Control) -> void:
	label(box, tr("TASKS_d"), 18)
	for i in Save.tasks.size():
		var q := Save.tasks[i]
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var card := PanelContainer.new()
		card.name = "Task%d" % i
		card.add_theme_stylebox_override("panel", Hud.box(UI_BUTTON, 8, 8))
		card.custom_minimum_size = Vector2(800, 84)
		row.add_child(card)
		card.draw.connect(func() -> void:
			card.draw_string(SMALL, Vector2(24, 34), Chronicle.task_text(q), HORIZONTAL_ALIGNMENT_LEFT, 640, 18, Color("f5ecd8"))
			card.draw_string(SMALL, Vector2(670, 34), "+%d" % Chronicle.TASKS[q.kind], HORIZONTAL_ALIGNMENT_RIGHT, 80, 18, Color("f2c14e"))
			card.draw_texture_rect(World.GOLD[2], Rect2(758, 18, 18, 18), false)
			card.draw_rect(Rect2(24, 50, 600, 16), Color("120c1c"))
			card.draw_rect(Rect2(26, 52, roundf(298.0 * q.have / q.n) * 2.0, 12), Color("5fd6b8"))
			card.draw_string(SMALL, Vector2(640, 65), "%d / %d" % [q.have, q.n], HORIZONTAL_ALIGNMENT_RIGHT, 136, 18, Color("aaa6bd")))
		var b := button(row, "SWAP_TASK", func() -> void:
			if Chronicle.swap_task(i):
				show_chronicle("tasks"))
		b.name = "Swap%d" % i
		b.custom_minimum_size = Vector2(170, 84)
		b.disabled = Save.swaps <= 0
	label(box, tr("SWAPS_ONE") if Save.swaps > 0 else tr("SWAPS_NONE"), 18, Color("aaa6bd"))
	label(box, tr("TALLY") % [Chronicle.count("task"), Chronicle.count("kill"), Chronicle.count("elite"), Chronicle.count("rune")], 18, Color("d3b0ff"))

## Плитки страницы и строка пояснения под ними. Её показывают наведение и выбор стрелками.
func _tiles(box: Control, columns: int, size: Vector2, ids: Array, paint: Callable, about: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	var note := label(box, tr("BOOK_HINT"), 18, Color("f5ecd8"))
	note.name = "Note"
	note.custom_minimum_size = Vector2(1100, 48)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for id: String in ids:
		var b := Button.new()
		b.name = "Tile_" + id
		b.custom_minimum_size = size
		b.draw.connect(paint.bind(b, id))
		var tell := func() -> void: note.text = about.call(id)
		b.mouse_entered.connect(tell)
		b.focus_entered.connect(tell)
		b.pressed.connect(tell)
		grid.add_child(b)

func _book_feats(box: Control) -> void:
	var all := Chronicle.feats()
	var ids := all.keys().filter(func(id: String) -> bool: return not id.begins_with("COMBO_"))
	label(box, tr("FEATS_d") % [Save.feats.size(), all.size()], 18)
	_tiles(box, 3, Vector2(400, 28), ids, func(b: Button, id: String) -> void:
		var own := id in Save.feats
		b.draw_rect(Rect2(12, 7, 14, 14), Color("120c1c"))
		b.draw_rect(Rect2(14, 9, 10, 10), Color("f2c14e") if own else Color("3a2d55"))
		b.draw_string(SMALL, Vector2(36, 20), Chronicle.feat_name(id), HORIZONTAL_ALIGNMENT_LEFT, 300 if Chronicle.gift_name(id) == "" else 268, 18, Color("f2c14e") if own else Color("aaa6bd"))
		_gift(b, id, Vector2(322, 14))
		b.draw_string(SMALL, Vector2(336, 20), "+%d" % all[id], HORIZONTAL_ALIGNMENT_RIGHT, 52, 18, Color("6d6a85") if own else Color("5fd6b8")),
		func(id: String) -> String:
			var s := tr("F_BOSS_d") if id.begins_with("BOSS_") else tr("F_" + id + "_d")
			if Chronicle.GOALS.has(id) and id not in Save.feats:
				s += "  %d / %d" % [Chronicle.count(Chronicle.GOALS[id][0]), Chronicle.GOALS[id][1]]
			if Chronicle.PRIZES.has(id):
				s += ". " + tr("GIFT_NOTE") % [tr(Chronicle.PRIZES[id]), tr(Chronicle.PRIZES[id] + "_d")]
			elif Chronicle.dressed(id) != "":
				s += ". " + Chronicle.gift_name(id)
			return s)

## Значок награды подвига: трофей или голова героя в новом облике.
func _gift(b: Button, id: String, at: Vector2) -> void:
	if Chronicle.PRIZES.has(id):
		Icons.draw(b, Chronicle.PRIZES[id], at, 1)
	elif Chronicle.dressed(id) != "":
		var tex := Hero.look(Chronicle.dressed(id), 3)
		var w := tex.get_width() / float(Hero.COLS)
		b.draw_texture_rect_region(tex, Rect2(at - Vector2(13, 12), Vector2(26, 24)), Rect2(roundf(w / 2.0) - 13, 0, 26, 24))

func _book_beasts(box: Control) -> void:
	var met := Chronicle.beasts_met()
	for b: String in Data.BOSSES:
		if "BOSS_" + b in Save.feats:
			met.append(b)
	label(box, tr("BEASTS_d") % [met.size(), Chronicle.BEASTS.size() + Data.BOSSES.size()], 18)
	_tiles(box, 10, Vector2(112, 118), Chronicle.BEASTS + Data.BOSSES, func(b: Button, id: String) -> void:
		var boss := id in Data.BOSSES
		var tex: Texture2D = Boss.look(id, Data.HEROES[Save.hero].weapon) if boss else Enemy.SHEETS[id]
		var s := Vector2(tex.get_width() / float(Boss.COLS if boss else Enemy.cols(id)), tex.get_height() / 2.0)
		var zoom := 2.0 if s.x <= 60.0 and s.y <= 40.0 else 1.0
		b.draw_texture_rect_region(tex, Rect2((Vector2(56, 48) - s * zoom / 2.0).round(), s * zoom), Rect2(Vector2.ZERO, s), Color.WHITE if id in met else Color(0.06, 0.03, 0.1))
		b.draw_string(SMALL, Vector2(0, 108), _beast_mark(id) if id in met else "???", HORIZONTAL_ALIGNMENT_CENTER, 112, 18, Color("f2c14e") if boss else Color("aaa6bd")),
		func(id: String) -> String:
			var boss := id in Data.BOSSES
			if id not in met:
				return tr("BOSS_HIDDEN") if boss else tr("BEAST_HIDDEN")
			var about := "HINT_" + id if boss else "E_%s_d" % id if Loc.TEXT.has("E_%s_d" % id) else "NEW_" + id
			return "%s. %s" % [tr("BOSS_" + id if boss else "E_" + id), tr(about)])

func _beast_mark(id: String) -> String:
	var n := Chronicle.count(("boss:" if id in Data.BOSSES else "kill:") + id)
	return "× %d" % n if n > 0 else tr("SEEN")   # побеждён до того, как появилась летопись

func _book_combos(box: Control) -> void:
	var own := Chronicle.COMBOS.filter(func(c: String) -> bool: return "COMBO_" + c in Save.feats)
	label(box, tr("COMBOS_d") % [own.size(), Chronicle.COMBOS.size()], 18)
	_tiles(box, 4, Vector2(292, 34), Chronicle.COMBOS, func(b: Button, id: String) -> void:
		var pair: Array = Data.PAIRS.get(id, [{"IMPACT": ["push", "hook"], "HUNT": ["mark", "mark"], "POWDER": ["wall", "wall"]}.get(id, [])])[0]
		for i in 2 if pair[0] != pair[1] else 1:
			Icons.draw(b, pair[i], Vector2(26 + i * 30, 17), 1)
		b.draw_string(SMALL, Vector2(76, 23), tr("C_" + id).to_lower() if id in own else "???", HORIZONTAL_ALIGNMENT_LEFT, 210, 18, Color("ffc94d") if id in own else Color("aaa6bd")),
		func(id: String) -> String:
			var s := tr("CD_" + id)
			return s + ("  × %d" % Chronicle.count("combo:" + id) if id in own and Chronicle.count("combo:" + id) > 0 else ""))

## Юрта: золото с забегов меняется на постоянные улучшения.
func show_camp() -> void:
	clear_run()
	Sfx.music("menu")
	var box := open_screen("camp")
	title(box, "CAMP")
	label(box, tr("GOLD") % Save.gold, 22, Color("f2c14e"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for id: String in Data.CAMP:
		grid.add_child(_camp_row(id))
	var play := button(box, "PLAY", show_chapters)
	button(box, "BACK", show_menu)
	play.grab_focus()

func _camp_row(id: String) -> Button:
	var level := int(Save.camp.get(id, 0))
	var top: int = Data.CAMP[id][0]
	var cost := Data.camp_cost(id, level)
	var b := Button.new()
	b.custom_minimum_size = Vector2(480, 76)
	b.disabled = level >= top or Save.gold < cost
	b.pressed.connect(func() -> void:
		if Save.buy(id):
			Sfx.play("combo")
			show_camp())
	b.draw.connect(func() -> void:
		Icons.draw(b, {"camp_hp": "vigor", "camp_dmg": "power", "camp_armor": "armor", "camp_speed": "boots", "camp_magnet": "magnet", "camp_gold": "leech", "camp_reroll": "echo"}[id], Vector2(40, 38), 2)
		b.draw_string(SMALL, Vector2(76, 30), tr(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f2c14e"))
		b.draw_string(SMALL, Vector2(76, 58), tr(id + "_d"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f5ecd8"))
		for i in top:
			var c := Vector2(464 - (top - 1 - i) * 18, 24)
			b.draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), Color("120c1c"))
			b.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), Color("f2c14e") if i < level else Color("3a2d55"))
		var price := tr("CAMP_MAX") if level >= top else str(cost)
		b.draw_string(SMALL, Vector2(300, 58), price, HORIZONTAL_ALIGNMENT_RIGHT, 170, 18, Color("5fd6b8") if not b.disabled else Color("aaa6bd")))
	return b

func show_pause() -> void:
	if world.farewell > 0.0:
		return   # босс рассыпается, глава уже выиграна
	release_input()
	world.running = false
	var box := open_screen("pause")
	title(box, "PAUSE")
	_skill_row(box, show_pause)
	if not world.owned.is_empty():
		var parts: Array[String] = []
		for id: String in world.owned:
			parts.append(tr(id) + (" ×%d" % world.owned[id] if world.owned[id] > 1 else ""))
		var l := label(box, tr("OWNED") % ", ".join(parts), 18, Color("ffc94d"))
		l.custom_minimum_size.x = 760
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(box, "RESUME", resume).grab_focus()
	button(box, "SETTINGS", show_settings.bind(show_pause))
	var levels := Data.difficulties(Save.cleared)
	var turn := button(box, "DIFF", func() -> void:
		Save.difficulty = levels[(levels.find(world.difficulty) + 1) % levels.size()]
		Save.store()
		world.set_difficulty(Save.difficulty)
		show_pause()
		screen.find_child("Diff", true, false).grab_focus())
	turn.name = "Diff"
	turn.text = tr("DIFF") % tr("DIFF_" + world.difficulty)
	turn.visible = trial.is_empty()   # в испытании дня сложность у всех одна
	button(box, "TO_MENU", func() -> void:
		give_up()
		show_menu())
	_controls(box)

func show_draft() -> void:
	var box := open_screen("draft")
	title(box, "DRAFT")
	label(box, tr("LEVEL") % world.level, 22, Color("5fd6b8"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for i in offers.size():
		var card := _card(offers[i], i, pick.bind(offers[i]), Vector2(320, 352))
		row.add_child(card)
		if i == 0 and no_mouse:
			card.grab_focus()
	var again := button(box, "", reroll)
	again.text = "4. " + tr("REROLL") % rerolls
	again.disabled = rerolls <= 0
	_skill_row(box, show_draft)

## Сундук: один предмет из трёх. Пара соединяется сама.
func show_find() -> void:
	var box := open_screen("find")
	title(box, "FIND")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for i in offers.size():
		var card := _card(offers[i], i, pick_item.bind(offers[i]), Vector2(320, 352))
		row.add_child(card)
		if i == 0 and no_mouse:
			card.grab_focus()
	button(box, "", skip_item).text = "4. " + tr("SKIP") % int(Data.SKIP_HEAL)
	_skill_row(box, show_find)

func show_bag() -> void:
	guard_until = Time.get_ticks_msec() + 250
	var box := open_screen("bag")
	title(box, "SLOT_PICK")
	label(box, tr("BAG_FOR") % tr(pending), 22, Color("8fdcff"))
	label(box, tr(pending + "_d"), 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	for i in world.bag.size():
		var card := _card(world.bag[i], i, _put_item.bind(i), Vector2(284, 360))
		row.add_child(card)
		if i == 0 and no_mouse:
			card.grab_focus()
	button(box, "BACK", _leave_bag)

## Предмет сумки в общем ряду: при наведении рассказывает о себе и о своей паре.
func _item_tile(i: int, note: Label) -> Button:
	var b := Button.new()
	b.name = "Item%d" % i
	b.custom_minimum_size = Vector2(60, 88)
	for state: String in ["normal", "hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var id: String = world.bag[i] if i < world.bag.size() else ""
	var about := func() -> void:
		if lifted < 0:
			note.text = tr("BAG_EMPTY") if id == "" else "%s, %s: %s. %s" % [tr(id), tr("ITEM_RANK") % world.rank(id), tr(id + "_d"), _pair_note(id, ". ")]
	b.mouse_entered.connect(about)
	b.focus_entered.connect(about)
	b.draw.connect(func() -> void:
		var r := Rect2(2, 6, 56, 56)
		b.draw_style_box(hud.lit if b.is_hovered() or b.has_focus() or id in Data.RECIPES else hud.plain, r)
		if id != "":
			Icons.draw(b, id, r.get_center(), 1)
			Hud.rank_pips(b, Vector2(30, 70), world.rank(id)))
	return b

## Чью супер-версию открывает предмет. Если способность уже у героя, говорим только о ней.
func _key_note(id: String) -> String:
	var opens := Data.KEYS.keys().filter(func(a: String) -> bool: return a in world.kit and (Data.KEYS[a] == id or Data.recipe_of(Data.KEYS[a]) == id))
	if opens.is_empty():
		return ""
	var mine := opens.filter(func(a: String) -> bool: return a in world.hero.slots)
	var key := tr("OPENS") % ", ".join((opens if mine.is_empty() else mine).map(func(a: String) -> String: return tr(a)))
	return key + " " + tr("NOT_YET") if mine.is_empty() else key

func _pair_note(id: String, gap := "\n") -> String:
	var parts: Array[String] = [_key_note(id)]
	if id in Data.ITEMS:
		parts.append(tr("PAIR") % [tr(Data.partner_of(id)), tr(Data.recipe_of(id))])
	elif id in Data.TROPHIES or parts[0] == "":
		parts.append(tr("TROPHY" if id in Data.TROPHIES else "LEGEND"))
	return gap.join(parts.filter(func(p: String) -> bool: return p != ""))

## Четыре способности забега. Щелчок по двум или перетаскивание меняет их местами.
func _skill_row(box: Control, reopen: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	# Важнее всего сказать, почему способность больше не растёт.
	var tip := tr("SWAP_HINT") if world.hero.slots.count("") < 3 else ""
	for id in world.hero.slots:
		if id != "" and world.lacks_key(id):
			tip = "%s: %s" % [tr(id), tr("NEED_ITEM") % tr(Data.KEYS[id])]
			break
	var note := label(box, tip, 18, Color("aaa6bd"))
	note.custom_minimum_size = Vector2(760, 44)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 4:
		row.add_child(_skill_tile(i, row, note, reopen))
	var gap := Control.new()
	gap.custom_minimum_size.x = 20
	row.add_child(gap)
	for i in Data.BAG:
		row.add_child(_item_tile(i, note))

func _skill_tile(i: int, row: Control, note: Label, reopen: Callable) -> Button:
	var b := Button.new()
	b.name = "Skill%d" % i
	b.custom_minimum_size = Vector2(76, 88)
	for state: String in ["normal", "hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var swap := func(from: int) -> void:
		Sfx.play("ui")
		swap_skills(from, i)
		reopen.call()
	b.pressed.connect(func() -> void:
		if lifted < 0:
			Sfx.play("ui")
			lifted = i
			note.text = tr("SWAP_PICKED")
		elif lifted == i:
			lifted = -1
			note.text = tr("SWAP_HINT")
		else:
			swap.call(lifted)
		for other in row.get_children():
			other.queue_redraw())
	var about := func() -> void:
		if lifted < 0:
			note.text = _skill_info(i)
	b.mouse_entered.connect(about)
	b.focus_entered.connect(about)
	b.set_drag_forwarding(
		func(_at: Vector2) -> Variant:
			var ghost := Control.new()
			ghost.draw.connect(func() -> void: Icons.draw(ghost, world.hero.slots[i], Vector2.ZERO, 2))
			if world.hero.slots[i] == "":
				return null
			b.set_drag_preview(ghost)
			return {"skill": i},
		func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("skill") and data.skill != i,
		func(_at: Vector2, data: Variant) -> void: swap.call(int(data.skill)))
	b.draw.connect(func() -> void:
		var id := world.hero.slots[i]
		var r := Rect2(4, 0, 68, 68)
		b.draw_style_box(hud.lit if lifted == i or b.is_hovered() or b.has_focus() else hud.plain, r)
		if id != "":
			Icons.draw(b, id, r.get_center() + Vector2(2, 4), 2)
			Hud.pips(b, Vector2(38, 78), world, id)
			Hud.need_badge(b, r, world, id)
		else:
			b.draw_string(SMALL, Vector2(4, 48), "+", HORIZONTAL_ALIGNMENT_CENTER, 68, 33, Color("6d6a85"))
		if lifted == i:
			b.draw_rect(r, Color("fff0a8"), false, 4.0)
		b.draw_string_outline(SMALL, Vector2(11, 18), Binds.names()[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 8, Hud.INK)
		b.draw_string(SMALL, Vector2(11, 18), Binds.names()[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f2c14e")))
	return b

func _skill_info(i: int) -> String:
	var id := world.hero.slots[i]
	if id == "":
		return tr("SLOT_LATER")
	if world.is_super(id):
		return "%s: %s" % [tr("S_" + id), tr("S_" + id + "_d")]
	var parts: Array[String] = []
	for t: String in Data.TALENTS:
		if Data.TALENTS[t][0] == id and world.tal(t) > 0:
			parts.append(tr(t) + (" ×%d" % world.tal(t) if world.tal(t) > 1 else ""))
	var head := tr("TALENT") % [tr(id), world.skill_level(id), Data.SKILL_MAX]
	if world.lacks_key(id):
		head += ". " + tr("NEED_ITEM") % tr(Data.KEYS[id])
	var mates := _combo_names(id, 3)
	if mates != "":
		head += ". " + tr("COMBOS") % mates
	return head + (". " + tr("GROWN") % ", ".join(parts) if not parts.is_empty() else "")

## Комбо, которые способность даёт с остальными способностями героя.
func _combo_names(id: String, limit: int) -> String:
	var names: Array[String] = []
	for c in Data.combos_of(id, world.hero.slots).slice(0, limit):
		names.append(tr("C_" + c).to_lower())
	return ", ".join(names)

## Новое место стартовых способностей запоминается для следующих забегов.
func swap_skills(a: int, b: int) -> void:
	var slots := world.hero.slots
	var same := func(i: int) -> bool: return Save.layout[i] in ["", slots[i]] or slots[i] == Save.opening(Save.hero)
	if trial.is_empty() and same.call(a) and same.call(b):
		var id := Save.layout[a]
		Save.layout[a] = Save.layout[b]
		Save.layout[b] = id
		Save.store()
	world.hero.swap_slots(a, b)

func show_slots() -> void:
	guard_until = Time.get_ticks_msec() + 250
	var box := open_screen("slots")
	title(box, "SLOT_PICK")
	label(box, tr("SLOT_FOR") % tr(pending), 22, Data.ABILITIES[pending].color)
	label(box, tr(pending + "_d"), 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	for i in 4:
		var card := _card(world.hero.slots[i], i, pick_slot.bind(i), Vector2(284, 332))
		row.add_child(card)
		if i == 0 and no_mouse:
			card.grab_focus()
	button(box, "BACK", show_draft)

func _card(id: String, i: int, act: Callable, size: Vector2) -> Button:
	var ability := Data.ABILITIES.has(id)
	# Улучшение показывает значок и цвет своей способности.
	var skill: String = Data.TALENTS[id][0] if Data.TALENTS.has(id) else id if ability else ""
	var next := world.skill_level(skill) + 1 if Data.TALENTS.has(id) else 0
	var thing := Data.is_thing(id)
	var merge := screen_name == "find" and world.merges(id)
	var rarity: int = 0 if skill != "" or thing or id in Data.FILLERS else Data.UPGRADES[id][0]
	var col: Color = Data.ABILITIES[skill].color if skill != "" else Color("ffb347") if merge or id in Data.RECIPES else Color("8fdcff") if thing else Data.RARITY_COLOR[rarity]
	var ranked := id in world.bag
	var needed := thing and world.hero.slots.any(func(a: String) -> bool: return a != "" and (Data.KEYS[a] == id or Data.recipe_of(Data.KEYS[a]) == id))
	var b := Button.new()
	b.custom_minimum_size = size
	for state: Array in [["normal", UI_CARD], ["hover", UI_CARD_HOVER], ["focus", UI_CARD_HOVER], ["pressed", UI_CARD]]:
		b.add_theme_stylebox_override(state[0], Hud.box(state[1], 24))
	b.pressed.connect(act)
	b.draw.connect(func() -> void:
		if merge or rarity > 0 or next == Data.SKILL_MAX:
			b.draw_rect(Rect2(Vector2(8, 8), b.size - Vector2(16, 16)), Color(col, 0.9), false, 4.0)
		# Диск под значком: у редких наград он светится их цветом.
		var c := Vector2(size.x / 2, 70)
		for ray in 12:
			var d := Vector2.from_angle(ray * TAU / 12.0)
			b.draw_line(c + d * 44, c + d * 52, Color(col, 0.7), 4.0)
		b.draw_circle(c, 42, Color("120c1c"))
		b.draw_arc(c, 42, 0, TAU, 40, Color(col, 0.8), 4.0)
		Icons.draw(b, skill if skill != "" else id, c, 2)
		if ranked:
			Hud.rank_pips(b, c + Vector2(0, 56), world.rank(id))
		for k in Data.SKILL_MAX if next > 0 else 0:
			var pip := c + Vector2((k - 2) * 18.0, 56)
			b.draw_rect(Rect2(pip - Vector2(7, 7), Vector2(14, 14)), Color("120c1c"))
			b.draw_rect(Rect2(pip - Vector2(5, 5), Vector2(10, 10)), Color("fff0a8") if k == next - 1 else col if k < next else Color("3a2d55")))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	v.offset_top = 142 if next > 0 or ranked else 126
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	_grow(b, v)
	var kind := tr("R_%d" % rarity)
	if id in Data.FILLERS:
		kind = tr("R_0")
	elif thing and id in world.bag and screen_name == "find":
		kind = tr("ITEM_UP") % (world.rank(id) + 1) + "\n" + _pair_note(id)
	elif thing:
		kind = _pair_note(id)
		if merge:
			kind = tr("MERGE") % tr(Data.recipe_of(id)) + ("\n" + _key_note(id) if needed else "")
		elif screen_name == "bag" and id in Data.ITEMS and not needed:
			kind = tr("PAIR_ONLY") % tr(Data.partner_of(id))
	elif screen_name == "slots":
		kind = "%s.  %s" % [Binds.names()[i], tr("S_" + id) if world.is_super(id) else tr("LEVEL") % world.skill_level(id)]
	elif ability:
		kind = tr("NEW_ABILITY") % Binds.names()[world.hero.slots.find("")] if "" in world.hero.slots else tr("WILL_REPLACE")
		var mates := _combo_names(id, 2)
		if mates != "":
			kind = tr("COMBOS") % mates + "\n" + kind
	elif next == Data.SKILL_MAX:
		kind = tr("SUPER_NOW") % tr("S_" + skill)
	elif next > 0:
		kind = tr("TALENT") % [tr(skill), next, Data.SKILL_MAX]
	for line: Array in [["%d. %s" % [i + 1, tr(id)], 22, col], [about(id), 18, Color("f5ecd8")], [kind, 18, Color("ffe08a") if next == Data.SKILL_MAX or merge or needed else Color("aaa6bd")]]:
		var l := label(v, line[0], line[1], line[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b
