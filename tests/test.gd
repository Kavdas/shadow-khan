extends Node
## godot --headless res://tests/test.tscn [-- rules|abilities|input|passive|smart|boss]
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
	return w

func foe(w: World, at: Vector2, kind := "raider") -> Enemy:
	var e := w.spawn(kind, at)
	e.stun_t = 3.0
	return e

func run(w: World, sec: float) -> void:
	for i in int(sec / DT):
		w.step(DT)

func _ready() -> void:
	Save.persist = false
	Save.auto_attack = true
	Save.binds = Binds.DEFAULTS.duplicate(true)
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "all"
	if part not in ["all", "rules", "input", "passive", "smart", "boss", "abilities", "balance"]:
		check(false, "неизвестная часть тестов: " + part)
	if part in ["all", "rules"]:
		seed(7)
		_rules()
	if part in ["all", "input"]:
		await _input_flow()
	for smart: bool in [false, true]:
		if part in ["all", "smart" if smart else "passive"]:
			seed(7)
			_bots(smart)
	if part == "balance":
		seed(7)
		_balance(args[1], int(args[2]) if args.size() > 2 else 120)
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
	check("BORDER" in seen and World.ARENA.has_point(e.position), "удар о край арены")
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

func _boss_rules() -> void:
	var w := fresh()
	w.start_wave(Data.BOSS_WAVE)
	var b := w.boss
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
	for what: String in Boss.LENGTH:
		w.hero.hp = w.hero.max_hp
		w.hero.position = b.position + Vector2(90, 0)
		w.hero.stop()
		b.facing = Vector2.RIGHT
		b._begin(what)
		var count := w.enemies.size()
		run(w, 1.7)
		check(w.hero.hp < w.hero.max_hp or w.enemies.size() > count, "атака хана срабатывает: " + what)
		for m in w.enemies:
			if m != b:
				m.dead = true
		w.shots.clear()
		b.act = ""
		b.rest = 99.0
	for at: Vector2 in [World.ARENA.get_center(), Vector2(90, 120), Vector2(1190, 560)]:
		b.position = w.clamp_pos(at, b.radius)
		w.hero.position = b.position
		w.hero.stop()
		run(w, 0.5)
		check(w.hero.position.distance_to(b.position) > 50.0, "хан не закрывает героя, точка %s" % at)
	b.hp = b.max_hp * 0.4
	run(w, 0.1)
	check(b.phase == 2 and w.dark_to == 1.0, "на половине здоровья начинается вторая фаза")
	foe(w, Vector2(200, 200))
	var state := {"done": 0}
	w.wave_cleared.connect(func(_n: int) -> void: state.done += 1)
	w.hero.hp = w.hero.max_hp
	b.dead = true
	w.step(DT)
	check(state.done == 1 and w.enemies.is_empty() and w.boss == null, "смерть хана завершает забег")
	w.free()

## Боты разного умения: пассивный должен проигрывать, комбинирующий должен иметь шанс.
func _bots(smart: bool) -> void:
	var wins := 0
	var waves := 0
	var time := 0.0
	var stuck := 0
	var met := 0
	var fight := 0.0
	for n in RUNS:
		var w := fresh()
		w.hero.attack_cd = 0.0
		var state := {"done": false}
		w.wave_cleared.connect(func(_n: int) -> void: state.done = true)
		for i in range(1, Data.BOSS_WAVE + 1):
			state.done = false
			w.start_wave(i)
			var t := 0.0
			while not state.done and not w.hero.dead and t < 180.0:
				if smart:
					_play(w)
				w.step(DT)
				w.step_fx(DT)
				t += DT
			time += t
			if i == Data.BOSS_WAVE:
				met += 1
				fight += t
			if t >= 180.0:
				stuck += 1
			if w.hero.dead or t >= 180.0:
				break
			waves += 1
			w.hero.hp = w.heal_after(i)
			w.take_reward(w.roll_draft().pick_random(), -1)
		if waves > 0 and w.wave == Data.BOSS_WAVE and not w.hero.dead:
			wins += 1
		w.free()
	print("бот %s: побед %d/%d, волн в среднем %.1f, забег %.0f с" % ["с комбо" if smart else "пассивный", wins, RUNS, waves / float(RUNS), time / RUNS])
	print("  дошли до хана: %d, бой с ним %.0f с" % [met, fight / maxi(met, 1)])
	check(stuck == 0, "волны не зависают")
	if smart:
		check(wins > 0, "забег проходим")
	else:
		check(wins < RUNS / 10, "стоять на месте невыгодно")

## Только бой с ханом, с набором наград из тренировки.
func _boss_bot(kit := "frost") -> void:
	var wins := 0
	var time := 0.0
	var cracks := 0
	var left := 0.0
	for n in RUNS:
		var w := fresh()
		w.hero.attack_cd = 0.0
		for id: String in Data.PRACTICE_KIT:
			w.take_reward(id)
		w.take_reward(kit)
		w.start_wave(Data.BOSS_WAVE)
		var t := 0.0
		var was_open := false
		while w.boss and not w.hero.dead and t < 240.0:
			_play(w)
			w.step(DT)
			w.step_fx(DT)
			t += DT
			var open := w.boss != null and w.boss.shield <= 0
			if open and not was_open:
				cracks += 1
			was_open = open
		if w.boss == null and not w.hero.dead:
			wins += 1
		elif w.boss:
			left += w.boss.hp / w.boss.max_hp
		if t >= 240.0:
			check(false, "бой с ханом заканчивается")
		time += t
		w.free()
	print("бот против хана: побед %d/%d, бой %.0f с, покров снят %.1f раза, при поражении у хана осталось %.0f%%" % [wins, RUNS, time / RUNS, cracks / float(RUNS), 100.0 * left / maxi(RUNS - wins, 1)])
	check(wins > RUNS / 10 and wins < RUNS * 9 / 10, "хан опасен, но победим")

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
			var out := (from.direction_to(h.position) + h.position.direction_to(World.ARENA.get_center()) * 0.4).normalized()
			h.order_move(w.clamp_pos(h.position + out * 150.0, h.radius))
			return
	if randf() < 0.08:
		_cast_some(w, e, d)
	if d < 150.0:
		var away := e.position.direction_to(h.position)
		away = (away + h.position.direction_to(World.ARENA.get_center()) * 0.8 + away.orthogonal() * 0.5).normalized()
		h.order_move(w.clamp_pos(h.position + away * 120.0, h.radius))
	elif d > 260.0:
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
	Save.trained = false
	var m: Node = load("res://main.tscn").instantiate()
	m.pause_on_blur = false
	add_child(m)
	m.start_run()
	var w: World = m.world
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
	w.queue.clear()
	var e := foe(w, Vector2(900, 250), "brute")
	e.stun_t = 99.0
	h.position = Vector2(300, 400)
	h.stop()
	await _mouse(MOUSE_BUTTON_RIGHT, e.position, true)
	check(h.target == e, "клик по врагу выбирает цель")
	await get_tree().create_timer(0.35).timeout
	check(h.target == null and h.goal.distance_to(e.position) < 5.0, "удержание ведёт героя за курсором")
	await _mouse(MOUSE_BUTTON_RIGHT, e.position, false)
	h.stop()
	await _mouse(MOUSE_BUTTON_LEFT, Vector2(400, 500), true)
	check(h.firing and h.aim_point.distance_to(Vector2(400, 500)) < 5.0, "левая кнопка стреляет в курсор")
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
	await get_tree().create_timer(0.2).timeout
	check(m.screen_name == "draft", "после волны открывается драфт")
	await _key(KEY_1)
	check(w.wave == 2 and h.slots[3] != "", "клавиша 1 берёт награду")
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
	check(h.slots[1] == fresh_id and h.slots[0] == had[0] and w.wave == 3, "способность заменяет выбранный слот")
	h.damage(9999.0)
	await get_tree().create_timer(0.2).timeout
	check(m.screen_name == "end", "после гибели открывается итог")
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
					h.cast(i, h.position + (h.position.direction_to(World.ARENA.get_center()) - dir) * 100.0)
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
	for n: int in Data.NEWCOMER:
		check(Data.WAVES[n - 1].has(Data.NEWCOMER[n]) and not Data.WAVES[n - 2].has(Data.NEWCOMER[n]), "пояснение о враге в волне %d" % n)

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

## godot --headless res://tests/test.tscn -- balance <id>: сила одной способности или награды.
func _balance(id: String, N := 120) -> void:
	var waves := 0
	var beaten := 0
	for n in N:
		var w := fresh()
		w.hero.attack_cd = 0.0
		w.take_reward("frost" if Data.UPGRADES.has(id) or id == "none" else id)
		if Data.UPGRADES.has(id):
			w.take_reward(id)
		var state := {"done": false}
		w.wave_cleared.connect(func(_n: int) -> void: state.done = true)
		for i in range(1, Data.BOSS_WAVE + 1):
			state.done = false
			w.start_wave(i)
			var t := 0.0
			while not state.done and not w.hero.dead and t < 180.0:
				_play(w)
				w.step(DT)
				t += DT
			if not state.done:
				break
			waves += 1
			beaten += 1 if i == Data.BOSS_WAVE else 0
			w.hero.hp = w.heal_after(i)
			w.take_reward(w._roll_upgrade([]))
		w.free()
	print("BAL %-12s волн %.2f, побед %d%%" % [id, waves / float(N), 100 * beaten / N])
