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
	# Плашки подвигов не должны закрывать кадр.
	Save.feats.assign(Chronicle.feats().keys())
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
	Save.heroes.assign(Data.HEROES.keys())
	Save.hero = "kobyz"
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
	await mighty("baksy", 1, ["chain", "frost", "drum", "push"], "13_storm", false)
	await spirits()
	await lair()
	await climb()
	for k: String in Chronicle.BEASTS:
		Save.tally["kill:" + k] = 7 + 13 * k.length()
	m.show_chronicle("beasts")
	await wait(0.3)
	await snap("25_chronicle")
	# Боссы: у каждого показан его главный приём. [имя кадра, приём, герой, секунд до снимка]
	for d: Array in [["9_wolf", "rush", "aisulu", 0.6], ["9_warden", "rocks", "batyr", 1.2], ["5_khan", "fan", "baksy", 1.1],
			["14_aidahar", "breath", "barys", 1.5], ["15_albasty", "wail", "mergen", 1.0], ["16_dev", "boulder", "otshy", 1.3],
			["17_iron", "pound", "aisulu", 0.9], ["18_shadow", "volley", "mergen", 0.8], ["19_kempir", "rays", "baksy", 1.0]]:
		await duel(BOSS_SHOTS.find(d[0]), d[0], d[1], d[2], d[3])
	get_tree().quit()

const BOSS_SHOTS := ["9_wolf", "9_warden", "5_khan", "14_aidahar", "15_albasty", "16_dev", "17_iron", "18_shadow", "19_kempir"]

## Кобызшы: стая, духи и щит предков.
func spirits() -> void:
	Save.hero = "kobyz"
	var foes := []
	for i in 13:
		var p := Vector2(540, 330) + Vector2.from_angle(i * TAU / 13.0) * (190.0 + 45.0 * (i % 3))
		foes.append([["bones", "raider", "shade", "bones", "wolf"][i % 5], p.x, p.y])
	var w := scene(foes, Vector2(540, 330))
	w.places.leave()
	for e in w.enemies:
		e.max_hp = 160.0
		e.hp = 160.0
	w.hero.slots.assign(["call", "ward", "chain", "drum"])
	for t in ["call_more", "call_more", "call_dmg", "call_dmg"]:
		w.take_reward(t)
	w.level = 14
	w.kills = 318
	w.score = 6240
	await film(0.2)
	w.hero.cast(0, w.hero.position + Vector2(200, 0))
	w.hero.cast(1, w.hero.position)
	for i in 3:
		w.spirits.raise_ghost(5.0)
	await film(0.9)
	await snap("21_spirits")
	await film(0.5)

## Звери логова: беркут падает в круг, великан мечет камни.
func lair() -> void:
	Save.hero = "batyr"
	var w := scene([["claw", 800, 180], ["claw", 330, 210], ["magpie", 470, 160], ["magpie", 700, 460]], Vector2(540, 350))
	w.places.leave()
	w.hero.slots.assign(["push", "ward", "hook", "drum"])
	w.score = 7120
	await wait(0.6)
	for f: Array in [["eagle", 800, 270], ["giant", 270, 330]]:
		w.spawn(f[0], O + Vector2(f[1], f[2])).rest = 0.0
	w.hero.cast(1, w.hero.position)
	await film(1.15, false)
	await snap("23_lair")

## Восхождение: развилка и защита костра.
func climb() -> void:
	Save.hero = "aisulu"
	Save.ascent = 3
	m.start_ascent(3)
	m.hud.lesson = 4
	var w: World = m.world
	var a := w.ascent
	a.tier = 2
	a.state = "rest"
	a.camped = true
	a.fork()
	a.roads[0].merge({"task": "fire", "gift": "item", "danger": "", "land": 3}, true)
	a.roads[1].merge({"task": "race", "gift": "skill", "danger": "herd", "land": 5}, true)
	w.hero.slots.assign(["rain", "tornado", "frost", "dash"])
	w.bag.assign(["cloak", "shard"])
	w.gold = 64
	m.show_fork()
	await wait(0.4)
	await snap("22_fork")
	a.go(0)
	m.resume()
	for i in 16:
		await wait(0.25)
		w.xp = 1.0
		w.drafts = 0
		w.hero.hp = w.hero.max_hp * 0.8
		var e := w.nearest_enemy(w.hero.position, 420.0)
		if e:
			w.hero.cast(i % 4, e.position)
	await snap("24_ascent")

func duel(k: int, id: String, act: String, who: String, sec: float) -> void:
	# В GIF попадает только Кемпир: иначе она не влезает в 3 МБ или идёт рывками.
	var keep := id == "19_kempir"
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
func mighty(who: String, n: int, ids: Array, id: String, keep := true) -> void:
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
		await film(0.35, keep)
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
