extends Node
## godot --headless res://tests/test.tscn [-- rules|abilities|heroes|input|horde|night0|night1|night2|forever|boss]
## Без аргумента идут все части; build.sh запускает их параллельно.
## Проверяет правила комбо и прогоняет целые забеги ботом.

const DT := 1.0 / 60.0
const RUNS := 60
var fails := 0
## Кем играет бот: последний аргумент частей night и forever.
var who := "mergen"
## На какой сложности играет бот ночи: пятый аргумент.
var level := "normal"
var seen: Array[String] = []

## Бот ходит по местам на карте: -- night3 4 4 1 mergen hard seek
var seek := false

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func fresh() -> World:
	var w := World.new()
	add_child(w)
	w.set_physics_process(false)
	w.strict_free = true
	w.combo.connect(func(id: String) -> void: seen.append(id))
	seen.clear()
	w.hero.position = Vector2(300, 330)
	w.hero.stop()
	w.hero.attack_cd = 999.0
	w.running = true
	return w

func foe(w: World, at: Vector2, kind := "raider") -> Enemy:
	var e := w.spawn(kind, at)
	e.stun_t = 3.0
	return e

func run(w: World, sec: float) -> void:
	for i in int(sec / DT):
		w.step(DT)

func _ready() -> void:
	# Настоящее сохранение игрока не влияет на прогон и не меняется.
	Save.persist = false
	Save.gold = 0
	Save.camp = {}
	Save.cleared = 0
	Save.best_times = {}
	Save.feats.clear()
	Save.tally = {}
	Save.tasks.clear()
	Save.mastery = {}
	Save.looks = {}
	Save.opens = {}
	Save.daily = {}
	Save.difficulty = "normal"
	Save.done = {}
	Save.seen.assign(Story.SCENES.keys())
	Save.hero = "mergen"
	Save.heroes = ["mergen"] as Array[String]
	Save.layouts = {}
	Save.auto_attack = true
	Save.binds = Binds.DEFAULTS.duplicate(true)
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "all"
	if args.size() > 4:
		who = args[4]
	if args.size() > 5:
		level = args[5]
	seek = args.size() > 6 and args[6] == "seek"
	if part not in ["all", "rules", "input", "horde", "boss", "abilities", "forever", "heroes", "places", "chronicle", "trial", "ascent", "climb"] and not part.begins_with("night"):
		check(false, "неизвестная часть тестов: " + part)
	if part in ["all", "rules"]:
		seed(7)
		_rules()
	if part in ["all", "input"]:
		await _input_flow()
	if part in ["all", "horde"]:
		seed(7)
		_horde_rules()
	for i in Data.CHAPTERS.size():
		if part in ["all", "night%d" % i]:
			# -- night1 [забегов] [уровень юрты] [зерно] [герой]
			seed(int(args[3]) if args.size() > 3 else 7)
			_night(i, int(args[1]) if args.size() > 1 else 4, int(args[2]) if args.size() > 2 else i + 1)
	if part in ["all", "abilities"]:
		seed(7)
		_ability_rules()
		_reward_rules()
		_talent_rules()
		_forever_rules()
	if part in ["all", "heroes"]:
		seed(7)
		_hero_rules()
		_item_rules()
	if part in ["all", "places"]:
		_scenery_rules()
		_feel_rules()
		await _farewell_rules()
		seed(7)
		_rune_rules()
		_place_rules()
		_oath_rules()
		_night_mix()
		await _place_screens()
	if part in ["all", "chronicle"]:
		seed(7)
		_feat_rules()
		_task_rules()
		_trial_rules()
		_mastery_rules()
		_gift_rules()
		_damage_rules()
		_old_save()
		await _chronicle_screens()
	if part in ["all", "ascent"]:
		seed(7)
		_ascent_rules()
		_ascent_tasks()
		await _ascent_screens()
	if part == "climb":
		# -- climb [забегов] [ступень] [зерно] [герой] [сложность] [юрта]
		seed(int(args[3]) if args.size() > 3 else 7)
		_climb(int(args[1]) if args.size() > 1 else 4, int(args[2]) if args.size() > 2 else 1, int(args[6]) if args.size() > 6 else 4)
	if part == "trial":
		# -- trial [дней] [с какого дня]
		_trial_bot(int(args[1]) if args.size() > 1 else 4, int(args[2]) if args.size() > 2 else 0)
	if part in ["all", "forever"]:
		seed(int(args[3]) if args.size() > 3 else 7)
		_forever_bot(int(args[1]) if args.size() > 1 else 1, int(args[2]) if args.size() > 2 else 2)
	if part in ["all", "boss"]:
		seed(7)
		_boss_bot()
	print("FAILED: %d" % fails if fails else "ALL PASSED")
	get_tree().quit(1 if fails else 0)

func _rules() -> void:
	var w := fresh()
	var e := foe(w, Vector2(650, 330))
	w.hero.cast(0, e.position)
	run(w, 1.0)
	check(e.position.distance_to(w.hero.position) < 80.0, "крюк притягивает врага")
	check(w.hooks.is_empty(), "крюк исчезает после захвата")
	check(not w.hero.cast(0, e.position), "способность на перезарядке не срабатывает")
	w.free()

	w = fresh()
	e = foe(w, Vector2(700, 330))
	w.hero.cast(1, Vector2(500, 330))
	w.hero.cast(0, e.position)
	run(w, 0.7)
	check(e.burn_t > 0.0 and "FIREHOOK" in seen, "крюк сквозь огонь поджигает")
	w.free()

	w = fresh()
	e = foe(w, Vector2(370, 330))
	var b := foe(w, Vector2(565, 330))
	e.burn_t = 4.0
	w.hero.cast(2, e.position)
	run(w, 0.5)
	check(b.burn_t > 0.0 and "SPREAD" in seen, "столкновение передаёт огонь")
	w.free()

	w = fresh()
	e = foe(w, Vector2(500, 330))
	b = foe(w, Vector2(570, 330))
	w.ignite(e)
	w.chill(e)
	check("STEAM" in seen and b.hp < b.max_hp and e.burn_t == 0.0 and e.chill_t == 0.0, "лёд и огонь дают взрыв по области")
	w.free()

	w = fresh()
	e = foe(w, Vector2(500, 110), "brute")
	e.launch(Vector2(0, -900))
	run(w, 0.4)
	check("BORDER" in seen and w.bounds.has_point(e.position), "удар о край арены")
	w.free()

	w = fresh()
	e = foe(w, Vector2(500, 330))
	b = foe(w, Vector2(640, 330))
	e.chill_t = 4.0
	w.take_reward("chain")
	check(w.hero.cast(3, e.position) and "CONDUCT" in seen and b.hp < b.max_hp, "молния проводится через лёд")
	w.free()

	w = fresh()
	e = foe(w, Vector2(370, 330))
	w.hero.cast(1, Vector2(440, 330))
	w.take_reward("dash")
	w.hero.cast(3, Vector2(700, 330))
	w.hero.damage(50.0)
	check(w.hero.hp == w.hero.max_hp, "рывок даёт неуязвимость")
	run(w, 0.3)
	check("FIREDASH" in seen and e.burn_t > 0.0, "рывок сквозь огонь поджигает")
	w.free()

	w = fresh()
	e = foe(w, Vector2(520, 330))
	w.hero.attack_cd = 0.0
	w.hero.order_move(Vector2(300, 550))
	run(w, 0.5)
	check(e.hp < e.max_hp and w.hero.position.y > 400.0, "герой стреляет на бегу")
	w.free()

	w = fresh()
	e = foe(w, Vector2(600, 330))
	w.hero.cast(1, Vector2(450, 330))
	w.hero.attack_cd = 0.0
	w.hero.firing = true
	w.hero.aim_point = e.position
	run(w, 0.6)
	check(e.burn_t > 0.0, "стрела сквозь огонь поджигает")
	w.free()

	w = fresh()
	Save.auto_attack = false
	e = foe(w, Vector2(450, 330))
	w.hero.attack_cd = 0.0
	run(w, 0.5)
	check(e.hp == e.max_hp, "без автоатаки герой не стреляет сам")
	Save.auto_attack = true
	w.free()

	w = fresh()
	w.hero.wish = Vector2.RIGHT
	run(w, 0.5)
	w.hero.wish = Vector2.ZERO
	run(w, 0.2)
	var rest := w.hero.position
	run(w, 0.5)
	check(rest.x > 390.0 and w.hero.position == rest, "WASD: герой бежит и останавливается без отката")
	w.hero.order_move(Vector2(700, 200))
	run(w, 2.5)
	check(w.hero.position.distance_to(Vector2(700, 200)) < 4.0, "герой точно приходит в точку клика")
	w.free()

	_boss_rules()

	w = fresh()
	w.level = 2
	check(w.slot_open() and w.roll_draft().all(func(a: String) -> bool: return Data.ABILITIES.has(a)), "первый драфт: три способности")
	w.take_reward("frost")
	var d := w.roll_draft()
	check(not w.slot_open() and d.size() == 3 and "frost" not in d, "следующий драфт: три новых варианта")
	w.free()
	# С одной способностью: первые же три уровня заполняют все места.
	w = fresh()
	w.apply_hero("baksy")
	w.hero.slots.assign(["chain", "", "", ""])
	for i in 3:
		w.level += 1
		var offer := w.roll_draft()
		check(offer.size() == 3 and offer.all(func(a: String) -> bool: return Data.ABILITIES.has(a) and a not in w.hero.slots), "уровень %d даёт новую способность" % w.level)
		w.take_reward(offer[0])
	check("" not in w.hero.slots and not w.slot_open(), "к четвёртому уровню все места заняты")
	w.free()

	for lang: Array in Loc.TEXT.values():
		if lang.size() != 2 or String(lang[0]).count("%") != String(lang[1]).count("%"):
			check(false, "перевод: %s" % lang[0])

## Глава, где врагов выпускает только сам тест.
func still(n := 1) -> World:
	var w := fresh()
	w.start_chapter(n)
	w.night = []
	w.spawn_t = 1e9
	w.food_t = 1e9
	w.places.leave()
	w.places.rune_t = 1e9
	w.hero.position = World.ARENA.get_center()
	w.hero.stop()
	return w

func _rune_rules() -> void:
	var w := still()
	w.places.rune_t = 0.1
	run(w, 0.3)
	check(not w.places.rune.is_empty() and w.places.rune.pos.distance_to(w.hero.position) > 300.0, "руна загорается не под ногами")
	run(w, Data.RUNE_LIFE + 0.3)
	check(w.places.rune.is_empty() and w.places.buffs.is_empty(), "неподобранная руна гаснет")
	w.places.place_rune("rage", w.hero.position)
	w.step(DT)
	check(w.places.on("rage") and w.places.rune.is_empty(), "руна подбирается сама")
	var e := foe(w, w.hero.position + Vector2(400, 0), "brute")
	w.hit(e, 10.0)
	check(is_equal_approx(e.max_hp - e.hp, 20.0), "ярость удваивает урон")
	run(w, Data.RUNES.rage.sec + 0.2)
	var was := e.hp
	w.hit(e, 10.0)
	check(not w.places.on("rage") and is_equal_approx(was - e.hp, 10.0), "и кончается")
	w.free()

	w = still()
	w.places.take_rune("shade")
	e = foe(w, w.hero.position + Vector2(60, 0))
	Save.auto_attack = false
	run(w, 3.0)
	check(w.hero.hp == w.hero.max_hp, "в тени враги не находят героя")
	Save.auto_attack = true
	w.free()

	w = still()
	w.hero.cds.fill(9.0)
	w.places.take_rune("spirit")
	check(w.hero.cds.max() == 0.0, "дух сразу готовит способности")
	w.hero.cast(2, w.hero.position + Vector2(100, 0))
	check(w.hero.cds[2] <= 0.35, "и почти убирает перезарядку")
	w.free()

	w = still()
	w.hero.order_move(w.hero.position + Vector2(900, 0))
	var x := w.hero.position.x
	run(w, 1.0)
	var slow := w.hero.position.x - x
	w.places.take_rune("wind")
	x = w.hero.position.x
	run(w, 1.0)
	check(w.hero.position.x - x > slow * 1.3, "ветер ускоряет бег")
	var gold := w.gold
	w.places.take_rune("bounty")
	check(w.gold > gold, "руна золота приносит золото")
	w.free()

func _place_rules() -> void:
	for i in 12:
		var m := fresh()
		m.start_chapter(i % 9)
		var spots := m.places.spots
		var apart := spots.all(func(s: Dictionary) -> bool: return World.ARENA.has_point(s.pos) and spots.all(func(o: Dictionary) -> bool: return o.n == s.n or o.pos.distance_to(s.pos) > 600.0))
		if spots.size() < 2 or spots.size() > 3 or not apart or i % 9 == 0 and spots.any(func(s: Dictionary) -> bool: return s.id in ["barrow", "trader", "lair"]):
			check(false, "места стоят правильно: глава %d" % (i % 9 + 1))
		m.enter_boss("alpha")
		if not m.places.spots.is_empty():
			check(false, "на поединке мест нет")
		m.free()

	var w := still()
	w.hero.max_hp = 1e6
	w.hero.hp = 1e6
	var s := w.places._put("shrine", w.hero.position)
	run(w, 0.2)
	check(w.enemies.size() >= 8, "святилище зовёт теней")
	run(w, 6.0)
	check(w.drafts == 0 and s.k > 5.0, "награда не сразу")
	run(w, 6.5)
	check(w.drafts >= 1 and w.places.spots.is_empty(), "святилище платит один раз и исчезает")
	w.free()

	w = still()
	w.hero.hp = 40.0
	w.places._put("fire", w.hero.position + Vector2(30, 0))
	var e := foe(w, w.hero.position + Vector2(120, 0))
	run(w, 1.0)
	check(e.position.distance_to(w.hero.position) > 150.0, "костёр отгоняет врагов")
	run(w, Places.FIRE_SEC)
	check(w.hero.hp > 90.0 and w.places.spots.is_empty(), "костёр лечит один раз")
	w.free()

	w = still()
	w.places._put("captive", w.hero.position + Vector2(300, 0))
	w.step(DT)
	check(w.enemies.size() == 5 and w.places.ally.is_empty(), "пленного стерегут пятеро")
	for o in w.enemies:
		o.dead = true
	run(w, 0.1)
	check(not w.places.ally.is_empty() and w.places.spots.is_empty(), "без охраны он свободен")
	e = foe(w, w.hero.position + Vector2(200, 0), "brute")
	Save.auto_attack = false
	run(w, 2.0)
	check(e.hp < e.max_hp, "и стреляет по врагам")
	e.dead = true
	run(w, Places.ALLY_SEC)
	check(w.places.ally.is_empty(), "через минуту он уходит")
	w.free()

	w = still()
	w.places._put("lair", w.hero.position + Vector2(300, -34))
	run(w, 2.0)
	e = w.enemies[0]
	check(e.kind in Data.LAIR and e.asleep and w.nearest_enemy(w.hero.position, 900.0) == null, "зверь спит, и автоатака его не будит")
	w.hero.position = e.position + Vector2(-90, 0)
	w.hero.stop()
	w.step(DT)
	check(not e.asleep, "подошёл вплотную, разбудил")
	e.dead = true
	w.step(DT)
	check(w.drops.filter(func(d: Dictionary) -> bool: return d.what == "chest").size() + w.finds == 2, "в логове два сундука")
	Save.auto_attack = true
	w.free()

	w = still()
	w.places._put("barrow", w.hero.position)
	w.places.step(DT)
	check(w.running and w.places.here.is_empty(), "без экрана курган не открывается")
	w.visited.connect(func(_id: String) -> void: pass)
	w.places.step(DT)
	check(not w.running and not w.places.here.is_empty(), "у кургана ночь замирает")
	w.running = true
	w.places.step(DT)
	check(w.running, "окно не открывается второй раз, пока герой не отошёл")
	w.places.here.curse = "frail"
	w.places.here.gift = "chests"
	w.places.accept()
	check(w.places.curse == "frail" and w.finds == 2 and w.places.spots.is_empty(), "дар и проклятие приходят вместе")
	w.hero.hp = w.hero.max_hp
	w.hurt_hero(10.0)
	check(is_equal_approx(w.hero.max_hp - w.hero.hp, 14.0 * w.bite()), "проклятие действует")
	w.free()

func _oath_rules() -> void:
	var w := still()
	w.gold = 400.0
	var plain := w.purse()
	w.swear(["hunger", "pack", "veil"])
	check(w.purse() > plain and w.purse() <= int(plain * 1.61), "клятвы прибавляют золото, но не больше 60%")
	w._event([0, "elite", "raider"])
	check(w.enemies.size() == 2 and w.enemies.filter(func(e: Enemy) -> bool: return e.elite and not e.poor).size() == 1, "у стаи два вожака и один сундук")
	w.enter_boss("alpha")
	check(w.boss.shield == Boss.SHIELD_MAX + 1, "у босса пятое деление покрова")
	w.boss.crack(9)
	run(w, Boss.STAGGER + 0.5)
	check(w.boss.shield == Boss.SHIELD_MAX + 1, "и возвращаются все пять")
	w.free()
	var most: Array = Data.OATHS.values()
	most.sort()
	check(most.slice(-Data.OATH_MAX).reduce(func(a: float, b: float) -> float: return a + b) <= 0.61, "прибавка ограничена")
	w = still()
	var hp := w.hero.max_hp
	var fast := w.tune("speed")
	w.swear(["glass", "swift", "dusk"])
	check(is_equal_approx(w.hero.max_hp, hp * 0.7) and w.tune("speed") > fast and w.tune("crowd") > 1.0, "хрупкость, погоня и тьма действуют")
	w.free()
	Save.oaths.clear()
	for id: String in ["hunger", "pack", "veil"]:
		Save.vow(id)
	check(not Save.vow("glass") and Save.oaths.size() == 3, "четвёртую клятву дать нельзя")
	Save.vow("pack")
	check(Save.oaths == (["hunger", "veil"] as Array[String]), "от клятвы можно отказаться")
	Save.oaths.clear()

# --- Летопись ---

func _blank() -> void:
	Save.gold = 0
	Save.cleared = 0
	Save.feats.clear()
	Save.tasks.clear()
	Save.tally = {}
	Save.mastery = {}
	Save.looks = {}
	Save.opens = {}
	Save.daily = {}
	Save.done = {}
	Save.best_times = {}
	Save.heroes = ["mergen"] as Array[String]
	Save.hero = "mergen"
	Save.swaps = 1
	Chronicle.fresh.clear()
	Chronicle.begin()

## Камни и руины: стоят по местам, их обходят, о них разбиваются.
func _scenery_rules() -> void:
	for land in Data.CHAPTERS.size():
		var w := fresh()
		w.scenery.build(land)
		var first: Array = w.scenery.solids.map(func(s: Dictionary) -> Vector2: return s.pos)
		w.scenery.build(land)
		check(first.size() >= 18 and first == w.scenery.solids.map(func(s: Dictionary) -> Vector2: return s.pos), "земля %d: %d преград, расстановка постоянная" % [land + 1, first.size()])
		check(w.scenery.at(World.ARENA.get_center(), 60.0).is_empty(), "середина карты свободна")
		w.free()
	var w := fresh()
	w.scenery.build(0)
	var s: Dictionary = w.scenery.solids.filter(func(o: Dictionary) -> bool: return o.r > 30.0)[0]
	w.hero.position = s.pos + Vector2(-150, 0)
	w.hero.order_move(s.pos + Vector2(150, 0))
	var inside := false
	for i in 120:
		w.hero.step(DT)
		inside = inside or w.hero.position.distance_to(s.pos) < s.r + w.hero.radius - 0.5
	check(w.hero.position.distance_to(s.pos + Vector2(150, 0)) < 12.0 and not inside, "герой обходит камень, а не упирается")
	w.hero.position = s.pos + Vector2(150, 0)
	w.hero.stop()
	w.hero.max_hp = 1e9
	w.hero.hp = 1e9
	w.hero.attack_cd = 1e9
	var e := w.spawn("bones", s.pos + Vector2(-120, 0))
	run(w, 6.0)
	check(is_instance_valid(e) and e.position.distance_to(w.hero.position) < 60.0, "враг обходит камень")
	for o in w.enemies:
		o.dead = true
	w.step(DT)
	seen.clear()
	var b := foe(w, s.pos + Vector2(-90, 0))
	b.launch(Vector2(900, 0))
	run(w, 0.4)
	check("BORDER" in seen and b.position.x < s.pos.x, "брошенный враг разбивается о камень")
	w.hero.position = s.pos + Vector2(-60, 0)
	w.hero.start_dash(Vector2.RIGHT)
	run(w, 0.5)
	check(w.hero.position.x > s.pos.x, "рывок перелетает камень")
	w.chapter = 0
	w.enter_boss("alpha")
	check(not w.scenery.on and w.scenery.at(s.pos, 20.0).is_empty(), "на поединке камней нет")
	w.go_endless()
	check(w.scenery.on, "после поединка камни на месте")
	check(w.places.spots.all(func(o: Dictionary) -> bool: return w.scenery.at(o.pos, 100.0).is_empty()), "возле мест карты чисто")
	w.free()

## Кадры, звуки и числа урона на месте.
func _feel_rules() -> void:
	for id: String in Hero.SKINS:
		var sheets: Array = [Hero.SKINS[id]] + Hero.LOOKS[id]
		check(sheets.all(func(t: Texture2D) -> bool: return t.get_width() % Hero.COLS == 0 and t.get_width() == sheets[0].get_width()), "кадры удара есть: " + id)
	for id: String in Enemy.SHEETS:
		check(Enemy.SHEETS[id].get_width() % Enemy.cols(id) == 0, "кадры замаха есть: " + id)
	for id: String in Data.BOSSES:
		check(Boss.look(id, "bow").get_width() % Boss.COLS == 0 and Sfx.bank.has("voice_" + id), "у босса есть замах и голос: " + id)
	for id: String in Data.WEAPONS:
		check(Sfx.bank.has("w_" + id) and Sfx.bank["w_" + id].size() == 3, "у оружия свой звук: " + id)
	check(Sfx.bank.values().all(func(list: Array) -> bool: return list.all(func(x: Variant) -> bool: return x is AudioStream)), "все звуки загружены")
	for id in Sfx.LAYERED:
		check(ResourceLoader.exists("res://music/%s_more.ogg" % id), "у темы есть второй слой: " + id)
	var w := fresh()
	var e := foe(w, Vector2(500, 330), "brute")
	e.max_hp = 1e6
	e.hp = 1e6
	for i in 5:
		w.hit(e, 10.0)
	check(w.texts.size() == 1 and w.texts[0].s == "50", "частые удары складываются в одно число")
	w.texts.clear()
	e.num = {}
	Save.numbers = false
	w.hit(e, 10.0)
	Save.numbers = true
	check(w.texts.is_empty(), "числа урона выключаются")
	for i in Data.CHAPTERS.size():
		w.chapter = i
		check(w.theme() == ["battle", "deep", "abyss"][i / Data.ACT_SIZE], "у акта своя музыка, глава %d" % (i + 1))
	w.free()

## Последний удар: босс рассыпается, и только потом глава пройдена.
func _farewell_rules() -> void:
	var w := fresh()
	w.strict_free = false
	w.chapter = 0
	w.enter_boss("alpha")
	var state := {"done": 0}
	w.chapter_cleared.connect(func() -> void: state.done += 1)
	w.boss.dead = true
	w.step(DT)
	check(state.done == 0 and w.farewell > 0.0 and not w.running, "победа ждёт гибели босса")
	for i in int(World.FAREWELL / DT) + 5:
		w._physics_process(DT)
	check(state.done == 1, "победа объявлена один раз")
	await get_tree().process_frame
	w.free()

func _feat_rules() -> void:
	_blank()
	Platform.unlock("COMBO_STEAM")
	Platform.unlock("COMBO_STEAM")
	check(Save.gold == Chronicle.COMBO_GOLD and Save.feats.size() == 1 and Chronicle.fresh.size() == 1, "подвиг засчитан и оплачен один раз")
	Platform.unlock("НЕТ_ТАКОГО")
	check(Save.feats.size() == 1, "неизвестный подвиг не засчитан")
	Chronicle.note("kill", "bear")
	check("BEAR" in Save.feats and Chronicle.count("kill") == 1, "медведь записан")
	Save.tally["kill"] = 999
	Chronicle.note("kill", "shade")
	check("KILLS_1" in Save.feats, "тысячный враг даёт подвиг")
	for i in 4:
		Chronicle.note("rune", "wind")
	Chronicle.begin()
	Chronicle.note("rune", "wind")
	check("RUNES" not in Save.feats, "руны прошлой ночи не считаются")
	for i in 4:
		Chronicle.note("rune", "wind")
	check("RUNES" in Save.feats, "пять рун за ночь дают подвиг")
	for id: String in Chronicle.feats():
		if not Loc.TEXT.has("F_" + id) and not id.begins_with("BOSS_") and not Loc.TEXT.has("C_" + id.trim_prefix("COMBO_")):
			check(false, "у подвига нет имени: " + id)
	var found := {}
	for file: String in ["world", "fields", "spirits", "snares"]:
		var re := RegEx.create_from_string('score_combo\\("([A-Z]+)"|"(IMPACT|SHATTER|SPREAD)"')
		for hit in re.search_all(FileAccess.get_file_as_string("res://scripts/%s.gd" % file)):
			found[hit.get_string(1) + hit.get_string(2)] = true
	check(found.size() == Chronicle.COMBOS.size() and Chronicle.COMBOS.all(func(c: String) -> bool: return found.has(c)), "в летописи есть все комбо игры: %d" % found.size())

func _task_rules() -> void:
	_blank()
	Save.cleared = 5
	Chronicle.catch_up()
	check(Save.tasks.size() == 3 and Save.tasks[0].kind != Save.tasks[1].kind and Save.tasks[1].kind != Save.tasks[2].kind and Save.tasks[0].kind != Save.tasks[2].kind, "три разных поручения")
	var ok := true
	for i in 400:
		Save.cleared = i % 10
		Save.tasks.clear()
		for n in 3:
			var q := Chronicle.roll_task()
			ok = ok and Chronicle.valid_task(q) and "%" not in Chronicle.task_text(q).replace("%%", "")
			if q.kind == "hero":
				ok = ok and Data.BOSSES.find(q.arg.get_slice(":", 1)) <= Save.cleared and q.arg.get_slice(":", 0) in Save.heroes
			if q.kind == "vow":
				ok = ok and Save.cleared >= Data.OATH_FROM
			Save.tasks.append(q)
	check(ok, "поручения всегда выполнимы")
	Save.gold = 0
	Save.tasks.assign([{"kind": "kill", "arg": "wolf", "n": 3, "have": 0}, {"kind": "rune", "arg": "", "n": 3, "have": 0}, {"kind": "lean", "arg": "", "n": 1, "have": 0}])
	Chronicle.note("kill", "shade")
	check(Save.tasks[0].have == 0, "чужой враг не считается")
	for i in 3:
		Chronicle.note("kill", "wolf")
	check(Save.gold == Chronicle.TASKS.kill and Save.tasks[0] != {"kind": "kill", "arg": "wolf", "n": 3, "have": 3} and Chronicle.count("task") == 1, "поручение оплачено, пришло новое")
	Save.tasks[0] = {"kind": "elite", "arg": "", "n": 1, "have": 0, "wait": true}
	Chronicle.note("elite")
	check(Save.gold == Chronicle.TASKS.kill, "новое поручение ждёт следующей ночи")
	Chronicle.begin()
	Chronicle.note("elite")
	check(Save.gold == Chronicle.TASKS.kill + Chronicle.TASKS.elite, "а потом считается")
	Chronicle.begin()
	Save.tasks[0] = {"kind": "hero", "arg": "mergen:khan", "n": 1, "have": 0}
	Chronicle.felled("aisulu", "khan")
	check(Save.tasks[0].have == 0 and "BOSS_khan" in Save.feats, "нужен именно тот герой")
	Chronicle.felled("mergen", "khan")
	check(Save.tasks[0].kind != "hero" or Save.tasks[0].arg != "mergen:khan", "герой победил нужного босса")
	Chronicle.begin()
	Chronicle.note("rune", "wind")
	Chronicle.begin()
	Chronicle.note("rune", "wind")
	Chronicle.note("rune", "wind")
	check(Save.tasks[1].kind == "rune" and Save.tasks[1].have == 2, "руны считаются за одну ночь")
	var w := fresh()
	w.rated = "normal"
	Chronicle.note("kazy")
	Chronicle.won(w)
	check(Save.tasks[2].kind == "lean", "казы съеден: поручение ждёт")
	Chronicle.begin()
	Chronicle.won(w)
	check("LEAN" in Save.feats and Save.gold >= Chronicle.TASKS.lean, "глава без казы засчитана")
	w.free()
	var was := Save.tasks[0]
	check(Chronicle.swap_task(0) and Save.tasks[0].kind != was.kind and not Chronicle.swap_task(1), "сменить можно одно поручение за забег")

func _trial_rules() -> void:
	_blank()
	var a := Chronicle.trial("2026-12-23", 9)
	check(a == Chronicle.trial("2026-12-23", 9), "одна дата даёт одно испытание")
	var kinds := {}
	var ok := true
	for d in 365:
		var day := Time.get_date_string_from_unix_time(1767225600 + d * 86400)
		var x := Chronicle.trial(day, 9)
		var early := Chronicle.trial(day, 3)
		kinds[str(x.hero, x.chapter, x.oaths)] = true
		ok = ok and x.oaths[0] != x.oaths[1] and x.oaths[1] != x.oaths[2] and x.oaths[0] != x.oaths[2] and x.items[0] != x.items[1]
		ok = ok and x.skill in Data.HEROES[x.hero].pool and x.skill not in Data.HEROES[x.hero].start and early.chapter <= 3 and early.hero == x.hero and early.oaths == x.oaths
	check(ok, "набор без повторов, глава не выше открытой")
	check(kinds.size() > 300, "испытания за год разные: %d" % kinds.size())
	check(Chronicle.close_trial("2026-12-23", false, 500) == 0 and Chronicle.daily_best("2026-12-23") == 500, "поражение даёт только счёт")
	check(Chronicle.close_trial("2026-12-23", true, 300) == Chronicle.DAILY_GOLD and Chronicle.daily_best("2026-12-23") == 500, "первая победа дня оплачена")
	check(Chronicle.close_trial("2026-12-23", true, 900) == 0 and Save.gold == Chronicle.DAILY_GOLD and Chronicle.daily_best("2026-12-23") == 900, "вторая улучшает только счёт")
	check(Chronicle.daily_best("2026-12-24") == 0 and Chronicle.close_trial("2026-12-24", true, 10) > 0, "новый день начинается заново")
	check(Chronicle.close_trial("2026-12-23", true, 10) == 0 and Chronicle.close_trial("2026-12-24", true, 10) == 0, "перевод часов назад награду не повторяет")
	check(Chronicle.close_trial("2026-12-25", true, 10) > 0, "следующий день снова оплачен")
	Save.daily = {"date": "2026-12-25", "best": 5, "won": true}
	check(Chronicle.daily_won("2026-12-25") and not Chronicle.daily_won("2026-12-26"), "запись прошлой версии читается")

## Бот проходит испытания подряд идущих дней: видно, проходимы ли они.
func _trial_bot(days: int, from: int) -> void:
	for d in days:
		var x := Chronicle.trial(Time.get_date_string_from_unix_time(1767225600 + (from + d) * 86400), 9)
		seed(x.seed)
		var w := fresh()
		w.apply_hero(x.hero)
		var kit := {}
		for id: String in Data.CAMP:
			kit[id] = Chronicle.DAILY_CAMP
		w.apply_camp(kit)
		w.take_reward(x.skill)
		for id: String in x.items:
			w.take_item(id)
		w.swear(x.oaths)
		w.hero.attack_cd = 0.0
		w.hero.position = World.ARENA.get_center()
		w.hero.stop()
		var state := {"won": false}
		w.chapter_cleared.connect(func() -> void: state.won = true)
		w.leveled.connect(func() -> void:
			_loot(w)
			while w.drafts > 0:
				w.drafts -= 1
				w.take_reward(_pick(w))
			w.running = true)
		w.set_difficulty("normal")
		w.rated = "normal"
		w.start_chapter(x.chapter)
		var sec := 0.0
		while not state.won and not w.hero.dead and sec < 900.0:
			_play(w)
			w.step(DT)
			w.step_fx(DT)
			sec += DT
		print("испытание %s: %s, глава %d, %s, %s, %.0f с, босс %s" % [x.date, x.hero, x.chapter + 1, x.oaths, "победа" if state.won else "гибель", sec, "%d%%" % roundi(100.0 * w.boss.hp / w.boss.max_hp) if w.boss else "-"])
		w.free()

## Трофеи и облики за подвиги.
func _gift_rules() -> void:
	_blank()
	Chronicle.fresh.clear()
	check(Chronicle.LOOK_FEAT.keys() == Data.HEROES.keys() and Chronicle.LOOK_FEAT.values().all(func(f: String) -> bool: return Chronicle.FEATS.has(f)), "облик за подвиг есть у каждого героя")
	var prizes := Chronicle.PRIZES.values()
	prizes.sort()
	var all := Data.TROPHIES.duplicate()
	all.sort()
	check(prizes == all and Chronicle.PRIZES.keys().all(func(f: String) -> bool: return Chronicle.FEATS.has(f)), "каждый трофей даёт свой подвиг")
	var seen_in := func(open: bool) -> Dictionary:
		var w := fresh()
		w.trophies = open
		var got := {}
		for i in 400:
			for id: String in w.roll_finds():
				got[id] = true
		w.free()
		return got
	check(not seen_in.call(true).has("paw"), "до подвига трофея в сундуках нет")
	Chronicle.earn("BEAR")
	check(Chronicle.fresh.size() == 2 and Chronicle.fresh[1].kind == "GIFT", "о трофее говорит своя плашка")
	var got: Dictionary = seen_in.call(true)
	check(got.has("paw") and not got.has("bead"), "после подвига трофей попадается, чужой нет")
	check(not seen_in.call(false).has("paw"), "в испытании дня трофеев нет")
	check(not Chronicle.look_open("batyr", 3), "четвёртый облик закрыт")
	Chronicle.earn("HARD")
	check(Chronicle.look_open("batyr", 3) and not Chronicle.look_open("mergen", 3), "подвиг открывает облик своему герою")
	Save.looks["batyr"] = 3
	Save.looks["mergen"] = 3
	var c := ConfigFile.new()
	c.set_value("chronicle", "feats", Save.feats)
	c.set_value("chronicle", "looks", Save.looks)
	c.parse(c.encode_to_text())
	_blank()
	Save._load_chronicle(c)
	check(Save.looks == {"batyr": 3}, "облик переживает запись, незаслуженный снимается")
	_blank()

	var hurt := func(items: Array, elite: bool) -> float:
		var w := _with(items)
		var e := foe(w, Vector2(900, 330))
		e.elite = elite
		e.max_hp = 1e6
		e.hp = 1e6
		w.mods.crit = 0.0
		w.hit(e, 100.0)
		var lost := e.max_hp - e.hp
		w.free()
		return lost
	check(is_equal_approx(hurt.call(["paw"], true), 1.1 * hurt.call([], true)) and is_equal_approx(hurt.call(["paw"], false), hurt.call([], false)), "лапа бьёт сильнее только вожаков и боссов")
	check(is_equal_approx(hurt.call(["bead", "bead", "bead"], false), 1.24 * hurt.call([], false)), "бусина третьего уровня усиливает весь урон")
	var w := _with([])
	var plain := w.hero.hp
	w.hurt_hero(10.0)
	plain -= w.hero.hp
	w.free()
	w = _with(["bead"])
	var hp := w.hero.hp
	w.hurt_hero(10.0)
	check(is_equal_approx(hp - w.hero.hp, plain * 1.1), "с бусиной больнее и герою")
	w.free()
	w = _with(["plume"])
	w.hero.hp = 10.0
	w.places.take_rune("rage")
	check(is_equal_approx(w.places.buffs.rage, Data.RUNES.rage.sec * 1.4) and w.hero.hp > 10.0, "перо продлевает руну и лечит")
	w.free()
	w = _with(["amulet"])
	w.mods.revive = 1
	w.hurt_hero(1e5)
	check(not w.hero.dead and is_equal_approx(w.hero.hp, w.hero.max_hp * 0.3) and w.mods.revive == 1, "оберег спасает первым, воскрешение цело")
	w.hurt_hero(1e5)
	check(not w.hero.dead and w.mods.revive == 0, "второй раз спасает воскрешение")
	w.hurt_hero(1e5)
	check(w.hero.dead, "оберег срабатывает один раз за ночь")
	w.free()

func _mastery_rules() -> void:
	_blank()
	check(Chronicle.rank_of("mergen") == 1, "герой начинает с первого звания")
	Chronicle.train("mergen", 460)
	check(Chronicle.rank_of("mergen") == 5 and Save.gold == 100, "звание растёт и платит один раз")
	Chronicle.train("mergen", 0)
	check(Save.gold == 100, "без опыта наград нет")
	Chronicle.train("mergen", 99999)
	check(Chronicle.rank_of("mergen") == 10 and "MASTER" in Save.feats, "десятое звание последнее")
	Save.opens["mergen"] = "wall"
	check("wall" in Save.slots() and "hook" not in Save.slots(), "герой начинает с выбранной способности")
	var w := fresh()
	var plain := [w.hero.max_hp, w.mods.dmg]
	w.free()
	Save.mastery.clear()
	w = fresh()
	check(plain == [w.hero.max_hp, w.mods.dmg], "мастерство не даёт голой силы")
	w.rated = "normal"
	w.t = 600.0
	var long := Chronicle.lesson(w, false)
	w.t = 6000.0
	check(Chronicle.lesson(w, false) == long, "после десяти минут опыт за время не идёт")
	w.free()
	Save.opens.clear()

## Урон записан на того, кто его нанёс, и сумма сходится с потерянным здоровьем врагов.
func _damage_rules() -> void:
	var w := fresh()
	var e := foe(w, Vector2(500, 330), "brute")
	var hp := e.hp
	w.hero.cast(0, e.position)
	run(w, 0.4)
	check(w.dealt.get("hook", 0.0) > 0.0 and is_equal_approx(w.dealt.hook, hp - e.hp), "урон крюка записан на крюк")
	e.burn_t = 2.0
	run(w, 0.5)
	check(w.dealt.get("burn", 0.0) > 0.0, "горение считается отдельно")
	hp = e.hp
	w.hero.position = e.position + Vector2(-100, 0)
	w.add_shot(w.hero.position, Vector2(800, 0), 5.0, true)
	e.burn_t = 0.0
	run(w, 0.4)
	check(w.dealt.get("weapon", 0.0) > 0.0, "стрела записана на оружие")
	w.free()
	w = fresh()
	foe(w, w.hero.position + Vector2(20, 0), "raider").stun_t = 0.0
	w.hero.hp = 1.0
	run(w, 4.0)
	check(w.slayer == "raider", "известно, кто сразил героя: " + w.slayer)
	w.free()

## Сохранение 0.14 без летописи: пройденное засчитывается сразу. Испорченная летопись не ломает игру.
func _old_save() -> void:
	_blank()
	var c := ConfigFile.new()
	Save._load_chronicle(c)
	check(Save.feats.is_empty() and Save.tally.is_empty(), "старое сохранение читается")
	Save.cleared = 5
	Save.gold = 975
	Save.done = {0: "hard"}
	Save.heroes.assign(Data.HEROES.keys())
	Chronicle.catch_up()
	var paid := 975 + 5 * Chronicle.BOSS_GOLD + Chronicle.FEATS.FIRST_WIN + Chronicle.FEATS.HARD + Chronicle.FEATS.HEROES
	check("BOSS_albasty" in Save.feats and "BOSS_dev" not in Save.feats and "STORY_END" not in Save.feats and Save.gold == paid, "прошлые победы и герои засчитаны")
	Chronicle.catch_up()
	check(Save.gold == paid, "второй запуск ничего не добавляет")
	Save.mastery["mergen"] = 700
	Save.looks["mergen"] = 1
	Save.opens["mergen"] = "wall"
	c = ConfigFile.new()
	for key: String in ["feats", "tally", "tasks", "swaps", "mastery", "looks", "opens", "daily"]:
		c.set_value("chronicle", key, Save.get(key))
	c.parse(c.encode_to_text())
	var before := [Save.feats.size(), Save.tasks.duplicate(true), Save.looks.duplicate(), Save.opens.duplicate()]
	_blank()
	Save._load_chronicle(c)
	check([Save.feats.size(), Save.tasks, Save.looks, Save.opens] == before and Save.mastery.mergen == 700, "летопись переживает запись и чтение")
	c = ConfigFile.new()
	c.set_value("chronicle", "feats", "мусор")
	c.set_value("chronicle", "tasks", [{"kind": "hero", "arg": "никто", "n": 1, "have": 0}, 5, {"kind": "kill"}])
	c.set_value("chronicle", "mastery", {"mergen": -5, "кто": 3})
	c.set_value("chronicle", "looks", {"mergen": 9})
	c.set_value("chronicle", "opens", {"mergen": "chain"})
	c.set_value("chronicle", "daily", [])
	_blank()
	Save._load_chronicle(c)
	Chronicle.catch_up()
	check(Save.feats.is_empty() and Save.tasks.size() == 3 and Save.looks.is_empty() and Save.opens.is_empty(), "испорченная летопись не мешает играть")
	_safe_save()

## Файл сохранения: сбой посреди записи или мусор внутри не стирают прогресс.
func _safe_save() -> void:
	var at := "user://test_save.cfg"
	var spare := "user://test_save.bak.cfg"
	var draft := "user://test_save.tmp.cfg"
	var sound := Save.sound
	Save.sound = false
	for n in [1, 2, 3]:
		var c := ConfigFile.new()
		c.set_value("run", "gold", n)
		check(Save.write(c, at, spare, draft) == OK, "запись %d" % n)
	check(Save.read(at, spare).get_value("run", "gold") == 3 and Save._open(spare).get_value("run", "gold") == 2, "рядом лежит прошлая запись")
	for junk: String in ["", "[run]\ngold=", "\u0000\u0001 мусор ]["]:
		var f := FileAccess.open(at, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		var back := Save.read(at, spare)
		check(back != null and back.get_value("run", "gold") == 2 and not Save.sound, "повреждённый файл заменяет прошлая запись")
	var fine := ConfigFile.new()
	fine.set_value("run", "gold", 4)
	Save.write(fine, at, spare, draft)
	check(Save._open(spare).get_value("run", "gold") == 2 and Save.read(at, spare).get_value("run", "gold") == 4, "повреждённый файл не вытесняет запасной")
	for path: String in [at, spare, draft, "user://test_save.broken.cfg"]:
		DirAccess.remove_absolute(path)
	Save.sound = sound
	var keep := {}
	for key: String in ["best", "lang", "volume", "music", "flash", "scheme", "trained", "shake", "numbers", "big", "fullscreen", "auto_attack", "difficulty", "ascent", "camp"]:
		keep[key] = Save.get(key)
	var odd := ConfigFile.new()
	for key: String in ["best", "cleared", "gold", "camp", "best_times", "done", "seen", "oaths", "ascent", "heroes", "hero", "difficulty", "trained"]:
		odd.set_value("run", key, {"x": []})
	odd.set_value("run", "camp", {"camp_hp": "много", "camp_dmg": 99})
	odd.set_value("run", "best_times", {"normal": []})
	for key: String in ["lang", "volume", "music", "flash", "scheme", "shake", "big", "layouts"]:
		odd.set_value("opt", key, [1])
	odd.set_value("opt", "volume", NAN)
	_blank()
	Save.restore(odd)
	check(Save.gold == 0 and Save.hero == "mergen" and Save.camp.camp_hp == 0 and Save.camp.camp_dmg == Data.CAMP.camp_dmg[0] and Save.volume == keep.volume and Save.scheme == keep.scheme, "мусор вместо чисел не ломает запуск")
	for key: String in keep:
		Save.set(key, keep[key])
	_blank()

func _chronicle_screens() -> void:
	_blank()
	Save.trained = true
	Save.cleared = 9
	Save.gold = 5000
	Save.heroes.assign(Data.HEROES.keys())
	var m: Node = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	var was := Save.lang
	var wide := func(text: String, room: float, what: String) -> void:
		if Hud.SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > room:
			check(false, "текст шире места: %s, %s" % [text, what])
	for lang: String in ["ru", "en"]:
		TranslationServer.set_locale(lang)
		for id: String in Chronicle.feats():
			wide.call(Chronicle.feat_name(id), 300.0 if Chronicle.gift_name(id) == "" else 268.0, "подвиг")
			wide.call(Chronicle.gift_name(id), 398.0, "плашка")
		for h: String in Data.HEROES:
			wide.call(tr("BY_FEAT") % Chronicle.feat_name(Chronicle.LOOK_FEAT[h]), 236.0, "облик")
		wide.call(tr("RANK_d"), 1200.0, "мастерство")
		for id: String in Chronicle.BEASTS:
			wide.call(Chronicle.task_text({"kind": "kill", "arg": id, "n": 1, "have": 0}), 398.0, "плашка")
		for id: String in Chronicle.COMBOS:
			wide.call(tr("C_" + id).to_lower(), 210.0, "комбо")
			wide.call(Chronicle.task_text({"kind": "combo", "arg": id, "n": 1, "have": 0}), 398.0, "плашка")
		for h: String in Data.HEROES:
			for b: String in Data.BOSSES:
				wide.call(Chronicle.task_text({"kind": "hero", "arg": h + ":" + b, "n": 1, "have": 0}), 640.0, "поручение")
		for id: String in ["elite", "place", "rune", "level", "time", "lean", "vow"]:
			wide.call(Chronicle.task_text({"kind": id, "arg": "", "n": 28, "have": 0}), 640.0, "поручение")
		m.show_menu()
		await _fits(m, "меню, " + lang)
		m.screen.find_child("CHRONICLE", true, false).pressed.emit()
		check(m.screen_name == "chronicle", "летопись открывается из меню")
		for id: String in ["tasks", "feats", "beasts", "combos"]:
			m.show_chronicle(id)
			await _fits(m, "летопись %s, %s" % [id, lang])
			var note: Label = m.screen.find_child("Note", true, false)
			for b: Button in m.screen.find_children("Tile_*", "Button", true, false):
				b.mouse_entered.emit()
				if note.get_line_count() > 2:
					check(false, "пояснение длиннее двух строк: " + note.text)
		m.show_chronicle("feats")
		await _key(KEY_ESCAPE)
		check(m.screen_name == "menu", "Escape возвращает в меню")
		m.show_hero()
		await _fits(m, "мастерство, " + lang)
		await _key(KEY_ESCAPE)
		check(m.screen_name == "heroes", "Escape возвращает к героям")
		m.show_daily()
		await _fits(m, "испытание дня, " + lang)
		m.start_daily()
		var x := Chronicle.trial(Chronicle.today(), Save.cleared)
		check(m.world.oaths.size() == 3 and m.world.hero.weapon == Data.HEROES[x.hero].weapon and x.skill in m.world.hero.slots and m.world.bag.size() == 2 and m.world.rated == "normal", "испытание начинается со своим набором")
		m.show_pause()
		await _fits(m, "пауза испытания, " + lang)
		m.resume()
		m.world.dealt = {"weapon": 5000.0, "burn": 2300.0, "clash": 900.0, "combo": 700.0, "gear": 300.0, "ally": 90.0, "hook": 4000.0, "wall": 60.0, "rain": 1200.0}
		m.world.combo_count = {"STEAM": 12, "IMPACT": 90}
		m.world.slayer = "kempir"
		m.world.gold = 900.0
		Save.gold = 0
		Save.daily = {}
		m.finish(false)
		await _fits(m, "итог испытания, " + lang)
		check(Save.gold == 0, "за поражение в испытании золота нет")
		m.show_report()
		await _fits(m, "подробный итог, " + lang)
		await _key(KEY_ESCAPE)
		check(m.screen_name == "end", "Escape возвращает к итогу")
		m.screen.find_child("FEEDBACK", true, false).pressed.emit()
		await _fits(m, "отзыв, " + lang)
		var told: String = m.screen.find_child("Line", true, false).text
		check(Feedback.home("html-classic.itch.zone") and Feedback.home("kavdas.github.io") and not Feedback.home("games.crazygames.com") and not Feedback.home("notitch.io"), "ссылка на страницу игры есть только на своих площадках")
		check(told.count(" | ") == 5 and "%" not in told and "_" not in told and str(Chronicle.count("run")) in told, "строка о забеге собрана целиком: " + told)
		await _key(KEY_ESCAPE)
		check(m.screen_name == "end", "Escape возвращает из отзыва к итогу")
		m.start_run(8)
		check(m.trial.is_empty() and m.world.oaths.is_empty(), "после испытания обычный забег обычный")
		m.world.slayer = "kempir"
		m.finish(false)
		await _fits(m, "итог главы, " + lang)
	TranslationServer.set_locale(was)
	m.queue_free()
	await get_tree().process_frame
	_blank()

## Ночь каждый раз своя, но колец, вожаков и врагов в них столько же.
func _night_mix() -> void:
	var bag := func(list: Array) -> Array:
		var out := list.map(func(ev: Array) -> String: return str(ev.slice(1)))
		out.sort()
		return out
	for n in Data.CHAPTERS.size():
		var seen := {}
		for i in 12:
			var w := fresh()
			w.start_chapter(n)
			seen[str(w.night)] = true
			if bag.call(w.night) != bag.call(Data.CHAPTERS[n].events) or w.night[-1][0] >= w.boss_at:
				check(false, "состав ночи прежний: глава %d" % (n + 1))
			w.free()
		if seen.size() < 6:
			check(false, "ночи отличаются: глава %d" % (n + 1))
	check(true, "ночи перемешаны, состав прежний")

func _place_screens() -> void:
	Save.trained = true
	Save.cleared = 3
	var m: Node = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	var was := Save.lang
	for lang: String in ["ru", "en"]:
		TranslationServer.set_locale(lang)
		Save.oaths.clear()
		m.show_chapters()
		m.screen.find_child("Oaths", true, false).pressed.emit()
		check(m.screen_name == "oaths", "клятвы открываются с экрана глав")
		for id: String in ["glass", "silent", "dusk"]:
			m.screen.find_child("Oath_" + id, true, false).pressed.emit()
		await _fits(m, "клятвы, " + lang)
		check(m.screen.find_child("Oath_pack", true, false).disabled, "остальные клятвы закрыты")
		await _key(KEY_ESCAPE)
		check(m.screen_name == "chapters", "Escape возвращает к главам")
		await _fits(m, "главы с клятвами, " + lang)
		m.show_night()
		await _fits(m, "бесконечная ночь с клятвами, " + lang)
		m.start_run(1)
		check(m.world.oaths.size() == 3 and m.rerolls == 0, "клятвы действуют в забеге")
		m.world.hero.hp = 10.0
		m.world.gold = 500.0
		m.world.bag.assign(["string", "cloak", "fang", "staff"])
		m.world.places.leave()
		m.world.places._put("trader", m.world.hero.position)
		m.world.places.step(DT)
		check(m.screen_name == "trader", "торговец открывает лавку")
		await _fits(m, "торговец, " + lang)
		for id: String in Data.ITEMS + Data.RECIPES.keys() + Data.TROPHIES + ["T_SPARE", "T_MEAL"]:
			if Hud.SMALL.get_string_size(tr(id + "_d"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 780.0:
				check(false, "описание длиннее строки торговца: %s, %s" % [id, lang])
		for id: String in Data.OATHS:
			if Hud.SMALL.get_string_size(tr("O_" + id + "_d"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 484.0:
				check(false, "описание клятвы длиннее строки: %s, %s" % [id, lang])
		m.guard_until = 0
		var stock: Array = m.world.places.here.stock
		stock[0].id = "shard"
		await _key(KEY_1)
		check(m.screen_name == "bag" and m.world.gold == 500.0, "сумка полна: сначала выбор места, золото цело")
		await _key(KEY_ESCAPE)
		check(m.screen_name == "trader" and m.world.gold == 500.0 and not stock[0].sold, "можно передумать")
		m.guard_until = 0
		await _key(KEY_1)
		m.guard_until = 0
		await _key(KEY_2)
		check(m.screen_name == "trader" and m.world.bag[1] == "shard" and stock[0].sold and m.world.gold == 500.0 - stock[0].price and m.world.finds == 0, "предмет куплен и лёг на выбранное место")
		await _key(KEY_1)
		check(m.world.gold == 500.0 - stock[0].price, "проданное второй раз не покупается")
		await _key(KEY_4)
		check(m.world.hero.hp > 40.0, "казы лечит")
		await _key(KEY_3)
		check(m.rerolls == 1, "бобы дают замену наград")
		m.world.gold = 0.0
		await _key(KEY_2)
		check(not stock[1].sold, "без золота не продаёт")
		await _key(KEY_5)
		check(m.screen_name == "" and m.world.running, "из лавки можно уйти")
		m.world.places.leave()
		m.world.places._put("barrow", m.world.hero.position)
		m.world.places.step(DT)
		check(m.screen_name == "barrow", "курган открывает выбор")
		await _fits(m, "курган, " + lang)
		m.guard_until = 0
		await _key(KEY_1)
		check(m.world.places.curse != "" and m.screen_name in ["", "find", "draft"], "дар принят")
	TranslationServer.set_locale(was)
	Save.oaths.clear()
	Save.cleared = 0
	m.queue_free()
	await get_tree().process_frame

## Правила покрова общие, приёмы у каждого босса свои.
func _boss_rules() -> void:
	for kind: String in Data.BOSSES:
		_boss_kit(kind)
	_boss_tricks()
	_dawn_tricks()
	_firm_rules()
	_loophole_rules()

## Обходные пути: босса не запереть толчками, не обмануть бегом по кругу и не доить ради опыта.
func _loophole_rules() -> void:
	var sparks := Sparks.new()
	for k in Sparks.LIMIT + 50:
		sparks.add(Vector2(k, 0), Vector2.ZERO, Color.WHITE, 0.1 if k % 2 else 1.0, 2.0)
	check(sparks.count == Sparks.LIMIT, "искр не больше предела")
	sparks.step(0.5)
	var odd := 0
	for k in sparks.count:
		odd += int(sparks.pos[k].x) % 2
	check(sparks.count == Sparks.LIMIT / 2 and odd == 0, "гаснут только догоревшие искры")
	var row: Array[Dictionary] = [{"t": 0.1, "n": 1}, {"t": 1.0, "n": 2}, {"t": 0.1, "n": 3}, {"t": 1.0, "n": 4}]
	World.age(row, 0.5)
	check(row.map(func(o: Dictionary) -> int: return o.n) == [2, 4], "короткоживущее стареет на месте и держит порядок")
	for kind: String in Data.BOSSES:
		var w := _duel(kind, Boss.KITS[kind].near)
		var b := w.boss
		b.launch(Vector2(1e5, 0))
		check(not b.thrown() and b.push_vel.length() <= 201.0, "под покровом не швырнуть: " + kind)
		b.act_t = 0.05
		w.step(DT)
		b.launch(Vector2(1e5, 0))
		run(w, 0.05)
		check(b.act != Boss.KITS[kind].near, "толчки не мешают удару: " + kind)
		w.free()
		# Полторы минуты бега вдоль края, босс бессмертен. Урон считаем в полных полосах здоровья за минуту.
		w = fresh()
		w.chapter = Data.BOSSES.find(kind)
		w.enter_boss(kind)
		w.hero.slots.assign(["", "", "", ""])
		var full := w.hero.max_hp
		w.hero.max_hp = 1e9
		var lost := 0.0
		for i in 90 * 60:
			var c := w.bounds.get_center()
			w.boss.max_hp = 1e9
			w.boss.hp = 1e9
			w.hero.hp = 1e9
			w.hero.order_move(w.clamp_pos(c + Vector2.from_angle(c.angle_to_point(w.hero.position) + 0.5) * w.bounds.size / 2.0 * 0.85, 20.0))
			w.step(DT)
			w.running = true
			lost += 1e9 - w.hero.hp
		check(lost / full / 1.5 > 1.6, "бег по кругу не спасает: %s, %.1f полосы в минуту" % [kind, lost / full / 1.5])
		w.free()
	var w := _duel("khan", "summon")
	var b := w.boss
	w.hero.vel = Vector2.ZERO
	for i in 90:
		b._watch(DT)
	check(b.steady == 0.0 and b.foresee(1.0) == w.hero.position, "стоящего не опережает")
	for i in 90:
		w.hero.vel = Vector2(0, 240).rotated(i * 0.01)
		b._watch(DT)
	check(b.steady == Boss.STEADY and b.foresee(0.8).distance_to(w.hero.position) > 120.0, "бегущего по дуге ждёт впереди")
	w.hero.vel = -w.hero.vel
	for i in 15:
		b._watch(DT)
	check(b.steady < 0.1 and b.foresee(0.8).distance_to(w.hero.position) < 5.0, "поворот сбивает прицел")
	var gains: Array[int] = []
	for n in Boss.CALLS + 1:
		var was := [w.kills, w.drops.size()]
		b._begin("summon")
		b._release(w.hero)
		for e in w.enemies:
			if e != b:
				e.dead = true
		w._reap()
		gains.append(w.kills - was[0] + w.drops.size() - was[1])
	check(gains[0] > 0 and gains[Boss.CALLS - 1] > 0 and gains[Boss.CALLS] == 0, "подмога затянувшегося поединка ничего не приносит")
	w.free()
	w = _duel("albasty", "vanish")
	w.boss.gone = true
	w.crack(w.boss, 9)
	check(w.boss.shield == w.boss.cap and w.boss.gone, "исчезнувшую вслепую не достать")
	w.free()
	w = fresh()
	var thief := foe(w, Vector2(700, 330), "magpie")
	thief.haul = 9
	var purse := w.gold
	w.chapter = 0
	w.enter_boss("alpha")
	check(w.gold >= purse + 9.0, "сорока возвращает краденое, когда приходит босс")
	w.free()
	w = fresh()
	var beast := w.spawn("bear", Vector2(900, 330))
	beast.asleep = true
	run(w, 0.2)
	check(beast.asleep, "зверь спит, пока его не тронут")
	w.ignite(beast)
	run(w, 0.1)
	check(not beast.asleep, "огонь будит зверя")
	w.free()

func _duel(kind: String, what: String) -> World:
	var w := fresh()
	w.enter_boss(kind)
	w.boss.summon_cd = 99.0
	w.boss.speed = 0.0
	w.hero.hp = 1e6
	w.hero.max_hp = 1e6
	w.boss.position = w.bounds.get_center()
	w.hero.position = w.boss.position + Vector2(170, 0)
	w.hero.stop()
	w.boss.facing = Vector2.RIGHT
	w.boss._begin(what)
	return w

## Особые приёмы второго акта: от каждого можно уйти и на каждый есть ответ.
func _boss_tricks() -> void:
	var w := _duel("aidahar", "breath")
	run(w, 1.0)
	w.hit(w.boss, w.boss.max_hp * 0.02)
	check(w.boss.shield == Boss.SHIELD_MAX - 2 and w.boss.act != "breathing", "змей давится, если ударить его на выдохе")
	w.free()
	w = _duel("aidahar", "breath")
	run(w, 0.7)
	w.hero.position = w.boss.position + Vector2(-150, 0)
	w.hero.stop()
	run(w, 1.4)
	check(w.hero.hp == w.hero.max_hp and w.pools.size() >= 3, "из струи яда можно выйти, на земле остаются лужи")
	w.free()
	w = _duel("albasty", "vanish")
	run(w, 0.7)
	var hp := w.boss.hp
	w.hit(w.boss, 100.0)
	check(w.boss.gone and w.boss.hp == hp and w.nearest_enemy(w.hero.position, 2000.0) == null, "исчезнувшую Албасты не ранить")
	while w.boss.act != "appear":
		w.step(DT)
	check(w.boss.position.distance_to(w.hero.position) < 110.0, "Албасты возникает рядом с героем")
	w.boss.start_hook()
	check(w.boss.shield == Boss.SHIELD_MAX - 2 and w.boss.act == "", "крюк ловит её в миг появления")
	w.free()
	w = _duel("albasty", "vanish")
	while w.boss.act != "appear":
		w.step(DT)
	w.hero.position = w.clamp_pos(w.boss.position + Vector2(150, 0), 16.0)
	w.hero.stop()
	run(w, 0.8)
	check(w.hero.hp == w.hero.max_hp, "от её удара можно уйти")
	w.free()
	w = _duel("dev", "boulder")
	run(w, 1.0)
	check(w.rolls.size() == 1, "дэв катит валун")
	w.hero.position = w.bounds.get_center() + Vector2(0, 200)
	w.hero.stop()
	w.boss.rest = 99.0
	run(w, 3.0)
	check(w.boss.shield == Boss.SHIELD_MAX - 2 and w.rolls.is_empty() and w.hero.hp == w.hero.max_hp, "валун отскакивает от стены и бьёт самого дэва")
	w.free()
	w = _duel("dev", "boulder")
	run(w, 0.95)
	w.boss.rest = 99.0
	w._push(Vector2.LEFT, 230.0, 0.0)
	run(w, 0.6)
	check(w.boss.shield <= Boss.SHIELD_MAX - 2, "порыв ветра возвращает валун дэву")
	w.free()

## Третий акт: ветер, застрявший кулак, промах тени, пасть и лучи Кемпир.
func _dawn_tricks() -> void:
	var w := _duel("iron", "gust")
	var from := w.hero.position.x
	run(w, 2.2)
	check(w.hero.position.x > from + 90.0 and w.hero.hp < w.hero.max_hp, "ветер сносит стоящего героя на шипы")
	w.free()
	w = _duel("iron", "gust")
	run(w, 0.95)
	check(w.strikes.size() >= 3, "вместе с ветром летят камни")
	w.strikes = w.strikes.filter(func(s: Dictionary) -> bool: return s.has("iron"))
	from = w.hero.position.x
	w.hero.order_move(w.boss.position + Vector2(60, 0))
	run(w, 1.0)
	check(w.hero.position.x < from + 5.0 and w.hero.hp == w.hero.max_hp, "против ветра можно устоять")
	w.free()
	for by_wall: bool in [true, false]:
		w = _duel("iron", "pound")
		w.hero.position = Vector2(w.bounds.end.x - 30.0, w.bounds.get_center().y) if by_wall else w.bounds.get_center() + Vector2(0, 90)
		w.hero.stop()
		run(w, 0.8)
		w.hero.position = w.clamp_pos(w.hero.position + Vector2(-200, 0), 16.0)
		w.hero.stop()
		run(w, 0.45)
		check(w.boss.shield == Boss.SHIELD_MAX - (2 if by_wall else 0) and w.hero.hp == w.hero.max_hp, "кулак застревает в скале только у стены: %s" % by_wall)
		w.free()
	w = _duel("shadow", "lunge")
	while w.boss.act in ["lunge", "lunging"]:
		if w.boss.act == "lunge" and w.boss.act_t < 0.05:
			w.hero.position = w.clamp_pos(w.boss.position + w.boss.aim.orthogonal() * 170.0, 16.0)
			w.hero.stop()
		w.step(DT)
	check(w.boss.shield == Boss.SHIELD_MAX - 2 and w.hero.hp == w.hero.max_hp, "промахнувшись всеми рывками, тень теряет покров")
	w.free()
	for id: String in Data.HEROES:
		w = _duel("shadow", "volley")
		w.apply_hero(id)
		w.hero.hp = 1e6
		w.hero.max_hp = 1e6
		w.boss._begin("volley")
		run(w, 2.6)
		check(w.hero.hp < w.hero.max_hp and Boss.SHADOWS.has(w.hero.weapon), "тень бьёт оружием героя: " + id)
		w.free()
	w = _duel("kempir", "suck")
	run(w, 1.0)
	check(w.boss.act == "sucking" and w.enemies.size() >= 3 and w.hero.position.distance_to(w.boss.position) < 170.0, "Кемпир втягивает героя, рядом есть враги")
	var prey := w.enemies[1]
	prey.position = w.boss.position + Vector2(-110, 0)
	prey.launch(Vector2(900, 0))
	run(w, 0.3)
	check(w.boss.shield == 0 and w.boss.stagger > 0.0, "враг, брошенный в пасть, срывает весь покров")
	w.free()
	w = _duel("kempir", "suck")
	run(w, 0.8)
	w.hero.order_move(w.boss.position + Vector2(500, 0))
	for e in w.enemies:
		if e != w.boss:
			e.dead = true
	run(w, 2.0)
	check(w.hero.hp == w.hero.max_hp, "от пасти можно убежать")
	w.free()
	w = _duel("kempir", "rays")
	w.boss.aim = Vector2.RIGHT
	w.hero.position = w.boss.position + Vector2.from_angle(PI / 4.0) * 200.0
	w.hero.stop()
	run(w, 1.3)
	check(w.hero.hp == w.hero.max_hp and w.beams.size() == 4, "между лучами безопасно")
	w.free()
	w = _duel("kempir", "ring")
	w.boss.hp = w.boss.max_hp * 0.6
	w.step(DT)
	check(w.boss.phase == 2 and w.dark_to == 0.0, "у Кемпир гаснут первые головы")
	w.boss.hp = w.boss.max_hp * 0.3
	w.step(DT)
	check(w.boss.phase == 3 and w.dark_to == 1.0, "остаётся одна голова, и ночь сгущается")
	w.boss._begin("brood")
	run(w, 1.2)
	check(w.enemies.size() == 1 + Boss.KITS.kempir.pack[2].size(), "в третьей фазе она зовёт свою подмогу")
	w.free()

## Поднявшись, босс закаляет покров: способностями его не удержать, а его собственная ошибка по-прежнему рвёт покров.
func _firm_rules() -> void:
	for level: String in Data.DIFFICULTY:
		var w := fresh()
		w.hero.max_hp = 1e6
		w.hero.hp = 1e6
		w.set_difficulty(level)
		w.enter_boss("iron")
		var b := w.boss
		b.max_hp = 1e6
		b.hp = 1e6
		b.crack(9)
		var first := b.stagger
		run(w, first + 0.05)
		check(b.shield == b.cap and b.firm_t > 0.0 and (b.act != "") == (level != "easy"), "поднялся и %s: %s" % ["даёт отойти" if level == "easy" else "сразу бьёт", level])
		w.crack(b, 9)
		w.ignite(b)
		check(b.shield == b.cap, "способности не берут закалённый покров")
		b.crack(2)
		check(b.shield == b.cap - 2, "ошибка босса рвёт и закалённый")
		b.firm_t = 0.0
		w.crack(b, 9)
		check(b.shield == 0 and b.stagger < first, "потом покров снова можно сбить, но лежит босс меньше")
		w.free()
		# Самая злая цепочка: комбо каждую долю секунды.
		w = fresh()
		w.hero.max_hp = 1e6
		w.hero.hp = 1e6
		w.set_difficulty(level)
		w.enter_boss("khan")
		w.boss.max_hp = 1e6
		w.boss.hp = 1e6
		var down := 0
		for i in 60 * 60:
			w.crack(w.boss, 2)
			w.daze(w.boss, 1.0)
			w.step(DT)
			down += 1 if w.boss.shield <= 0 else 0
		check(down < 60 * 60 * (0.7 if level == "easy" else 0.52), "цепочкой босса не удержать: %s, лежал %d%%" % [level, down / 36])
		w.free()

func _boss_kit(kind: String) -> void:
	var w := fresh()
	w.hero.position = Vector2(100, 100)
	foe(w, Vector2(900, 900))
	w.enter_boss(kind)
	var b := w.boss
	check(w.enemies.size() == 1 and w.kills == 0 and World.ARENA.encloses(w.bounds) and w.bounds.has_point(w.hero.position), "поединок отделён от орды: " + kind)
	b.rest = 99.0
	b.summon_cd = 99.0
	w.hit(b, 100.0)
	check(is_equal_approx(b.max_hp - b.hp, 100.0 * Boss.SHROUD), "покров хана гасит урон")
	b.launch(Vector2(900, 0))
	check(not b.thrown(), "под покровом хан не летит")
	b.push_vel = Vector2.ZERO
	w.ignite(b)
	check(b.shield == Boss.SHIELD_MAX - 1, "огонь снимает часть покрова")
	var e := foe(w, b.position + Vector2(120, 0))
	e.launch(Vector2(-900, 0))
	run(w, 0.3)
	check(b.shield == Boss.SHIELD_MAX - 3, "брошенный воин ломает покров")
	b.crack(1)
	var before := b.hp
	b.burn_t = 0.0
	w.hit(b, 10.0)
	check(b.stagger > 0.0 and is_equal_approx(before - b.hp, 14.0), "без покрова урон выше")
	run(w, Boss.STAGGER + 0.2)
	check(b.shield == Boss.SHIELD_MAX and b.stun_t == 0.0, "покров возвращается")
	var kit: Dictionary = Boss.KITS[kind]
	w.hero.max_hp = 1000.0   # проверяем приёмы, а не выживание стоящего на месте
	for what: String in [kit.near, kit.rage, kit.call] + kit.far:
		w.hero.hp = w.hero.max_hp
		b.position = w.bounds.get_center()
		w.hero.position = b.position + Vector2(90, 0)
		w.hero.stop()
		b.facing = Vector2.RIGHT
		b._begin(what)
		var count := w.enemies.size()
		run(w, 2.6)
		check(w.hero.hp < w.hero.max_hp or w.enemies.size() > count, "приём срабатывает: %s, %s" % [kind, what])
		for m in w.enemies:
			if m != b:
				m.dead = true
		w.shots.clear()
		w.strikes.clear()
		w.rolls.clear()
		w.pools.clear()
		b.gone = false
		b.act = ""
		b.rest = 99.0
	for at: Vector2 in [w.bounds.get_center(), w.bounds.position, w.bounds.end]:
		b.position = w.clamp_pos(at, b.radius)
		w.hero.position = b.position
		w.hero.stop()
		run(w, 0.5)
		check(w.hero.position.distance_to(b.position) > 50.0, "хан не закрывает героя, точка %s" % at)
	b.hp = b.max_hp * 0.4
	run(w, 0.1)
	check(b.phase == 2 and w.dark_to == (1.0 if kind == "khan" else 0.0), "на половине здоровья начинается вторая фаза")
	foe(w, w.bounds.position + Vector2(60, 60))
	var state := {"done": 0}
	w.chapter = 0
	w.chapter_cleared.connect(func() -> void: state.done += 1)
	w.hero.hp = w.hero.max_hp
	b.dead = true
	w.step(DT)
	check(state.done == 1 and w.enemies.is_empty() and w.boss == null, "смерть босса завершает главу")
	w.go_endless()
	check(w.bounds == World.ARENA and w.running and w.boss_at > w.t, "после победы можно остаться в ночи")
	w.free()

# --- Орда, опыт, главы ---

func _horde_rules() -> void:
	var w := fresh()
	w.chapter = 0
	w.start_chapter(0)
	w.hero.position = World.ARENA.get_center()
	w.hero.stop()
	var near := 9999.0
	for i in 40:
		near = minf(near, w.spawn_pos().distance_to(w.hero.position))
	check(near > 380.0, "враги появляются за краем экрана")
	w.hero.position = World.ARENA.position + Vector2(40, 40)
	near = 9999.0
	for i in 40:
		near = minf(near, w.spawn_pos().distance_to(w.hero.position))
	check(near > 380.0, "и в углу карты тоже")
	w.free()

	w = fresh()
	var e := foe(w, w.hero.position + Vector2(300, 0), "shade")
	e.dead = true
	w.step(DT)
	check(w.drops.size() == 1 and w.kills == 1, "враг роняет золото")
	w.hero.position = w.drops[0].pos + Vector2(70, 0)
	w.hero.stop()
	var state := {"up": 0}
	w.leveled.connect(func() -> void: state.up += 1)
	w.xp = Data.xp_need(1) - 1
	run(w, 0.6)
	check(w.drops.is_empty() and w.level == 2 and state.up == 1 and not w.running, "золото притягивается и поднимает уровень")
	w.free()

	w = fresh()
	e = foe(w, w.hero.position + Vector2(40, 0), "shade")
	e.stun_t = 0.0
	e.rest = 0.0
	run(w, 0.3)
	check(is_equal_approx(w.hero.max_hp - w.hero.hp, Enemy.TOUCH.shade * w.bite()), "касание тени ранит не каждый кадр")
	w.free()

	w = fresh()
	e = foe(w, w.hero.position + Vector2(300, 0), "raider")
	e.make_elite()
	e.dead = true
	w.step(DT)
	var what := w.drops.map(func(d: Dictionary) -> String: return d.what)
	check("chest" in what and "kumis" in what, "вожак роняет сундук и кумыс")
	w.drops.filter(func(d: Dictionary) -> bool: return d.what == "chest")[0].pull = true
	run(w, 1.0)
	check(w.finds == 1, "сундук даёт предмет")
	w.free()

	w = fresh()
	for i in 260:
		w.drop("gold", Vector2(1000 + i, 1000), 1)
	var total := 0
	for d in w.drops:
		total += d.value
	check(w.drops.size() == World.MAX_DROPS and total == 260, "лишнее золото складывается, а не пропадает")
	w.free()

	for i in Data.CHAPTERS.size():
		var c: Dictionary = Data.CHAPTERS[i]
		var last := -1.0
		var ok := true
		for part: Array in c.mix:
			ok = ok and part[0] > last and part[0] < c.time
			last = part[0]
			for kind: String in part[1]:
				ok = ok and Data.ENEMIES.has(kind)
		last = 0.0
		for ev: Array in c.events:
			ok = ok and ev[0] > last and ev[0] < c.time and Data.ENEMIES.has(ev[2])
			last = ev[0]
		check(ok and Boss.KITS.has(c.boss), "расписание главы %d верно" % (i + 1))
		w = fresh()
		w.start_chapter(i)
		w.t = c.time - 0.01
		w.event_i = 99
		w.step(DT)
		check(w.boss != null and w.boss.kind == c.boss, "в конце главы выходит " + c.boss)
		w.free()

	# Бесконечная ночь: второй босс приходит, падает, и орда продолжается.
	w = fresh()
	w.start_chapter(0)
	w.t = Data.CHAPTERS[0].time
	w.event_i = 99
	w.bosses_met = 1
	w.go_endless()
	w.leveled.connect(func() -> void:
		w.drafts = 0
		w.finds = 0
		w.running = true)
	w.hero.max_hp = 1e9
	w.hero.hp = 1e9
	run(w, Data.ENDLESS_STEP + 1.0)
	check(w.boss != null and w.boss.kind == "stone" and w.minutes_over() > 1.9, "в бесконечной ночи приходит следующий босс")
	w.boss.dead = true
	w.step(DT)
	check(w.boss == null and w.bounds == World.ARENA and w.running, "после него орда продолжается")
	run(w, 5.0)
	check(w.enemies.all(func(e: Enemy) -> bool: return e.asleep), "после босса передышка")
	run(w, Data.BREATHER)
	check(not w.enemies.is_empty(), "и враги снова идут")
	w.free()

	# Казы: появляется на карте, лечит раненого, здоровому остаётся на потом.
	w = fresh()
	w.start_chapter(0)
	w.places.leave()   # стража у пленного ранит героя, и он съест казы раньше времени
	w.spawn_t = 9999.0
	w.event_i = 99
	w.hero.position = World.ARENA.get_center()
	w.hero.stop()
	run(w, 21.0)
	var food := w.drops.filter(func(d: Dictionary) -> bool: return d.what == "kazy")
	check(food.size() == 1 and World.ARENA.has_point(food[0].pos) and food[0].pos.distance_to(w.hero.position) > 400.0, "казы появляется на карте")
	w.hero.position = food[0].pos + Vector2(30, 0)
	w.hero.stop()
	run(w, 1.0)
	check(w.drops.size() == 1, "здоровый герой казы не съедает")
	w.hero.hp = 20.0
	run(w, 1.0)
	check(w.drops.is_empty() and is_equal_approx(w.hero.hp, 20.0 + w.hero.max_hp * Data.FOOD_HEAL), "казы лечит раненого")
	w.hero.hp = 20.0
	run(w, 100.0)
	check(w.drops.size() == Data.FOOD_MAX, "на карте не больше трёх казы")
	w.drops.clear()
	w.enter_boss("alpha")
	w.boss.rest = 999.0
	w.boss.speed = 0.0
	w.hero.hp = 20.0
	w.step(DT)
	w.step(DT)
	check(w.drops.size() == 1 and w.bounds.has_point(w.drops[0].pos), "на поединке раненому падает одно казы")
	w.free()
	# Сложность меняет здоровье и урон, босса отдельно от толпы.
	for level: String in Data.DIFFICULTY:
		var d: Dictionary = Data.DIFFICULTY[level]
		w = fresh()
		w.start_chapter(0)
		w.set_difficulty(level)
		check(is_equal_approx(w.hp_scale(), 1.4 * d.foe_hp * d.start) and is_equal_approx(w.tune("speed"), d.speed) and is_equal_approx(w.bite(), d.foe_bite * d.start), "сложность %s меняет толпу" % level)
		w.enter_boss("alpha")
		check(is_equal_approx(w.boss.max_hp, Data.ENEMIES.alpha.hp * d.boss_hp) and is_equal_approx(w.bite(), d.boss_bite) and w.say == "SAY_alpha", "и босса")
		w.free()
	# Чем выше сложность, тем быстрее замах и тем меньше передышки у босса.
	var slow := []
	var down := []
	var angry := []
	for level: String in Data.DIFFICULTY:
		w = fresh()
		w.set_difficulty(level)
		var foe_a := foe(w, w.hero.position + Vector2(40, 0), "raider")
		foe_a.stun_t = 0.0
		foe_a.act = "windup"
		foe_a.act_t = 1.0
		foe_a._think(0.1, w.hero)
		slow.append(foe_a.act_t)
		w.enter_boss("alpha")
		w.boss.crack(9)
		down.append(w.boss.stagger)
		w.boss.stagger = 0.0
		w.boss.hp = w.boss.max_hp * 0.6
		w.boss.step(DT)
		angry.append(w.boss.phase)
		w.free()
	check(slow[3] < slow[2] and slow[2] < slow[1] and down[3] < down[2] and down[2] < down[1], "на высокой сложности враги бьют быстрее, а босс раньше встаёт")
	check(angry == [1, 1, 2, 2], "и раньше впадает в ярость")
	check(Data.purse(80.0) == 20 and Data.purse(2000.0) < 240 and Data.purse(60000.0) < 700, "сколько ни фарми, одна ночь не купит всё (%d за 60000)" % Data.purse(60000.0))
	w = fresh()
	w.chapter = 0
	w.start_chapter(0)
	w.hero.position = World.ARENA.get_center()
	w._event([0, "elite", "raider"])
	var lone := w.enemies[-1]
	check(lone.elite and lone.position.distance_to(w.hero.position) > 800.0, "вожак приходит издалека")
	w.free()

	w = fresh()
	w.chapter = 0
	var hp := w.hero.max_hp
	w.apply_camp({"camp_hp": 2, "camp_dmg": 1, "camp_armor": 1, "camp_speed": 1, "camp_magnet": 1, "camp_gold": 1})
	check(w.hero.max_hp == hp + 24.0 and w.mods.dmg > 1.0 and w.mods.armor < 1.0 and w.mods.speed > 1.0 and w.mods.magnet > 1.0 and w.mods.greed > 1.0, "улучшения юрты действуют в забеге")
	w.free()
	Save.camp = {}
	Save.gold = 100
	check(Save.buy("camp_hp") and Save.gold == 40 and Save.camp.camp_hp == 1 and not Save.buy("camp_hp"), "в юрте тратится золото, без золота купить нельзя")
	Save.camp = {}
	Save.gold = 0
	for kind: String in Data.NEWCOMERS:
		check(Loc.TEXT.has("NEW_" + kind), "есть пояснение: " + kind)

## Бот проходит главу целиком: орда, выбор наград, босс. camp: уровень всех улучшений юрты.
func _night(n: int, runs: int, camp: int) -> void:
	var wins := 0
	var met := 0
	var gold := 0.0
	var levels := 0
	var slow := 0
	var duel := 0.0    # сколько секунд длились поединки
	var down := 0.0    # и сколько из них босс лежал
	var bled := 0.0    # какую долю здоровья герой в них потерял
	for i in runs:
		var w := fresh()
		var kit := {}
		for id: String in Data.CAMP:
			kit[id] = mini(camp, Data.CAMP[id][0])
		w.apply_hero(who)
		w.apply_camp(kit)
		w.hero.attack_cd = 0.0
		w.hero.position = World.ARENA.get_center()
		w.hero.stop()
		var state := {"won": false}
		w.chapter_cleared.connect(func() -> void: state.won = true)
		w.leveled.connect(func() -> void:
			_loot(w)
			while w.drafts > 0:
				w.drafts -= 1
				w.take_reward(_pick(w))
			w.running = true)
		w.set_difficulty(level)
		w.rated = level
		w.start_chapter(n)
		if seek:
			w.visited.connect(_call_in.bind(w))
		var sec := 0.0
		var log := ""
		var mark := 60.0
		var most := 0
		var armed := 0.0   # когда собраны все четыре способности
		while not state.won and not w.hero.dead and sec < 900.0:
			_play(w)
			var t0 := Time.get_ticks_usec()
			var had := w.hero.hp if w.boss else 0.0
			w.step(DT)
			bled += maxf(had - w.hero.hp, 0.0) / w.hero.max_hp
			if Time.get_ticks_usec() - t0 > 16000:
				slow += 1
			w.step_fx(DT)
			sec += DT
			most = maxi(most, w.enemies.size())
			if w.boss:
				duel += DT
				down += DT if w.boss.shield <= 0 else 0.0
			if armed == 0.0 and "" not in w.hero.slots:
				armed = sec
			if sec >= mark:
				mark += 60.0
				log += " %d/%d" % [w.level, roundi(100.0 * w.hero.hp / w.hero.max_hp)]
		wins += 1 if state.won else 0
		met += 1 if w.bosses_met > 0 else 0
		gold += w.purse() + (Data.WIN_GOLD[w.chapter] if state.won else 0) * Data.DIFFICULTY[level].gold
		levels += w.level
		check(sec < 900.0, "ночь заканчивается")
		print("  глава %d: %s, %.0f с, уровень %d, врагов %d, толпа до %d, способности к %.0f с, у босса %s; ур/хп по минутам:%s" % [n + 1, "победа" if state.won else "гибель", sec, w.level, w.kills, most, armed, "%d%%" % roundi(100.0 * w.boss.hp / w.boss.max_hp) if w.boss else "-", log])
		w.free()
	if level != "nightmare":
		check(met > 0, "до босса можно дойти")
	print("бот %s, %s, глава %d, юрта %d: побед %d/%d, дошёл до босса %d, уровень %.1f, золота %.0f, долгих кадров %d, поединок %.0f с, босс лежит %.0f%%, ранил на %.0f%%" % [who, level, n + 1, camp, wins, runs, met, levels / float(runs), gold / runs, slow, duel / maxi(met, 1), 100.0 * down / maxf(duel, 0.1), 100.0 * bled / maxi(met, 1)])

## Бот собирает пары, а при полной сумке меняет только обычные предметы.
func _loot(w: World) -> void:
	while w.finds > 0:
		w.finds -= 1
		var pool := w.roll_finds()
		var id := pool[0]
		for other in pool:
			if w.merges(other) or other in w.bag:
				id = other
		var spare := w.bag.find_custom(func(x: String) -> bool: return x in Data.ITEMS)
		if w.fits(id):
			w.take_item(id)
		elif spare >= 0 and randf() < 0.5:
			w.take_item(id, spare)

func _pick(w: World) -> String:
	var best := ""
	var pool := w.roll_draft()
	for id in pool:
		if Data.TALENTS.has(id) and randf() < 0.6:
			return id
		if Data.UPGRADES.has(id) and (best == "" or Data.UPGRADES[id][0] > Data.UPGRADES[best][0]):
			best = id
	return best if best != "" else pool.pick_random()

## Только поединки: набор наград из тренировки против каждого босса.
func _boss_bot(extra := "frost") -> void:
	var only := Array(OS.get_cmdline_user_args())
	var tough := "hard" in only or "nightmare" in only
	for kind: String in Data.BOSSES:
		if only.any(func(a: String) -> bool: return a in Data.BOSSES) and kind not in only:
			continue
		var wins := 0
		var time := 0.0
		var cracks := 0
		var left := 0.0
		var hurt := 0.0
		var down := 0.0
		var runs := 12 if tough else 24
		for n in runs:
			var w := fresh()
			w.hero.attack_cd = 0.0
			w.practice_kit(Data.BOSSES.find(kind))
			w.chapter = Data.BOSSES.find(kind)
			if "" in w.hero.slots:
				w.take_reward(extra)
			for id: String in Data.DIFFICULTY:
				if id in only:
					w.set_difficulty(id)
			w.enter_boss(kind)
			var sec := 0.0
			var was_open := false
			while w.boss and not w.hero.dead and sec < 300.0:
				_play(w)
				var hp := w.hero.hp
				w.step(DT)
				if w.boss:
					hurt += maxf(hp - w.hero.hp, 0.0) / w.hero.max_hp
				w.running = true
				w.step_fx(DT)
				sec += DT
				var open := w.boss != null and w.boss.shield <= 0
				down += DT if open else 0.0
				if open and not was_open:
					cracks += 1
				was_open = open
			if w.boss == null and not w.hero.dead:
				wins += 1
			elif w.boss:
				left += w.boss.hp / w.boss.max_hp
			if sec >= 300.0 and not tough:
				check(false, "бой заканчивается")
			time += sec
			w.free()
		print("бот против %s: побед %d/%d, бой %.0f с, покров снят %.1f раза, лежал %.0f%% боя, при поражении осталось %.0f%%, урон герою %.0f%% здоровья" % [kind, wins, runs, time / runs, cracks / float(runs), 100.0 * down / maxf(time, 0.1), 100.0 * left / maxi(runs - wins, 1), 100.0 * hurt / runs])
		# На высоких сложностях бот слабее живого игрока, там это только замер.
		check(tough or wins > runs / 10 and hurt / runs > 0.3, "босс опасен, но победим: " + kind)

## Бот у торговца берёт всё, на что хватает, а дар кургана принимает всегда.
func _call_in(id: String, w: World) -> void:
	if id == "barrow":
		w.places.accept()
	else:
		for goods: Dictionary in w.places.here.stock:
			if goods.id in Data.ITEMS + Data.RECIPES.keys() and w.fits(goods.id) and w.places.pay(goods.price):
				goods.sold = true
				w.take_item(goods.id)
	w.running = true

func _play(w: World) -> void:
	var h := w.hero
	var e := w.nearest_enemy(h.position, 2000.0)
	if e == null:
		return
	var d := h.position.distance_to(e.position)
	var b := w.boss
	if b:
		var danger := b.act in ["leap", "pound"] and h.position.distance_to(b.spot) < 150.0 or b.act == "sweep" and d < 190.0
		if danger:
			var from: Vector2 = b.spot if b.act in ["leap", "pound"] else b.position
			var out := (from.direction_to(h.position) + h.position.direction_to(w.bounds.get_center()) * 0.4).normalized()
			h.order_move(w.clamp_pos(h.position + out * 150.0, h.radius))
			return
	if randf() < 0.08:
		_cast_some(w, e, d)
	if b:
		for o in w.strikes:
			if h.position.distance_to(o.pos) < o.r + 25.0:
				h.order_move(w.clamp_pos(h.position + o.pos.direction_to(h.position + Vector2(1, 0)) * 140.0, h.radius))
				return
		for o in w.rolls:
			if o.pos.distance_to(h.position) < 230.0 and o.vel.dot(h.position - o.pos) > 0.0:
				h.order_move(w.clamp_pos(h.position + o.vel.normalized().orthogonal() * (140.0 if o.vel.orthogonal().dot(h.position - o.pos) > 0.0 else -140.0), h.radius))
				return
		if b.act in ["breath", "breathing"] and d < 380.0:
			var turn := signf(b.aim.angle_to(h.position - b.position))
			h.order_move(w.clamp_pos(h.position + b.aim.orthogonal() * 160.0 * (turn if turn != 0.0 else 1.0), h.radius))
			return
		if b.act == "appear" and d < 150.0:
			h.order_move(w.clamp_pos(h.position + b.position.direction_to(h.position) * 160.0, h.radius))
			return
		if b.act in ["suck", "sucking"] and d < 260.0:
			h.order_move(w.clamp_pos(h.position + b.position.direction_to(h.position) * 200.0, h.radius))
			return
		if b.act == "gusting":
			h.order_move(w.clamp_pos(h.position - b.aim * 200.0, h.radius))
			return
		if b.act == "rays":
			# Встаёт посередине между ближайшими лучами.
			var a := b.position.angle_to_point(h.position)
			var near: float = b.rays()[0]
			for r: float in b.rays():
				if absf(angle_difference(r, a)) < absf(angle_difference(near, a)):
					near = r
			var side := 1.0 if angle_difference(near, a) >= 0.0 else -1.0
			h.order_move(w.clamp_pos(b.position + Vector2.from_angle(near + side * PI / b.rays().size()) * maxf(d, 140.0), h.radius))
			return
		if b.act in ["volley", "spewing"]:
			h.order_move(w.clamp_pos(h.position + b.position.direction_to(h.position).orthogonal() * 160.0 * (1.0 if fmod(w.time, 4.0) < 2.0 else -1.0), h.radius))
			return
		if b.act in ["rush", "rushing", "lunge", "lunging"]:
			h.order_move(w.clamp_pos(h.position + b.aim.orthogonal() * 160.0, h.radius))
			return
		if b.act == "quake" and d < 240.0:
			h.order_move(w.clamp_pos(h.position + b.position.direction_to(h.position) * 200.0, h.radius))
			return
	for o in w.pools:
		if h.position.distance_to(o.pos) < o.r + 12.0:
			h.order_move(w.clamp_pos(o.pos + o.pos.direction_to(h.position + Vector2(1, 0)) * (o.r + 50.0), h.radius))
			return
	# Уходит от толпы, тянется к золоту и к середине карты.
	var go := Vector2.ZERO
	if w.ascent and b == null:
		for o in w.strikes:
			if h.position.distance_to(o.pos) < o.r + 20.0 and o.t < 0.8:
				go += o.pos.direction_to(h.position + Vector2(1, 0)) * 2.0
		for at: Vector2 in w.ascent.goals():
			if w.ascent.road.task != "fire" or at.distance_to(h.position) > 170.0:
				go += h.position.direction_to(at) * 1.9
		if is_instance_valid(w.ascent.chief):
			go += h.position.direction_to(w.ascent.chief.position) * (0.8 if h.position.distance_to(w.ascent.chief.position) > 300.0 else 0.0)
	# С булавой и когтями бот держится ближе, иначе он никого не достанет.
	var melee := h.weapon in Data.MELEE
	var shy := 95.0 if melee else 190.0
	for o in w.enemies:
		var gap := o.position.distance_to(h.position)
		if gap < shy:
			go += o.position.direction_to(h.position) * (1.0 - gap / shy) * 1.6
	var gold := Vector2.ZERO
	var best := 520.0
	for o in w.drops:
		if o.what == "kazy" and h.hp > h.max_hp * 0.7:
			continue
		var gap: float = o.pos.distance_to(h.position)
		if gap < best:
			best = gap
			gold = h.position.direction_to(o.pos)
	if not w.places.rune.is_empty() and w.places.rune.pos.distance_to(h.position) < 700.0:
		gold = h.position.direction_to(w.places.rune.pos)
	go += gold * 0.7
	if seek and b == null and h.hp > h.max_hp * 0.55 and not w.places.spots.is_empty():
		var spots := w.places.spots.filter(func(s: Dictionary) -> bool: return (s.id != "lair" or w.level > 16) and (s.id != "fire" or h.hp < h.max_hp * 0.8) and s != w.places.here and (s.id != "trader" or not s.has("stock")))
		spots.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.pos.distance_to(h.position) < q.pos.distance_to(h.position))
		if not spots.is_empty() and spots[0].pos.distance_to(h.position) > 45.0:
			go += h.position.direction_to(spots[0].pos) * 1.1
	go += h.position.direction_to(w.bounds.get_center()) * (0.5 if h.position.distance_to(w.bounds.get_center()) > (180.0 if b else 500.0) else 0.0)
	if go.length() > 0.25:
		h.order_move(w.clamp_pos(h.position + (go.normalized() + go.orthogonal().normalized() * 0.35) * 130.0, h.radius))
	elif d > (h.reach() * 0.9 if melee else 280.0):
		h.target = e
	else:
		h.stop()

# --- Настоящие события ввода через главный экран ---

func _send(ev: InputEvent) -> void:
	Input.parse_input_event(ev)
	await get_tree().physics_frame
	await get_tree().process_frame

func _key(k: Key, down := true) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.pressed = down
	await _send(ev)

func _mouse(b: MouseButton, at: Vector2, down: bool) -> void:
	var move := InputEventMouseMotion.new()
	move.position = get_viewport().get_screen_transform() * at
	move.global_position = move.position
	await _send(move)
	var ev := InputEventMouseButton.new()
	ev.button_index = b
	ev.position = move.position
	ev.global_position = move.position
	ev.pressed = down
	await _send(ev)

func _lessons() -> void:
	Sfx.music("battle")
	Sfx.decks[0].stop()
	Sfx.decks[0].finished.emit()
	check(Sfx.decks[0].playing, "доигравшая тема начинается снова")
	Save.trained = false
	var m: Node = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	m.start_run()
	var w: World = m.world
	w.hero.slots.assign(["hook", "wall", "push", ""])
	w.kit = Data.ABILITIES.keys()
	w.level = 12
	w.chapter = -1
	check(m.hud.lesson == 0, "новичок видит первый урок")
	w.hero._process(DT)
	m.hud.step_lesson(DT)
	check(m.hud.lesson == 0, "появление на арене не считается бегом")
	w.hero.gait = 200.0
	m.hud.step_lesson(DT)
	check(m.hud.lesson == 1, "после бега урок про стену")
	w.hero.cast(1, w.hero.position + Vector2(200, 0))
	m.hud.step_lesson(DT)
	check(m.hud.lesson == 2, "после стены урок про крюк")
	w.score_combo("FIREHOOK", w.hero.position, 10)
	check(m.hud.lesson == 3 and Save.trained, "первое комбо завершает обучение")
	m.start_run()
	check(m.hud.lesson == 4, "обученному подсказки не мешают")
	m.free()

func _veil() -> void:
	var w := fresh()
	var b := foe(w, Vector2(500, 330), "brute")
	w.hero.position = Vector2(500, 300)
	check(b.hides_hero(), "громила перед героем становится прозрачным")
	w.hero.position = Vector2(500, 380)
	check(not b.hides_hero(), "герой впереди громилы и так виден")
	w.free()

func _input_flow() -> void:
	_lessons()
	_veil()
	Save.scheme = "mouse"
	Save.shake = false
	var m: Node = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	m.start_run()
	var w: World = m.world
	w.hero.slots.assign(["hook", "wall", "push", ""])
	w.kit = Data.ABILITIES.keys()
	w.level = 12
	var h := w.hero
	w.chapter = -1  # орда не мешает проверке кнопок
	var e := foe(w, Vector2(900, 250), "brute")
	e.stun_t = 99.0
	h.position = Vector2(400, 400)
	h.stop()
	await get_tree().create_timer(0.7).timeout
	await _mouse(MOUSE_BUTTON_RIGHT, e.position - w.cam, true)
	check(h.target == e, "клик по врагу выбирает цель")
	await get_tree().create_timer(0.35).timeout
	check(h.target == null and h.position.x > 430.0, "удержание ведёт героя за курсором")
	await _mouse(MOUSE_BUTTON_RIGHT, e.position - w.cam, false)
	h.stop()
	await _mouse(MOUSE_BUTTON_LEFT, Vector2(400, 500), true)
	check(h.firing and h.aim_point.distance_to(w.cam + Vector2(400, 500)) < 8.0, "левая кнопка стреляет в курсор")
	await _key(KEY_ESCAPE)
	check(m.screen_name == "pause" and not w.running and not m.firing, "Esc ставит паузу и отпускает кнопки")
	await _key(KEY_ESCAPE, false)
	await _key(KEY_ESCAPE)
	check(m.screen_name == "" and w.running, "Esc снимает паузу")
	await _key(KEY_W)
	check(w.walls.size() == 1, "W ставит стену в схеме мыши")
	await _key(KEY_W, false)
	Save.scheme = "wasd"
	var y := h.position.y
	await _key(KEY_W)
	await get_tree().create_timer(0.25).timeout
	check(h.position.y < y - 20.0 and w.walls.size() == 1, "W ведёт вверх в схеме WASD")
	await _key(KEY_W, false)
	for scheme: String in ["mouse", "wasd"]:
		Save.scheme = scheme
		var x := h.position.x
		await _key(KEY_RIGHT)
		await get_tree().create_timer(0.25).timeout
		check(h.position.x > x + 20.0 and m.no_mouse, "стрелка вправо ведёт героя: " + scheme)
		await _key(KEY_RIGHT, false)
	check(w.focus == e and m.auto_aim("hook") == e.position, "без мыши способности целятся в ближайшего врага")
	check(m.auto_aim("wall").distance_to(h.position) < e.position.distance_to(h.position), "стена без мыши встаёт перед врагом")
	m.offers = w.roll_draft()
	m.show_draft()
	check(m.get_viewport().gui_get_focus_owner() is Button, "без мыши награды выбираются стрелками")
	m.resume()
	await _mouse(MOUSE_BUTTON_LEFT, Vector2(400, 500), true)
	await _mouse(MOUSE_BUTTON_LEFT, Vector2(400, 500), false)
	check(not m.no_mouse, "мышь возвращает прицел курсору")
	h.cds[2] = 0.0
	await _key(KEY_E)
	check(h.cds[2] > 0.0, "E бьёт ветром в схеме WASD")
	h.cds[0] = 0.0
	await _mouse(MOUSE_BUTTON_RIGHT, Vector2(600, 300), true)
	await _mouse(MOUSE_BUTTON_RIGHT, Vector2(600, 300), false)
	check(h.cds[0] > 0.0 and not m.moving, "правая кнопка бросает крюк в схеме WASD")
	m.show_pause()
	m.show_settings(m.show_pause)
	m.show_about()
	check("Permission is hereby granted" in m.licenses() and "FreeType" in m.licenses(), "на странице «Об игре» есть лицензии движка")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE, false)
	check(m.screen_name == "settings", "Esc возвращает со страницы «Об игре» в настройки")
	m.show_keys()
	m._wait_key(1)
	await _key(KEY_W)
	check(m.rebinding == 1 and Binds.current()[1] == KEY_Q, "клавишу движения занять нельзя")
	await _key(KEY_SHIFT)
	check(m.rebinding == -1 and Binds.current()[1] == KEY_SHIFT, "новая клавиша назначается")
	m._wait_key(1)
	await _key(KEY_E)
	check(Binds.current()[1] == KEY_E and Binds.current()[2] == KEY_SHIFT, "занятая клавиша меняется местами")
	await _key(KEY_ESCAPE, false)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE, false)
	await _key(KEY_ESCAPE)
	check(m.screen_name == "pause", "Esc возвращает из клавиш через настройки к паузе")
	m.resume()
	h.cds[1] = 0.0
	await _key(KEY_E, false)
	await _key(KEY_E)
	check(h.cds[1] > 0.0, "переназначенная клавиша работает в бою")
	Binds.reset()
	e.dead = true
	w.drafts = 1
	await get_tree().create_timer(0.1).timeout
	check(m.screen_name == "draft", "новый уровень открывает выбор")
	await _key(KEY_1)
	check(m.screen_name == "draft", "случайное нажатие в первый миг не считается")
	await _key(KEY_1, false)
	await get_tree().create_timer(0.35).timeout
	await _key(KEY_1)
	check(w.running and w.drafts == 0 and h.slots[3] != "", "клавиша 1 берёт награду")
	h.slots[3] = "frost"
	var had := h.slots.duplicate()
	m.offers = w.roll_draft()
	m.show_draft()
	await _key(KEY_4)
	m.offers[0] = "rain"
	m.show_draft()
	check(m.rerolls == Data.REROLLS - 1 and m.screen_name == "draft", "клавиша 4 меняет награды")
	var fresh_id: String = m.offers[0]
	await _key(KEY_1, false)
	await _key(KEY_1)
	check(m.screen_name == "slots" and h.slots == had, "для новой способности открывается выбор слота")
	m.pick_slot(0)
	check(m.screen_name == "slots" and h.slots == had, "двойной щелчок не выбирает место за игрока")
	m.guard_until = 0
	await _key(KEY_2)
	check(h.slots[1] == fresh_id and h.slots[0] == had[0] and w.running, "способность заменяет выбранный слот")
	# Перестановка на паузе: два щелчка, раскладка стартовых способностей запоминается.
	h.slots.assign(["hook", "wall", "push", "rain"])
	Save.layout = ["hook", "wall", "push", ""] as Array[String]
	m.show_pause()
	m.screen.find_child("Skill0", true, false).pressed.emit()
	check(m.lifted == 0 and h.slots[0] == "hook", "первый щелчок берёт способность")
	m.screen.find_child("Skill2", true, false).pressed.emit()
	check(h.slots[0] == "push" and h.slots[2] == "hook" and m.screen_name == "pause" and m.lifted == -1, "второй щелчок меняет способности местами")
	check(Save.layout[0] == "push" and Save.layout[2] == "hook", "новое место запоминается")
	m.offers = ["hook_many", "power", "rain_dmg"] as Array[String]
	m.show_draft()
	m.screen.find_child("Skill3", true, false).pressed.emit()
	m.screen.find_child("Skill1", true, false).pressed.emit()
	check(h.slots[1] == "rain" and m.screen_name == "draft", "менять местами можно и при выборе награды")
	m.pick("hook_many")
	check(w.skill_level("hook") == 2 and w.running, "улучшение берётся без выбора слота")
	h.damage(9999.0)
	await get_tree().create_timer(0.2).timeout
	check(m.screen_name == "end", "после гибели открывается итог")
	Save.cleared = 0
	m.show_menu()
	m.show_chapters()
	m._enter(1)
	check(m.screen_name == "chapters", "закрытая глава не запускается")
	m._enter(0)
	check(m.world != null and m.world.chapter == 0, "первая глава запускается")
	m.world.gold = 80.0
	m.world.chapter_cleared.emit()
	check(Save.cleared == 1 and m.banked == 20 + Data.WIN_GOLD[0] and Save.gold >= m.banked and m.screen_name == "end", "победа открывает главу и приносит золото")
	m._stay()
	check(m.world.running and m.world.endless and m.screen_name == "", "бесконечная ночь продолжает забег")
	m.start_run()
	check(m.world.hero.slots == Save.layout and Save.layout[0] == "push", "следующий забег начинается с привычной раскладки")
	Save.layout = Save.LAYOUT.duplicate()
	m.start_forever()
	check(m.world.forever and m.world.running, "бесконечный режим запускается из меню")
	m.world.t = 321.0
	m.world.hero_died.emit()
	check(Save.best_times.get("normal") == 321 and Save.cleared == 1 and m.screen_name == "end", "бесконечная ночь пишет рекорд и не открывает главы")
	m.start_forever()
	m.world.t = 400.0
	m.world.gold = 80.0
	var purse := Save.gold
	m.show_pause()
	m.screen.find_child("TO_MENU", true, false).pressed.emit()
	check(m.world == null and m.screen_name == "menu" and Save.gold == purse + 20 and Save.best_times.normal == 400, "выход через паузу сохраняет золото и рекорд")
	m.start_run(0)
	m.world.gold = 80.0
	purse = Save.gold
	m.world.chapter_cleared.emit()
	purse = Save.gold - purse
	m.give_up()
	check(purse >= 20 + Data.WIN_GOLD[0] and m.banked == 0, "закрытое окно после победы второй раз не платит")
	Save.feats.erase("FORGE")
	m.start_practice()
	m.world.forged.emit("eye")
	check("FORGE" not in Save.feats, "тренировка подвигов не раздаёт")
	# Сундук: пара соединяется, при полной сумке выбирается место, от предмета можно отказаться.
	m.start_run(0)
	w = m.world
	w.bag.assign(["mirror", "flint", "string", "cloak"])
	w.hero.hp = 40.0
	w.finds = 3
	m.offers = ["hourglass", "bowl", "fang"] as Array[String]
	m.guard_until = 0
	w.running = false
	m.show_find()
	m.screen.find_child("Item0", true, false).mouse_entered.emit()
	m.pick_item("hourglass")
	check(w.bag == (["eye", "flint", "string", "cloak"] as Array[String]) and w.finds == 2 and w.running, "пара предметов соединяется на том же месте")
	w.running = false
	m.show_find()
	m.pick_item("bowl")
	check(m.screen_name == "bag" and w.finds == 2, "полная сумка просит выбрать место")
	m._put_item(0)
	check(m.screen_name == "bag" and w.finds == 2, "двойной щелчок не выкидывает предмет")
	m.guard_until = 0
	await _key(KEY_2, false)
	await _key(KEY_2)
	check(w.bag[1] == "bowl" and w.finds == 1, "предмет заменяет выбранный")
	w.hero.hp = 40.0
	m.guard_until = 0
	w.running = false
	m.show_find()
	m.skip_item()
	check(w.finds == 0 and w.hero.hp >= 40.0 + Data.SKIP_HEAL - 1.0 and w.running, "отказ от предмета лечит")
	# Персонажи: без золота не купить, купленный выбирается и помнит свою раскладку.
	Save.gold = 350
	m.show_menu()
	m.show_heroes()
	m.screen.find_child("batyr", true, false).pressed.emit()
	check(Save.hero == "mergen" and Save.gold == 350, "на дорогого персонажа не хватает золота")
	m.screen.find_child("aisulu", true, false).pressed.emit()
	check(Save.hero == "aisulu" and Save.gold == 50 and "aisulu" in Save.heroes, "персонаж покупается и сразу выбран")
	m.screen.find_child("mergen", true, false).pressed.emit()
	m.screen.find_child("aisulu", true, false).pressed.emit()
	check(Save.hero == "aisulu" and Save.gold == 50, "купленный персонаж второй раз не оплачивается")
	m.start_run(0)
	check(m.world.hero.skin == Hero.SKINS.aisulu and m.world.hero.slots[0] == "rain" and m.world.mods.arrows == 1, "забег идёт за выбранного персонажа")
	m.swap_skills(0, 1)
	m.start_run(0)
	check(m.world.hero.slots[1] == "rain" and Save.layouts.mergen == Save.LAYOUT, "раскладка у каждого персонажа своя")
	m.start_practice()
	check(m.world.bag.size() >= 1 and m.screen_name == "draft", "тренировка идёт за выбранного персонажа")
	Save.hero = "mergen"
	Save.heroes = ["mergen"] as Array[String]
	Save.layouts = {}
	m.show_camp()
	check(m.screen_name == "camp" and m.world == null, "юрта открывается")
	Save.cleared = 0
	Save.gold = 0
	Save.scheme = "mouse"
	await _story_flow(m)
	await _cards_fit(m)
	m.free()

## Сцены показываются один раз, листаются и пропускаются; сложность меняется и не даёт лишнего.
func _story_flow(m: Node) -> void:
	Save.seen.clear()
	Save.done = {}
	Save.cleared = 0
	Save.difficulty = "normal"
	m.show_menu()
	m.show_chapters()
	m._enter(0)
	check(m.screen_name == "story" and m.world == null, "перед первой главой идёт сцена")
	m.guard_until = 0
	await _key(KEY_SPACE)
	check(m.story.page == 0 and m.story.text.visible_characters == -1, "первое нажатие дописывает строку")
	await _key(KEY_SPACE, false)
	await _key(KEY_ENTER)
	check(m.story.page == 1, "второе открывает следующую страницу")
	await _key(KEY_ESCAPE)
	check(m.world != null and m.world.running and "in_0" in Save.seen, "сцену можно пропустить, глава начинается")
	m.world.chapter_cleared.emit()
	check(m.screen_name == "story" and m.story.id == "out_0" and Save.cleared == 1, "после победы идёт концовка")
	while m.screen_name == "story":
		m.story.next()
	check(m.screen_name == "end" and Save.done.get(0) == "normal", "после концовки открывается итог")
	m.show_menu()
	m._enter(0)
	check(m.world != null and m.screen_name == "", "второй раз сцена не показывается")
	# Сложность посреди забега: золото считается по самой лёгкой.
	m.show_pause()
	m.screen.find_child("Diff", true, false).pressed.emit()
	check(m.world.difficulty == "hard" and m.world.rated == "normal", "сложность меняется на паузе")
	m.world.set_difficulty("easy")
	m.world.set_difficulty("hard")
	m.world.gold = 400.0
	check(m.world.rated == "easy" and m.world.purse() == 80, "золото идёт по самой лёгкой сложности забега")
	for i in 2:
		m.world.hero_died.emit()
		if i == 0:
			check(m.screen.find_child("*", true, false) != null and m.losses == 1, "поражение запоминается")
			m.start_run()
	Save.difficulty = "normal"
	m.losses = 1
	m.start_run()
	m.world.hero_died.emit()
	var easier: Array = m.screen.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == tr("EASIER"))
	check(easier.size() == 1, "после двух поражений предлагают сложность легче")
	easier[0].pressed.emit()
	check(Save.difficulty == "easy" and m.world.difficulty == "easy" and m.world.running, "кнопка включает её и начинает главу заново")
	check(not Data.difficulties(3).has("nightmare") and Data.difficulties(9).has("nightmare"), "кошмар открывается после истории")
	m.show_menu()
	check(not Backdrop.dawn(), "до финала в меню ночь")
	# Финал: победа в девятой главе открывает «Кошмар» и рассвет в меню.
	Save.cleared = 8
	Save.difficulty = "easy"
	Save.seen.append("in_8")
	m._enter(8)
	check(m.world != null and Sfx.song == "abyss", "в третьем акте своя музыка")
	m.world.chapter_cleared.emit()
	check(m.screen_name == "story" and m.story.id == "out_8", "после Кемпир идёт финальная сцена")
	while m.screen_name == "story":
		m.story.next()
	check(m.screen_name == "end" and Save.cleared == 9 and Backdrop.dawn() and "nightmare" in Data.difficulties(Save.cleared), "после финала наступает рассвет")
	check(m.screen.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != tr("NEXT_CHAPTER")), "следующей главы не предлагают")
	m.show_menu()
	m.show_chapters()
	check(m.page == 2 and m.screen.find_child("Diff_nightmare", true, false) != null, "на карте открыт третий акт и «Кошмар»")
	Save.cleared = 1
	Save.done = {}
	m.show_menu()
	m.show_night()
	m.screen.find_child("Diff_hard", true, false).pressed.emit()
	check(Save.difficulty == "hard" and m.screen_name == "night", "сложность выбирается перед бесконечной ночью")
	# Сохранение до 0.10: одна сложность и один рекорд.
	var old := ConfigFile.new()
	old.set_value("run", "best_time", 150)
	Save.best = 62650
	Save.cleared = 3
	Save._load_progress(old)
	check(Save.difficulty == "normal" and Save.best_times == {"normal": 150} and Save.done == {0: "normal", 1: "normal", 2: "normal"} and Save.seen.is_empty(), "старое сохранение переходит на обычную сложность")
	Save.best = 0
	Save.cleared = 0
	Save.done = {}
	Save.best_times = {}
	Save._load_progress(ConfigFile.new())
	check(Save.difficulty == "easy", "новому игроку предлагается лёгкая")
	for id: String in Story.SCENES:
		for p: Array in Story.SCENES[id]:
			check(Story.TEX.has(p[0]) and Loc.TEXT.has(p[1]), "сцена %s: есть кадр и текст %s" % [id, p[1]])
	Save.seen.assign(Story.SCENES.keys())
	Save.difficulty = "normal"

## Текст карточек не вылезает за рамку, а экран помещается целиком, на обоих языках.
func _cards_fit(m: Node) -> void:
	var was := Save.lang
	Save.cleared = 3
	Save.done = {0: "nightmare", 1: "normal", 2: "hard"}
	for lang: String in ["ru", "en"]:
		TranslationServer.set_locale(lang)
		m.show_menu()
		m.show_chapters()
		await _fits(m, "главы, " + lang)
		m.show_heroes()
		await _fits(m, "герои, " + lang)
		m.show_night()
		await _fits(m, "бесконечная ночь, " + lang)
		m.start_run(0)
		var w: World = m.world
		m.show_pause()
		await _fits(m, "пауза, " + lang)
		w.hero.slots.assign(["hook", "wall", "", ""])
		w.level = 7
		var all: Array = Data.ABILITIES.keys().filter(func(a: String) -> bool: return a not in w.hero.slots) + Data.UPGRADES.keys() + Data.TALENTS.keys().filter(func(a: String) -> bool: return Data.TALENTS[a][0] in w.hero.slots)
		for at in range(0, all.size(), 3):
			m.offers.assign(all.slice(at, at + 3))
			m.show_draft()
			await _fits(m, "награды %s, %s" % [m.offers, lang])
		w.levels = {"hook": 4}
		m.offers.assign(["hook_hot", "hook_many", "hook_dmg"])
		m.show_draft()
		await _fits(m, "супер-способность, " + lang)
		for bag: Array in [[], ["string", "cloak", "fang", "staff"]]:
			w.bag.assign(bag)
			for at in range(0, Data.ITEMS.size() + Data.TROPHIES.size(), 3):
				m.offers.assign((Data.ITEMS + Data.TROPHIES).slice(at, at + 3))
				m.show_find()
				await _fits(m, "сундук %s, %s" % [m.offers, lang])
		m.pending = "shard"
		m.show_bag()
		await _fits(m, "замена предмета, " + lang)
	Save.cleared = 0
	Save.done = {}
	TranslationServer.set_locale(was)

func _fits(m: Node, what: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var bad := ""
	for b: Button in m.screen.find_children("*", "Button", true, false):
		if b.get_child_count() > 0 and b.get_child(0) is VBoxContainer:
			var v: Control = b.get_child(0)
			if v.position.y + v.get_combined_minimum_size().y > b.size.y - 14.0:
				bad += " текст ниже рамки: %s" % v.get_child(0).text
		if Data.HEROES.has(String(b.name)) and b.get_child(0).position.y + b.get_child(0).get_combined_minimum_size().y > 184.0:
			bad += " текст налез на значки: %s" % b.name
		if b.global_position.y < 0.0 or b.global_position.y + b.size.y > 720.0:
			bad += " кнопка за краем экрана: %s" % (b.text if b.text != "" else str(b.name))
	if bad != "" or what.begins_with("главы") or what.begins_with("пауза"):
		check(bad == "", "всё помещается: " + what + bad)

## Одна и та же сцена: способность бьёт по восьми врагам. Возвращает урон и отпечаток исхода.
func _trial(skill: String, takes: Array, crowd := false) -> Array:
	seed(11)
	var w := fresh()
	w.hero.position = Vector2(1000, 800)
	w.hero.stop()
	w.hero.hp = 100.0
	w.hero.slots.assign([skill, "", "", ""])
	for id: String in takes:
		w.take_reward(id)
	for i in 24 if crowd else 8:
		var at := Vector2(110 + (i % 4) * 55, -60 + i / 4 * 120)
		if crowd:
			at = Vector2.from_angle(i * TAU / 12.0) * (110.0 if i < 12 else 200.0)
		var e := foe(w, Vector2(1000, 800) + at)
		e.max_hp = 5000.0
		e.hp = 5000.0
		e.stun_t = 99.0
	var prey := w.enemies[1]
	w.hero.cast(0, prey.position)
	var cd := w.hero.cds[0]
	run(w, 3.5)
	# Метка видна только на раненом позже враге.
	for e in w.enemies:
		w.hit(e, 100.0)
	var print := "%.1f %.2f %.1f" % [w.hero.hp, cd, prey.hp]
	prey.dead = true
	w.step(DT)
	run(w, 3.0)
	var harm := 0.0
	print += " %.1f" % w.hero.hp
	for e in w.enemies:
		harm += 4900.0 - e.hp
		print += " %.1f %s" % [e.hp, e.position.round()]
	w.free()
	return [harm, print]

func _talent_rules() -> void:
	for skill: String in Data.ABILITIES:
		var base := _trial(skill, [])
		var mine := Data.TALENTS.keys().filter(func(t: String) -> bool: return Data.TALENTS[t][0] == skill)
		var bag := []
		for id: String in mine:
			for i in int(Data.TALENTS[id][1]):
				bag.append(id)
			if id not in ["hook_many", "frost_stun", "idol_time", "ward_power", "call_time", "trap_more"]:
				check(_trial(skill, [id])[1] != base[1], "улучшение работает: " + id)
			if not Loc.TEXT.has(id) or not Loc.TEXT.has(id + "_d"):
				check(false, "нет текста: " + id)
		check(bag.size() >= Data.SKILL_MAX - 1 and Loc.TEXT.has("S_" + skill) and Loc.TEXT.has("S_" + skill + "_d"), "до супер-версии хватает улучшений: " + skill)
		var top := _trial(skill, bag.slice(0, Data.SKILL_MAX - 1))
		base = _trial(skill, [], true)
		top = _trial(skill, bag.slice(0, Data.SKILL_MAX - 1), true)
		check(top[0] > base[0] * 1.4, "супер-версия намного сильнее: %s (%d против %d)" % [skill, top[0], base[0]])

	var f := fresh()
	f.take_reward("frost")
	f.take_reward("frost_stun")
	var cold := f.spawn("raider", Vector2(450, 330))
	f.hero.cast(3, cold.position)
	check(cold.stun_t >= 1.3, "крепкий лёд останавливает врага")
	f.take_reward("hook_many")
	f.take_reward("hook_many")
	f.hero.cast(0, cold.position)
	check(f.hooks.size() == 3, "связка арканов бросает три крюка")
	f.take_reward("idol", 0)
	f.take_reward("idol_time")
	f.hero.cast(0, Vector2(500, 330))
	run(f, 11.0)
	check(f.fields.idols.size() == 1, "вечная стража стоит дольше девяти секунд")
	f.free()

	# Все улучшения разобраны: выбор всё равно полный и без повторов.
	var w := fresh()
	w.take_reward("frost")
	for id: String in Data.TALENTS:
		w.talents[id] = Data.TALENTS[id][1]
	for id: String in w.hero.slots:
		w.levels[id] = Data.SKILL_MAX
	for id: String in Data.UPGRADES:
		if Data.UPGRADES[id][1] < 99:
			w.owned[id] = Data.UPGRADES[id][1]
	var full := true
	for i in 200:
		var d := w.roll_draft()
		if d.size() != 3 or d[0] == d[1] or d[1] == d[2] or d[0] == d[2]:
			full = false
		for id in d:
			if Data.TALENTS.has(id):
				full = false
	check(full, "когда всё собрано, выбор всё равно из трёх карточек")
	w.free()

	# До четвёртого уровня способность растёт свободно, супер-версию открывает её предмет любого уровня.
	var offered := func(x: World) -> bool:
		for i in 200:
			if x._roll_talent([]).begins_with("hook"):
				return true
		return false
	w = fresh()
	w.hero.slots.assign(["hook", "", "", ""])
	w.take_reward("hook_dmg")
	w.take_reward("hook_dmg")
	check(offered.call(w) and not w.lacks_key("hook"), "четвёртый уровень берётся без предмета")
	w.take_reward("hook_many")
	check(w.skill_level("hook") == 4 and w.lacks_key("hook") and not offered.call(w), "без предмета супер-версии нет")
	w.take_item("bone")
	check(w.lacks_key("hook"), "чужой предмет супер-версию не открывает")
	w.take_item("string")
	check(w.bag == (["tengri"] as Array[String]) and not w.lacks_key("hook") and offered.call(w), "легендарный предмет открывает её за свою половину")
	w.bag.assign(["string"])
	w.ranks = {}
	check(not w.lacks_key("hook") and offered.call(w), "хватает предмета первого уровня")
	w.take_item("string")
	w.take_item("string")
	check(w.bag == (["string"] as Array[String]) and w.rank("string") == 3, "одинаковые предметы складываются в уровень")
	w.take_item("bone")
	check(w.rank("string") == 3 and w.rank("bone") == 3, "легендарный предмет сохраняет уровень")
	w.free()
	w = fresh()
	w.owned = {"power": 3}
	var again := false
	for i in 400:
		again = again or w._roll_upgrade([]) == "power"
	w.owned = {"power": 4}
	var over := false
	for i in 400:
		over = over or w._roll_upgrade([]) == "power"
	check(again and not over, "бонусы растут без предметов до своего предела")
	w.free()

	# Всё, что ускоряет перезарядку, вместе: кастовать без остановки нельзя.
	w = fresh()
	w.apply_hero("baksy")
	w.bag.assign(["eye", "wolf"])
	w.ranks = {"eye": 3, "wolf": 3}
	w.hero.slots.assign(["hook", "wall", "push", "chain"])
	for i in 6:
		for id: String in ["haste", "echo", "catalyst"]:
			if i < int(Data.UPGRADES[id][1]):
				w.take_reward(id)
	var count := 0
	for i in 60 * 60:
		w.score_combo("IMPACT", w.hero.position, 0)
		for k in 3:
			count += 1 if w.hero.cast(k, Vector2(900, 330)) else 0
		w.step(DT)
		w.step_fx(DT)
	print("  предел перезарядки: %d применений трёх способностей за минуту" % count)
	check(count < 100, "без остановки кастовать нельзя, даже собрав все ускорения")
	w.free()

	# Прокачка живёт, пока способность лежит в стороне.
	w = fresh()
	w.take_reward("hook_dmg")
	w.take_reward("chain", 0)
	w.take_reward("hook", 1)
	check(w.skill_level("hook") == 2 and w.skill_level("chain") == 1, "прокачка сохраняется, если способность вернуть")
	w.hero.cds[1] = 3.0
	w.hero.swap_slots(1, 2)
	check(w.hero.slots[2] == "hook" and w.hero.slots[1] == "push" and w.hero.cds[2] == 3.0 and w.hero.cds[1] == 0.0, "способности меняются местами вместе с перезарядкой")
	w.free()

func _forever_rules() -> void:
	var w := fresh()
	w.leveled.connect(func() -> void:
		w.drafts = 0
		w.finds = 0
		w.running = true)
	w.start_forever()
	check(w.reached == 3, "без второго акта бесконечная ночь знает трёх боссов")
	w.reached = 4
	w.hero.max_hp = 1e9
	w.hero.hp = 1e9
	for n in 5:
		while w.boss == null and w.t < Data.FOREVER_STEP * 6.0:
			w.step(DT)
			w.step_fx(DT)
			# Толпа не нужна: проверяем расписание.
			if w.enemies.size() > 25 and w.boss == null:
				for e in w.enemies:
					e.fled = true
					e.dead = true
		check(w.boss != null and w.boss.kind == Data.BOSSES[n % w.reached] and absf(w.t - Data.FOREVER_STEP * (n + 1)) < 1.0, "бесконечная ночь: босс %d приходит вовремя, здоровья %d" % [n + 1, w.boss.max_hp])
		w.boss.dead = true
		w.step(DT)
		check(w.running and w.boss == null and w.chapter == (n + 1) % w.reached, "после босса ночь идёт дальше, земля меняется")
	w.t = 1200.0
	check(w.hp_scale() > 100.0 and w.bite() > 10.0, "к двадцатой минуте орда становится непосильной")
	w.free()

## Бот в бесконечном режиме: сколько продержится.
func _forever_bot(runs: int, camp: int) -> void:
	var line := ""
	var total := 0.0
	for i in runs:
		var w := fresh()
		var kit := {}
		for id: String in Data.CAMP:
			kit[id] = mini(camp, Data.CAMP[id][0])
		w.apply_hero(who)
		w.apply_camp(kit)
		w.hero.attack_cd = 0.0
		w.hero.position = World.ARENA.get_center()
		w.hero.stop()
		w.leveled.connect(func() -> void:
			_loot(w)
			while w.drafts > 0:
				w.drafts -= 1
				w.take_reward(_pick(w))
			w.running = true)
		w.start_forever()
		var sec := 0.0
		while not w.hero.dead and sec < 1500.0:
			_play(w)
			w.step(DT)
			w.step_fx(DT)
			sec += DT
		var tops := 0
		for id: String in Data.ABILITIES:
			tops += 1 if w.is_super(id) else 0
		line += " %s(ур %d, боссов %d, супер %d, %s, хп %d, резонанс %s, пульс %s)" % [Hud.clock(w.t), w.level, w.bosses_met, tops, w.hero.slots, w.hero.max_hp, w.owned.get("resonance", 0), w.owned.get("catalyst", 0)] + str(w.bag) + " золота %d" % Data.purse(w.gold)
		total += w.t
		check(w.t > 100.0, "бесконечная ночь не убивает сразу")
		w.free()
	print("бот %s, бесконечная ночь, юрта %d: в среднем %s;%s" % [who, camp, Hud.clock(total / runs), line])

func _cast_some(w: World, e: Enemy, d: float) -> void:
	var h := w.hero
	var dir := h.position.direction_to(e.position)
	for i in 4:
		match h.slots[i]:
			"ward":
				if d < 120.0:
					h.cast(i, e.position)
			"sand":
				if d < 150.0:
					h.cast(i, e.position)
			"call":
				if d < 380.0:
					h.cast(i, e.position)
			"push", "drum":
				if d < 170.0:
					h.cast(i, e.position)
			"wall":
				if w.walls.is_empty() and d > 100.0 and d < 400.0:
					h.cast(i, h.position.lerp(e.position, 0.5))
			"hook":
				if d > 190.0:
					h.cast(i, e.position)
			"idol":
				if d < 200.0:
					h.cast(i, e.position + dir * 90.0)
			"dash":
				if d < 110.0:
					h.cast(i, h.position + (h.position.direction_to(w.bounds.get_center()) - dir) * 100.0)
			"swap":
				if d > 150.0:
					h.cast(i, e.position)
			_:
				h.cast(i, e.position)

# --- Новые способности и награды ---

func _ability_rules() -> void:
	var w := fresh()
	var e := foe(w, Vector2(480, 380))
	var b := foe(w, Vector2(520, 290))
	w.walls.append({"a": Vector2(500, 200), "b": Vector2(500, 450), "t": 5.0})
	w.take_reward("tornado")
	w.hero.cast(3, Vector2(700, 330))
	run(w, 1.2)
	check("FIRESTORM" in seen and e.burn_t > 0.0 and e.position.x > 500.0, "вихрь тащит врагов и загорается от стены")
	run(w, 1.8)
	check(w.fields.tornadoes.is_empty(), "вихрь распадается")
	w.free()

	w = fresh()
	e = foe(w, Vector2(400, 330))
	b = foe(w, Vector2(460, 330))
	e.stun_t = 0.0
	e.burn_t = 4.0
	w.take_reward("drum")
	w.hero.cast(3, e.position)
	check("DETONATE" in seen and e.stun_t >= 1.0 and e.burn_t == 0.0 and b.max_hp - b.hp > 30.0, "бубен оглушает и взрывает горящих")
	w.free()

	w = fresh()
	e = foe(w, Vector2(600, 330), "brute")
	w.take_reward("rain")
	w.hero.cast(3, e.position)
	run(w, 0.3)
	check(e.hp == e.max_hp, "дождь стрел падает с задержкой")
	w.walls.append({"a": Vector2(560, 300), "b": Vector2(560, 360), "t": 5.0})
	run(w, 1.0)
	check(e.hp < e.max_hp and "FIRERAIN" in seen and e.burn_t > 0.0, "дождь у стены становится огненным")
	w.free()

	w = fresh()
	e = foe(w, Vector2(400, 330))
	w.take_reward("idol")
	w.hero.cast(3, Vector2(520, 330))
	w.add_shot(Vector2(700, 330), Vector2(-400, 0), 10.0, false)
	w.hero.cast(2, e.position)
	run(w, 0.6)
	check("BORDER" in seen and e.position.x < 520.0, "враг разбивается о балбал")
	check(w.hero.hp == w.hero.max_hp and w.shots.is_empty(), "балбал ловит стрелы")
	w.free()

	w = fresh()
	e = foe(w, Vector2(600, 330))
	b = foe(w, Vector2(650, 330))
	w.take_reward("swap")
	w.hero.cast(3, Vector2(590, 330))
	check(w.hero.position == Vector2(600, 330) and e.position == Vector2(300, 330) and b.thrown(), "подмена меняет местами и отбрасывает соседей")
	w.free()

	w = fresh()
	e = foe(w, Vector2(500, 330))
	b = foe(w, Vector2(560, 330))
	var far := foe(w, Vector2(760, 330))
	w.take_reward("mark")
	w.hero.cast(3, e.position)
	w.chill(e)
	e.hp = 5.0
	w.hit(e, 10.0)
	run(w, 0.1)
	check("HUNT" in seen and b.hp < b.max_hp and b.chill_t > 0.0 and maxf(b.mark_t, far.mark_t) > 0.0, "метка взрывается, делится льдом и прыгает")
	w.free()

## Комбо без огня: лёд, молния, ветер, камень.
func _new_combos() -> void:
	# Ледяной вихрь у огня не должен взрывать врагов каждый кадр.
	for items: Array in [[], ["storm"]]:
		var q := fresh()
		q.bag.assign(items)
		for i in 10:
			var e := foe(q, Vector2(600, 330) + Vector2.from_angle(i) * 40.0)
			e.max_hp = 1e6
			e.hp = 1e6
			e.burn_t = 4.0
		q.fields.add_tornado(Vector2(560, 330), Vector2.RIGHT, 7.0)
		q.fields.tornadoes[0].ice = true
		q.add_wall(Vector2(600, 250), Vector2(600, 410))
		run(q, 2.0)
		var harm := 0.0
		for e in q.enemies:
			harm += 1e6 - e.hp
		check(harm < (24000.0 if items else 12000.0), "лёд и огонь вместе не дают бесконечных взрывов: урон %d по десяти" % harm)
		check(q.texts.filter(func(o: Dictionary) -> bool: return o.has("id")).size() <= 3, "надписей комбо не больше трёх")
		q.free()
	var scene := func(ids: Array) -> World:
		var w := fresh()
		w.hero.slots.assign(ids + ["", ""])
		for at: Vector2 in [Vector2(430, 330), Vector2(480, 300), Vector2(520, 380)]:
			var e := foe(w, at)
			e.max_hp = 900.0
			e.hp = 900.0
		return w
	for t: Array in [["ICESTORM", "frost", "tornado"], ["HAIL", "frost", "rain"], ["ICEDASH", "frost", "dash"], ["SHARDS", "frost", "drum"], ["THUNDER", "tornado", "chain"], ["ROD", "idol", "chain"], ["RESOUND", "idol", "drum"], ["GUST", "tornado", "push"], ["VOLLEY", "mark", "rain"], ["STORMHUNT", "mark", "chain"]]:
		var w: World = scene.call([t[1], t[2]])
		w.hero.cast(0, Vector2(430, 330))
		run(w, 0.25)
		w.hero.cast(1, Vector2(470, 330))
		run(w, 1.2)
		check(t[0] in seen, "комбо без огня: %s (%s + %s)" % [t[0], t[1], t[2]])
		w.free()
	var w: World = scene.call(["push", "swap"])
	w.fields.add_patch(Vector2(620, 330), 90.0)
	w.hero.cast(0, Vector2(600, 330))
	run(w, 0.6)
	check("ICEHOOK" in seen, "враг, пролетевший через наледь, замерзает")
	w.free()
	for id: String in Data.HEROES:
		var pool: Array = Data.HEROES[id].pool
		var found := {}
		for a: String in pool:
			for c in Data.combos_of(a, pool):
				found[c] = true
		check(found.size() >= 5, "у персонажа %s комбо: %d" % [id, found.size()])
	for id: String in Data.PAIRS:
		if not Loc.TEXT.has("C_" + id):
			check(false, "нет названия комбо: " + id)
	for id: String in Data.FILLERS:
		var f := fresh()
		f.hero.hp = 50.0
		var was := str(f.mods, f.hero.max_hp, f.hero.hp)
		f.take_reward(id)
		check(str(f.mods, f.hero.max_hp, f.hero.hp) != was and Loc.TEXT.has(id + "_d"), "малая награда работает: " + id)
		f.free()

## Враг погибает посреди рывка, затем рывок задевает огонь.
func _dash_kill() -> void:
	var w := fresh()
	foe(w, Vector2(340, 330)).hp = 1.0
	foe(w, Vector2(900, 330))
	w.walls.append({"a": Vector2(500, 250), "b": Vector2(500, 410), "t": 5.0})
	w.take_reward("dash")
	w.hero.cast(3, Vector2(700, 330))
	run(w, 0.3)
	check(w.enemies.size() == 1 and "FIREDASH" in seen, "рывок сквозь огонь после убийства не ломается")
	w.free()

func _new_foes() -> void:
	# Змея плюёт под ноги: метка, потом лужа. Стоять нельзя, уйти можно.
	var a := fresh()
	var viper := foe(a, Vector2(550, 330), "viper")
	viper.stun_t = 0.0
	viper.rest = 0.0
	run(a, 0.8)
	check(a.strikes.size() == 1 and a.hero.hp == a.hero.max_hp, "плевок змеи виден заранее")
	run(a, 0.8)
	check(a.pools.size() == 1 and a.hero.hp < a.hero.max_hp, "на месте плевка остаётся яд")
	a.free()
	a = fresh()
	var ghost := foe(a, Vector2(600, 330), "mirage")
	ghost.stun_t = 0.0
	ghost.blink = 0.05
	run(a, 0.2)
	var full := ghost.hp
	a.hit(ghost, 10.0)
	check(ghost.gone and ghost.hp == full, "морок исчезает, и его не ранить")
	run(a, 0.7)
	check(not ghost.gone and ghost.position.distance_to(a.hero.position) < 120.0 and a.hero.hp == a.hero.max_hp, "морок возникает рядом, но бьёт не сразу")
	a.free()
	# Железный воин: оружие скользит по броне, пока его не поджечь или не заморозить.
	a = fresh()
	var iron := foe(a, Vector2(560, 330), "ironclad")
	iron.stun_t = 0.0
	iron.rest = 9.0
	iron.speed = 0.0
	check(is_equal_approx(a.plate(iron), Enemy.PLATE), "броня держит удары оружия")
	var was := iron.hp
	a.hit(iron, 10.0)
	check(is_equal_approx(was - iron.hp, 10.0), "способности бьют сквозь броню")
	a.chill(iron)
	check(a.plate(iron) == 1.0, "лёд открывает железного воина")
	a.free()
	# Шайтан: огонь взрывает его среди своих, герой при этом цел.
	var w := fresh()
	var imp := foe(w, Vector2(600, 330), "imp")
	var near := foe(w, Vector2(650, 330))
	near.hp = 200.0
	w.hero.position = Vector2(560, 330)
	w.hero.stop()
	var hp := w.hero.hp
	w.ignite(imp)
	run(w, 0.1)
	check("POWDER" in seen and near.hp < 200.0 and near.burn_t > 0.0, "подожжённый шайтан взрывает и поджигает соседей")
	check(w.hero.hp == hp and w.enemies.size() == 1, "взрыв от способности не ранит героя")
	w.free()
	# Горящая стрела убивает шайтана сразу, порох всё равно взрывается и поджигает второго.
	w = fresh()
	seen.clear()
	foe(w, Vector2(600, 330), "imp")
	foe(w, Vector2(660, 330), "imp")
	near = foe(w, Vector2(730, 330))
	near.hp = 200.0
	w.add_shot(Vector2(540, 330), Vector2(760, 0), 90.0, true)
	w.shots[0].fire = true
	run(w, 0.3)
	check("POWDER" in seen and w.enemies.size() == 1 and near.burn_t > 0.0, "взрывы шайтанов идут цепочкой")
	check("FIREHOOK" not in seen, "взрыв не засчитывает лишнее комбо")
	w.free()
	# Сам по себе он опасен для героя.
	w = fresh()
	foe(w, Vector2(350, 330), "imp").stun_t = 0.0
	hp = w.hero.hp
	run(w, 2.0)
	check(w.hero.hp < hp, "добежавший шайтан ранит героя")
	w.free()
	# Щитоносец: стрелы в щит почти без урона, крюк выбивает щит.
	w = fresh()
	var g := foe(w, Vector2(600, 330), "guard")
	g.facing = Vector2.LEFT
	g.stun_t = 0.0
	g.speed = 0.0
	hp = g.hp
	w.add_shot(Vector2(500, 330), Vector2(760, 0), 20.0, true)
	run(w, 0.2)
	check(is_equal_approx(hp - g.hp, 2.0), "щит держит стрелу")
	w.add_shot(Vector2(700, 330), Vector2(-760, 0), 20.0, true)
	run(w, 0.2)
	check(hp - g.hp > 20.0, "стрела в спину проходит")
	w.hero.cast(0, g.position)
	run(w, 0.6)
	check(g.bare, "крюк выбивает щит")
	w.free()
	# Шаман лечит раненых рядом.
	w = fresh()
	var s := foe(w, Vector2(800, 330), "shaman")
	var hurt := foe(w, Vector2(860, 330), "brute")
	hurt.hp = 50.0
	hurt.stun_t = 9.0
	s.stun_t = 0.0
	run(w, 2.6)
	check(hurt.hp >= 70.0, "шаман лечит раненого")
	w.free()
	# Волк кружит, затем бросается и достаёт стоящего героя.
	w = fresh()
	w.hero.position = Vector2(640, 330)
	w.hero.stop()
	var wolf := foe(w, Vector2(800, 330), "wolf")
	wolf.stun_t = 0.0
	wolf.rest = 1.0
	hp = w.hero.hp
	run(w, 0.8)
	check(wolf.position.distance_to(w.hero.position) > 100.0 and w.hero.hp == hp, "волк сначала кружит")
	run(w, 2.0)
	check(w.hero.hp < hp, "затем бросается")
	w.free()

func _reward_rules() -> void:
	_new_foes()
	_new_combos()
	_dash_kill()
	var w := fresh()
	for id: String in Data.UPGRADES:
		var before := str(w.mods, w.hero.max_hp)
		w.take_reward(id)
		check(str(w.mods, w.hero.max_hp) != before, "награда что-то меняет: " + id)
	w.free()

	w = fresh()
	w.take_reward("phoenix")
	w.hurt_hero(9999.0)
	check(not w.hero.dead and w.hero.hp == w.hero.max_hp * 0.5, "перо Самрука воскрешает")
	w.hurt_hero(9999.0)
	check(w.hero.dead, "воскрешает только один раз")
	w.free()

	w = fresh()
	var e := foe(w, Vector2(450, 330))
	var b := foe(w, Vector2(520, 330))
	w.take_reward("pierce")
	w.add_shot(Vector2(400, 330), Vector2(760, 0), 10.0, true)
	run(w, 0.3)
	check(e.max_hp - e.hp == 10.0 and b.max_hp - b.hp == 10.0, "стрела пробивает одного и бьёт второго")
	w.free()

	w = fresh()
	w.take_reward("twin")
	foe(w, Vector2(1150, 120)).stun_t = 99.0
	w.hero.attack_cd = 0.0
	w.hero.firing = true
	w.hero.aim_point = Vector2(900, 330)
	run(w, 1.35)
	check(w.hero.volley == 3 and w.shots.size() >= 3, "третий выстрел даёт залп")
	w.free()

	w = fresh()
	w.take_reward("frost")
	w.take_reward("tornado", 0)
	check(w.hero.slots[0] == "tornado" and w.hero.slots[3] == "frost", "способность встаёт в выбранный слот")
	w.owned = {"twin": 1, "phoenix": 1, "catalyst": 1}
	w.bag.assign(["mirror", "bone"])
	var ok := true
	for i in 300:
		var d := w.roll_draft()
		if d.size() != 3 or d[0] == d[1] or d[1] == d[2] or d[0] == d[2]:
			ok = false
		for id in d:
			if id in ["twin", "phoenix", "catalyst", "long_hook"]:
				ok = false
	check(ok, "драфт без повторов, исчерпанных и бесполезных наград")
	w.free()

	for id: String in Data.ABILITIES.keys() + Data.UPGRADES.keys():
		if not Loc.TEXT.has(id) or not Loc.TEXT.has(id + "_d"):
			check(false, "нет текста: " + id)

# --- Персонажи и предметы ---

func _hero_rules() -> void:
	for id: String in Data.HEROES:
		var h: Dictionary = Data.HEROES[id]
		var w := fresh()
		var before := str(w.mods)
		w.apply_hero(id)
		var ok: bool = w.hero.slots.size() == 4 and w.hero.slots.count("") == 3 and h.pool.size() >= 6 and h.pool[0] == h.start[0] and w.hero.max_hp == 140.0 + h.hp and str(w.mods) != before
		for a: String in h.start:
			ok = ok and Data.ABILITIES.has(a) and h.start.count(a) == 1
		check(ok and Hero.SKINS.has(id) and Loc.TEXT.has("H_" + id) and Loc.TEXT.has("H_" + id + "_d"), "персонаж готов к бою: " + id)
		w.free()
	var w := fresh()
	w.apply_hero("aisulu")
	foe(w, Vector2(1150, 330)).stun_t = 99.0
	w.hero.attack_cd = 0.0
	w.hero.firing = true
	w.hero.aim_point = Vector2(900, 330)
	run(w, 0.1)
	check(w.shots.size() == 2 and w.shots[0].vel != w.shots[1].vel, "Айсулу бросает два кинжала")
	w.free()
	_weapon_rules()
	w = fresh()
	w.apply_hero("otshy")
	foe(w, Vector2(1150, 330)).stun_t = 99.0
	w.hero.attack_cd = 0.0
	w.hero.firing = true
	w.hero.aim_point = Vector2(900, 330)
	var hot := 0
	for i in 200:
		w.step(DT)
		hot = maxi(hot, w.shots.filter(func(s: Dictionary) -> bool: return s.fire).size())
	check(w.hero.volley >= 4 and hot == 1, "у Отшы горит каждый третий горшок")
	w.free()

## Один враг или несколько неподвижных целей и одна атака героя.
func _armed(id: String, at: Array, takes := {}) -> World:
	var w := fresh()
	w.apply_hero(id)
	for key: String in takes:
		w.mods[key] = takes[key]
	w.mods.crit = 0.0
	for p: Vector2 in at:
		var e := foe(w, w.hero.position + p)
		e.max_hp = 1e6
		e.hp = 1e6
		e.stun_t = 99.0
	return w

func _strike_once(w: World, aim: Vector2, sec: float) -> Array:
	w.hero.volley = 0
	w.hero._loose(w.hero.position.direction_to(w.hero.position + aim), 1.0, w.hero.position + aim)
	w.hero.attack_cd = 999.0
	run(w, sec)
	return w.enemies.map(func(e: Enemy) -> float: return snappedf(e.max_hp - e.hp, 0.1))

func _spirit_rules() -> void:
	var w := _armed("mergen", [Vector2(160, 0), Vector2(200, 60)])
	w.hero.slots.assign(["call", "ward", "mark", "chain"])
	w.hero.cast(0, w.hero.position + Vector2(200, 0))
	check(w.spirits.count("wolf") == 2, "на зов приходят два волка")
	run(w, 3.0)
	check(w.enemies.all(func(e: Enemy) -> bool: return e.hp < e.max_hp) and w.dealt.get("call", 0.0) > 40.0, "волки сами находят врагов")
	w.hero.cast(2, w.enemies[0].position)
	run(w, 1.0)
	check("PREY" in seen, "метка ведёт стаю")
	w.spirits.howl()
	check("HOWL" in seen, "бубен будит стаю")
	run(w, 6.0)
	check(w.spirits.count("wolf") == 0, "стая уходит вовремя")
	w.take_reward("call_time")
	w.hero.cds[0] = 0.0
	w.hero.cast(0, w.hero.position + Vector2(200, 0))
	run(w, 10.0)
	check(w.spirits.count("wolf") == 2, "верная стая остаётся дольше")
	for i in 30:
		w.spirits.call_wolves(5, 1.0, 1.0, true)
	check(w.spirits.pack.size() == Spirits.WOLF_MAX, "волков не бывает слишком много")
	w.free()

	w = _armed("mergen", [Vector2(160, 0)])
	w.spirits.call_wolves(1, 5.0, 1.0, false)
	w.walls.append({"a": w.hero.position + Vector2(90, -200), "b": w.hero.position + Vector2(90, 200), "t": 9.0, "tick": 0.0})
	run(w, 2.0)
	check("FIREWOLF" in seen and w.enemies[0].burn_t > 0.0, "волк берёт огонь из стены")
	w.free()
	w = _armed("mergen", [Vector2(160, 0)])
	w.fields.add_patch(w.hero.position + Vector2(90, 0), 80.0)
	w.spirits.call_wolves(1, 5.0, 1.0, false)
	run(w, 2.0)
	check("ICEWOLF" in seen and w.enemies[0].chill_t > 0.0, "и холод из наледи")
	w.free()

	w = _armed("mergen", [Vector2(70, 0)])
	w.hero.hp = 100.0
	w.spirits.raise_shield(30.0, 20.0, 150.0, 5.0, false)
	w.hurt_hero(10.0)
	var hold: float = w.spirits.shield.left
	check(w.hero.hp == 100.0 and hold < 30.0, "щит держит удар")
	w.hurt_hero(200.0 / w.bite())
	check(w.hero.hp < 100.0 and w.hero.hp > 100.0 - 200.0, "лишнее проходит сквозь него")
	w.step(DT)
	check(w.spirits.shield.is_empty() and w.enemies[0].hp < w.enemies[0].max_hp and w.enemies[0].thrown(), "лопнувший щит бьёт и отбрасывает")
	w.hero.hp = 100.0
	w.spirits.raise_shield(30.0, 20.0, 150.0, 5.0, false)
	w.fields.add_patch(w.hero.position, 60.0)
	run(w, 0.5)
	w._chain(w.enemies[0], 5.0)
	check("ICEWARD" in seen and "VOLTWARD" in seen, "щит берёт холод и молнию")
	run(w, 5.0)
	check(w.spirits.shield.is_empty(), "щит держится пять секунд")
	w.free()
	w = _armed("mergen", [])
	w.spirits.raise_shield(30.0, 20.0, 150.0, 5.0, false)
	w.walls.append({"a": w.hero.position + Vector2(20, -60), "b": w.hero.position + Vector2(20, 60), "t": 5.0, "tick": 0.0})
	run(w, 0.2)
	check("FIREWARD" in seen, "и огонь")
	var weak := fresh()
	weak.hero.slots[0] = "ward"
	weak.hero.cast(0, Vector2(400, 330))
	var plain: float = weak.spirits.shield.full
	weak.hero.cds[0] = 0.0
	weak.take_reward("ward_power")
	weak.hero.cast(0, Vector2(400, 330))
	check(weak.spirits.shield.full > plain * 1.3, "толстая бронза держит больше")
	weak.free()
	w.free()

	# Кобыз: четвёртая нота поднимает духа, больше трёх сразу не бывает.
	w = _armed("kobyz", [Vector2(150, 0), Vector2(240, 0)])
	var got: Array = _strike_once(w, Vector2(200, 0), 0.7)
	check(got[0] > 0.0 and got[1] > 0.0, "звук кобыза проходит насквозь")
	w.hero.volley = 0
	for i in 40:
		w.hero._loose(Vector2.RIGHT, 1.0, w.hero.position + Vector2(200, 0))
	check(w.spirits.count("ghost") == Spirits.GHOST_MAX and w.mods.spirit > 1.0, "духов не больше трёх")
	w.mods.twin = 1
	for i in 40:
		w.hero._loose(Vector2.RIGHT, 1.0, w.hero.position + Vector2(200, 0))
	check(w.spirits.count("ghost") == Spirits.GHOST_MAX + 2, "с «Тройной атакой» пять")
	w.free()

func _new_items() -> void:
	var w := _with(["horn"])
	for i in 18:
		w.spirits.smell_blood(w.hero.position)
	check(w.spirits.count("wolf") == 1, "рог поднимает волка из каждого 18-го")
	w.free()
	w = _with(["horn", "buckler"])
	for i in 14:
		w.spirits.smell_blood(w.hero.position)
	check(w.spirits.count("wolf") == 2 and "clan" in w.bag, "знамя рода зовёт двух волков")
	w.hero.hp = w.hero.max_hp
	w.hurt_hero(10.0)
	check(is_equal_approx(w.hero.max_hp - w.hero.hp, 7.8 * w.bite()), "дедовский щит бережёт здорового")
	w.hero.hp = w.hero.max_hp * 0.5
	var hp := w.hero.hp
	w.hurt_hero(10.0)
	check(is_equal_approx(hp - w.hero.hp, 10.0 * w.bite()), "а раненого уже нет")
	w.free()
	w = _with(["flask"])
	w.hero.hp = 50.0
	for i in 10:
		w._take({"what": "gold", "value": 0})
	check(is_equal_approx(w.hero.hp, 52.0), "бурдюк лечит за бляшки")
	w.free()

## Сорока, жезтырнак и звери логова.
func _new_beasts() -> void:
	var w := still()
	Save.auto_attack = false
	var e := w.spawn("magpie", w.hero.position + Vector2(300, 0))
	for i in 5:
		w.drop("gold", w.hero.position + Vector2(340 + i * 8, 0), 2)
	run(w, 3.0)
	check(e.haul == 10 and w.drops.is_empty(), "сорока крадёт золото")
	e.dead = true
	w.step(DT)
	check(w.drops.any(func(d: Dictionary) -> bool: return d.what == "gold" and d.value == 13), "сбитая возвращает его с прибавкой")
	w.drops.clear()
	e = w.spawn("magpie", w.hero.position + Vector2(300, 0))
	e.took = Enemy.GREED
	e.haul = 9
	run(w, 6.0)
	check(w.enemies.is_empty() and w.drops.is_empty(), "а улетевшая уносит")
	w.free()
	for kind: String in ["claw", "eagle"]:
		w = still()
		w.hero.max_hp = 1e6
		w.hero.hp = 1e6
		e = w.spawn(kind, w.hero.position + Vector2(230, 0))
		e.rest = 0.0
		var leaps := 0
		var was := ""
		for i in int(9.0 / DT):
			w.step(DT)
			leaps += 1 if e.act == "pounce" and was != "pounce" else 0
			was = e.act
		check(leaps >= 2 and w.hero.hp < 1e6, "прыгает на стоящего: " + kind)
		w.free()
	w = still()
	w.hero.max_hp = 1e6
	w.hero.hp = 1e6
	e = w.spawn("boar", w.hero.position + Vector2(300, 0))
	e.rest = 0.0
	var runs := 0
	var was := ""
	for i in int(5.5 / DT):
		w.step(DT)
		runs += 1 if e.act == "charge" and was != "charge" else 0
		was = e.act
	check(runs >= 3, "вепрь несётся три раза подряд: %d" % runs)
	w.free()
	for gap: float in [100.0, 330.0]:
		w = still()
		w.hero.max_hp = 1e6
		w.hero.hp = 1e6
		e = w.spawn("giant", w.hero.position + Vector2(gap, 0))
		e.rest = 0.0
		run(w, 0.3)
		check(e.act == "windup" and e.near == (gap < 150.0), "великан выбирает удар по расстоянию")
		run(w, 2.5)
		check(w.hero.hp < 1e6, "и попадает по стоящему")
		w.free()
	Save.auto_attack = true

## Капканы, песчаная буря и их сочетания.
func _snare_rules() -> void:
	var w := _armed("mergen", [Vector2(200, 0), Vector2(240, 0)])
	for e in w.enemies:
		e.stun_t = 0.0
	w.hero.slots.assign(["trap", "sand", "push", "chain"])
	w.hero.cast(0, w.enemies[0].position)
	w.step(DT)
	check(w.enemies[0].hp == 1e6 and w.snares.traps.size() == 1, "капкан раскрывается не сразу")
	run(w, 0.5)
	check(w.enemies.all(func(e: Enemy) -> bool: return e.hp < 1e6 and e.stun_t > 0.5), "захлопнулся: бьёт и оглушает всех рядом")
	run(w, 0.7)
	check(w.snares.traps.is_empty(), "и ломается")
	for i in 30:
		w.snares.set_trap(Vector2(900, 900), 1.0)
	check(w.snares.traps.size() == Snares.TRAP_MAX, "капканов не бывает слишком много")
	run(w, Snares.TRAP_SEC + 0.1)
	check(w.snares.traps.is_empty(), "лишние со временем исчезают")
	w.hero.dead = false
	w.hero.hp = 100.0
	w.take_reward("trap_more")
	w.take_reward("trap_more")
	w.hero.cds[0] = 0.0
	w.hero.cast(0, Vector2(900, 900))
	check(w.snares.traps.size() == 3, "охотничья тропа ставит капканов больше")
	w.free()
	for sort: String in ["FIRETRAP", "ICETRAP"]:
		w = _armed("mergen", [Vector2(200, 0)])
		var at := w.enemies[0].position
		if sort == "FIRETRAP":
			w.add_wall(at + Vector2(50, -60), at + Vector2(50, 60))
		else:
			w.fields.add_patch(at, 80.0)
		w.snares.set_trap(at, 10.0)
		run(w, 0.6)
		check(sort in seen and (w.enemies[0].burn_t > 0.0 or w.enemies[0].chill_t > 0.0), "капкан берёт стихию: " + sort)
		w.free()
	w = _armed("mergen", [Vector2(120, 0)])
	w.snares.set_trap(w.hero.position + Vector2(260, 0), 10.0)
	w.snares.traps[0].arm = 0.0
	w._push(Vector2.RIGHT, 230.0, 1.0)
	run(w, 0.6)
	check("BAIT" in seen, "брошенный враг захлопывает капкан")
	w.free()

	w = _armed("mergen", [Vector2(100, 0), Vector2(400, 0)])
	w.enemies[0].stun_t = 0.0
	w.hero.slots.assign(["sand", "", "", ""])
	w.hero.cast(0, w.hero.position + Vector2(100, 0))
	w.add_shot(w.hero.position + Vector2(200, 0), Vector2(-300, 0), 10.0, false)
	w.shots[-1].by = "archer"
	w.add_shot(w.hero.position + Vector2(0, 200), Vector2(0, -300), 10.0, false)
	w.shots[-1].by = "khan"
	run(w, 0.3)
	check(w.shots.size() == 1 and w.shots[0].by == "khan", "песок держит стрелы толпы, но не босса")
	check(w.enemies[0].hp < 1e6 and w.enemies[0].mire_t > 0.0 and w.enemies[1].hp == 1e6, "буря ранит и замедляет только тех, кто внутри")
	w.hero.position += Vector2(290, 0)
	w.hero.stop()
	run(w, 0.6)
	check(w.enemies[1].hp < 1e6, "буря ходит за героем")
	run(w, Snares.STORM_SEC)
	check(w.snares.storm.is_empty(), "и стихает")
	w.free()
	for sort: String in ["GLASS", "BURAN"]:
		w = _armed("mergen", [Vector2(90, 0)])
		w.snares.raise_storm(5.0, 150.0, 5.0, false)
		if sort == "GLASS":
			w.add_wall(w.hero.position + Vector2(60, -60), w.hero.position + Vector2(60, 60))
		else:
			w.fields.add_patch(w.hero.position, 80.0)
		run(w, 0.3)
		check(sort in seen, "буря берёт стихию: " + sort)
		w.free()
	w = _armed("mergen", [Vector2(90, 0), Vector2(-90, 0), Vector2(0, 110)])
	w.snares.raise_storm(0.0, 150.0, 5.0, false)
	w.snares.lightning(w.enemies[0].position, 20.0)
	check("DRYSTORM" in seen and w.enemies.all(func(e: Enemy) -> bool: return e.hp < 1e6), "молния бьёт всех в песке")
	w.enemies[2].stun_t = 0.0
	w.snares.set_trap(w.enemies[0].position, 5.0)
	w.snares.traps[0].arm = 0.0
	w.step(DT)
	check("QUICKSAND" in seen and w.enemies[2].thrown(), "зыбучие пески тянут врагов к капкану")
	w.free()

	w = _with(["lasso"])
	var a := foe(w, w.hero.position + Vector2(200, 0))
	a.max_hp = 1000.0
	a.hp = 1000.0
	w.mods.crit = 0.0
	a.stun_t = 0.0
	w.hit(a, 100.0)
	var free_hit: float = 1000.0 - a.hp
	a.hp = 1000.0
	a.stun_t = 2.0
	w.hit(a, 100.0)
	check(is_equal_approx(1000.0 - a.hp, free_hit * 1.15), "аркан: оглушённым больнее")
	w.free()
	w = _with(["lasso", "scarf"])
	check("steppe" in w.bag and Data.RECIPES.size() == 9 and Data.ITEMS.size() == 18, "аркан и платок дают духа степи")
	a = foe(w, w.hero.position + Vector2(90, 0))
	a.stun_t = 0.0
	w.hero.max_hp = 1e6
	w.hero.hp = 1e6
	seed(5)
	var missed := 0
	for i in 1000:
		var hp := w.hero.hp
		w.hurt_hero(1.0)
		missed += 1 if w.hero.hp == hp else 0
	check(missed > 100 and missed < 180 and a.stun_t > 0.9, "платок уводит от части ударов, промах оглушает: %d" % missed)
	w.free()

## Томирис: разгон, копыта и узкий выпад. Новые враги: всадник и знаменосец.
func _rider_rules() -> void:
	var w := _armed("tomiris", [Vector2(120, 0), Vector2(120, 90)])
	var slow := _strike_once(w, Vector2(200, 0), 0.1)
	check(slow[0] > 0.0 and slow[1] == 0.0, "копьё бьёт узкой полосой %s" % [slow])
	w.enemies[0].hp = 1e6
	w.hero.gallop = 1.0
	var quick := _strike_once(w, Vector2(200, 0), 0.02)
	check(is_equal_approx(quick[0], slow[0] * 1.7 / 0.95), "на полном скаку намного больнее %s" % [quick])
	w.free()
	w = _armed("tomiris", [])
	Save.auto_attack = false
	var e := foe(w, w.hero.position + Vector2(620, 0), "shade")
	e.max_hp = 500.0
	e.hp = 500.0
	e.stun_t = 99.0
	w.hero.wish = Vector2.RIGHT
	run(w, 0.5)
	check(w.hero.gallop > 0.2 and w.hero.gallop < 1.0, "конь разгоняется постепенно")
	var met := false
	for i in int(2.0 / DT):
		w.step(DT)
		met = met or e.hp < 500.0
	check(w.hero.gallop == 1.0 and met and e.hp > 480.0, "копыта бьют один раз и сбивают с дороги")
	w.hero.wish = Vector2.ZERO
	run(w, 0.9)
	check(w.hero.gallop == 0.0, "остановился, разгон пропал")
	w.free()

	w = still()
	w.hero.max_hp = 1e6
	w.hero.hp = 1e6
	e = w.spawn("horseman", w.hero.position + Vector2(300, 0))
	e.rest = 0.0
	run(w, 2.2)
	check(w.hero.hp < 1e6 and e.position.x < w.hero.position.x - 60.0, "всадник ранит и проносится мимо")
	w.free()
	w = still()
	w.hero.max_hp = 1e6
	w.hero.hp = 1e6
	e = w.spawn("banner", w.hero.position + Vector2(260, 0))
	var pal := w.spawn("shade", w.hero.position + Vector2(330, 60))
	var away := w.spawn("shade", w.hero.position + Vector2(-330, 0))
	run(w, 1.4)
	check(pal.rally_t > 0.0 and away.rally_t == 0.0, "знамя торопит только ближних")
	e.dead = true
	run(w, 0.9)
	check(pal.rally_t == 0.0, "без знаменосца подъём проходит")
	w.free()
	Save.auto_attack = true

func _weapon_rules() -> void:
	_spirit_rules()
	_new_items()
	_new_beasts()
	_snare_rules()
	_rider_rules()
	var arms := {}
	for id: String in Data.HEROES:
		var arm: String = Data.HEROES[id].weapon
		arms[arm] = true
		check(Data.WEAPONS.has(arm) and Hero.WEAPON.has(arm) and Loc.TEXT.has("W_" + arm), "оружие готово: " + arm)
	check(arms.size() == Data.HEROES.size(), "оружие у каждого героя своё")
	var w := _armed("mergen", [Vector2(80, 0)])
	var near: float = _strike_once(w, Vector2(80, 0), 0.6)[0]
	w.free()
	w = _armed("mergen", [Vector2(320, 0)])
	var far: float = _strike_once(w, Vector2(320, 0), 0.6)[0]
	w.free()
	check(far > near * 1.25, "лук: издалека больнее (%s и %s)" % [near, far])
	w = _armed("aisulu", [Vector2(100, 0), Vector2(170, 0)], {"arrows": 0})
	var cut := _strike_once(w, Vector2(200, 0), 1.6)
	check(cut[0] == 13.0 and cut[1] == 13.0 and w.shots.is_empty(), "кинжал бьёт всех на пути туда и обратно и исчезает у героя %s" % [cut])
	w.free()
	w = _armed("baksy", [Vector2(150, 110), Vector2(230, 120)])
	cut = _strike_once(w, Vector2(200, 0), 1.6)
	check(cut[0] == 12.0 and cut[1] == 12.0, "дух сам сворачивает к врагу и перелетает к следующему %s" % [cut])
	w.free()
	w = _armed("batyr", [Vector2(80, 30), Vector2(80, -30), Vector2(-80, 0)])
	cut = _strike_once(w, Vector2(80, 0), 0.1)
	check(cut[0] == 19.0 and cut[1] == 19.0 and cut[2] == 0.0 and not w.enemies[0].thrown(), "булава бьёт всех спереди, но не сзади %s" % [cut])
	w.hero.volley = 2
	w.hero._loose(Vector2.RIGHT, 1.0, w.hero.position)
	check(w.enemies[0].thrown(), "третий удар булавы отбрасывает")
	w.free()
	w = _armed("batyr", [Vector2(-80, 0)], {"twin": 1})
	w.hero.volley = 2
	w.hero._loose(Vector2.RIGHT, 1.0, w.hero.position)
	check(w.enemies[0].hp < w.enemies[0].max_hp, "с тройной атакой третий удар бьёт вокруг")
	w.free()
	w = _armed("otshy", [Vector2(100, 0), Vector2(200, 0), Vector2(240, 20)])
	cut = _strike_once(w, Vector2(210, 0), 0.8)
	check(cut[0] == 0.0 and cut[1] == 11.0 and cut[2] == 11.0, "горшок перелетает первого и взрывается у цели %s" % [cut])
	w.free()
	w = _armed("barys", [Vector2(70, 0), Vector2(200, 0)])
	cut = _strike_once(w, Vector2(70, 0), 0.6)
	check(cut[0] == 10.5 and cut[1] == 0.0, "когти бьют вблизи %s" % [cut])
	w.hero.volley = 3
	w.hero._loose(Vector2.RIGHT, 1.0, w.hero.position)
	run(w, 0.5)
	check(w.enemies[1].hp < w.enemies[1].max_hp, "четвёртый взмах пускает волну")
	w.free()
	# Щит держит когти спереди, а булава его выбивает.
	for id: String in ["barys", "batyr"]:
		w = _armed(id, [])
		var g := foe(w, w.hero.position + Vector2(70, 0), "guard")
		g.stun_t = 0.0
		g.facing = Vector2.LEFT
		var hp := g.hp
		w.hero._loose(Vector2.RIGHT, 1.0, g.position)
		check(g.bare == (id == "batyr") and (hp - g.hp < 2.0) == (id == "barys"), "щит против оружия: " + id)
		w.free()

func _with(items: Array) -> World:
	var w := fresh()
	for id: String in items:
		w.take_item(id)
	return w

func _item_rules() -> void:
	var pairs := []
	for r: String in Data.RECIPES:
		pairs += Data.RECIPES[r]
		var w := _with(Data.RECIPES[r])
		check(w.bag == ([r] as Array[String]) and w.gear(Data.RECIPES[r][0]) and w.gear(Data.RECIPES[r][1]), "пара соединяется: " + r)
		w.free()
	pairs.sort()
	var all := Data.ITEMS.duplicate()
	all.sort()
	check(pairs == all, "у каждого предмета ровно одна пара")
	for id: String in Data.ITEMS + Data.RECIPES.keys() + Data.TROPHIES:
		if not Loc.TEXT.has(id) or not Loc.TEXT.has(id + "_d") or Icons.order.count(id) != 1:
			check(false, "нет текста или значка: " + id)
	check(Icons.TEX.get_width() == Icons.order.size() * Icons.SIZE, "значков столько же, сколько имён")

	var w := _with(["mirror", "bone"])
	var ok := true
	for i in 200:
		var f := w.roll_finds()
		ok = ok and f.size() == 3 and f[0] != f[1] and f[1] != f[2] and f[0] != f[2] and f.all(func(id: String) -> bool: return id in Data.ITEMS)
	check(ok, "в сундуке три разных предмета")
	w.free()

	# Зеркало третьего уровня: четвёртая способность бьёт дважды.
	w = _with(["mirror", "mirror", "mirror"])
	w.hero.slots[2] = "chain"
	var e := foe(w, Vector2(400, 330))
	e.max_hp = 5000.0
	e.hp = 5000.0
	w.casts = 2
	w.hero.cast(2, e.position)
	check(w.later.is_empty(), "зеркало ждёт четвёртую способность")
	w.hero.cds[2] = 0.0
	w.hero.cast(2, e.position)
	var hp := e.hp
	check(w.later.size() == 1, "зеркало повторяет способность")
	e.position = Vector2(400, 330)
	run(w, 0.5)
	check(e.hp < hp and w.casts == 4, "повтор наносит урон и не считается новой способностью")
	w.free()

	w = _with(["hourglass"])
	w.hero.cds[0] = 3.0
	w.hero.cast(2, Vector2(500, 330))
	check(is_equal_approx(w.hero.cds[0], 2.8) and w.hero.cds[2] > 1.0, "песочные часы приближают остальные способности")
	w.free()

	w = _with(["flint"])
	e = foe(w, Vector2(500, 330))
	var b := foe(w, Vector2(560, 330))
	e.burn_t = 3.0
	w.hit(e, 9999.0)
	run(w, 0.1)
	check(b.hp < b.max_hp and b.burn_t > 0.0, "огниво взрывает погибшего в огне")
	w.free()

	var harm := func(items: Array, prepare: Callable) -> float:
		var q := _with(items)
		var t := foe(q, Vector2(500, 330))
		t.max_hp = 5000.0
		t.hp = 5000.0
		prepare.call(q, t)
		q.hit(t, 10.0)
		var lost: float = 5000.0 - t.hp
		q.free()
		return lost
	var cold := func(_w: World, t: Enemy) -> void: t.chill_t = 3.0
	check(is_equal_approx(harm.call(["shard"], cold), harm.call([], cold) * 1.15) and is_equal_approx(harm.call(["shard", "shard", "shard"], cold), harm.call([], cold) * 1.35), "вечный лёд усиливает урон по замороженным")
	var twice := 0
	for i in 400:
		twice += 1 if harm.call(["fang", "fang", "fang"], func(_w: World, _t: Enemy) -> void: pass) > 15.0 else 0
	check(twice > 35 and twice < 90, "волчий клык бьёт вдвое примерно в 16%% случаев (%d из 400)" % twice)

	w = _with(["string", "bone"])
	e = foe(w, Vector2(450, 330))
	e.max_hp = 5000.0
	e.hp = 5000.0
	w.hero.volley = 5
	w.hero.attack_cd = 0.0
	w.hero.firing = true
	w.hero.aim_point = e.position
	w.step(DT)
	check(e.hp < 5000.0, "лук Тенгри бьёт молнией")
	w.hero.cast(2, Vector2(900, 330))
	check(w.hero.rush_t > 2.0, "после способности стрельба ускоряется")
	w.free()

	w = _with(["cloak"])
	w.hurt_hero(30.0)
	check(w.hero.hp == w.hero.max_hp and w.ward_t > 13.0, "плащ гасит удар")
	w.hurt_hero(30.0)
	check(w.hero.hp < w.hero.max_hp, "следующий удар проходит")
	w.free()

	w = _with(["bell"])
	e = foe(w, w.hero.position + Vector2(60, 0))
	w.hurt_hero(5.0)
	check(e.thrown() and w.bell_t > 0.0, "колокол отбрасывает врагов")
	w.free()

	w = _with(["cloak", "bell"])
	e = foe(w, w.hero.position + Vector2(60, 0))
	w.hurt_hero(30.0)
	check(w.hero.hp == w.hero.max_hp and e.burn_t > 0.0 and e.thrown(), "доспех Самрука отвечает огненной волной")
	w.free()

	w = _with(["bowl"])
	w.hero.cds[0] = 5.0
	run(w, 1.0)
	var calm := 5.0 - w.hero.cds[0]
	w.hero.hp = 20.0
	w.hero.cds[0] = 5.0
	run(w, 1.0)
	check(is_equal_approx(5.0 - w.hero.cds[0], calm * 1.2), "кровавая чаша ускоряет способности раненого")
	w.free()

	w = _with(["staff", "stone"])
	check(w.wide() == 1.14 and w.spell() == 1.0, "корона расширяет способности")
	w.take_reward("hook_dmg")
	w.take_reward("hook_dmg")
	check(is_equal_approx(w.spell(), 1.03), "корона растёт с каждым улучшением")
	w.free()

	w = _with(["flint", "shard"])
	e = foe(w, Vector2(500, 330))
	b = foe(w, Vector2(570, 330))
	b.max_hp = 500.0
	b.hp = 500.0
	w.ignite(e)
	w.chill(e)
	check(b.burn_t > 0.0 and 500.0 - b.hp > 60.0, "сердце бури удваивает паровой взрыв")
	w.free()

	# Все предметы и персонажи вместе не ломают бой.
	for id: String in Data.HEROES:
		w = fresh()
		w.apply_hero(id)
		w.bag.assign(Data.RECIPES.keys())
		w.level = 12
		for a: String in w.kit.slice(1, 4):
			w.take_reward(a)
		w.hero.max_hp = 1e6
		w.hero.hp = 1e6
		w.hero.attack_cd = 0.0
		w.leveled.connect(func() -> void:
			while w.drafts > 0:
				w.drafts -= 1
				w.take_reward(_pick(w))
			w.finds = 0
			w.running = true)
		w.start_chapter(2)
		w.t = 200.0
		for i in 60 * 25:
			_play(w)
			w.step(DT)
			w.step_fx(DT)
		check(w.kills > 20, "полная сумка в бою: %s, убито %d" % [id, w.kills])
		w.free()

# --- Восхождение ---

func _hill(stage := 1) -> World:
	var w := fresh()
	w.reached = 9
	w.apply_hero(who)
	w.start_ascent(stage)
	return w

## Ставит на гору нужный ярус.
func _road(w: World, task: String, extra := {}) -> void:
	var r := {"task": task, "gift": "skill", "rich": false, "danger": "", "land": 0, "bosses": ["alpha"] if task == "boss" else ["alpha", "stone"] if task == "pair" else []}
	r.merge(extra, true)
	w.ascent._begin(r)
	w.running = true

func _ascent_rules() -> void:
	var w := _hill()
	check(w.ascent.road.task == "hold" and w.ascent.state == "fight" and w.boss == null, "гора начинается с простого яруса")
	for tier in Data.TIERS - 1:
		w.ascent.tier = tier
		w.ascent.fork()
		var a := w.ascent.roads[0]
		var b := w.ascent.roads[1]
		var bossy: bool = tier + 1 in Data.BOSS_TIERS
		check(w.ascent.roads.size() == 2 and not a.rich and b.rich and a.danger == "" and b.danger != "" and a.gift != b.gift, "спокойная дорога и опасная с двойной наградой: %d" % (tier + 1))
		check((a.task in ["boss", "pair"]) == bossy and (bossy or a.task != b.task), "боссы только на своих ярусах: %d" % (tier + 1))
		if tier + 1 == Data.TIERS - 1:
			check(a.bosses.size() == 2 and a.bosses[0] != a.bosses[1] and b.bosses[0] != b.bosses[1], "на вершине двое разных боссов")
	w.free()
	var low := _hill(1)
	var top := _hill(10)
	for x: World in [low, top]:
		x.ascent.tier = 4
	check(top.hp_scale() > low.hp_scale() and top.bite() > low.bite() and top.tune("speed") > low.tune("speed") and top.tune("crowd") > low.tune("crowd") and top.tune("food") > low.tune("food") and top.ascent.heal_share() < low.ascent.heal_share(), "ступени складывают усложнения")
	top.ascent.fork()
	check(top.ascent.roads[0].danger != "" and top.ascent.roads[0].task == "pair", "высокая ступень: опасность везде и двое на перевале")
	top.free()
	low.reached = 3
	low.ascent.tier = 10
	for i in 20:
		low.ascent.fork()
		check(low.ascent.roads.all(func(r: Dictionary) -> bool: return r.land < 3 and r.bosses.all(func(b: String) -> bool: return b in ["alpha", "stone", "khan"])), "гора не показывает ещё не открытых боссов") if i == 0 else null
	low.free()
	Save.ascent = 3
	check(Data.stage_gold(1, true) > Data.stage_gold(1, false), "повтор ступени платит меньше")
	Save.ascent = 0

func _ascent_tasks() -> void:
	var w := _hill()
	w.hero.max_hp = 1e6
	w.hero.hp = 1e6
	var done := func(what: String) -> void:
		check(w.ascent.state == "calm" and w.enemies.is_empty() and w.places.curse == "", what)
	_road(w, "hold", {"danger": "frail", "gift": "life"})
	check(w.places.curse == "frail", "опасность дороги действует на ярусе")
	w.ascent.clock = 0.05
	run(w, 0.1)
	done.call("ярус на выживание кончается по времени, а опасность уходит")
	check(w.hero.max_hp == 1e6 + 20.0, "награда дороги выдана")
	_road(w, "leader")
	var chief := w.ascent.chief
	check(chief.elite and chief.poor, "вожак без сундука: награду даёт дорога")
	chief.dead = true
	run(w, 0.05)
	done.call("гибель вожака завершает ярус")
	check(w.drafts == 1, "улучшение ждёт выбора")
	w.drafts = 0
	_road(w, "fire", {"rich": true})
	var e := foe(w, w.ascent.fire.position + Vector2(400, 0), "raider")
	e.siege = true
	e.stun_t = 0.0
	w.hero.position = w.ascent.fire.position + Vector2(-600, 0)
	w.hero.stop()
	var far := e.position.distance_to(w.ascent.fire.position)
	run(w, 1.0)
	check(e.position.distance_to(w.ascent.fire.position) < far - 40.0, "осада идёт к костру, а не к герою")
	w.hero.hp = w.hero.max_hp
	w.ascent.fire_hp = 0.0
	run(w, 0.05)
	done.call("погасший костёр заканчивает ярус")
	check(w.drafts == 0 and w.hero.hp < w.hero.max_hp * 0.8 and w.ascent.fire == null, "за погасший костёр награды нет")
	_road(w, "seals")
	for i in Data.SEALS:
		check(w.ascent.goals().size() == 1, "стрелка ведёт к печати") if i == 0 else null
		w.hero.position = w.ascent.seals[0]
		w.hero.stop()
		run(w, 0.05)
	done.call("все печати собраны")
	_road(w, "race")
	for lap in Data.LAPS:
		w.hero.position.x = World.ARENA.end.x - 60.0 if w.ascent.wall_dir > 0.0 else World.ARENA.position.x + 60.0
		w.hero.stop()
		run(w, 0.05)
	done.call("все проходы от стены")
	_road(w, "race")
	w.hero.hp = w.hero.max_hp
	w.ascent.wall_x = w.hero.position.x + 100.0
	w.ascent.tick = 0.0
	run(w, 0.2)
	check(w.hero.hp < w.hero.max_hp and w.slayer == "", "стена ранит того, кого догнала")
	_road(w, "boss")
	check(w.boss != null and w.twin == null and w.bounds != World.ARENA, "хозяин перевала ждёт в круге")
	w.boss.dead = true
	run(w, 0.05)
	done.call("после босса гора продолжается")
	check(w.bounds == World.ARENA and w.boss == null, "земля снова открыта")
	_road(w, "pair")
	var first := w.boss
	var second := w.twin
	check(second != null and first.kind != second.kind and first.max_hp < Data.ENEMIES.alpha.hp, "двое боссов, каждый слабее одного")
	first.dead = true
	run(w, 0.05)
	check(w.boss == second and w.twin == null and w.ascent.state == "fight", "после первого бой идёт со вторым")
	w.free()
	w = _hill()
	w.ascent.tier = Data.TIERS - 1
	_road(w, "pair")
	var won := {"yes": false}
	w.chapter_cleared.connect(func() -> void: won.yes = true)
	w.twin.dead = true
	run(w, 0.05)
	check(not won.yes and w.twin == null, "второй пал, первый ещё стоит")
	w.boss.dead = true
	run(w, 0.05)
	check(won.yes, "оба повержены: вершина взята")
	w.free()

func _ascent_screens() -> void:
	Save.cleared = 2
	var m: Node = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	check(not m.screen.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == tr("ASCENT")), "гора закрыта до третьей главы")
	Save.cleared = 3
	Save.ascent = 0
	m.show_menu()
	check(m.screen.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == tr("ASCENT")), "после третьей главы гора в меню")
	m.show_ascent()
	check(not m.screen.find_child("Stage1", true, false).disabled and m.screen.find_child("Stage2", true, false).disabled, "сначала открыта только первая ступень")
	m.start_ascent()
	var w: World = m.world
	check(w.ascent != null and w.running and m.climb == 1, "восхождение начинается")
	w.ascent.tier = 1
	w.ascent.road.gift = "life"
	w.ascent.clear()
	await get_tree().create_timer(Ascent.REST + 0.5).timeout
	check(m.screen_name == "halt" and not w.running, "после яруса привал")
	w.hero.hp = 10.0
	await get_tree().create_timer(0.35).timeout
	await _key(KEY_1, false)
	await _key(KEY_1)
	await get_tree().create_timer(0.2).timeout
	check(w.hero.hp > 40.0 and m.screen_name == "fork", "отдых лечит, дальше развилка")
	var chosen: Dictionary = w.ascent.roads[1]
	await get_tree().create_timer(0.35).timeout
	await _key(KEY_2)
	check(w.ascent.road == chosen and w.ascent.tier == 2 and w.running and m.screen_name == "", "клавиша 2 ведёт опасной дорогой")
	if w.boss == null:
		w.ascent.clear()
	w.drafts = 0
	w.finds = 0
	await get_tree().create_timer(Ascent.REST + 0.9).timeout
	if m.screen_name == "halt":
		m.halt("trader")
		check(m.screen_name == "trader" and w.places.here.stock.size() == 4, "на привале открывается торговец")
		m.resume()
		await get_tree().create_timer(0.2).timeout
		check(m.screen_name == "fork", "после торговца снова развилка")
	else:
		check(false, "второй привал наступил: " + m.screen_name)
	var gold := Save.gold
	w.chapter_cleared.emit()
	check(Save.ascent == 1 and Save.cleared == 3 and "ASCENT" in Save.feats and Save.gold >= gold + Data.stage_gold(1, true) and m.screen_name == "end", "вершина открывает ступень, но не главу")
	m.start_ascent(1)
	m.world.chapter_cleared.emit()
	check(Save.ascent == 1 and m.banked == Data.stage_gold(1, false), "повтор ступени оплачен скромнее")
	m.start_ascent(9)
	check(m.climb == 2, "закрытую ступень не начать")
	m.start_run(0)
	check(m.climb == 0 and m.world.ascent == null, "обычная глава остаётся обычной")
	m.free()
	Save.cleared = 0
	Save.ascent = 0

## Бот поднимается на гору. Дорогу берёт спокойную, а здоровым опасную через раз.
func _climb(runs: int, stage: int, camp: int) -> void:
	var wins := 0
	var fell := {}
	var spent := {}
	var burnt := 0
	var total := 0.0
	for i in runs:
		var w := fresh()
		w.reached = 9
		w.apply_hero(who)
		var yurt := {}
		for id: String in Data.CAMP:
			yurt[id] = mini(camp, Data.CAMP[id][0])
		w.apply_camp(yurt)
		w.hero.attack_cd = 0.0
		var state := {"won": false}
		w.chapter_cleared.connect(func() -> void: state.won = true)
		w.leveled.connect(func() -> void:
			_loot(w)
			while w.drafts > 0:
				w.drafts -= 1
				w.take_reward(_pick(w))
			w.running = true)
		w.rested.connect(func() -> void:
			var a := w.ascent
			if not a.camped and a.tier not in Data.NO_HALT:
				a.rest("heal" if w.hero.hp < w.hero.max_hp * 0.6 else "craft")
			else:
				a.fork()
				a.go(1 if w.hero.hp > w.hero.max_hp * 0.7 and randf() < 0.5 else 0)
			w.running = true)
		w.set_difficulty(level)
		w.rated = level
		w.start_ascent(stage)
		var sec := 0.0
		var log := ""
		var was := 0
		var since := 0.0
		while not state.won and not w.hero.dead and sec < 1500.0:
			_play(w)
			w.step(DT)
			w.step_fx(DT)
			sec += DT
			if w.ascent.state == "fight" and w.ascent.tier != was:
				was = w.ascent.tier
			if w.ascent.state == "calm" and since >= 0.0:
				var job: String = w.ascent.road.task
				spent.get_or_add(job, []).append(sec - since)
				burnt += 1 if w.ascent.failed else 0
				log += " %s%d/%d" % [job.left(2), w.level, roundi(100.0 * w.hero.hp / w.hero.max_hp)]
				since = -1.0
			elif w.ascent.state == "fight" and since < 0.0:
				since = sec
		check(sec < 1500.0, "восхождение заканчивается")
		wins += 1 if state.won else 0
		total += sec
		if not state.won:
			var key := "%d:%s" % [w.ascent.tier + 1, w.ascent.road.task]
			fell[key] = fell.get(key, 0) + 1
		print("  %s %d с, ярус %d, уровень %d, золото %d:%s" % ["ПОБЕДА" if state.won else "гибель", sec, w.ascent.tier + 1, w.level, w.purse(), log])
		w.free()
	for job: String in spent:
		spent[job] = roundi(spent[job].reduce(func(a: float, b: float) -> float: return a + b, 0.0) / spent[job].size())
	print("гора, ступень %d, %s: вершин %d/%d, забег %.0f с, костёр погас %d раз, время задач %s, гибель %s" % [stage, level, wins, runs, total / runs, burnt, spent, fell])
