extends Node
## Снимает настоящую игру для страницы магазина: godot --windowed --fixed-fps 30 --disable-vsync res://tests/promo.tscn -- /папка ru

var dir := ""
var m: Node
var n := 0
## Сцены стоят в середине карты, подальше от края.
const O := Vector2(1000, 520)

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(id + ".png"))

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

## Кадры для GIF: 15 в секунду. Запускать с --fixed-fps 30, тогда медленная запись не меняет скорость игры.
func film(sec: float, keep := true) -> void:
	for i in int(sec * 30.0):
		await get_tree().process_frame
		if i % 2 or Save.lang != "en" or not keep:
			continue
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_NEAREST)
		img.save_png(dir.path_join("f%03d.png" % n))
		n += 1

func scene(foes: Array, at: Vector2) -> World:
	m.start_run(0)
	m.hud.lesson = 4
	var w: World = m.world
	w.chapter = -1
	w.hero.position = O + at
	w.hero.stop()
	for f: Array in foes:
		w.spawn(f[0], O + Vector2(f[1], f[2])).stun_t = 0.7
	return w

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	Save.persist = false
	Save.gold = 0
	Save.camp = {}
	Save.hero = "mergen"
	Save.layouts = {}
	Save.cleared = 0
	Save.seen.assign(Story.SCENES.keys())
	Save.fullscreen = false
	Save.lang = args[1]
	Save.scheme = "mouse"
	Save.volume = 0.0
	Save.auto_attack = true
	Save.best = 0
	Save.best_times = {}
	Save.apply()
	m = load("res://main.tscn").instantiate()
	get_window().unfocusable = true
	get_window().gui_disable_input = true
	m.pause_on_blur = false
	add_child(m)
	m.set_process_unhandled_input(false)
	await wait(0.5)
	await snap("1_menu")
	Save.cleared = 5
	Save.done = {0: "hard", 1: "hard", 2: "normal", 3: "normal", 4: "normal"}
	Save.difficulty = "hard"
	m.show_chapters()
	await wait(0.3)
	await snap("8_chapters")
	Save.difficulty = "normal"
	# Кадр сюжета: текст допечатывается сразу.
	Save.seen.erase("in_0")
	m._enter(0)
	await wait(0.8)
	m.story.next()
	await wait(0.3)
	await snap("20_story")
	m.story.ended.emit()
	await wait(0.5)
	Save.gold = 940
	Save.heroes = ["mergen", "aisulu", "batyr"] as Array[String]
	Save.hero = "batyr"
	m.show_heroes()
	await wait(0.3)
	await snap("10_heroes")
	Save.hero = "barys"
	await horde(1, 0.8, "7_horde", 0.0)
	Save.hero = "mergen"
	# Крюк через огонь и волна ветра.
	var w := scene([["raider", 760, 330], ["imp", 800, 420], ["archer", 940, 250], ["wolf", 700, 240], ["brute", 960, 400]], Vector2(330, 340))
	w.hero.slots.assign(["hook", "wall", "push", "tornado"])
	w.score = 640
	await film(0.3, false)
	w.hero.cast(1, O + Vector2(540, 340))
	await film(0.4)
	w.hero.cast(0, w.enemies[0].position)
	await film(0.75)
	await snap("2_fire")
	w.hero.cast(2, O + Vector2(560, 330))
	await film(0.6)
	w.hero.cast(3, O + Vector2(700, 350))
	await film(0.8)
	await snap("3_storm")
	await film(0.3)
	m.offers = ["frost", "hook_many", "phoenix"] as Array[String]
	for id: String in ["power", "armor", "hook_dmg", "hook_dmg", "hook_hot", "wall_hurt"]:
		w.take_reward(id)
	w.level = 7
	m.show_draft()
	await wait(0.3)
	await snap("4_rewards")
	w.bag.assign(["mirror", "bell", "crown"])
	m.offers = ["hourglass", "fang", "flint"] as Array[String]
	m.show_find()
	await wait(0.3)
	await snap("11_chest")
	Save.hero = "aisulu"
	await horde(2, 0.85, "6_foes", 0.0)
	await mighty("otshy", 0, ["tornado", "wall", "rain", "hook"], "12_super")
	await mighty("baksy", 1, ["chain", "frost", "drum", "push"], "13_storm")
	# Боссы: у каждого показан его главный приём. [имя кадра, приём, герой, секунд до снимка]
	for d: Array in [["9_wolf", "rush", "aisulu", 0.6], ["9_warden", "rocks", "batyr", 1.2], ["5_khan", "fan", "baksy", 1.1],
			["14_aidahar", "breath", "barys", 1.5], ["15_albasty", "wail", "mergen", 1.0], ["16_dev", "boulder", "otshy", 1.3],
			["17_iron", "pound", "aisulu", 0.9], ["18_shadow", "volley", "mergen", 0.8], ["19_kempir", "rays", "baksy", 1.0]]:
		await duel(BOSS_SHOTS.find(d[0]), d[0], d[1], d[2], d[3])
	get_tree().quit()

const BOSS_SHOTS := ["9_wolf", "9_warden", "5_khan", "14_aidahar", "15_albasty", "16_dev", "17_iron", "18_shadow", "19_kempir"]

func duel(k: int, id: String, act: String, who: String, sec: float) -> void:
	# В GIF попадают только змей и Кемпир: иначе она не влезает в 3 МБ или идёт рывками.
	var keep := id in ["14_aidahar", "19_kempir"]
	Save.hero = who
	m.start_run(k)
	m.hud.lesson = 4
	var w: World = m.world
	w.practice_kit(k)
	w.take_reward(w.kit.filter(func(a: String) -> bool: return a not in w.hero.slots)[0])
	w.score = 1840 + 900 * k
	w.enter_boss(Data.CHAPTERS[k].boss)
	var b := w.boss
	b.rest = 99.0
	await wait(2.0)
	var c := w.bounds.get_center()
	b.position = c + Vector2(130, -30)
	w.hero.position = c + Vector2(-210, 30)
	w.hero.stop()
	w.hero.hp = w.hero.max_hp * 0.8
	b.hp = b.max_hp * 0.72
	b.shield = 2
	b.facing = Vector2.LEFT
	if k == 8:
		for i in 9:
			w.spawn(["moth", "raider", "moth"][i % 3], c + Vector2(-20 + 45 * (i % 3), -150 + 38 * i)).stun_t = 0.5
	b._begin(act)
	if "wall" in w.hero.slots:
		w.hero.cast(w.hero.slots.find("wall"), c + Vector2(-30, 0))
	await film(sec, keep)
	await snap(id)
	b.rest = 99.0
	await film(0.5 if k == 8 else 0.2, keep)

## Все четыре способности уже супер, вокруг плотная толпа.
func mighty(who: String, n: int, ids: Array, id: String) -> void:
	Save.hero = who
	m.start_run(n)
	m.hud.lesson = 4
	var w: World = m.world
	w.chapter = -1
	w.hero.slots.assign(ids)
	for t: String in Data.TALENTS.keys() + Data.TALENTS.keys():
		if Data.TALENTS[t][0] in ids and not w.is_super(Data.TALENTS[t][0]):
			w.take_reward(t)
	w.bag.assign(["storm", "eye", "crown"])
	w.level = 31
	w.kills = 1204
	w.score = 18460
	w.met = {"bones": true, "wolf": true, "imp": true, "guard": true, "shaman": true}
	await wait(2.5)
	for i in 44:
		var e := w.spawn(["raider", "bones", "shade", "wolf", "brute"][i % 5], w.hero.position + Vector2.from_angle(i * 2.4) * (110.0 + i * 7.0))
		e.max_hp = 420.0
		e.hp = 420.0
	for i in 4:
		var e := w.nearest_enemy(w.hero.position + Vector2(150, 0).rotated(i * 1.3), 300.0)
		if e:
			w.hero.cast(i, e.position)
		w.xp = 40.0
		w.drafts = 0
		w.finds = 0
		await film(0.35)
		if i == 2:
			await snap(id)

## Живая орда главы: герой бежит по кругу и колдует, как игрок.
func horde(n: int, at: float, id: String, sec: float) -> void:
	m.start_run(n)
	m.hud.lesson = 4
	var w: World = m.world
	w.practice_kit(n)
	w.take_reward("frost")
	w.t = Data.CHAPTERS[n].time * at
	w.event_i = 99
	w.met = {"bones": true, "wolf": true, "imp": true, "guard": true, "shaman": true}
	w.kills = 412
	w.score = 5230
	for i in 34:
		w.spawn(w._pick_kind(), w.hero.position + Vector2.from_angle(randf() * TAU) * randf_range(260, 600))
	for step in 12 + int(sec * 4.0):
		if step >= 12:
			await film(0.25)
		else:
			await wait(0.25)
		w.xp = 40.0
		w.drafts = 0
		w.finds = 0
		w.hero.hp = w.hero.max_hp * 0.8
		w.hero.order_move(w.hero.position + Vector2.from_angle(step * 0.45) * 130.0)
		var e := w.nearest_enemy(w.hero.position, 420.0)
		if e and step % 2 == 0:
			w.hero.cast([1, 0, 2, 3][step / 2 % 4], m.auto_aim(w.hero.slots[[1, 0, 2, 3][step / 2 % 4]]))
	await snap(id)
