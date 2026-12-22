extends Node
## godot --headless res://tests/test.tscn [-- rules|abilities|input|horde|night0|night1|night2|boss]
## Без аргумента идут все части; build.sh запускает их параллельно.
## Проверяет правила комбо и прогоняет целые забеги ботом.

const DT := 1.0 / 60.0
const RUNS := 60
var fails := 0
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
	Save.auto_attack = true
	Save.binds = Binds.DEFAULTS.duplicate(true)
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "all"
	if part not in ["all", "rules", "input", "horde", "night0", "night1", "night2", "boss", "abilities"]:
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
			# -- night1 [забегов] [уровень юрты] [зерно]
			seed(int(args[3]) if args.size() > 3 else 7)
			_night(i, int(args[1]) if args.size() > 1 else 4, int(args[2]) if args.size() > 2 else i + 1)
	if part in ["all", "abilities"]:
		seed(7)
		_ability_rules()
		_reward_rules()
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
	check(w.drafts >= 1, "сундук даёт награду")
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
		w.apply_camp(kit)
		w.hero.attack_cd = 0.0
		w.hero.position = World.ARENA.get_center()
		w.hero.stop()
		var state := {"won": false}
		w.chapter_cleared.connect(func() -> void: state.won = true)
		w.leveled.connect(func() -> void:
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
	print("бот, глава %d, юрта %d: побед %d/%d, дошёл до босса %d, уровень %.1f, золота %.0f, долгих кадров %d" % [n + 1, camp, wins, runs, met, levels / float(runs), gold / runs, slow])

func _pick(w: World) -> String:
	var best := ""
	var pool := w.roll_draft()
	for id in pool:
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
	var had := h.slots.duplicate()
	m.offers = w.roll_draft()
	m.show_draft()
	await _key(KEY_4)
	check(m.rerolls == Data.REROLLS - 1 and m.screen_name == "draft", "клавиша 4 меняет награды")
	var fresh_id: String = m.offers[0]
	await _key(KEY_1, false)
	await _key(KEY_1)
	check(m.screen_name == "slots" and h.slots == had, "для новой способности открывается выбор слота")
	await _key(KEY_2)
	check(h.slots[1] == fresh_id and h.slots[0] == had[0] and w.running, "способность заменяет выбранный слот")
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
	m.show_camp()
	check(m.screen_name == "camp" and m.world == null, "юрта открывается")
	Save.cleared = 0
	Save.gold = 0
	Save.scheme = "mouse"
	m.free()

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
		if d.size() != 3 or d[0] in w.hero.slots or d[1] == d[2]:
			ok = false
		for id in d:
			if id in ["twin", "phoenix", "catalyst", "long_hook"]:
				ok = false
	check(ok, "драфт без повторов, исчерпанных и бесполезных наград")
	w.free()

	for id: String in Data.ABILITIES.keys() + Data.UPGRADES.keys():
		if not Loc.TEXT.has(id) or not Loc.TEXT.has(id + "_d"):
			check(false, "нет текста: " + id)
