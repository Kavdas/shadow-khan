extends Node
## Снимки прокачки: супер-способности, пауза, награды, бесконечная ночь. godot res://tests/skills.tscn -- /папка [ru|en]

var dir := ""
var m: Node

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, id])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	Save.persist = false
	Save.lang = args[1] if args.size() > 1 else "ru"
	Save.fullscreen = false
	Save.volume = 0.0
	Save.scheme = "mouse"
	Save.layouts = {}
	Save.heroes = ["mergen", "aisulu"] as Array[String]
	Save.hero = "mergen"
	Save.gold = 620
	Save.cleared = 2
	Save.best_times = {"normal": 754}
	Save.done = {0: "hard", 1: "normal"}
	Save.seen.assign(Story.SCENES.keys())
	Save.shake = false
	Save.apply()
	m = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	await wait(0.4)
	await snap("menu")
	m.show_heroes()
	await wait(0.3)
	await snap("heroes")
	for id: String in Data.HEROES:
		Save.hero = id
		m.start_run(Data.HEROES.keys().find(id) % 3)
		m.hud.lesson = 4
		m.world.bag.assign(["tengri", "mirror", "flint", "cloak"])
		await wait(1.6)
		await snap("h_" + id)
	Save.hero = "baksy"
	m.start_run(1)
	m.hud.lesson = 4
	var c: World = m.world
	c.t = 95.0
	c.event_i = 99
	c.hero.max_hp = 9000.0
	c.hero.hp = 9000.0
	c.hero.slots.assign(["frost", "tornado", "chain", ""])
	c.bag.assign(["cloak", "crown"])
	c.ranks = {"cloak": 1, "crown": 3}
	for i in 14:
		c.spawn(c._pick_kind(), c.hero.position + Vector2.from_angle(i * 2.4) * (150.0 + i * 14.0))
	c._event([0, "elite", "brute"])
	c._event([0, "elite", "raider"])
	c.drop("kazy", c.hero.position + Vector2(-150, 90), 0)
	c.drop("kazy", c.hero.position + Vector2(700, 350), 0)
	c.drop("kumis", c.hero.position + Vector2(-60, 130), 0)
	c.drop("chest", c.hero.position + Vector2(-900, 300), 0)
	await wait(0.5)
	c.hero.cast(0, c.hero.position + Vector2(170, 0))
	await wait(0.2)
	c.hero.cast(1, c.hero.position + Vector2(300, 0))
	await wait(0.7)
	c.hero.cast(2, c.fields.tornadoes[0].pos)
	await wait(0.12)
	await snap("map")
	c.level = 7
	m.offers = ["drum", "idol", "swap"] as Array[String]
	m.show_draft()
	m.screen.find_child("Skill0", true, false).mouse_entered.emit()
	await wait(0.2)
	await snap("draft_new")
	Save.hero = "mergen"
	if args.size() > 2:
		m.world.bag.assign(["storm", "mirror", "bell"])
		m.offers = ["mirror", "fang", "string"] as Array[String]
		m.show_find()
		m.screen.find_child("Item1", true, false).mouse_entered.emit()
		await wait(0.2)
		await snap("find")
		m.world.bag.append("cloak")
		m.pending = "fang"
		m.show_bag()
		await wait(0.2)
		await snap("bag")
		get_tree().quit()
		return
	var n := 0
	for id: String in Data.ABILITIES:
		m.start_run(n % 3)
		n += 1
		m.hud.lesson = 4
		var w: World = m.world
		w.chapter = -1
		w.hero.attack_cd = 99.0
		w.hero.slots[3] = id
		for t: String in Data.TALENTS.keys() + Data.TALENTS.keys():
			if Data.TALENTS[t][0] == id and w.skill_level(id) < Data.SKILL_MAX:
				w.take_reward(t)
		await wait(2.4)
		for i in 26:
			var e := w.spawn(["shade", "bones", "raider"][i % 3], w.hero.position + Vector2.from_angle(i * 2.4) * (110.0 + i * 9.0))
			e.max_hp = 900.0
			e.hp = 900.0
			e.stun_t = 5.0
		var prey := w.nearest_enemy(w.hero.position + Vector2(170, 0), 300.0)
		w.hero.cast(3, prey.position)
		await wait({"hook": 0.2, "push": 0.12, "chain": 0.06, "drum": 1.12, "swap": 0.12, "dash": 0.32, "mark": 0.15}.get(id, 0.9))
		await snap("s_" + id)
	m.start_run(0)
	var w: World = m.world
	w.chapter = -1
	for id: String in ["frost", "power", "power", "echo", "armor", "hook_many", "hook_dmg", "hook_dmg", "hook_hot", "wall_cross", "frost_area", "frost_area", "frost_stun"]:
		w.take_reward(id)
	w.level = 14
	w.bag.assign(["crown", "mirror"])
	await wait(0.3)
	m.show_pause()
	await wait(0.2)
	await snap("pause")
	m.screen.find_child("Skill0", true, false).pressed.emit()
	m.screen.find_child("Skill0", true, false).mouse_entered.emit()
	await wait(0.2)
	await snap("pause_pick")
	m.offers = ["frost_dmg", "phoenix", "wall_hurt"] as Array[String]
	m.show_draft()
	await wait(0.2)
	await snap("draft")
	m.offers = ["drum", "phoenix", "wall_hurt"] as Array[String]
	m.show_draft()
	m.pick("drum")
	await wait(0.2)
	await snap("slots")
	m.start_forever()
	m.hud.lesson = 4
	await wait(1.0)
	m.world.t = 812.0
	m.world.gold = 640.0
	await snap("forever")
	m.world.hero_died.emit()
	await wait(0.2)
	await snap("end")
	get_tree().quit()
