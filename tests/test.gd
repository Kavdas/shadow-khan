extends Node
## godot --headless res://tests/test.tscn [-- rules|abilities|heroes|input|horde|night0|night1|night2|forever|boss]
## Без аргумента идут все части; build.sh запускает их параллельно.
## Проверяет правила комбо и прогоняет целые забеги ботом.

const DT := 1.0 / 60.0
const RUNS := 60
var fails := 0
## Кем играет бот: последний аргумент частей night и forever.
var who := "mergen"
var seen: Array[String] = []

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
	Save.best_time = 0
	Save.hero = "mergen"
	Save.heroes = ["mergen"] as Array[String]
	Save.layouts = {}
	Save.auto_attack = true
	Save.binds = Binds.DEFAULTS.duplicate(true)
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "all"
	if args.size() > 4:
		who = args[4]
	if part not in ["all", "rules", "input", "horde", "night0", "night1", "night2", "boss", "abilities", "forever", "heroes"]:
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
	check(w.roll_draft().size() == 3, "первый драфт: три способности")
	w.take_reward("frost")
	var d := w.roll_draft()
	check(d.size() == 3 and "frost" not in d, "следующий драфт: три новых варианта")
	w.free()

	for lang: Array in Loc.TEXT.values():
		if lang.size() != 2 or String(lang[0]).count("%") != String(lang[1]).count("%"):
			check(false, "перевод: %s" % lang[0])

## Правила покрова общие, приёмы у каждого босса свои.
func _boss_rules() -> void:
	for kind: String in Data.BOSSES:
		_boss_kit(kind)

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
	check(is_equal_approx(b.max_hp - b.hp, 45.0), "покров хана гасит урон")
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
	for what: String in [kit.near, kit.rage, kit.call] + kit.far:
		w.hero.hp = w.hero.max_hp
		b.position = w.bounds.get_center()
		w.hero.position = b.position + Vector2(90, 0)
		w.hero.stop()
		b.facing = Vector2.RIGHT
		b._begin(what)
		var count := w.enemies.size()
		run(w, 2.0)
		check(w.hero.hp < w.hero.max_hp or w.enemies.size() > count, "приём срабатывает: %s, %s" % [kind, what])
		for m in w.enemies:
			if m != b:
				m.dead = true
		w.shots.clear()
		w.strikes.clear()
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
	check(w.hero.max_hp - w.hero.hp == Enemy.TOUCH.shade, "касание тени ранит не каждый кадр")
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
	check(not w.enemies.is_empty(), "и враги снова идут")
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
		w.start_chapter(n)
		var sec := 0.0
		var log := ""
		var mark := 60.0
		var most := 0
		while not state.won and not w.hero.dead and sec < 900.0:
			_play(w)
			var t0 := Time.get_ticks_usec()
			w.step(DT)
			if Time.get_ticks_usec() - t0 > 16000:
				slow += 1
			w.step_fx(DT)
			sec += DT
			most = maxi(most, w.enemies.size())
			if sec >= mark:
				mark += 60.0
				log += " %d/%d" % [w.level, roundi(100.0 * w.hero.hp / w.hero.max_hp)]
		wins += 1 if state.won else 0
		met += 1 if w.bosses_met > 0 else 0
		gold += w.gold / 4.0 + (150.0 if state.won else 0.0)
		levels += w.level
		check(sec < 900.0, "ночь заканчивается")
		print("  глава %d: %s, %.0f с, уровень %d, врагов %d, толпа до %d, у босса %s; ур/хп по минутам:%s" % [n + 1, "победа" if state.won else "гибель", sec, w.level, w.kills, most, "%d%%" % roundi(100.0 * w.boss.hp / w.boss.max_hp) if w.boss else "-", log])
		w.free()
	check(met > 0, "до босса можно дойти")
	print("бот %s, глава %d, юрта %d: побед %d/%d, дошёл до босса %d, уровень %.1f, золота %.0f, долгих кадров %d" % [who, n + 1, camp, wins, runs, met, levels / float(runs), gold / runs, slow])

## Бот собирает пары, а при полной сумке меняет только обычные предметы.
func _loot(w: World) -> void:
	while w.finds > 0:
		w.finds -= 1
		var pool := w.roll_finds()
		var id := pool[0]
		for other in pool:
			if w.merges(other):
				id = other
		var spare := w.bag.find_custom(func(x: String) -> bool: return x in Data.ITEMS)
		if w.merges(id) or w.bag.size() < Data.BAG:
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
func _boss_bot(kit := "frost") -> void:
	for kind: String in Data.BOSSES:
		var wins := 0
		var time := 0.0
		var cracks := 0
		var left := 0.0
		var hurt := 0.0
		var runs := 24
		for n in runs:
			var w := fresh()
			w.hero.attack_cd = 0.0
			w.practice_kit(Data.BOSSES.find(kind))
			w.chapter = Data.BOSSES.find(kind)
			w.take_reward(kit)
			w.enter_boss(kind)
			var sec := 0.0
			var was_open := false
			while w.boss and not w.hero.dead and sec < 240.0:
				_play(w)
				var hp := w.hero.hp
				w.step(DT)
				if w.boss:
					hurt += maxf(hp - w.hero.hp, 0.0) / w.hero.max_hp
				w.running = true
				w.step_fx(DT)
				sec += DT
				var open := w.boss != null and w.boss.shield <= 0
				if open and not was_open:
					cracks += 1
				was_open = open
			if w.boss == null and not w.hero.dead:
				wins += 1
			elif w.boss:
				left += w.boss.hp / w.boss.max_hp
			if sec >= 240.0:
				check(false, "бой заканчивается")
			time += sec
			w.free()
		print("бот против %s: побед %d/%d, бой %.0f с, покров снят %.1f раза, при поражении осталось %.0f%%, урон герою %.0f%% здоровья" % [kind, wins, runs, time / runs, cracks / float(runs), 100.0 * left / maxi(runs - wins, 1), 100.0 * hurt / runs])
		check(wins > runs / 10 and wins < runs, "босс опасен, но победим: " + kind)

func _play(w: World) -> void:
	var h := w.hero
	var e := w.nearest_enemy(h.position, 2000.0)
	if e == null:
		return
	var d := h.position.distance_to(e.position)
	var b := w.boss
	if b:
		var danger := b.act == "leap" and h.position.distance_to(b.spot) < 150.0 or b.act == "sweep" and d < 190.0
		if danger:
			var from: Vector2 = b.spot if b.act == "leap" else b.position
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
		if b.act in ["rush", "rushing"]:
			h.order_move(w.clamp_pos(h.position + b.aim.orthogonal() * 160.0, h.radius))
			return
		if b.act == "quake" and d < 240.0:
			h.order_move(w.clamp_pos(h.position + b.position.direction_to(h.position) * 200.0, h.radius))
			return
	# Уходит от толпы, тянется к золоту и к середине карты.
	var go := Vector2.ZERO
	for o in w.enemies:
		var gap := o.position.distance_to(h.position)
		if gap < 190.0:
			go += o.position.direction_to(h.position) * (1.0 - gap / 190.0) * 1.6
	var gold := Vector2.ZERO
	var best := 520.0
	for o in w.drops:
		var gap: float = o.pos.distance_to(h.position)
		if gap < best:
			best = gap
			gold = h.position.direction_to(o.pos)
	go += gold * 0.7
	go += h.position.direction_to(w.bounds.get_center()) * (0.5 if h.position.distance_to(w.bounds.get_center()) > (180.0 if b else 500.0) else 0.0)
	if go.length() > 0.25:
		h.order_move(w.clamp_pos(h.position + (go.normalized() + go.orthogonal().normalized() * 0.35) * 130.0, h.radius))
	elif d > 280.0:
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
	await _key(KEY_2)
	check(h.slots[1] == fresh_id and h.slots[0] == had[0] and w.running, "способность заменяет выбранный слот")
	# Перестановка на паузе: два щелчка, раскладка стартовых способностей запоминается.
	h.slots.assign(["hook", "wall", "push", "rain"])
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
	check(Save.cleared == 1 and Save.gold == 170 and m.screen_name == "end", "победа открывает главу и приносит золото")
	m._stay()
	check(m.world.running and m.world.endless and m.screen_name == "", "бесконечная ночь продолжает забег")
	m.start_run()
	check(m.world.hero.slots == Save.layout and Save.layout[0] == "push", "следующий забег начинается с привычной раскладки")
	Save.layout = Save.LAYOUT.duplicate()
	m.start_forever()
	check(m.world.forever and m.world.running, "бесконечный режим запускается из меню")
	m.world.t = 321.0
	m.world.hero_died.emit()
	check(Save.best_time == 321 and Save.cleared == 1 and m.screen_name == "end", "бесконечная ночь пишет рекорд и не открывает главы")
	# Сундук: пара соединяется, при полной сумке выбирается место, от предмета можно отказаться.
	m.start_run(0)
	w = m.world
	w.bag.assign(["mirror", "flint", "string", "cloak"])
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
	await _key(KEY_2, false)
	await _key(KEY_2)
	check(w.bag[1] == "bowl" and w.finds == 1, "предмет заменяет выбранный")
	var purse := w.gold
	m.guard_until = 0
	w.running = false
	m.show_find()
	m.skip_item()
	check(w.finds == 0 and w.gold == purse + Data.SKIP_GOLD and w.running, "за отказ от предмета дают золото")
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
	check(m.world.hero.slots[0] == "wall" and Save.layouts.mergen == Save.LAYOUT, "раскладка у каждого персонажа своя")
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
	m.free()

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
			if id not in ["hook_many", "frost_stun", "idol_time"]:
				check(_trial(skill, [id])[1] != base[1], "улучшение работает: " + id)
			if not Loc.TEXT.has(id) or not Loc.TEXT.has(id + "_d"):
				check(false, "нет текста: " + id)
		check(bag.size() >= Data.SKILL_MAX - 1 and Loc.TEXT.has("S_" + skill) and Loc.TEXT.has("S_" + skill + "_d"), "до супер-версии хватает улучшений: " + skill)
		var top := _trial(skill, bag.slice(0, Data.SKILL_MAX - 1))
		base = _trial(skill, [], true)
		top = _trial(skill, bag.slice(0, Data.SKILL_MAX - 1), true)
		check(top[0] > base[0] * 1.5, "супер-версия намного сильнее: %s (%d против %d)" % [skill, top[0], base[0]])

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
	w.hero.max_hp = 1e9
	w.hero.hp = 1e9
	for n in 4:
		while w.boss == null and w.t < 900.0:
			w.step(DT)
			w.step_fx(DT)
			# Толпа не нужна: проверяем расписание.
			if w.enemies.size() > 25 and w.boss == null:
				for e in w.enemies:
					e.fled = true
					e.dead = true
		check(w.boss != null and w.boss.kind == Data.BOSSES[n % 3] and absf(w.t - Data.FOREVER_STEP * (n + 1)) < 1.0, "бесконечная ночь: босс %d приходит вовремя, здоровья %d" % [n + 1, w.boss.max_hp])
		w.boss.dead = true
		w.step(DT)
		check(w.running and w.boss == null and w.chapter == (n + 1) % 3, "после босса ночь идёт дальше, земля меняется")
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
		line += " %s(ур %d, боссов %d, супер %d, %s, хп %d, резонанс %s, пульс %s)" % [Hud.clock(w.t), w.level, w.bosses_met, tops, w.hero.slots, w.hero.max_hp, w.owned.get("resonance", 0), w.owned.get("catalyst", 0)] + str(w.bag)
		total += w.t
		check(w.t > 100.0, "бесконечная ночь не убивает сразу")
		w.free()
	print("бот %s, бесконечная ночь, юрта %d: в среднем %s;%s" % [who, camp, Hud.clock(total / runs), line])

func _cast_some(w: World, e: Enemy, d: float) -> void:
	var h := w.hero
	var dir := h.position.direction_to(e.position)
	for i in 4:
		match h.slots[i]:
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
		var ok: bool = w.hero.slots.size() == 4 and w.hero.slots[3] == "" and w.hero.max_hp == 140.0 + h.hp and str(w.mods) != before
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
	check(w.shots.size() == 2 and w.shots[0].vel != w.shots[1].vel, "Айсулу пускает две стрелы")
	w.free()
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
	check(w.hero.volley >= 4 and hot == 1, "у Отшы горит каждая третья стрела")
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
	for id: String in Data.ITEMS + Data.RECIPES.keys():
		if not Loc.TEXT.has(id) or not Loc.TEXT.has(id + "_d") or Icons.order.count(id) != 1:
			check(false, "нет текста или значка: " + id)
	check(Icons.TEX.get_width() == Icons.order.size() * Icons.SIZE, "значков столько же, сколько имён")

	var w := _with(["mirror", "bone"])
	var ok := true
	for i in 200:
		var f := w.roll_finds()
		ok = ok and f.size() == 3 and f[0] != f[1] and f[1] != f[2] and f[0] != f[2] and "mirror" not in f and "bone" not in f
	check(ok, "в сундуке три разных новых предмета")
	w.free()

	# Зеркало: четвёртая способность бьёт дважды.
	w = _with(["mirror"])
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
	check(is_equal_approx(w.hero.cds[0], 2.4) and w.hero.cds[2] > 1.0, "песочные часы приближают остальные способности")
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
	check(is_equal_approx(harm.call(["shard"], cold), harm.call([], cold) * 1.45), "вечный лёд усиливает урон по замороженным")
	var twice := 0
	for i in 400:
		twice += 1 if harm.call(["fang"], func(_w: World, _t: Enemy) -> void: pass) > 15.0 else 0
	check(twice > 35 and twice < 90, "волчий клык бьёт вдвое примерно в 15%% случаев (%d из 400)" % twice)

	w = _with(["string", "bone"])
	e = foe(w, Vector2(450, 330))
	e.max_hp = 5000.0
	e.hp = 5000.0
	w.hero.volley = 2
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
	check(w.hero.hp == w.hero.max_hp and w.ward_t > 9.0, "плащ гасит удар")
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
	check(is_equal_approx(5.0 - w.hero.cds[0], calm * 2.0), "кровавая чаша ускоряет способности раненого")
	w.free()

	w = _with(["staff", "stone"])
	check(w.wide() == 1.4 and w.spell() == 1.0, "корона расширяет способности")
	w.take_reward("hook_dmg")
	w.take_reward("hook_dmg")
	check(is_equal_approx(w.spell(), 1.1), "корона растёт с каждым улучшением")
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
