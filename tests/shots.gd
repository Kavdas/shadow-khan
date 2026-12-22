extends Node
## Снимает экраны реальной игры: godot res://tests/shots.tscn -- /папка

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var dir: String = OS.get_cmdline_user_args()[0]
	get_viewport().get_texture().get_image().save_png(dir.path_join(id + ".png"))

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	Save.persist = false
	Save.fullscreen = false
	Save.lang = "ru"
	Save.scheme = "mouse"
	Save.auto_attack = true
	Save.apply()
	var m: Node = load("res://main.tscn").instantiate()
	# Окно не берёт фокус и не слушает настоящие клавиши и мышь.
	get_window().unfocusable = true
	get_window().gui_disable_input = true
	m.pause_on_blur = false
	add_child(m)
	m.set_process_unhandled_input(false)
	await wait(0.4)
	await snap("menu")
	m.start_run()
	var w: World = m.world
	await wait(0.2)
	m.show_pause()
	await wait(0.2)
	await snap("pause")
	m.resume()
	await wait(0.2)
	w.queue.clear()
	w.hero.position = Vector2(400, 340)
	w.hero.stop()
	for d: Array in [["raider", 800, 340], ["raider", 540, 300], ["archer", 900, 200], ["brute", 760, 480]]:
		w.spawn(d[0], Vector2(d[1], d[2]))
	w.hero.cast(1, Vector2(620, 340))
	await wait(0.35)
	w.hero.cast(0, w.enemies[0].position)
	await wait(0.42)
	await snap("fight")
	w.take_reward("frost")
	w.hero.cast(3, w.enemies[1].position)
	w.hero.cast(2, Vector2(700, 340))
	await wait(0.15)
	await snap("fight2")
	for e in w.enemies:
		e.dead = true
	await wait(0.5)
	await snap("draft")
	m.pick("power")
	await wait(0.3)
	print("после драфта волна ", w.wave, " экран '", m.screen_name, "'")
	w.hero.damage(9999)
	await wait(0.4)
	await snap("end")
	m.show_menu()
	m.show_settings(m.show_menu)
	await wait(0.2)
	await snap("settings")
	m.show_keys()
	await wait(0.2)
	await snap("keys")
	m.start_practice()
	m.pick("frost")
	w = m.world
	var b := w.boss
	b.rest = 99.0
	await wait(0.5)
	b._begin("summon")
	await wait(1.1)
	b.rest = 99.0
	b._begin("leap")
	await wait(0.7)
	await snap("boss1")
	b.hp = b.max_hp * 0.45
	w.hero.hp = w.hero.max_hp
	await wait(1.6)
	b.act = ""
	b._begin("sweep")
	await wait(0.35)
	await snap("boss2")
	b.crack(4)
	await wait(0.4)
	await snap("boss3")
	# Новые способности и экраны наград.
	m.start_run()
	w = m.world
	w.queue.clear()
	w.hero.position = Vector2(330, 340)
	w.hero.stop()
	w.hero.attack_cd = 99.0
	for d: Array in [["raider", 560, 300], ["raider", 600, 400], ["archer", 900, 220], ["raider", 880, 480], ["brute", 960, 430]]:
		w.spawn(d[0], Vector2(d[1], d[2])).stun_t = 1.5
	w.walls.append({"a": Vector2(520, 240), "b": Vector2(520, 440), "t": 5.0})
	w.fields.add_tornado(Vector2(420, 340), Vector2.RIGHT, 7.0)
	w.fields.add_idol(Vector2(740, 250), 30.0)
	w.fields.add_rain(Vector2(910, 440), 8.0)
	w.enemies[2].mark_t = 6.0
	await wait(1.1)
	await snap("new1")
	for id: String in ["frost", "power", "power", "echo", "armor", "phoenix"]:
		w.take_reward(id)
	m.show_pause()
	await wait(0.2)
	await snap("owned")
	m.offers = ["rain", "leech", "phoenix"] as Array[String]
	m.show_draft()
	await wait(0.2)
	await snap("draft2")
	m.pick("rain")
	await wait(0.2)
	await snap("slots")
	# Новые враги.
	m.start_run()
	m.hud.lesson = 4
	w = m.world
	w.queue.clear()
	w.wave = 4
	w.hero.position = Vector2(560, 340)
	w.hero.stop()
	w.hero.attack_cd = 99.0
	for d: Array in [["guard", 720, 300], ["guard", 360, 420], ["wolf", 420, 250], ["wolf", 700, 460], ["imp", 640, 380], ["shaman", 900, 260], ["brute", 960, 380]]:
		w.spawn(d[0], Vector2(d[1], d[2]))
	w.enemies[6].hp = 70.0
	for e in w.enemies:
		e.rest = 0.0
	await wait(0.45)
	await snap("foes")
	# Все значки на одном экране.
	var sheet := ColorRect.new()
	sheet.color = Color("1c1830")
	sheet.size = Vector2(1280, 720)
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	top.add_child(sheet)
	sheet.draw.connect(func() -> void:
		var n := 0
		for id: String in Data.ABILITIES.keys() + Data.UPGRADES.keys():
			var c := Vector2(90 + (n % 9) * 137, 90 + n / 9 * 170)
			Icons.draw(sheet, id, c, 2)
			sheet.draw_string(ThemeDB.fallback_font, c + Vector2(-60, 62), tr(id), HORIZONTAL_ALIGNMENT_CENTER, 130, 13)
			n += 1)
	await wait(0.2)
	await snap("icons")
	get_tree().quit()
