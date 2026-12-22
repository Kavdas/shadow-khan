extends Node
## Экраны и ход забега: меню -> волны и награды -> итог.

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
var practice := false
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
		elif world and screen == null:
			show_pause()
	elif screen_name == "draft" and c >= KEY_1 and c <= KEY_3 and c - KEY_1 < offers.size():
		pick(offers[c - KEY_1])
	elif screen_name == "draft" and c == KEY_4:
		reroll()
	elif screen_name == "slots" and c >= KEY_1 and c <= KEY_4:
		pick_slot(c - KEY_1)
	elif world and world.running and screen == null:
		var slot := Binds.current().find(c)
		if slot >= 0:
			world.hero.cast(slot, ev.position if ev is InputEventMouseButton else get_viewport().get_mouse_position())
		elif c == KEY_S and Save.scheme == "mouse":
			world.hero.stop()
		elif c == -MOUSE_BUTTON_LEFT:
			firing = true
		elif c == -MOUSE_BUTTON_RIGHT and Save.scheme == "mouse":
			_order(ev.position)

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
	var mouse := get_viewport().get_mouse_position()
	h.firing = firing
	h.aim_point = mouse
	h.wish = _wasd() if Save.scheme == "wasd" else Vector2.ZERO
	if moving:
		hold += d
		if h.target == null or hold > HOLD_TO_MOVE:
			h.order_move(world.clamp_pos(mouse, h.radius))

func _wasd() -> Vector2:
	var on := func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0
	return Vector2(on.call(KEY_D) - on.call(KEY_A), on.call(KEY_S) - on.call(KEY_W))

func release_input() -> void:
	moving = false
	firing = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_on_blur and world and world.running and screen == null:
		show_pause()

# --- Забег ---

func start_run() -> void:
	_new_world()
	practice = false
	Sfx.music("battle")
	world.start_wave(1)

## Тренировка: типичный набор наград и выбор четвёртой способности.
func start_practice() -> void:
	_new_world()
	practice = true
	for id: String in Data.PRACTICE_KIT:
		world.take_reward(id)
	world.wave = Data.BOSS_WAVE - 1
	offers = world.roll_draft()
	show_draft()

func _new_world() -> void:
	clear_run()
	rerolls = Data.REROLLS
	close_screen()
	world = World.new()
	stage = _pixel_stage(world)
	add_child(stage)
	move_child(stage, 0)
	hud = Hud.new()
	hud.world = world
	hud.lesson = 4 if Save.trained else 0
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	world.wave_cleared.connect(_on_wave_cleared)
	world.hero_died.connect(finish.bind(false))
	world.combo.connect(_on_combo)

## Мир рисуется в 640x360 и увеличивается без сглаживания: у всего одна пиксельная сетка.
func _pixel_stage(w: World) -> Node:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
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

func _on_wave_cleared(n: int) -> void:
	release_input()
	if n >= Data.BOSS_WAVE:
		finish(true)
		return
	world.hero.stop()
	world.hero.hp = world.heal_after(n)
	world.walls.clear()
	offers = world.roll_draft()
	show_draft()

func pick(id: String) -> void:
	Sfx.play("ui")
	if Data.ABILITIES.has(id) and "" not in world.hero.slots:
		pending = id
		show_slots()
		return
	world.take_reward(id)
	_next_wave()

func pick_slot(slot: int) -> void:
	Sfx.play("ui")
	world.take_reward(pending, slot)
	_next_wave()

func _next_wave() -> void:
	close_screen()
	Sfx.music("boss" if world.wave + 1 == Data.BOSS_WAVE else "battle")
	world.start_wave(world.wave + 1)

func reroll() -> void:
	if rerolls <= 0:
		return
	rerolls -= 1
	Sfx.play("ui")
	offers = world.roll_draft()
	show_draft()

func finish(won: bool) -> void:
	release_input()
	if won:
		world.score += 200
		Platform.unlock("KHAN_DOWN" if practice else "FIRST_WIN")
	if not practice:
		Save.submit_score(world.score)
	Sfx.play("win" if won else "lose")
	var box := open_screen("end")
	box.add_child(picture(STAG, 2))
	title(box, "WIN" if won else "LOSE")
	label(box, tr("RESULT") % [world.score, world.combos, world.wave], 22)
	label(box, tr("PRACTICE_NOTE") if practice else tr("BEST") % Save.best, 20)
	button(box, "AGAIN", start_practice if practice else start_run).grab_focus()
	button(box, "TO_MENU", show_menu)

func resume() -> void:
	close_screen()
	world.running = true

# --- Экраны ---

func open_screen(id: String) -> VBoxContainer:
	close_screen()
	screen_name = id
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
	if id in ["pause", "settings", "keys", "end"]:
		var panel := PanelContainer.new()
		center.add_child(panel)
		panel.add_child(box)
	else:
		center.add_child(box)
	return box

func close_screen() -> void:
	if screen:
		screen.queue_free()
	if screen:
		Sfx.duck(false)
	screen = null
	screen_name = ""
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
	var ids := ["hook", "wall", "push", "SLOT4"]
	for i in 4:
		if world and world.hero.slots[i] != "":
			ids[i] = world.hero.slots[i]
	for i in 4:
		var b := button(box, "", _wait_key.bind(i))
		b.name = "Key%d" % i
		b.custom_minimum_size.x = 420
		b.text = "%s:  %s" % [tr(ids[i]), Binds.names()[i]]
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
	box.add_theme_constant_override("separation", 10)
	screen.add_child(box)
	var logo := picture(LOGO[Save.lang], 2)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(logo)
	label(box, tr("SUBTITLE"), 18, Color("d3b0ff")).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	box.add_child(gap)
	var buttons: Array[Button] = [button(box, "PLAY", start_run), button(box, "PRACTICE", start_practice), button(box, "SETTINGS", show_settings.bind(show_menu))]
	if not OS.has_feature("web"):
		buttons.append(button(box, "QUIT", func() -> void: get_tree().quit()))
	for b in buttons:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		# Золотой ромб у выбранного пункта.
		b.draw.connect(func() -> void:
			if b.has_focus() or b.is_hovered():
				b.draw_texture(UI_GRAB, Vector2(-34, 10)))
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
	label(best, tr("BEST") % Save.best, 22, Color("f2c14e"))

func show_pause() -> void:
	release_input()
	world.running = false
	var box := open_screen("pause")
	title(box, "PAUSE")
	if not world.owned.is_empty():
		var parts: Array[String] = []
		for id: String in world.owned:
			parts.append(tr(id) + (" ×%d" % world.owned[id] if world.owned[id] > 1 else ""))
		var l := label(box, tr("OWNED") % ", ".join(parts), 18, Color("ffc94d"))
		l.custom_minimum_size.x = 760
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(box, "RESUME", resume).grab_focus()
	button(box, "SETTINGS", show_settings.bind(show_pause))
	button(box, "TO_MENU", show_menu)
	_controls(box)

func show_draft() -> void:
	var box := open_screen("draft")
	title(box, "DRAFT")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for i in offers.size():
		row.add_child(_card(offers[i], i, pick.bind(offers[i]), Vector2(320, 330)))
	var again := button(box, "", reroll)
	again.text = "4. " + tr("REROLL") % rerolls
	again.disabled = rerolls <= 0

func show_slots() -> void:
	var box := open_screen("slots")
	title(box, "SLOT_PICK")
	label(box, tr("SLOT_FOR") % tr(pending), 22, Data.ABILITIES[pending].color)
	label(box, tr(pending + "_d"), 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	for i in 4:
		row.add_child(_card(world.hero.slots[i], i, pick_slot.bind(i), Vector2(284, 332)))
	button(box, "BACK", show_draft)

func _card(id: String, i: int, act: Callable, size: Vector2) -> Button:
	var ability := Data.ABILITIES.has(id)
	var rarity: int = 0 if ability else Data.UPGRADES[id][0]
	var col: Color = Data.ABILITIES[id].color if ability else Data.RARITY_COLOR[rarity]
	var b := Button.new()
	b.custom_minimum_size = size
	for state: Array in [["normal", UI_CARD], ["hover", UI_CARD_HOVER], ["focus", UI_CARD_HOVER], ["pressed", UI_CARD]]:
		b.add_theme_stylebox_override(state[0], Hud.box(state[1], 24))
	b.pressed.connect(act)
	b.draw.connect(func() -> void:
		if rarity > 0:
			b.draw_rect(Rect2(Vector2(8, 8), b.size - Vector2(16, 16)), Color(col, 0.9), false, 4.0)
		# Диск под значком: у редких наград он светится их цветом.
		var c := Vector2(size.x / 2, 70)
		for ray in 12:
			var d := Vector2.from_angle(ray * TAU / 12.0)
			b.draw_line(c + d * 44, c + d * 52, Color(col, 0.7), 4.0)
		b.draw_circle(c, 42, Color("120c1c"))
		b.draw_arc(c, 42, 0, TAU, 40, Color(col, 0.8), 4.0)
		Icons.draw(b, id, c, 2))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	v.offset_top = 126
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var kind := tr("R_%d" % rarity)
	if screen_name == "slots":
		kind = Binds.names()[i]
	elif ability:
		kind = tr("NEW_ABILITY") % Binds.names()[3] if "" in world.hero.slots else tr("WILL_REPLACE")
	for line: Array in [["%d. %s" % [i + 1, tr(id)], 22, col], [tr(id + "_d"), 18, Color("f5ecd8")], [kind, 18, Color("aaa6bd")]]:
		var l := label(v, line[0], line[1], line[2])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b
