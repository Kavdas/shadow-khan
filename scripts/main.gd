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
## Способность, которую игрок взял, чтобы переставить. -1: ничего не взято.
var lifted := -1
var chapter := 0
var page := 0        # какой акт открыт на экране глав
var losses := 0      # поражений подряд в этой главе
var story: Story = null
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
		elif screen_name == "keys":
			show_settings(back)
		elif screen_name == "bag":
			show_find()
		elif screen_name == "story":
			story.ended.emit()
		elif screen_name in ["chapters", "camp", "heroes", "night"]:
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
	if world.boss and world.boss.position.distance_to(p) < 60.0:
		e = world.boss
	if e:
		world.hero.target = e
	else:
		world.hero.order_move(world.clamp_pos(p, world.hero.radius))

func _process(d: float) -> void:
	if world == null or not world.running:
		return
	var h := world.hero
	var mouse := world.cam + get_viewport().get_mouse_position()
	h.firing = firing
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

# --- Забег ---

func start_run(n := chapter) -> void:
	if n != chapter:
		losses = 0
	chapter = n
	_new_world()
	practice = false
	Sfx.music(world.theme())
	world.start_chapter(n)

## Бесконечная ночь: отдельный режим, открыт с самого начала.
func start_forever() -> void:
	chapter = 0
	_new_world()
	practice = false
	forever = true
	Sfx.music("battle")
	world.start_forever()

## Тренировка: босс последней открытой главы, типичный набор наград и выбор четвёртой способности.
func start_practice() -> void:
	chapter = mini(Save.cleared, Data.CHAPTERS.size() - 1)
	_new_world()
	practice = true
	world.practice_kit(chapter)
	offers = world.roll_draft()
	show_draft()

func _new_world() -> void:
	clear_run()
	forever = false
	rerolls = Data.REROLLS + int(Save.camp.get("camp_reroll", 0))
	close_screen()
	world = World.new()
	world.chapter = chapter
	world.difficulty = Save.difficulty
	world.rated = Save.difficulty
	world.reached = clampi(Save.cleared, Data.ACT_SIZE, Data.CHAPTERS.size())
	stage = _pixel_stage(world)
	add_child(stage)
	move_child(stage, 0)
	world.apply_hero(Save.hero)
	world.apply_camp(Save.camp)
	world.hero.slots.assign(Save.layout)
	world.forged.connect(func(_item: String) -> void: Platform.unlock("FORGE"))
	world.mastered.connect(func(_skill: String) -> void: Platform.unlock("SUPER"))
	hud = Hud.new()
	hud.world = world
	hud.lesson = 4 if Save.trained or Save.hero != "mergen" else 0
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	world.leveled.connect(_on_leveled)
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
		stage.queue_free()
		hud.queue_free()
		world = null
		hud = null

func _on_combo(id: String) -> void:
	hud.combo_done()
	if not Save.trained:
		Save.trained = true
		Save.store()
	Platform.unlock("COMBO_" + id)

func _on_leveled() -> void:
	release_input()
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
	world.take_item(pending, slot)
	world.finds -= 1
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
		Platform.unlock("BOSS_" + String(Data.CHAPTERS[chapter].boss))
		if chapter == 2 and not practice:
			Platform.unlock("FIRST_WIN")
		if chapter == Data.STORY_LENGTH - 1 and not practice:
			Platform.unlock("STORY_END")
	if not practice:
		opened = won and Save.cleared == chapter
		if opened:
			Save.cleared = chapter + 1
		if won and Data.grade(world.rated) > Data.grade(Save.done.get(chapter, "")):
			Save.done[chapter] = world.rated
		losses = 0 if won or forever else losses + 1
		_bank(Data.WIN_GOLD[world.chapter] if won and world.chapter >= 0 else 0)
		if forever:
			record = int(world.t) > int(Save.best_times.get(world.rated, 0))
			if record:
				Save.best_times[world.rated] = int(world.t)
			Save.store()
		Save.submit_score(world.score)
	Sfx.play("win" if won else "lose")
	tell_story("out_%d" % chapter if won and not practice else "", _show_end.bind(won, opened, record))

func _show_end(won: bool, opened: bool, record: bool) -> void:
	var box := open_screen("end")
	box.add_child(picture(STAG, 2))
	title(box, "FOREVER" if forever else "DAWN" if won and not practice and chapter == Data.STORY_LENGTH - 1 else "WIN" if won else "LOSE")
	if forever:
		label(box, tr("NEW_RECORD") if record else tr("BEST_TIME") % Hud.clock(Save.best_times.get(world.rated, 0)), 22, Color("5fd6b8"))
	label(box, tr("RESULT") % [Hud.clock(world.t), world.level, world.kills], 22)
	if practice:
		label(box, tr("PRACTICE_NOTE"), 18, Color("aaa6bd"))
	else:
		label(box, tr("BANKED") % [banked, Save.gold], 33, Color("f2c14e"))
	label(box, tr("RESULT2") % [world.score, world.combos] + "    " + tr("DIFF") % tr("DIFF_" + world.rated), 18, Color("aaa6bd"))
	if opened and chapter + 1 < Data.CHAPTERS.size():
		label(box, tr("OPENED") % tr("CH_%d" % (chapter + 1)), 22, Color("5fd6b8"))
	if won and not practice:
		if chapter + 1 < Data.CHAPTERS.size():
			button(box, "NEXT_CHAPTER", _enter.bind(chapter + 1))
		else:
			label(box, tr("STORY_END"), 18, Color("d3b0ff"))
			if opened:
				label(box, tr("NIGHTMARE_OPEN"), 18, Color("5fd6b8"))
		button(box, "ENDLESS", _stay)
	button(box, "AGAIN", start_practice if practice else start_forever if forever else start_run)
	# Не получается второй раз подряд: предлагаем сложность полегче.
	var softer := Data.grade(Save.difficulty) - 1
	if losses >= 2 and softer >= 0 and not practice and not forever:
		button(box, "EASIER", func() -> void:
			Save.difficulty = Data.DIFFICULTY.keys()[softer]
			Save.store()
			losses = 0
			start_run())
	if not practice:
		button(box, "CAMP", show_camp)
	button(box, "TO_MENU", show_menu)
	for c in box.get_children():
		if c is Button:
			c.grab_focus()
			break

## Золото забега уходит в юрту. За уже оплаченное второй раз не платим.
func _bank(bonus: int) -> void:
	var total := world.purse()
	banked = maxi(total - world.paid, 0) + int(bonus * Data.DIFFICULTY[world.rated].gold)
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
	if id in ["pause", "settings", "keys", "end", "camp"]:
		var panel := PanelContainer.new()
		center.add_child(panel)
		panel.add_child(box)
	else:
		center.add_child(box)
	return box

func close_screen() -> void:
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
	button(box, "SCHEME_" + Save.scheme, func() -> void:
		Save.scheme = "wasd" if Save.scheme == "mouse" else "mouse"
		Save.store()
		reopen.call())
	_toggle(box, "AUTO", Save.auto_attack, func(on: bool) -> void: Save.auto_attack = on)
	_toggle(box, "SHAKE", Save.shake, func(on: bool) -> void: Save.shake = on)
	_toggle(box, "FULLSCREEN", Save.fullscreen, func(on: bool) -> void:
		Save.fullscreen = on
		Save.set_window(on))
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
	var ids: Array[String] = world.hero.slots.duplicate() if world else Save.layout.duplicate()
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
	var buttons: Array[Button] = [button(box, "PLAY", show_chapters), button(box, "FOREVER", show_night), button(box, "HERO", show_heroes), button(box, "CAMP", show_camp), button(box, "PRACTICE", start_practice), button(box, "SETTINGS", show_settings.bind(show_menu))]
	if not OS.has_feature("web"):
		buttons.append(button(box, "QUIT", func() -> void: get_tree().quit()))
	buttons[2].text = tr("HERO") % tr("H_" + Save.hero)
	for b in buttons:
		b.custom_minimum_size.y = 40
		for state: Array in [["normal", UI_BUTTON], ["hover", UI_HOVER], ["pressed", UI_PRESS], ["focus", UI_HOVER]]:
			b.add_theme_stylebox_override(state[0], Hud.box(state[1], 8, 6))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		# Золотой ромб у выбранного пункта.
		b.draw.connect(func() -> void:
			if b.has_focus() or b.is_hovered():
				b.draw_texture(UI_GRAB, Vector2(-34, 7)))
	buttons[0].grab_focus()
	var foot := VBoxContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -40
	screen.add_child(foot)
	_controls(foot)
	var best := HBoxContainer.new()
	best.position = Vector2(64, 634)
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
	button(box, "BACK", show_menu)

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
	button(box, "BACK", show_menu)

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
		var s := Vector2(tex.get_width() / 5.0, tex.get_height() / 2.0)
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
	label(box, tr("GOLD") % Save.gold, 22, Color("f2c14e"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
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
	b.custom_minimum_size = Vector2(396, 224)
	b.disabled = not own and Save.gold < h.cost
	for state: Array in [["normal", UI_CARD], ["hover", UI_CARD_HOVER], ["focus", UI_CARD_HOVER], ["pressed", UI_CARD], ["disabled", UI_CARD]]:
		b.add_theme_stylebox_override(state[0], Hud.box(state[1], 24))
	b.pressed.connect(func() -> void:
		var bought := id not in Save.heroes
		if Save.take_hero(id):
			Sfx.play("combo" if bought else "ui")
			show_heroes())
	b.draw.connect(func() -> void:
		var tex: Texture2D = Hero.SKINS[id]
		var s := Vector2(tex.get_width() / 4.0, tex.get_height() / 2.0)
		b.draw_circle(Vector2(76, 84), 54, Color("120c1c"))
		b.draw_arc(Vector2(76, 84), 54, 0, TAU, 40, Color("f2c14e") if chosen else Color("55447a"), 4.0)
		b.draw_texture_rect_region(tex, Rect2((Vector2(76, 80) - s * 2.0).round(), s * 4.0), Rect2(Vector2.ZERO, s), Color.WHITE if own else Color(0.62, 0.6, 0.72))
		var arm: Texture2D = Hero.WEAPON[h.weapon]
		b.draw_set_transform(Vector2(112, 112), -PI / 4.0, Vector2(3, 3))
		b.draw_texture(arm, -arm.get_size() / 2.0, Color.WHITE if own else Color(0.62, 0.6, 0.72))
		b.draw_set_transform(Vector2.ZERO)
		# Первая способность крупная, остальные из набора открываются в забеге.
		for i in h.pool.size():
			Icons.draw(b, h.pool[i], Vector2(178 if i == 0 else 192 + i * 32, 184), 2 if i == 0 else 1)
		var state := tr("HERO_ON") if chosen else tr("HERO_PICK") if own else str(h.cost)
		if not own:
			b.draw_texture_rect(preload("res://art/gold_3.png"), Rect2(34, 174, 18, 18), false)
		b.draw_string(SMALL, Vector2(16, 190), state, HORIZONTAL_ALIGNMENT_CENTER, 124, 18, Color("5fd6b8") if own else Color("f2c14e") if not b.disabled else Color("aaa6bd"))
		if chosen:
			b.draw_rect(Rect2(Vector2(8, 8), b.size - Vector2(16, 16)), Color("f2c14e"), false, 4.0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	v.offset_left = 146
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	for line: Array in [[tr("H_" + id), 22, Color("f2c14e")], [tr("W_" + String(h.weapon)), 18, Color("5fd6b8")], [tr("H_" + id + "_d"), 18, Color("f5ecd8")]]:
		var l := label(v, line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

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
	button(box, "TO_MENU", show_menu)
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
	button(box, "BACK", show_find)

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
			note.text = tr("BAG_EMPTY") if id == "" else "%s, %s: %s. %s" % [tr(id), tr("ITEM_RANK") % world.rank(id), tr(id + "_d"), _pair_note(id, true)]
	b.mouse_entered.connect(about)
	b.focus_entered.connect(about)
	b.draw.connect(func() -> void:
		var r := Rect2(2, 6, 56, 56)
		b.draw_style_box(hud.lit if b.is_hovered() or b.has_focus() or id in Data.RECIPES else hud.plain, r)
		if id != "":
			Icons.draw(b, id, r.get_center(), 1)
			Hud.rank_pips(b, Vector2(30, 70), world.rank(id)))
	return b

func _pair_note(id: String, full := false) -> String:
	var opens := Data.KEYS.keys().filter(func(a: String) -> bool: return a in world.kit and (Data.KEYS[a] == id or Data.recipe_of(Data.KEYS[a]) == id))
	# Если способность уже у героя, говорим только о ней.
	var mine := opens.filter(func(a: String) -> bool: return a in world.hero.slots)
	var key := tr("OPENS") % ", ".join((mine if not mine.is_empty() else opens).map(func(a: String) -> String: return tr(a))) if not opens.is_empty() else ""
	if key != "" and mine.is_empty():
		key += " " + tr("NOT_YET")
	if id in Data.RECIPES:
		return key if key != "" else tr("LEGEND")
	if key != "" and not full:
		return key
	return (key + ". " if key != "" else "") + tr("PAIR") % [tr(Data.partner_of(id)), tr(Data.recipe_of(id))]

## Четыре способности забега. Щелчок по двум или перетаскивание меняет их местами.
func _skill_row(box: Control, reopen: Callable) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	# Важнее всего сказать, почему способность больше не растёт.
	var tip := tr("SWAP_HINT") if world.hero.slots.count("") < 3 else ""
	for id in world.hero.slots:
		if id != "" and world.key_need(id) > 0:
			tip = "%s: %s" % [tr(id), tr("NEED_ITEM") % [tr(Data.KEYS[id]), world.key_need(id)]]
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
	var need := world.key_need(id)
	if need > 0:
		head += ". " + tr("NEED_ITEM") % [tr(Data.KEYS[id]), need]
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
	var same := func(i: int) -> bool: return Save.layout[i] == "" or Save.layout[i] == slots[i]
	if same.call(a) and same.call(b):
		var id := Save.layout[a]
		Save.layout[a] = Save.layout[b]
		Save.layout[b] = id
		Save.store()
	world.hero.swap_slots(a, b)

func show_slots() -> void:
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
	var thing := id in Data.ITEMS or id in Data.RECIPES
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
			kind = tr("MERGE") % tr(Data.recipe_of(id)) + ("\n" + kind if needed else "")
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
