extends Node
## Снимает настоящую игру для страницы магазина: godot --windowed --fixed-fps 30 --disable-vsync res://tests/promo.tscn -- /папка ru

var dir := ""
var m: Node
var n := 0

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(id + ".png"))

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

## Кадры для GIF: 15 в секунду. Запускать с --fixed-fps 30, тогда медленная запись не меняет скорость игры.
func film(sec: float) -> void:
	for i in int(sec * 30.0):
		await get_tree().process_frame
		if i % 2 or Save.lang != "en":
			continue
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_NEAREST)
		img.save_png(dir.path_join("f%03d.png" % n))
		n += 1

func scene(foes: Array, at: Vector2) -> World:
	m.start_run()
	m.hud.lesson = 4
	var w: World = m.world
	w.queue.clear()
	w.wave = 4
	w.wave_t = 99.0
	w.hero.position = at
	w.hero.stop()
	for f: Array in foes:
		w.spawn(f[0], Vector2(f[1], f[2])).stun_t = 0.7
	return w

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	Save.persist = false
	Save.fullscreen = false
	Save.lang = args[1]
	Save.scheme = "mouse"
	Save.auto_attack = true
	Save.best = 0
	Save.apply()
	m = load("res://main.tscn").instantiate()
	get_window().unfocusable = true
	get_window().gui_disable_input = true
	m.pause_on_blur = false
	add_child(m)
	m.set_process_unhandled_input(false)
	await wait(0.5)
	await snap("1_menu")
	# Крюк через огонь и волна ветра.
	var w := scene([["raider", 760, 330], ["imp", 800, 420], ["archer", 940, 250], ["wolf", 700, 240], ["brute", 960, 400]], Vector2(330, 340))
	w.take_reward("tornado")
	w.score = 640
	await film(0.3)
	w.hero.cast(1, Vector2(540, 340))
	await film(0.4)
	w.hero.cast(0, w.enemies[0].position)
	await film(0.75)
	await snap("2_fire")
	w.hero.cast(2, Vector2(560, 330))
	await film(0.6)
	w.hero.cast(3, Vector2(700, 350))
	await film(0.8)
	await snap("3_storm")
	await film(1.4)
	m.offers = ["frost", "leech", "phoenix"] as Array[String]
	for id: String in ["power", "armor"]:
		w.take_reward(id)
	m.show_draft()
	await wait(0.3)
	await snap("4_rewards")
	# Новые враги: шайтан взрывается в толпе.
	w = scene([["imp", 700, 340], ["guard", 790, 300], ["wolf", 640, 440], ["shaman", 930, 250], ["guard", 780, 420], ["wolf", 470, 230]], Vector2(400, 340))
	w.score = 980
	await wait(0.75)
	w.ignite(w.enemies[0])
	await wait(0.12)
	await snap("6_foes")
	# Хан.
	m.start_practice()
	m.pick("frost")
	w = m.world
	w.score = 1840
	var b := w.boss
	b.rest = 99.0
	b.position = Vector2(760, 300)
	w.hero.position = Vector2(430, 360)
	w.hero.stop()
	await wait(2.2)
	b.position = Vector2(760, 300)
	b.hp = b.max_hp * 0.72
	b.shield = 2
	b._begin("fan")
	w.hero.cast(1, Vector2(610, 330))
	await film(1.1)
	await snap("5_khan")
	b.crack(4)
	await film(1.0)
	# Проверка видимости: герой за ханом.
	b.stagger = 99.0
	w.hero.position = b.position + Vector2(10, -50)
	w.hero.stop()
	await wait(0.25)
	w.hero.position = b.position + Vector2(10, -50)
	await wait(0.05)
	await snap("x_behind")
	get_tree().quit()
