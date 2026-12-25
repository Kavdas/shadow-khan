class_name World
extends Node2D
## Поле боя и все правила. Логика идёт только через step(), поэтому её можно тестировать без окна.

signal leveled
signal chapter_cleared
signal hero_died
signal combo(id: String)
signal mastered(skill: String)
signal forged(item: String)
signal visited(place: String)
## Ярус горы пройден, награды разобраны: время привала и выбора дороги.
signal rested
## Случилось то, что помнит летопись: убит враг, поднята руна, пройдено место.
signal deed(what: String, arg: String)

const ARENA := Rect2(50, 78, 2700, 1560)
const VIEW := Vector2(1280, 720)
## Поединок идёт в середине земли, на солнечном круге. За кругом темно, камера держит в кадре обоих.
const DUEL := Vector2(1360, 560)
## Где на экране можно стоять герою на поединке: полоса босса и способности его не закрывают.
const SAFE := Rect2(170, 236, 940, 354)
const GOLD: Array[Texture2D] = [preload("res://art/gold_1.png"), preload("res://art/gold_2.png"), preload("res://art/gold_3.png")]
const CHEST := preload("res://art/chest.png")
const KUMIS := preload("res://art/kumis.png")
const KAZY := preload("res://art/kazy.png")
const BOULDER := preload("res://art/boulder.png")
const ROLL_R := 38.0
const MAX_DROPS := 220
const SHADE_FIRE := Color(0.62, 0.5, 1.9)
const FIRE := preload("res://art/fire.png")
const FIRE_SMALL := preload("res://art/fire_small.png")
const ARROW := preload("res://art/arrow.png")
const HOOK := preload("res://art/hookhead.png")

var hero: Hero
var enemies: Array[Enemy] = []
var boss: Boss = null
var twin: Boss = null     # второй босс на вершине горы
var ascent: Ascent = null
var pools: Array[Dictionary] = []   # тёмные лужи хана
var pool_tick := 0.0
var dark := 0.0
var dark_to := 0.0
var shots: Array[Dictionary] = []
var walls: Array[Dictionary] = []
var hooks: Array[Dictionary] = []
var sparks := Sparks.new()
var texts: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var rolls: Array[Dictionary] = []     # валуны дэва
## Сколько глав сюжета открыто: дальше бесконечная ночь не заглядывает.
var reached := 3
var slashes: Array[Dictionary] = []   # следы ударов ближнего боя
var beams: Array[Dictionary] = []     # лучи солнца из Кемпир
var strikes: Array[Dictionary] = []   # удары с неба: метка на земле, затем урон
var drops: Array[Dictionary] = []
## Границы боя: вся карта или круг поединка с боссом.
var bounds := ARENA
var cam := Vector2.ZERO
var cam_was := Vector2.ZERO
var slip := Vector2.ZERO
var eye := Vector2.ZERO   # куда смотрит камера на поединке
var chapter := -1   # -1: врагов выпускают только тесты
var t := 0.0        # время орды; на поединке стоит
var boss_at := 0.0
var event_i := 0
var spawn_t := 0.0
var food_t := 20.0
var duel_food := false   # на поединке казы падает один раз, когда герою плохо
var far_t := 0.0
var endless := false
var bosses_met := 0
var forever := false   # отдельный бесконечный режим, а не продолжение главы
var event_at := 0.0
var ground: Floor
## Прокачка: улучшение -> сколько раз взято, способность -> уровень. Хранится, даже если способность заменили.
var talents := {}
var levels := {}
var bag: Array[String] = []
var ranks := {}     # уровень предмета, 1..RANK_MAX
var kit: Array = Data.ABILITIES.keys()   # способности этого персонажа
## Сложность сейчас и самая лёгкая за забег: по второй считаются золото и рекорды.
var difficulty := "normal"
var rated := "normal"
var say := ""        # реплика босса
var say_t := 0.0
## Итоги забега: урон по источникам, счёт комбо и кто сейчас бьёт героя.
var dealt := {}
var combo_count := {}
var cause := "weapon"
var actor := ""
var slayer := ""
var schooled := 0    # сколько опыта мастерства уже выдано за этот забег
var paid := 0       # сколько золота этого забега уже отдано игроку
var sips := 0        # бляшки, собранные с последнего глотка из бурдюка
var finds := 0      # сколько сундуков ждёт выбора предмета
var learned := 0    # сколько улучшений способностей взято за забег
var casts := 0
var ward_t := 0.0   # до готовности плаща
var bell_t := 0.0
var spared := false # оберег предков уже спас героя этой ночью
var trophies := false # попадаются ли в сундуках трофеи за подвиги
var later: Array[Dictionary] = []   # отложенные удары супер-способностей
var news := ""
var news_t := 0.0
var news_args: Array = []
var met := {}
var level := 1
var xp := 0.0
var gold := 0.0
var drafts := 0     # сколько наград ждёт выбора
var kills := 0
var focus: Enemy = null   # цель способностей при игре без мыши
var stop_cd := 0.0
var flow := 4.0
var running := false
var score := 0
var combos := 0
var shake_amt := 0.0
var hitstop := 0.0
var ended := false
## Тесты удаляют погибших сразу: так любая забытая ссылка на врага даёт ошибку, а не проскакивает.
var strict_free := false
var fx := Node2D.new()
## Метки опасных ударов: выше любых вспышек.
var warn := Node2D.new()
## Появление босса: сколько ещё держится его имя на экране.
var intro_t := 0.0
var intro := ""
## Последний удар по боссу: время вязнет, а глава кончается, когда он рассыплется.
var slow_t := 0.0
var farewell := 0.0
const INTRO := 2.6
const FAREWELL := 2.3
var glow := Node2D.new()
var light_tex := Floor.radial(Color.WHITE, Color(1, 1, 1, 0))
var time := 0.0
var mods := {"dmg": 1.0, "cd": 1.0, "speed": 1.0, "hook": 1.0, "burn": 1.0, "wall": 1.0, "push": 1.0, "heal": 0.0,
	"atk": 1.0, "aim": 0.0, "armor": 1.0, "wall_len": 1.0, "slam": 1.0, "frost": 0.0, "leech": 0.0,
	"pierce": 0, "twin": 0, "steam": 1.0, "echo": 0.0, "catalyst": 0.0, "revive": 0, "magnet": 1.0, "greed": 1.0,
	"arrows": 0, "crit": 0.0, "ember": 0, "spirit": 1.0}
## Взятые награды: id -> сколько раз.
var owned := {}
var fields := Fields.new(self)
var spirits := Spirits.new(self)
var snares := Snares.new(self)
var places := Places.new(self)
var scenery := Scenery.new(self)
var shards := Shards.new()
var oaths: Array[String] = []
## Расписание колец и вожаков этой ночи.
var night: Array = []

func _ready() -> void:
	y_sort_enabled = true
	_lay_ground()
	hero = Hero.new()
	hero.setup(self, ARENA.get_center())
	add_child(hero)
	fx.z_index = 10
	fx.draw.connect(_draw_fx)
	add_child(fx)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	glow.z_index = 5
	glow.draw.connect(_draw_glow)
	add_child(glow)
	warn.z_index = 11
	warn.draw.connect(_draw_strikes)
	add_child(warn)
	add_child(Weather.new(self))
	cam_was = _cam_goal()
	cam = cam_was

func _lay_ground() -> void:
	if ground:
		ground.free()
	ground = Floor.new(maxi(chapter, 0))
	add_child(ground)

func _physics_process(delta: float) -> void:
	if farewell > 0.0:
		farewell -= delta
		if farewell <= 0.0:
			chapter_cleared.emit()
	if slow_t > 0.0:
		slow_t -= delta
		delta *= 0.3
	step_fx(delta)
	if hitstop > 0.0:
		hitstop -= delta
	elif running:
		step(delta)
	glow.modulate.a = Save.flash
	queue_redraw()
	warn.queue_redraw()
	fx.queue_redraw()
	glow.queue_redraw()

# --- Ход забега ---

func start_chapter(n: int) -> void:
	chapter = n
	t = 0.0
	event_i = 0
	boss_at = Data.CHAPTERS[n].time
	night = _shuffled(Data.CHAPTERS[n].events, boss_at)
	scenery.build(n)
	_scatter()
	spawn_t = 0.4
	running = true

## Бесконечный режим с самого начала.
func start_forever() -> void:
	forever = true
	endless = true
	chapter = 0
	t = 0.0
	boss_at = Data.FOREVER_STEP
	event_at = Data.EVENT_STEP
	scenery.build(chapter)
	_scatter()
	spawn_t = 0.4
	running = true

## Гора из коротких ярусов.
func start_ascent(stage: int) -> void:
	chapter = 0
	t = 0.0
	boss_at = INF
	night = []
	ascent = Ascent.new(self, stage)
	ascent.start()
	running = true

## Места карты и вокруг них чистая земля.
func _scatter() -> void:
	places.scatter()
	scenery.make_room(places.spots)

## Соседние события одного вида могут поменяться местами, время немного плывёт. Общая сила ночи та же.
func _shuffled(events: Array, end: float) -> Array:
	var out := events.duplicate(true)
	var moved := {}
	for i in out.size():
		for j in range(i + 1, out.size()):
			if out[j][1] != out[i][1]:
				continue
			if not moved.has(i) and randf() < 0.5:
				var was: Array = out[i].slice(2)
				out[i] = out[i].slice(0, 2) + out[j].slice(2)
				out[j] = out[j].slice(0, 2) + was
				moved[j] = true
			break
	for ev: Array in out:
		ev[0] = clampf(ev[0] + randf_range(-12.0, 12.0), 30.0, end - 10.0)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out

## Расписание орды: своё у каждой главы и у бесконечного режима.
func plan() -> Dictionary:
	if ascent:
		return ascent.plan()
	return Data.FOREVER if forever else Data.CHAPTERS[chapter]

## После победы можно остаться: орда растёт дальше, боссы возвращаются.
func go_endless() -> void:
	endless = true
	_open_up()
	boss_at = t + Data.ENDLESS_STEP
	event_at = t + Data.BREATHER + Data.EVENT_STEP
	spawn_t = Data.BREATHER
	_scatter()
	running = true

func minutes_over() -> float:
	return maxf(t - float(plan().time), 0.0) / 60.0 if chapter >= 0 else 0.0

## Поменять сложность можно и посреди забега: новые враги приходят уже по ней.
func set_difficulty(id: String) -> void:
	difficulty = id
	if Data.grade(id) < Data.grade(rated):
		rated = id

func tune(what: String) -> float:
	var k: float = Data.DIFFICULTY[difficulty][what]
	match what:
		"food": return k * (2.2 if "hunger" in oaths else 1.0) * (1.8 if ascent and ascent.has(3) else 1.0)
		"speed": return k * (1.14 if "swift" in oaths or ascent and ascent.danger == "swift" else 1.0) * (1.1 if ascent and ascent.has(7) else 1.0)
		"crowd": return k * (1.2 if "dusk" in oaths else 1.0) * (1.4 if places.curse == "herd" else 1.0) * (1.2 if ascent and ascent.has(4) else 1.0)
		"rage": return 0.98 if "fury" in oaths else k
	return k

## Клятвы даются до начала ночи.
func swear(list: Array) -> void:
	oaths.assign(list)
	if "glass" in oaths:
		hero.max_hp *= 0.7
		hero.hp = hero.max_hp

## Во сколько раз клятвы увеличивают золото.
func vow() -> float:
	var k := 1.0
	for id in oaths:
		k += Data.OATHS[id]
	return k

## На высокой сложности ночь разгорается постепенно, а не бьёт с первой минуты.
func ramp() -> float:
	return lerpf(tune("start"), 1.0, clampf(t / Data.RAMP, 0.0, 1.0))

## Сколько золота забега достанется игроку.
func purse() -> int:
	return int(Data.purse(gold) * Data.DIFFICULTY[rated].gold * vow())

func hp_scale() -> float:
	if chapter < 0:
		return 1.0
	if ascent:
		return tune("foe_hp") * ascent.foe_hp()
	if forever:
		return tune("foe_hp") * ramp() * (1.0 + 0.2 * t / 60.0) * pow(1.42, minutes_over())
	return tune("foe_hp") * ramp() * float(plan().scale) * (1.0 + 0.16 * t / 60.0) * pow(1.28, minutes_over())

## Насколько больнее бьют враги.
func bite() -> float:
	var hard := tune("boss_bite") if boss else tune("foe_bite") * ramp()
	if ascent:
		return hard * ascent.bite()
	if forever:
		return hard * (1.0 + 0.05 * t / 60.0) * pow(1.28, minutes_over())
	return hard * Data.BITE[maxi(chapter, 0)] * pow(1.25, minutes_over())

## Сносит героя вместе с точкой, куда он идёт: стоящего уносит, идущий навстречу держится.
func drift(shift: Vector2) -> void:
	if hero.dash_t > 0.0:
		return
	var was := hero.position
	hero.position = clamp_pos(was + shift, hero.radius)
	if hero.position.distance_to(hero.goal) < 40.0 or was.distance_to(hero.goal) < 12.0:
		hero.goal += hero.position - was

## Музыка боя: у каждого акта своя.
func theme() -> String:
	return "battle" if chapter < Data.ACT_SIZE else "deep" if chapter < Data.ACT_SIZE * 2 else "abyss"

## Поединок: толпа рассеивается, вокруг встаёт стена теней.
func enter_boss(kind: String) -> void:
	for e in enemies:
		if e.haul > 0:
			_take({"what": "gold", "value": e.haul})   # сорока бросает краденое
		e.fled = true
		e.dead = true
	_reap()
	pools.clear()
	strikes.clear()
	rolls.clear()
	beams.clear()
	shots.clear()
	later.clear()
	fields.clear()
	spirits.clear()
	snares.clear()
	walls.clear()
	hooks.clear()
	places.leave()
	var c := ARENA.get_center()
	_close_in(Rect2(c - DUEL / 2, DUEL))
	hero.position = c + Vector2(0, 170)
	eye = c
	hero.stop()
	boss = spawn(kind, c + Vector2(0, -120)) as Boss
	bosses_met += 1
	duel_food = true
	ring(boss.position, 200.0, Color("7d5bd0"))
	if not endless:
		say = "SAY_" + kind
		say_t = 6.0
	intro = kind
	intro_t = INTRO
	Sfx.play("boom")
	Sfx.play("voice_" + kind)
	Sfx.music("boss")
	running = true

## Второй босс встаёт рядом с первым.
func add_twin(kind: String) -> void:
	twin = spawn(kind, bounds.get_center() + Vector2(330, -90)) as Boss
	boss.position.x -= 330.0
	twin.rest += 1.4   # бьют вразнобой
	ring(twin.position, 200.0, Color("7d5bd0"))

## Бой только внутри: камни убраны, факелы стоят по углам.
func _close_in(r: Rect2) -> void:
	bounds = r
	scenery.show_all(false, r.grow(110.0))
	ground.fence(r)

## Снова вся земля.
func _open_up() -> void:
	bounds = ARENA
	scenery.show_all(true)
	ground.fence(Rect2())

func _boss_fell() -> void:
	for e in enemies:
		e.fled = true
		e.dead = true
	_reap()
	boss = null
	pools.clear()
	strikes.clear()
	rolls.clear()
	beams.clear()
	shots.clear()
	hooks.clear()
	dark_to = 0.0
	hero.hp = hero.max_hp
	if chapter < 0:
		return
	intro_t = 0.0
	if ascent and not ascent.last():
		_open_up()
		slow_t = 0.0 if strict_free else 0.7
		Sfx.music(theme())
		ascent.clear()
		return
	if not strict_free:
		slow_t = 0.7
	if endless:
		_open_up()
		boss_at = t + (Data.FOREVER_STEP if forever else Data.ENDLESS_STEP)
		event_at = t + Data.BREATHER + Data.EVENT_STEP * 0.5
		spawn_t = Data.BREATHER
		text(hero.position + Vector2(0, -110), tr("BREATHER"), Color("5fd6b8"), 30, 2.4)
		if forever:
			chapter = bosses_met % reached
			_lay_ground()
			scenery.build(chapter)
		Sfx.music(theme())
		drop("chest", hero.position + Vector2(0, -60), 0)
		_scatter()
	else:
		running = false
		if strict_free:
			chapter_cleared.emit()
		else:
			farewell = FAREWELL

## Вторая половина боя: факелы гаснут.
func darken() -> void:
	dark_to = 1.0
	text(bounds.get_center(), tr("DARK"), Color("c9b8ff"), 38, 1.6)
	shake(10.0)
	Sfx.play("lose")

func crack(e: Enemy, n: int) -> void:
	if e is Boss:
		e.strain(n)

func _step_pools(delta: float) -> void:
	pool_tick -= delta
	for i in range(pools.size() - 1, -1, -1):
		var p := pools[i]
		p.t -= delta
		if p.t <= 0.0:
			pools.remove_at(i)
		elif pool_tick <= 0.0 and hero.position.distance_to(p.pos) < p.r:
			actor = p.get("by", "")
			hurt_hero(5.0)
			pool_tick = 0.5

func puddle(pos: Vector2, r: float, sec: float) -> void:
	pools.append({"pos": clamp_pos(pos, 10.0), "r": r, "t": sec, "c": Color(0.12, 0.4, 0.16), "edge": Color("9fd86b"), "by": actor})

## Плевок ядом: метка, удар и лужа на месте.
func venom(pos: Vector2, r: float, delay: float, dmg: float, stay: float) -> void:
	strike(pos, r, delay, dmg)
	strikes.back().venom = stay

## Железные шипы: сначала метка, потом они торчат из земли и ранят.
func spikes(pos: Vector2, r: float, delay: float, stay: float) -> void:
	strike(pos, r, delay, 12.0)
	strikes.back().iron = stay

## Вспышка луча: только рисунок, попадание считает босс.
func beam(a: Vector2, b: Vector2) -> void:
	beams.append({"a": a, "b": b, "t": 0.28})

func roll(pos: Vector2, vel: Vector2) -> void:
	rolls.append({"pos": clamp_pos(pos, ROLL_R), "vel": vel, "t": 6.0, "bumps": 0, "back": false, "safe": 0.0})

## Способность, что отбрасывает врагов, отбрасывает и валун.
func deflect(reach: float, dir := Vector2.ZERO, half := PI) -> void:
	for o in rolls:
		var to: Vector2 = o.pos - hero.position
		if to.length() < reach + ROLL_R and (dir == Vector2.ZERO or absf(dir.angle_to(to)) <= half + 0.2):
			o.vel = (dir if dir != Vector2.ZERO else to.normalized()) * 640.0
			o.back = true
			o.safe = 0.8
			burst(o.pos, Color("d9b58a"), 8)

func _step_rolls(delta: float) -> void:
	for i in range(rolls.size() - 1, -1, -1):
		var o := rolls[i]
		o.t -= delta
		o.safe -= delta
		var next: Vector2 = o.pos + o.vel * delta
		o.pos = clamp_pos(next, ROLL_R)
		if randf() < 0.5:
			particle(o.pos + Vector2(randf_range(-20, 20), 24), Vector2.ZERO, Color("a8623f"), 0.3)
		if o.pos != next:
			# Отскок от стены: теперь валун опасен и для самого дэва.
			if absf(o.pos.x - next.x) > 0.01:
				o.vel.x *= -1.0
			if absf(o.pos.y - next.y) > 0.01:
				o.vel.y *= -1.0
			o.bumps += 1
			o.back = true
			shake(4.0)
			Sfx.play("hit", 0.6)
		var over: bool = o.t <= 0.0 or o.bumps > 2
		if o.safe <= 0.0 and hero.position.distance_to(o.pos) < ROLL_R + hero.radius * 0.6:
			actor = "dev"
			hurt_hero(30.0)
			o.safe = 0.9
		for e in enemies:
			if over or e.dead or e.position.distance_to(o.pos) > ROLL_R + e.radius:
				continue
			if e is Boss:
				if o.back:
					text(e.position + Vector2(0, -125), tr("RETURNED"), Color("ffe08a"), 27, 1.0)
					hit(e, 90.0)
					e.crack(2)
					over = true
			elif not e.thrown():
				e.launch(o.vel.normalized() * 600.0)
				hit(e, 40.0)
		if over:
			burst(o.pos, Color("a8623f"), 24)
			Sfx.play("boom", 1.2)
			rolls.remove_at(i)

## Метка на земле, через секунду падает камень.
func strike(pos: Vector2, r: float, delay: float, dmg: float) -> void:
	strikes.append({"pos": clamp_pos(pos, 10.0), "r": r, "t": delay, "life": delay, "dmg": dmg, "by": actor})

func _step_strikes(delta: float) -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var s := strikes[i]
		s.t -= delta
		if s.t > 0.0:
			continue
		strikes.remove_at(i)
		actor = s.by
		if s.has("venom"):
			puddle(s.pos, s.r * 0.9, s.venom)
			burst(s.pos, Color("9fd86b"), 10)
			Sfx.play("hit", 1.4)
		elif s.has("iron"):
			pools.append({"pos": s.pos, "r": s.r * 0.9, "t": s.iron, "c": Color(0.12, 0.14, 0.18), "edge": Color("aaa6bd"), "iron": true, "by": s.by})
			burst(s.pos, Color("aaa6bd"), 6)
			Sfx.play("hit", 0.8)
		elif s.has("ember"):
			pools.append({"pos": s.pos, "r": s.r * 0.8, "t": s.ember, "c": Color(0.45, 0.14, 0.05), "edge": Color("ff8a3d"), "by": s.by})
			burst(s.pos, Color("ff8a3d"), 14)
			Sfx.play("boom", 1.5)
		else:
			ring(s.pos, s.r, Color("d9b58a"))
			burst(s.pos, Color("6d6a85"), 14)
			shake(5.0)
			Sfx.play("hit", 0.6)
		if hero.position.distance_to(s.pos) < s.r + hero.radius * 0.4:
			hurt_hero(s.dmg)

func step(delta: float) -> void:
	flow = minf(flow + 4.0 * delta, 4.0)
	ward_t = maxf(ward_t - delta, 0.0)
	bell_t = maxf(bell_t - delta, 0.0)
	Sfx.heat = 1.0 if boss else clampf((enemies.size() - 12) / 55.0, 0.0, 1.0)
	if ascent:
		ascent.step(delta)
	_step_horde(delta)
	_step_food(delta)
	_step_pools(delta)
	_step_strikes(delta)
	cause = "clash"
	_step_rolls(delta)
	places.step(delta)
	cause = "weapon"
	hero.step(delta)
	cause = "wall"
	_step_walls(delta)
	cause = "hook"
	_step_hooks(delta)
	_step_later(delta)
	fields.step(delta)
	spirits.step(delta)
	snares.step(delta)
	cause = "clash"
	for e in enemies.duplicate():
		actor = e.kind
		e.step(delta)
	_step_collisions()
	_step_shots(delta)
	cause = "combo"
	_step_powder()
	if twin and twin.dead:
		twin = null
	elif twin and boss.dead:
		boss = twin
		twin = null
	var boss_fell := boss != null and boss.dead
	_reap()
	_step_drops(delta)
	if hero.dead:
		if not ended:
			ended = true
			slayer = actor
			running = false
			hero_died.emit()
		return
	if boss_fell:
		_boss_fell()
	if (drafts > 0 or finds > 0) and running:
		running = false
		leveled.emit()
	elif ascent and ascent.state == "rest" and running:
		running = false
		rested.emit()

func spawn(kind: String, pos: Vector2) -> Enemy:
	var big := kind in Data.BOSSES
	var e: Enemy = Boss.new() if big else Enemy.new()
	var hp := hp_scale()
	if big:
		# Первый босс главы идёт по своей таблице, в бесконечной ночи они крепнут.
		hp = pow(1.35, minutes_over()) if endless else 1.0
		if forever:
			# Ранний босс слабее: к нему герой приходит с меньшим набором наград.
			hp = (0.3 + 0.085 * t / 60.0) * pow(1.15, minutes_over())
		if ascent:
			hp = ascent.boss_hp(kind)
		hp *= tune("boss_hp")
	e.setup(self, kind, pos, hp)
	enemies.append(e)
	add_child(e)
	if kind in Data.NEWCOMERS and not met.has(kind):
		tell(kind)
	return e

## Подсказка справа от способностей, каждая один раз за забег.
func tell(id: String, args: Array = []) -> void:
	if met.has(id):
		return
	met[id] = true
	news = id
	news_args = args
	news_t = 9.0

## Точка сразу за краем экрана.
func spawn_pos() -> Vector2:
	var best := hero.position
	var best_d := -1.0
	for i in 10:
		var side := randi() % 4
		var p := hero.position + Vector2(randf_range(-700, 700), 420.0 if side == 0 else -420.0)
		if side > 1:
			p = hero.position + Vector2(700.0 if side == 2 else -700.0, randf_range(-420, 420))
		p = clamp_pos(p, 30.0)
		var d := ((p - hero.position) / Vector2(700, 420)).abs()
		var k := maxf(d.x, d.y)
		if k > 0.98:
			return p
		if k > best_d:
			best_d = k
			best = p
	return best

func _pick_kind() -> String:
	var mix := {}
	for part: Array in plan().mix:
		if t >= part[0]:
			mix = part[1]
	mix = mix.duplicate()
	if forever and chapter >= Data.ACT_SIZE:
		# На землях нижнего мира к толпе присоединяются его жители.
		mix.merge({"viper": 1.2, "mirage": 1.2, "claw": 0.8} if chapter < 2 * Data.ACT_SIZE else {"ironclad": 1.2, "moth": 4.0, "claw": 1.0})
	for shooter: Array in [["archer", Data.ARCHER_MAX], ["viper", Data.VIPER_MAX], ["ironclad", Data.IRON_MAX], ["magpie", Data.MAGPIE_MAX], ["claw", Data.CLAW_MAX],
			["horseman", Data.HORSEMAN_MAX], ["banner", Data.BANNER_MAX]]:
		if mix.has(shooter[0]) and enemies.filter(func(e: Enemy) -> bool: return e.kind == shooter[0] and not e.dead).size() >= shooter[1]:
			mix.erase(shooter[0])
	var total := 0.0
	for kind: String in mix:
		total += mix[kind]
	var roll := randf() * total
	for kind: String in mix:
		roll -= mix[kind]
		if roll <= 0.0:
			return kind
	return mix.keys()[0]

func _step_horde(delta: float) -> void:
	news_t = maxf(news_t - delta, 0.0)
	if chapter < 0 or boss != null:
		return
	var c := plan()
	t += delta
	if t >= boss_at - 1.5:
		# Перед боссом золото и сундуки с карты слетаются к герою.
		for d in drops:
			d.pull = d.pull or d.what in ["gold", "chest"]
	if t >= boss_at:
		var first := 0 if forever else Data.BOSSES.find(c.boss)
		enter_boss(Data.BOSSES[(first + bosses_met) % (reached if forever else maxi(reached, chapter + 1))])
		return
	while event_i < night.size() and t >= night[event_i][0]:
		_event(night[event_i])
		event_i += 1
	if endless and t >= event_at and boss_at - t > 12.0:
		event_at = t + Data.EVENT_STEP
		_endless_event()
	var k := minf(t / c.time, 1.0)
	var limit := lerpf(c.crowd[0], c.crowd[1], k) * tune("crowd") + minf(minutes_over() * 6.0, 30.0)
	spawn_t -= delta
	if spawn_t <= 0.0:
		# Пока врагов мало, они прибывают вдвое быстрее: сильному герою тоже есть чем заняться.
		var rate := lerpf(c.rate[0], c.rate[1], k) * tune("crowd") * (2.0 if enemies.size() < limit * 0.35 else 1.0)
		if forever:
			rate *= 1.0 + 0.1 * t / 60.0
		spawn_t = 1.0 / rate
		if enemies.size() < limit:
			var e := spawn(_pick_kind(), spawn_pos())
			e.siege = ascent != null and ascent.fire != null and randf() < 0.6
	# Отставшие появляются снова с другой стороны.
	far_t -= delta
	if far_t <= 0.0:
		far_t = 0.5
		for e in enemies:
			# Вожак никуда не переносится: он отмечен на карте.
			if not e.elite and e.post == 0 and not e.thrown() and e.position.distance_to(hero.position) > 1050.0:
				e.position = spawn_pos()
				e.last_pos = e.position

## Чем дольше ночь, тем плотнее кольца и чаще вожаки.
func _endless_event() -> void:
	if randf() < 0.45:
		_event([t, "elite", ["raider", "wolf", "guard", "brute", "shaman"].pick_random()])
		return
	var kind: String = ["shade", "bones", "wolf", "imp"].pick_random()
	var n := mini(10 + int(t / 60.0) * 2, 34)
	_event([t, "ring", kind, n if kind in ["shade", "bones"] else mini(n / 2 + 1, 14)])

## Вожак приходит издалека: до сундука можно дойти по карте самому.
func _lair() -> Vector2:
	var best := spawn_pos()
	for i in 12:
		var p := Vector2(randf_range(ARENA.position.x, ARENA.end.x), randf_range(ARENA.position.y, ARENA.end.y))
		var d := p.distance_to(hero.position)
		if d > 850.0 and d < 1300.0:
			return clamp_pos(p, 40.0)
	return best

func _event(ev: Array) -> void:
	if ev[1] == "elite":
		var e := spawn(ev[2], _lair())
		e.make_elite()
		if "pack" in oaths:
			# Клятва стаи: второй вожак без сундука.
			var twin := spawn(ev[2], clamp_pos(e.position + Vector2(90, 40), 40.0))
			twin.make_elite()
			twin.poor = true
		text(hero.position + Vector2(0, -150), tr("ELITE"), Color("f2c14e"), 30, 1.6)
		if Save.trained:
			tell("elite")
		Sfx.play("lose", 1.4)
		return
	text(hero.position + Vector2(0, -150), tr("SURROUND"), Color("ff6b6b"), 30, 1.6)
	Sfx.play("lose", 1.2)
	for i in int(ev[3]):
		var d := Vector2.from_angle(TAU * i / float(ev[3]))
		var p := hero.position + d * 430.0
		if ARENA.grow(-30.0).has_point(p):
			spawn(ev[2], p)
			ring(p, 30.0, Color("7d5bd0"))

# --- Добыча ---

## Казы лежит по карте. Раненому оно появляется раньше и ближе, на поединке один раз.
func _step_food(delta: float) -> void:
	if chapter < 0:
		return
	var low := hero.hp < hero.max_hp * Data.FOOD_LOW
	if boss:
		if low and duel_food:
			duel_food = false
			var spot := bounds.get_center() * 2.0 - hero.position
			drop("kazy", spot.clamp(bounds.position + Vector2(90, 70), bounds.end - Vector2(90, 70)), 0)
		return
	food_t -= delta * (2.0 if low else 1.0)
	if food_t > 0.0:
		return
	food_t = Data.FOOD_STEP * tune("food")
	var lying := drops.filter(func(d: Dictionary) -> bool: return d.what == "kazy")
	if lying.size() >= Data.FOOD_MAX:
		if not low:
			return
		# Раненому переносим самое далёкое казы поближе.
		lying.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.pos.distance_to(hero.position) > q.pos.distance_to(hero.position))
		drops.erase(lying[0])
	var at := hero.position
	for i in 20:
		at = hero.position + Vector2.from_angle(randf() * TAU) * (randf_range(300, 480) if low else randf_range(500, 1100))
		if ARENA.grow(-60.0).has_point(at):
			break
	drop("kazy", at.clamp(ARENA.position + Vector2(60, 60), ARENA.end - Vector2(60, 60)), 0)
	if Save.trained and (low or news_t <= 0.0):
		tell("kazy")

func drop(what: String, pos: Vector2, value: int) -> void:
	if what == "gold" and drops.size() >= MAX_DROPS:
		# Золота на земле слишком много: добавляем цену к уже лежащей бляшке.
		var d: Dictionary = drops[randi() % drops.size()]
		if d.what == "gold":
			d.value += value
			return
	drops.append({"what": what, "pos": clamp_pos(pos, 14.0), "value": value, "pull": false, "v": 120.0})

func _loot(e: Enemy) -> void:
	var worth := int(Data.ENEMIES[e.kind].xp)
	if e is Boss:
		return
	if e.haul > 0:
		# Сорока возвращает всё украденное и немного своего.
		drop("gold", e.position, e.haul + 3)
	if e.kind in Data.LAIR:
		drop("chest", e.position + Vector2(-24, 0), 0)
		drop("chest", e.position + Vector2(24, 0), 0)
	elif e.elite:
		if not e.poor:
			drop("chest", e.position, 0)
		drop("kumis", e.position + Vector2(30, 10), 0)
		worth *= 4
	elif randf() < 0.012:
		drop("kumis", e.position, 0)
	if worth > 0:
		drop("gold", e.position + Vector2(randf_range(-8, 8), randf_range(-8, 8)), worth)

func _step_drops(delta: float) -> void:
	var reach: float = 95.0 * mods.magnet
	for i in range(drops.size() - 1, -1, -1):
		var d := drops[i]
		var dist: float = d.pos.distance_to(hero.position)
		# Здоровый герой казы не трогает: оно останется на потом.
		if d.what == "kazy" and hero.hp > hero.max_hp - 5.0:
			d.pull = false
			d.v = 120.0
			continue
		if not d.pull and dist < reach:
			d.pull = true
		if d.pull:
			d.v += 1500.0 * delta
			d.pos = d.pos.move_toward(hero.position, d.v * delta)
			if dist < 24.0:
				drops.remove_at(i)
				_take(d)

func _take(d: Dictionary) -> void:
	match d.what:
		"gold":
			var worth: float = d.value * mods.greed
			gold += worth
			xp += worth
			Sfx.play("coin", 1.0 + 0.4 * xp / Data.xp_need(level))
			if gear("flask"):
				sips += 1
				if sips >= int(by_rank("flask", [5, 4, 3])):
					sips = 0
					hero.hp = minf(hero.max_hp, hero.hp + 1.0)
			while xp >= Data.xp_need(level):
				xp -= Data.xp_need(level)
				level += 1
				drafts += 1
				ring(hero.position, 150.0, Color("f2c14e"))
				Sfx.play("win", 1.6)
		"kumis":
			hero.hp = minf(hero.max_hp, hero.hp + 30.0)
			text(hero.position + Vector2(0, -50), "+30", Color("9fd86b"), 20)
			Sfx.play("drum", 1.8)
		"kazy":
			var heal := minf(hero.max_hp * Data.FOOD_HEAL * (0.5 if places.curse == "thirst" else 1.0), hero.max_hp - hero.hp)
			hero.hp += heal
			text(hero.position + Vector2(0, -50), "+%d" % roundi(heal), Color("9fd86b"), 27, 1.0)
			ring(hero.position, 70.0, Color("9fd86b"))
			Sfx.play("drum", 1.6)
			deed.emit("kazy", "")
		"chest":
			finds += 1
			for other in drops:
				other.pull = other.pull or other.what != "kazy"
			ring(hero.position, 220.0, Color("f2c14e"))
			burst(hero.position, Color("f2c14e"), 24)
			Sfx.play("combo", 0.8)

## Никто не должен помнить погибшего врага: его объект сейчас удалят.
func _forget(e: Enemy) -> void:
	hero.dash_hits.erase(e)
	if focus == e:
		focus = null
	hooks = hooks.filter(func(h: Dictionary) -> bool: return h.e != e)
	for s in shots:
		s.seen.erase(e)
	for other in enemies:
		other.impacted.erase(e)

func _reap() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.dead:
			if not e.fled:
				if not e.hollow:
					kills += 1
					deed.emit("kill", e.kind)
					if e is Boss:
						deed.emit("boss", e.kind)
					if e.elite:
						deed.emit("elite", "")
					score += int(Data.ENEMIES[e.kind].score) * (5 if e.elite else 1)
					_loot(e)
				hero.hp = minf(hero.max_hp, hero.hp + mods.leech)
				spirits.smell_blood(e.position)
				if e.mark_t > 0.0:
					_hunt(e)
				if e.burn_t > 0.0 and gear("flint"):
					# Кремень: горящий враг после смерти взрывается и поджигает соседей.
					ring(e.position, 90.0, Color("ff8a3d"))
					cause = "gear"
					area(e.position, 90.0, by_rank("flint", [12.0, 17.0, 22.0]) * mods.dmg, _kindle)
			if e is Boss and not e.fled and not strict_free:
				add_child(Finale.new(self, e))
				Sfx.play("voice_" + e.kind, 0.72)
			else:
				if seen_by_cam(e.position, 40.0):
					shards.shatter(e, 12 if e.fled else 18 if enemies.size() > 30 else 34, e.push_vel)
				burst(e.position, e.color, 4 if enemies.size() > 30 else 8)
				Sfx.play("die")
			if hero.target == e:
				hero.stop()
			enemies.remove_at(i)
			_forget(e)
			if strict_free:
				e.free()
			else:
				e.queue_free()

# --- Помощники ---

func clamp_pos(p: Vector2, r: float) -> Vector2:
	return keep_in(scenery.push(p, r), r)

## Только край карты или круга, без камней.
func keep_in(p: Vector2, r: float) -> Vector2:
	return p.clamp(bounds.position + Vector2(r, r), bounds.end - Vector2(r, r))

## Обычный шаг: камень обходят, а не упираются в него.
func walk(was: Vector2, next: Vector2, r: float) -> Vector2:
	if scenery.at(next, r).is_empty():
		return keep_in(next, r)
	return clamp_pos(scenery.slide(was, next, r), r)

func burn_dps() -> float:
	return 8.0 * mods.burn

func nearest_enemy(p: Vector2, reach: float, skip := {}) -> Enemy:
	var best: Enemy = null
	var best_d := reach
	for e in enemies:
		var d := e.position.distance_to(p)
		if not e.dead and not e.gone and not e.asleep and d < best_d and not skip.has(e):
			best = e
			best_d = d
	return best

func hit(e: Enemy, amount: float) -> void:
	if e.gone:
		return
	var before := e.hp
	if places.on("rage"):
		amount *= 2.0
	if e.mark_t > 0.0:
		amount *= 1.5 + 0.25 * tal("mark_dmg")
	if e.chill_t > 0.0:
		amount *= 1.0 + mods.frost + (by_rank("shard", [0.15, 0.25, 0.35]) if gear("shard") else 0.0)
	if e.stun_t > 0.0 and gear("lasso"):
		amount *= 1.0 + by_rank("lasso", [0.15, 0.22, 0.3])
	if gear("bead"):
		amount *= by_rank("bead", [1.12, 1.18, 1.24])
	if gear("paw") and (e.elite or e is Boss or e.kind in Data.LAIR):
		amount *= by_rank("paw", [1.1, 1.15, 1.2])
	var crit := crit_chance()
	if crit > 0.0 and randf() < crit:
		amount *= 2.0
		burst(e.position, Color("fff0a8"), 4)
		if "wolf" in bag and flow >= 1.0:
			flow -= 1.0
			hero.hp = minf(hero.max_hp, hero.hp + 1.5)
	e.damage(amount)
	count_hit(cause, before - e.hp)
	_number(e, before - e.hp)

## Частые удары по одному врагу складываются в одно число: оно растёт, а не засыпает толпу цифрами.
func _number(e: Enemy, amount: float) -> void:
	if not Save.numbers or amount <= 0.0:
		return
	var at := e.position + Vector2(0, -e.radius - 18)
	if e.num.get("t", 0.0) > 0.0:
		e.num.sum += amount
		e.num.pos = at.lerp(e.num.pos, 0.7)
	elif texts.size() < 30:
		text(at, "", Color("fff1d0"), 16)
		e.num = texts.back()
		e.num.sum = amount
	else:
		return
	e.num.t = 0.7
	e.num.s = str(maxi(roundi(e.num.sum), 1))
	e.num.size = 28 if e.num.sum >= 60.0 else 16
	e.num.c = Color("ffc94d") if e.num.sum >= 60.0 else Color("fff1d0")

func count_hit(what: String, amount: float) -> void:
	if amount > 0.0:
		dealt[what] = dealt.get(what, 0.0) + amount

## Доля урона оружия, которая проходит сквозь броню.
func plate(e: Enemy) -> float:
	if not e.plated():
		return 1.0
	burst(e.position, Color("aaa6bd"), 2)
	return Enemy.PLATE

func hurt_hero(amount: float) -> void:
	if hero.dead or hero.dash_t > 0.0:
		return
	if gear("scarf") and randf() < by_rank("scarf", [0.1, 0.14, 0.18]):
		text(hero.position + Vector2(0, -50), tr("DODGED"), Color("5fd6b8"), 20)
		if "steppe" in bag:
			# Дух степи: промахнувшийся враг и все рядом с ним глохнут.
			ring(hero.position, 140.0, Color("5fd6b8"))
			area(hero.position, 140.0, 0.0, daze.bind(1.0))
		return
	if gear("cloak") and ward_t <= 0.0:
		ward_t = by_rank("cloak", [14.0, 11.0, 8.0])
		text(hero.position + Vector2(0, -50), tr("WARDED"), Color("8fdcff"), 20)
		ring(hero.position, 60.0, Color("8fdcff"))
		Sfx.play("frost", 1.4)
		if "samruk" in bag:
			_toll(true)
		return
	amount *= mods.armor * bite() * (1.4 if places.curse == "frail" else 1.0) * (1.1 if gear("bead") else 1.0)
	if gear("buckler") and hero.hp > hero.max_hp * 0.7:
		amount *= by_rank("buckler", [0.85, 0.78, 0.7])
	amount = spirits.absorb(amount)
	if amount <= 0.0:
		return
	hero.damage(amount)
	if hero.dead and gear("amulet") and not spared:
		spared = true
		_revive(by_rank("amulet", [0.3, 0.45, 0.6]))
	elif hero.dead and mods.revive > 0:
		mods.revive -= 1
		_revive(0.5)
	if gear("bell") and bell_t <= 0.0:
		_toll("samruk" in bag)
	shake(7.0)
	Sfx.play("hurt")
	text(hero.position + Vector2(0, -40), "-%d" % roundi(amount), Color("ff6b6b"), 20)

## Колокол: ударная волна вокруг героя. Доспех Самрука ещё и поджигает.
func _toll(fire: bool) -> void:
	bell_t = by_rank("bell", [8.0, 6.5, 5.0])
	ring(hero.position, 190.0, Color("ffb347"))
	Sfx.play("drum", 1.2)
	for e in enemies:
		if not e.dead and e.position.distance_to(hero.position) < 190.0 + e.radius:
			e.launch(hero.position.direction_to(e.position) * 750.0 * mods.push)
	if fire:
		cause = "gear"
		area(hero.position, 190.0, 30.0 * mods.dmg, _kindle)

func _kindle(e: Enemy) -> void:
	if e.chill_t <= 0.0:
		ignite(e)

## Один раз за забег: половина здоровья и круг пустоты вокруг.
func _revive(share: float) -> void:
	hero.dead = false
	hero.hp = hero.max_hp * share
	text(hero.position + Vector2(0, -80), tr("REVIVED"), Color("ffb347"), 28, 1.8)
	ring(hero.position, 260.0, Color("ffb347"))
	Sfx.play("win")
	for e in enemies:
		if not e.dead and e.position.distance_to(hero.position) < 260.0:
			e.launch(hero.position.direction_to(e.position) * 800.0)
	# Только помечаем: метод вызывается и во время обхода списка стрел.
	for s in shots:
		if not s.ours:
			s.t = 0.0

## Помеченный враг взрывается, делится огнём или льдом и передаёт метку.
func _hunt(src: Enemy) -> void:
	cause = "combo"
	score_combo("HUNT", src.position, 15)
	var reach := 115.0 * up("mark_area", 0.3) * wide()
	ring(src.position, reach, Color("ff6b6b"))
	Sfx.play("boom")
	var next: Enemy = null
	for e in enemies:
		if e == src or e.dead or e.position.distance_to(src.position) > reach + e.radius:
			continue
		hit(e, 26.0 * mods.dmg)
		if src.burn_t > 0.0:
			ignite(e)
		elif src.chill_t > 0.0:
			chill(e)
	next = nearest_enemy(src.position, 420.0, {src: true})
	if next:
		next.mark_t = 4.5
		bolts.append({"a": src.position, "b": next.position, "t": 0.22})

func score_combo(id: String, pos: Vector2, points: int) -> void:
	combos += 1
	combo_count[id] = int(combo_count.get(id, 0)) + 1
	score += points
	# Лечение и ускорение от комбо не чаще четырёх раз в секунду: супер-способности дают их сотнями.
	if flow >= 1.0:
		flow -= 1.0
		hero.hp = minf(hero.max_hp, hero.hp + mods.heal)
		hero.hurry(mods.catalyst)
	_combo_text(id, pos)
	# В толпе комбо идут одно за другим: замирание не чаще раза в полсекунды.
	if stop_cd <= 0.0:
		hitstop = 0.045
		stop_cd = 0.5
	shake(5.0)
	Sfx.play("combo", 1.0 + 0.05 * (combos % 6))
	combo.emit(id)

## Одинаковые комбо считаются в одной надписи, разных на экране не больше трёх: иначе за ними не видно героя.
func _combo_text(id: String, pos: Vector2) -> void:
	var live := texts.filter(func(o: Dictionary) -> bool: return o.has("id"))
	for o in live:
		if o.id == id:
			o.n += 1
			o.s = "%s x%d" % [tr("C_" + id), o.n]
			o.t = maxf(o.t, 0.7)
			return
	if live.size() >= (2 if id in ["IMPACT", "BORDER"] else 3):
		return
	text(pos + Vector2(0, -46 - 25 * live.size()), tr("C_" + id), Color("ffc94d"), 22, 1.0)
	texts[-1].id = id
	texts[-1].n = 1

# --- Реакции статусов ---

func ignite(e: Enemy) -> void:
	if e.kind == "imp":
		# Порох вспыхивает, даже если сам удар уже убил шайтана.
		e.primed = true
		return
	if e.dead:
		return
	if e.chill_t > 0.0:
		steam(e)
		return
	if e.burn_t <= 0.0 and e.thrown():
		score_combo("FIREHOOK", e.position, 15)
	if e.burn_t <= 0.0:
		crack(e, 1)
	e.burn_t = 4.0

func chill(e: Enemy) -> void:
	if e.dead:
		return
	if e.burn_t > 0.0:
		steam(e)
		return
	e.chill_t = 4.0

func steam(src: Enemy) -> void:
	src.burn_t = 0.0
	src.chill_t = 0.0
	# Иначе вихрь с огнём взрывал бы врага каждый кадр.
	if src.steam_t > 0.0:
		return
	src.steam_t = 0.8
	score_combo("STEAM", src.position, 30)
	var reach: float = 130.0 * mods.steam
	var storm := "storm" in bag
	ring(src.position, reach, Color("e6f6ff"))
	burst(src.position, Color("e6f6ff"), 22)
	Sfx.play("boom")
	var was := cause
	cause = "combo"
	for e in enemies:
		if not e.dead and e.position.distance_to(src.position) < reach + e.radius:
			hit(e, 34.0 * mods.dmg * mods.steam * (2.0 if storm else 1.0))
			crack(e, 2)
			if storm and e != src:
				_kindle(e)
			if e != src:
				e.launch(src.position.direction_to(e.position) * 420.0)
	cause = was

func border_slam(e: Enemy) -> void:
	e.push_vel = Vector2.ZERO
	e.stun_t = 0.7
	var was := cause
	cause = "clash"
	hit(e, 16.0 * mods.dmg * mods.slam)
	cause = was
	burst(e.position, Color("d9b58a"), 10)
	Sfx.play("rock")
	score_combo("BORDER", e.position, 10)

func impact(a: Enemy, b: Enemy) -> void:
	a.impacted[b] = true
	b.impacted[a] = true
	var dmg: float = 20.0 * mods.dmg * mods.slam
	var id := "IMPACT"
	if a.chill_t > 0.0 or b.chill_t > 0.0:
		dmg *= 1.8
		id = "SHATTER"
	var spread := (a.burn_t > 0.0) != (b.burn_t > 0.0)
	hit(a, dmg)
	hit(b, dmg)
	for e: Enemy in [a, b]:
		if e is Boss and e.gag():
			continue
		if e is Boss and e.kind in ["stone", "khan"]:
			e.crack(2 if e.firm_t <= 0.0 else 1)   # их слабость: брошенные в них воины
		else:
			crack(e, 2)
	Sfx.play("hit")
	burst((a.position + b.position) / 2.0, Color("fff1d0"), 8)
	if not b.hooked:
		b.cancel()
		b.shove(a.position.direction_to(b.position) * 260.0)
		b.stun_t = maxf(b.stun_t, 0.4)
	a.push_vel *= 0.6
	score_combo("SPREAD" if spread and id == "IMPACT" else id, b.position, 12)
	for e: Enemy in [a, b]:
		if e.kind == "imp":
			e.primed = true
	if spread:
		ignite(b if a.burn_t > 0.0 else a)

## Взрыв шайтана. Вызванный игроком бьёт только врагов, свой собственный ещё и героя.
func blast(src: Enemy, by_hero: bool) -> void:
	if src.blown:
		return
	src.blown = true
	src.dead = true
	ring(src.position, Enemy.BLAST_R * 1.2, Color("f2c14e"))
	burst(src.position, Color("e0523f"), 26)
	burst(src.position, Color("fff0a8"), 10)
	shake(6.0)
	Sfx.play("boom")
	if by_hero:
		score_combo("POWDER", src.position, 20)
	elif hero.position.distance_to(src.position) < Enemy.BLAST_R + hero.radius * 0.5:
		hurt_hero(15.0)
	for e in enemies:
		if e == src or e.dead or e.position.distance_to(src.position) > Enemy.BLAST_R + e.radius:
			continue
		hit(e, 34.0 * (mods.dmg if by_hero else 1.0))
		if by_hero:
			crack(e, 2)
			ignite(e)
			e.launch(src.position.direction_to(e.position) * 420.0)

## Подожжённые шайтаны взрываются по цепочке, пока есть кому.
func _step_powder() -> void:
	var again := true
	while again:
		again = false
		for e in enemies:
			if e.primed and not e.blown:
				blast(e, true)
				again = true

## Бубен шамана лечит раненых рядом. Возвращает false, если лечить некого.
func heal_pack(src: Enemy) -> bool:
	var any := false
	for e in enemies:
		if e.dead or e is Boss or e.hp >= e.max_hp or e.position.distance_to(src.position) > Enemy.HEAL_R:
			continue
		any = true
		e.hp = minf(e.max_hp, e.hp + 20.0)
		text(e.position + Vector2(0, -e.radius - 18), "+20", Color("9fd86b"), 16)
	if any:
		ring(src.position, Enemy.HEAL_R, Color("8fbf5a"))
		Sfx.play("drum", 1.5)
	return any

func trample(brute: Enemy) -> void:
	for e in enemies:
		if e != brute and not e.dead and not brute.impacted.has(e) and e.position.distance_to(brute.position) < e.radius + brute.radius:
			brute.impacted[e] = true
			hit(e, 18.0)
			e.launch(brute.aim.rotated(randf_range(-0.7, 0.7)) * 480.0)

# --- Способности ---

func tal(id: String) -> int:
	return int(talents.get(id, 0))

## Множитель от улучшения: 1 + step за каждое взятое.
func up(id: String, step: float) -> float:
	return 1.0 + step * tal(id)

func skill_level(id: String) -> int:
	return int(levels.get(id, 1))

func is_super(id: String) -> bool:
	return skill_level(id) >= Data.SKILL_MAX

# --- Предметы ---

## Действует ли предмет: сам по себе или внутри легендарного.
func gear(id: String) -> bool:
	return id in bag or Data.recipe_of(id) in bag

## Уровень предмета. Легендарный считается за обе свои половины.
func rank(id: String) -> int:
	if id in bag:
		return int(ranks.get(id, 2 if id in Data.RECIPES else 1))
	var whole := Data.recipe_of(id)
	return rank(whole) if whole != "" and whole in bag else 0

func by_rank(id: String, values: Array) -> float:
	return values[clampi(rank(id), 1, Data.RANK_MAX) - 1]

## До супер-версии остался шаг, но своего предмета у героя нет.
func lacks_key(skill: String) -> bool:
	return skill_level(skill) == Data.SKILL_MAX - 1 and rank(Data.KEYS[skill]) == 0

func crit_chance() -> float:
	return mods.crit + (by_rank("fang", [0.08, 0.12, 0.16]) if gear("fang") else 0.0)

## Насколько шире область способностей.
func wide() -> float:
	return by_rank("staff", [1.08, 1.14, 1.2]) if gear("staff") else 1.0

## Урон способностей вместе с родовым камнем.
func spell() -> float:
	return mods.dmg * (1.0 + learned * (by_rank("stone", [0.01, 0.015, 0.02]) if gear("stone") else 0.0))

## Соединится ли предмет с тем, что уже в сумке.
func merges(id: String) -> bool:
	return id in Data.ITEMS and Data.partner_of(id) in bag

## Встанет ли предмет в сумку, не вытесняя другой.
func fits(id: String) -> bool:
	return bag.size() < Data.BAG or id in bag or merges(id)

func take_item(id: String, slot := -1) -> void:
	if id in bag:
		ranks[id] = mini(rank(id) + 1, Data.RANK_MAX)
		text(hero.position + Vector2(0, -90), tr("ITEM_LEVEL") % [tr(id), rank(id)], Color("8fdcff"), 27, 1.8)
		ring(hero.position, 160.0, Color("8fdcff"))
	elif merges(id):
		var made := Data.recipe_of(id)
		var other := Data.partner_of(id)
		ranks[made] = mini(rank(other) + 1, Data.RANK_MAX)
		bag[bag.find(other)] = made
		ranks.erase(other)
		text(hero.position + Vector2(0, -90), tr(made), Color("ffb347"), 33, 2.2)
		ring(hero.position, 260.0, Color("ffb347"))
		burst(hero.position, Color("ffb347"), 40)
		Sfx.play("win", 1.2)
		forged.emit(made)
	elif slot >= 0 and slot < bag.size():
		ranks.erase(bag[slot])
		bag[slot] = id
	elif bag.size() < Data.BAG:
		bag.append(id)

## Чаще попадаются вторая половина пары, предметы из сумки и те, что нужны твоим способностям.
func roll_finds() -> Array[String]:
	var pool := {}
	for id: String in Data.ITEMS:
		if not gear(id):
			var wanted := hero.slots.any(func(a: String) -> bool: return a != "" and Data.KEYS[a] == id)
			pool[id] = (2.0 if merges(id) else 1.0) * (2.5 if wanted else 1.0)
	if trophies:
		for id: String in Chronicle.trophies():
			if id not in bag:
				pool[id] = 1.0
	for id in bag:
		if rank(id) < Data.RANK_MAX:
			pool[id] = 3.5
	var out: Array[String] = []
	while out.size() < 3 and not pool.is_empty():
		var total := 0.0
		for w: float in pool.values():
			total += w
		var pick := randf() * total
		var got: String = pool.keys()[-1]
		for id: String in pool:
			pick -= pool[id]
			if pick <= 0.0:
				got = id
				break
		pool.erase(got)
		out.append(got)
	return out

## Отзывается на каждую способность, которую применил игрок.
func cast_done(slot: int, id: String, dir: Vector2, at: Vector2) -> void:
	casts += 1
	if gear("hourglass"):
		hero.hurry(by_rank("hourglass", [0.2, 0.3, 0.4]), slot)
	if gear("bone"):
		hero.rush_t = by_rank("bone", [1.5, 2.2, 3.0])
	if gear("mirror") and casts % int(by_rank("mirror", [6, 5, 4])) == 0:
		text(hero.position + Vector2(0, -62), tr("MIRRORED"), Color("c9b8ff"), 20)
		after(0.35, func() -> void: cast_ability(id, dir, at))

func after(sec: float, act: Callable) -> void:
	later.append({"t": sec, "act": act, "cause": cause})

func _step_later(delta: float) -> void:
	for o in later:
		o.t -= delta
	var due := later.filter(func(o: Dictionary) -> bool: return o.t <= 0.0)
	later = later.filter(func(o: Dictionary) -> bool: return o.t > 0.0)
	for o in due:
		cause = o.cause
		o.act.call()

## Удар по кругу. Каждого задетого передаём в act, если он нужен.
func area(pos: Vector2, r: float, dmg: float, act := Callable(), arms := false) -> int:
	var n := 0
	for e in enemies:
		if not e.dead and e.position.distance_to(pos) < r + e.radius:
			n += 1
			if dmg > 0.0:
				hit(e, dmg * (plate(e) if arms else 1.0))
			if act.is_valid():
				act.call(e)
	return n

func daze(e: Enemy, sec: float) -> void:
	if not e is Boss:
		e.cancel()
		e.stun_t = maxf(e.stun_t, sec)

func cast_ability(id: String, dir: Vector2, at: Vector2) -> bool:
	cause = id
	return _cast(id, dir, at)

func _cast(id: String, dir: Vector2, at: Vector2) -> bool:
	var a: Dictionary = Data.ABILITIES[id]
	var reach: float = a.range
	var dmg: float = a.dmg * spell()
	var point := clamp_pos(hero.position + (at - hero.position).limit_length(reach), 0.0)
	match id:
		"hook":
			dmg *= up("hook_dmg", 0.4)
			var angles: Array[float] = [0.0]
			for i in tal("hook_many"):
				angles.append(0.24 if i == 0 else -0.24)
			if is_super(id):
				angles.clear()
				for i in 8:
					angles.append(TAU * i / 8.0)
			for turn in angles:
				hooks.append({"pos": hero.position, "dir": dir.rotated(turn), "left": reach * mods.hook * wide(), "back": false, "e": null, "dmg": dmg})
		"wall":
			var o: Vector2 = dir.orthogonal() * 105.0 * mods.wall_len * wide()
			if is_super(id):
				# Восемь отрезков замыкаются в кольцо.
				var r: float = 135.0 * mods.wall_len * wide()
				for i in 8:
					add_wall(point + dir.rotated(TAU * i / 8.0) * r, point + dir.rotated(TAU * (i + 1) / 8.0) * r)
			else:
				add_wall(point - o, point + o)
			if tal("wall_cross") > 0:
				add_wall(point - o.orthogonal(), point + o.orthogonal())
		"push":
			_push(dir, reach, dmg)
			if is_super(id):
				after(0.4, _push.bind(dir, reach, dmg * 0.5))
		"frost":
			var r := 115.0 * up("frost_area", 0.3) * wide() * (1.2 if is_super(id) else 1.0)
			dmg *= up("frost_dmg", 0.4)
			if is_super(id):
				fields.add_blizzard(point, r, dmg * 0.4)
			else:
				fields.add_patch(point, r)
			ring(point, r, Color("7cc7ff"))
			burst(point, Color("bfe6ff"), 26)
			for e in enemies.duplicate():
				if not e.dead and e.position.distance_to(point) < r + e.radius:
					hit(e, dmg)
					chill(e)
					if tal("frost_stun") > 0:
						daze(e, 1.3)
		"chain":
			var e := nearest_enemy(at, 170.0)
			if e == null or e.position.distance_to(hero.position) > reach + e.radius:
				return false
			dmg *= up("chain_dmg", 0.3)
			var other: Enemy = nearest_enemy(at, 330.0, {e: true}) if tal("chain_fork") > 0 else null
			_chain(e, dmg)
			if other and not other.dead:
				_chain(other, dmg)
		"dash":
			hero.start_dash(dir)
		"call":
			spirits.call_wolves(5 if is_super(id) else 2 + tal("call_more"), dmg * up("call_dmg", 0.35), up("call_time", 0.5), is_super(id))
		"ward":
			spirits.raise_shield((20.0 + 0.5 * level) * up("ward_power", 0.4), dmg * up("ward_dmg", 0.5), reach * up("ward_area", 0.35) * wide(), Spirits.SHIELD_SEC, is_super(id))
		"trap":
			dmg *= up("trap_dmg", 0.4)
			var spots: Array[Vector2] = [point]
			for i in tal("trap_more"):
				spots.append(point + dir.orthogonal() * (84.0 if i == 0 else -84.0))
			if is_super(id):
				spots.clear()
				for i in 5:
					spots.append(point + dir.rotated(TAU * i / 5.0) * 96.0)
			for s in spots:
				snares.set_trap(s, dmg, up("trap_area", 0.35) * wide(), 2 if is_super(id) else 1)
		"sand":
			snares.raise_storm(dmg * up("sand_dmg", 0.4), reach * up("sand_area", 0.2) * wide() * (1.25 if is_super(id) else 1.0), Snares.STORM_SEC * up("sand_time", 0.4), is_super(id))
		"tornado":
			dmg *= up("tornado_dmg", 0.4)
			for turn: float in [-0.35, 0.35] if tal("tornado_twin") > 0 else [0.0]:
				fields.add_tornado(hero.position, dir.rotated(turn), dmg, up("tornado_time", 0.4), is_super(id), wide())
		"rain":
			fields.add_rain(point, dmg * up("rain_dmg", 0.35), up("rain_area", 0.25) * wide() * (1.4 if is_super(id) else 1.0), up("rain_time", 0.4), is_super(id))
		"idol":
			dmg *= up("idol_dmg", 0.4)
			var spots: Array[Vector2] = [point]
			for i in tal("idol_more"):
				spots.append(point + dir.orthogonal() * (74.0 if i == 0 else -74.0))
			if is_super(id):
				spots.clear()
				for i in 5:
					spots.append(point + dir.rotated(TAU * i / 5.0) * 130.0)
			for s in spots:
				fields.add_idol(s, dmg, up("idol_time", 0.6), is_super(id))
				burst(s, Color("8a8ca3"), 10)
			shake(4.0)
		"drum":
			reach *= up("drum_area", 0.25) * wide()
			dmg *= up("drum_dmg", 0.35)
			_drum(reach, dmg)
			if is_super(id):
				after(0.5, _drum.bind(reach * 1.1, dmg * 0.6))
				after(1.0, _drum.bind(reach * 1.2, dmg * 0.6))
		"swap":
			var e := nearest_enemy(at, 170.0)
			if e == null or e.position.distance_to(hero.position) > reach + e.radius:
				return false
			if e is Boss and e.shield > 0:
				# Хана под покровом не сдвинуть, но духи рвут покров.
				hit(e, dmg)
				crack(e, 1)
				bolts.append({"a": hero.position, "b": e.position, "t": 0.22})
			else:
				_swap(e, dmg * up("swap_dmg", 0.4))
		"mark":
			var e := nearest_enemy(at, 170.0)
			if e == null or e.position.distance_to(hero.position) > reach + e.radius:
				return false
			hit(e, dmg)
			crack(e, 1)
			var left := 7 if is_super(id) else tal("mark_more")
			var tagged := {e: true}
			while e:
				e.mark_t = 6.0
				ring(e.position, 60.0, Color("ff6b6b"))
				e = nearest_enemy(at, 380.0, tagged) if left > 0 else null
				left -= 1
				if e:
					tagged[e] = true
	if id != "drum":
		Sfx.play(id)
	return true

func add_wall(a: Vector2, b: Vector2, life := 5.0) -> void:
	walls.append({"a": a, "b": b, "t": life * mods.wall, "tick": 0.0})

func _push(dir: Vector2, reach: float, dmg: float) -> void:
	var full := is_super("push")
	reach *= wide() * up("push_wide", 0.2) * (1.25 if full else 1.0)
	dmg *= up("push_dmg", 0.4)
	var half := PI if full else 0.75 * up("push_wide", 0.35)
	fields.gust(dir, reach, half)
	deflect(reach, Vector2.ZERO if full else dir, half)
	for e in enemies:
		var to := e.position - hero.position
		if not e.dead and to.length() < reach + e.radius and (absf(dir.angle_to(to)) <= half or to.length() < 50.0):
			var out := to.normalized()
			e.launch((out if full else out.lerp(dir, 0.35).normalized()) * 900.0 * mods.push)
			hit(e, dmg)
			if tal("push_chill") > 0:
				chill(e)
	for i in 52 if full else 26:
		particle(hero.position + dir * 20, dir.rotated(randf_range(-half, half)) * randf_range(300, 750), Color("bfe6ff") if tal("push_chill") > 0 else Color("9be8d8"), 0.35)
	if full:
		ring(hero.position, reach, Color("9be8d8"))
	shake(4.0)

func _drum(reach: float, dmg: float) -> void:
	var healed := 0.0
	ring(hero.position, reach, Color("e58a5a"))
	shake(6.0)
	var lit: Array[Enemy] = []
	var iced: Array[Enemy] = []
	fields.resound(reach, dmg)
	spirits.howl()
	deflect(reach)
	for e in enemies:
		if not e.dead and e.position.distance_to(hero.position) < reach + e.radius:
			hit(e, dmg)
			crack(e, 1)
			e.cancel()
			e.stun_t = maxf(e.stun_t, 1.0)
			healed += 0.6 * tal("drum_heal")
			if e.burn_t > 0.0:
				lit.append(e)
			elif e.chill_t > 0.0:
				iced.append(e)
	hero.hp = minf(hero.max_hp, hero.hp + minf(healed, 9.0))
	Sfx.play("drum")
	cause = "combo"
	for src in iced:
		# Лёд лопается от гула и режет соседей.
		src.chill_t = 0.0
		score_combo("SHARDS", src.position, 20)
		ring(src.position, 95.0, Color("7cc7ff"))
		burst(src.position, Color("bfe6ff"), 14)
		crack(src, 1)
		area(src.position, 95.0, 20.0 * mods.dmg)
	for src in lit:
		src.burn_t = 0.0
		score_combo("DETONATE", src.position, 20)
		ring(src.position, 95.0, Color("ff8a3d"))
		burst(src.position, Color("ff8a3d"), 14)
		crack(src, 1)
		for e in enemies:
			if not e.dead and e.position.distance_to(src.position) < 95.0 + e.radius:
				hit(e, 20.0 * mods.dmg)

func _swap(e: Enemy, dmg: float) -> void:
	var here := hero.position
	hero.position = clamp_pos(e.position, hero.radius)
	hero.stop()
	e.position = clamp_pos(here, e.radius)
	e.push_vel = Vector2.ZERO
	e.cancel()
	e.stun_t = maxf(e.stun_t, 1.2)
	hit(e, dmg)
	bolts.append({"a": here, "b": hero.position, "t": 0.22})
	var reach := 120.0 * up("swap_area", 0.3) * wide()
	ring(hero.position, reach, Color("f08fd0"))
	ring(here, 50.0, Color("f08fd0"))
	for w in walls:
		if e.burn_t <= 0.0 and dist_to_wall(w, e.position) < 24.0 + e.radius:
			score_combo("FIREHOOK", e.position, 15)
			ignite(e)
	for o in enemies:
		if o != e and not o.dead and o.position.distance_to(hero.position) < reach + o.radius:
			o.launch(hero.position.direction_to(o.position) * 700.0 * mods.push)
			hit(o, dmg * 0.5)
	if tal("swap_fire") > 0:
		area(here, reach, 0.0, ignite)
	if is_super("swap"):
		# Духи рвут оба конца пути.
		for p: Vector2 in [here, hero.position]:
			ring(p, 210.0, Color("f08fd0"))
			burst(p, Color("f08fd0"), 20)
			area(p, 170.0, dmg, daze.bind(0.8))
		shake(7.0)
		Sfx.play("boom")

func _chain(first: Enemy, dmg: float, jumps := 4 + 2 * tal("chain_jump"), storm := is_super("chain")) -> void:
	var seen := {}
	var from := hero.position
	var e := first
	while e and jumps > 0:
		jumps -= 1
		seen[e] = true
		bolts.append({"a": from, "b": e.position, "t": 0.22})
		from = e.position
		hit(e, dmg)
		crack(e, 1)
		if e.chill_t > 0.0:
			# Замёрзшие проводят молнию: ещё два прыжка и оглушение.
			jumps += 2
			e.stun_t = maxf(e.stun_t, 0.8)
			score_combo("CONDUCT", e.position, 15)
			crack(e, 1)
		if e.mark_t > 0.0:
			# Метка притягивает грозу: столб молнии и ещё два прыжка.
			jumps += 2
			bolts.append({"a": from + Vector2(0, -420), "b": from, "t": 0.22})
			ring(from, 90.0, Color("ff6b6b"))
			score_combo("STORMHUNT", from, 20)
			area(from, 90.0, dmg * 0.6)
			e.mark_t = 0.0
		fields.lightning(from, dmg)
		spirits.lightning(from)
		snares.lightning(from, dmg)
		if storm:
			# С неба бьёт столб грома по всем рядом.
			bolts.append({"a": from + Vector2(0, -420), "b": from, "t": 0.22})
			ring(from, 85.0, Color("c9a2ff"))
			area(from, 85.0, dmg * 0.3, daze.bind(0.4))
		e = nearest_enemy(from, 230.0, seen)

func dash_contact() -> void:
	cause = "dash"
	particle(hero.position, Vector2.ZERO, Color("ff8a3d") if hero.dash_fire else Color("ffe3a6"), 0.35, 9.0)
	for e in enemies:
		if not e.dead and not hero.dash_hits.has(e) and e.position.distance_to(hero.position) < e.radius + hero.radius + 10.0:
			hero.dash_hits.append(e)
			hit(e, Data.ABILITIES.dash.dmg * spell() * up("dash_dmg", 0.4))
			crack(e, 1)
			if hero.dash_fire:
				ignite(e)
			elif hero.dash_ice:
				chill(e)
	if hero.dash_fire or hero.dash_ice:
		return
	if fields.near_ice(hero.position, hero.radius):
		hero.dash_ice = true
		score_combo("ICEDASH", hero.position, 10)
		for e in hero.dash_hits:
			chill(e)
		return
	for w in walls:
		if dist_to_wall(w, hero.position) < 26.0 + hero.radius:
			hero.dash_fire = true
			score_combo("FIREDASH", hero.position, 10)
			for e in hero.dash_hits:
				ignite(e)
			return

## Супер-рывок оставляет за собой огненный след и удар в конце.
func dash_done(from: Vector2) -> void:
	if hero.dash_ice:
		# Ледяной барс тянет холод за собой.
		fields.add_patch(hero.position, 120.0)
		area(hero.position, 120.0, 0.0, chill)
	if not is_super("dash"):
		return
	add_wall(from, hero.position, 3.5)
	ring(hero.position, 150.0, Color("ffb347"))
	shake(6.0)
	Sfx.play("boom")
	area(hero.position, 150.0, 30.0 * spell() * up("dash_dmg", 0.4), func(e: Enemy) -> void:
		ignite(e)
		e.launch(hero.position.direction_to(e.position) * 650.0 * mods.push))

func dist_to_wall(w: Dictionary, p: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, w.a, w.b).distance_to(p)

func _step_walls(delta: float) -> void:
	for i in range(walls.size() - 1, -1, -1):
		var w := walls[i]
		w.t -= delta
		if w.t <= 0.0:
			walls.remove_at(i)
			continue
		w.tick = w.get("tick", 0.0) - delta
		var sting: bool = tal("wall_hurt") > 0 and w.tick <= 0.0
		if sting:
			w.tick = 0.4
		# Сначала грубая рамка: у огненного кольца десятки стен, и почти все враги далеко от каждой.
		var near := Rect2(w.a, Vector2.ZERO).expand(w.b).grow(12.0 + Scenery.BODY)
		for e in enemies:
			if near.has_point(e.position) and not e.dead and dist_to_wall(w, e.position) < 12.0 + e.radius:
				if sting:
					hit(e, 8.0 * tal("wall_hurt") * mods.dmg)
				ignite(e)
		if randf() < 0.6:
			particle(w.a.lerp(w.b, randf()), Vector2(randf_range(-20, 20), -90), Color("ffb347"), 0.5)

func _step_hooks(delta: float) -> void:
	for i in range(hooks.size() - 1, -1, -1):
		var h := hooks[i]
		if h.e != null:
			if not is_instance_valid(h.e) or h.e.dead or not h.e.hooked:
				hooks.remove_at(i)
			else:
				h.pos = h.e.position
			continue
		var move := 1250.0 * delta
		if h.back:
			h.pos = h.pos.move_toward(hero.position, move * 1.4)
			if h.pos.distance_to(hero.position) < 20.0:
				hooks.remove_at(i)
			continue
		h.pos += h.dir * move
		h.left -= move
		for e in enemies:
			if not e.dead and not e.hooked and e.position.distance_to(h.pos) < e.radius + 13.0:
				h.e = e
				hit(e, h.dmg)
				if tal("hook_hot") > 0:
					ignite(e)
				e.start_hook()
				Sfx.play("hit")
				break
		if h.e == null and (h.left <= 0.0 or not bounds.has_point(h.pos)):
			h.back = true

## Сортировка по x: сравниваем только соседей, поэтому орда не тормозит.
## Порядок, места и размеры лежат в плотных массивах: к самим врагам обращаемся, только когда они рядом.
func _step_collisions() -> void:
	var n := enemies.size()
	var keys := PackedInt64Array()
	keys.resize(n)
	var wide := 0.0
	for i in n:
		var e := enemies[i]
		keys[i] = (int(e.position.x * 16.0) + 1000000) << 16 | i
		wide = maxf(wide, e.radius)
	keys.sort()
	var row: Array[Enemy] = []
	row.resize(n)
	var at := PackedVector2Array()
	at.resize(n)
	var wides := PackedFloat32Array()
	wides.resize(n)
	for i in n:
		var e := enemies[keys[i] & 0xffff]
		row[i] = e
		at[i] = e.position
		wides[i] = e.radius
	for i in n:
		var a := row[i]
		if a.dead:
			continue
		var far := wides[i] + wide + 8.0
		for j in range(i + 1, n):
			if at[j].x - at[i].x > far:
				break
			var gap := wides[i] + wides[j]
			if at[i].distance_squared_to(at[j]) >= gap * gap:
				continue
			var b := row[j]
			var d := a.position.distance_to(b.position)
			if a.dead or b.dead or d >= gap:
				continue
			if (a.thrown() or b.thrown()) and not a.impacted.has(b) and not b.impacted.has(a):
				if a.thrown():
					impact(a, b)
				else:
					impact(b, a)
			elif not a.thrown() and not b.thrown():
				var fix := (b.position.direction_to(a.position) if d > 0.01 else Vector2.RIGHT) * (gap - d) * 0.25
				a.position = clamp_pos(a.position + fix, a.radius)
				b.position = clamp_pos(b.position - fix, b.radius)
				at[i] = a.position
				at[j] = b.position

func add_shot(pos: Vector2, vel: Vector2, dmg: float, friendly: bool, fire := false) -> void:
	shots.append({"pos": pos, "vel": vel, "dmg": dmg, "ours": friendly, "fire": fire, "ice": false, "kind": "arrow", "from": pos, "pierce": mods.pierce if friendly else 0, "seen": [], "t": 0.62 if friendly else 2.5, "cause": "weapon", "by": actor})
	Sfx.play("w_" + hero.weapon if friendly else "foe_shot")

## Снаряд героя. Каждый вид летит по-своему, дальше за ним следит _step_shots.
func throw(kind: String, dir: Vector2, dmg: float, fire: bool, at: Vector2) -> void:
	var speed: float = {"arrow": 760.0, "knives": 720.0, "staff": 430.0, "pot": 560.0, "wave": 620.0, "note": 520.0}[kind]
	var arm: Dictionary = Data.WEAPONS[hero.weapon]
	add_shot(hero.position + dir * 14.0, dir * speed, dmg, true, fire)
	var s: Dictionary = shots.back()
	s.kind = kind
	s.from = hero.position
	match kind:
		"arrow":
			s.far = true
			s.t = 0.5
		"knives":
			s.pierce = 999
			s.dmg *= hero.grown()
			s.t = arm.reach * hero.grown() / speed
		"staff":
			s.pierce += 1
			s.t = 1.5
		"pot":
			s.t = clampf(hero.position.distance_to(at), 40.0, arm.reach) / speed
			s.life = s.t
		"wave":
			s.pierce = 999
			s.t = 0.36
		"note":
			s.pierce = 999
			s.t = arm.reach / speed

## Удар ближнего боя по дуге. Рядом со стеной огня или наледью оружие берёт их силу.
func swing(dir: Vector2, reach: float, half: float, dmg: float, heavy: bool, fire: bool) -> void:
	for w in walls:
		fire = fire or dist_to_wall(w, hero.position) < 60.0
	var ice := not fire and fields.near_ice(hero.position, 0.0)
	var c := Color("ff8a3d") if fire else Color("8fdcff") if ice else Color("ffe3a6") if hero.weapon == "mace" else Color("bfe9ff")
	slashes.append({"dir": dir, "r": reach, "half": half, "side": hero.swing_side, "t": 0.18, "c": c, "thrust": hero.weapon == "lance"})
	if hero.weapon == "mace":
		deflect(reach, dir, half)
	Sfx.play("w_" + hero.weapon)
	for e in enemies:
		var to := e.position - hero.position
		if e.dead or to.length() > reach + e.radius:
			continue
		# Копьё бьёт узкой полосой, остальное оружие дугой. Прижавшихся вплотную достаёт любое.
		var aside := absf(to.cross(dir)) > half + e.radius or to.dot(dir) < 0.0 if hero.weapon == "lance" else absf(dir.angle_to(to)) > half
		if aside and to.length() > hero.radius + e.radius + 6.0:
			continue
		if hero.weapon in ["claws", "lance"] and not heavy and e.blocks(to):
			hit(e, dmg * 0.1)
			burst(e.position - to.normalized() * e.radius, Color("f2c14e"), 3)
			continue
		if heavy:
			e.launch(to.normalized() * 640.0 * mods.push)
		elif hero.weapon == "mace":
			# Лёгкий толчок: враг отступает, но не летит и никого не сбивает.
			e.drop_shield()
			if not e.thrown() and not e is Boss:
				e.push_vel = to.normalized() * 150.0
		hit(e, plate(e) * dmg * (1.3 if heavy else 1.0))
		if fire:
			ignite(e)
		elif ice:
			chill(e)
	if heavy:
		shake(3.0)

## Полёт особых снарядов: дух сворачивает к врагу, кинжал возвращается, горшок взрывается в конце пути.
func _guide(s: Dictionary, delta: float) -> bool:
	if not s.ours:
		if s.has("seek") and s.seek > 0.0:
			s.seek -= delta
			s.vel = Vector2.from_angle(rotate_toward(s.vel.angle(), s.pos.angle_to_point(hero.position), 1.5 * delta)) * s.vel.length()
		return s.t <= 0.0 or not bounds.has_point(s.pos)
	match s.kind:
		"staff":
			var skip := {}
			for e: Enemy in s.seen:
				skip[e] = true
			var e := nearest_enemy(s.pos, 300.0, skip)
			if e:
				var want: float = s.pos.direction_to(e.position).angle()
				s.vel = Vector2.from_angle(rotate_toward(s.vel.angle(), want, 9.0 * delta)) * s.vel.length()
			if randf() < 0.4:
				particle(s.pos, Vector2(0, -20), Color("9a5fe0"), 0.35)
		"knives":
			if s.t <= 0.0 and not s.has("back"):
				s.back = 1.2
				s.seen.clear()
			if s.has("back"):
				s.back -= delta
				s.vel = s.pos.direction_to(hero.position) * 820.0
				return s.back <= 0.0 or s.pos.distance_to(hero.position) < 26.0
			if not bounds.has_point(s.pos):
				s.t = 0.0
			return false
		"pot":
			if s.t <= 0.0 or not bounds.has_point(s.pos):
				var r: float = Data.WEAPONS.pot.blast * hero.grown()
				ring(s.pos, r, Color("ff8a3d"))
				burst(s.pos, Color("ff8a3d") if s.fire else Color("c98a2b"), 12)
				Sfx.play("boom", 1.5)
				area(s.pos, r, s.dmg, ignite if s.fire else chill if s.ice else Callable(), true)
				return true
			return false
	return s.t <= 0.0 or not bounds.has_point(s.pos)

func _step_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]
		cause = s.cause
		actor = s.by
		s.pos += s.vel * delta
		s.t -= delta
		var gone := _guide(s, delta)
		if s.ours:
			if not s.fire:
				for w in walls:
					if dist_to_wall(w, s.pos) < 14.0:
						# Стрела сквозь огонь загорается, летит дальше и бьёт сильнее.
						s.fire = true
						s.dmg *= 1.5
						s.t += 0.25
						break
				if not s.fire and not s.ice and fields.near_ice(s.pos, 0.0):
					s.ice = true
			elif randf() < 0.7:
				particle(s.pos, Vector2(0, -30), Color("ff9a3d"), 0.3)
			var at: Vector2 = s.pos
			for e: Enemy in ([] if s.kind == "pot" else enemies):
				if gone:
					break
				if e.position.distance_to(at) >= e.radius + 7.0:
					continue
				# Шальная стрела не будит зверя: нужен прицельный выстрел.
				if e.asleep and hero.target != e and not hero.firing:
					continue
				if not e.dead and e not in s.seen:
					if e.blocks(s.vel):
						hit(e, s.dmg * 0.1)
						burst(s.pos, Color("f2c14e"), 4)
						gone = true
						continue
					hit(e, plate(e) * s.dmg * (1.0 + 0.7 * minf(s.from.distance_to(s.pos) / Data.WEAPONS.bow.reach, 1.0) if s.has("far") else 1.0))
					if s.fire:
						ignite(e)
					elif s.ice:
						chill(e)
					if s.pierce > 0:
						s.pierce -= 1
						s.seen.append(e)
					else:
						gone = true
		elif not gone and hero.position.distance_to(s.pos) < hero.radius + 5.0:
			hurt_hero(s.dmg)
			gone = true
		if gone:
			shots.remove_at(i)

# --- Награды ---

## Пока есть свободное место, каждый новый уровень предлагает способность.
func slot_open() -> bool:
	return "" in hero.slots

func roll_draft() -> Array[String]:
	var abilities: Array[String] = []
	for a: String in kit:
		if a not in hero.slots:
			abilities.append(a)
	abilities.shuffle()
	# Есть свободное место: выбираем способность. Новичку всегда предлагаем стену, на ней держится обучение.
	if slot_open():
		if not Save.trained and "wall" in abilities:
			abilities.erase("wall")
			abilities.push_front("wall")
		return abilities.slice(0, 3)
	# Одна карточка всегда растит способность, вторая усиливает героя, третья как повезёт.
	var out: Array[String] = []
	var dice := randf()
	for want: String in ["talent", "upgrade", "ability" if dice < 0.2 else "talent" if dice < 0.75 else "upgrade"]:
		var id := ""
		if want == "talent":
			id = _roll_talent(out)
		if want == "upgrade" or want == "talent" and id == "":
			id = _roll_upgrade(out)
		if want == "ability":
			for a in abilities:
				if a not in out:
					id = a
			if id == "":
				id = _roll_upgrade(out)
		for spare: String in Data.FILLERS:
			if id == "" and spare not in out:
				id = spare
		out.append(id)
	return out

## Способность, в которую уже вложились, предлагают чаще: до супер-версии реально дойти за одну ночь.
func _roll_talent(skip: Array[String]) -> String:
	var pool := {}
	var total := 0.0
	for id: String in Data.TALENTS:
		var skill: String = Data.TALENTS[id][0]
		if id in skip or skill not in hero.slots or is_super(skill) or tal(id) >= int(Data.TALENTS[id][1]) or lacks_key(skill):
			continue
		pool[id] = float(skill_level(skill))
		total += pool[id]
	var pick := randf() * total
	for id: String in pool:
		pick -= pool[id]
		if pick <= 0.0:
			return id
	return "" if pool.is_empty() else pool.keys()[-1]

func _roll_upgrade(skip: Array[String]) -> String:
	var pool := {}
	var total := 0.0
	for id: String in Data.UPGRADES:
		var u: Array = Data.UPGRADES[id]
		if id in skip or int(owned.get(id, 0)) >= int(u[1]) or not _useful(id):
			continue
		pool[id] = Data.RARITY_WEIGHT[u[0]]
		total += pool[id]
	var pick := randf() * total
	for id: String in pool:
		pick -= pool[id]
		if pick <= 0.0:
			return id
	return "" if pool.is_empty() else pool.keys()[-1]

## Не предлагаем усиления для способностей, которых нет.
func _useful(id: String) -> bool:
	match id:
		"long_hook": return "hook" in hero.slots
		"big_wall": return "wall" in hero.slots
		"gale": return "push" in hero.slots or "swap" in hero.slots
		"frostbite", "steam_heart": return "frost" in hero.slots
	return true

## Свойства персонажа. Вызывать до юрты: свойства умножают исходные значения.
func apply_hero(id: String) -> void:
	var h: Dictionary = Data.HEROES[id]
	hero.skin = Hero.SKINS[id]
	hero.weapon = h.weapon
	hero.max_hp += h.hp
	hero.hp = hero.max_hp
	hero.slots.assign(h.start + ["", "", ""])
	kit = h.pool
	for key: String in h.mods:
		if mods[key] is float and mods[key] == 1.0:
			mods[key] *= h.mods[key]
		else:
			mods[key] += h.mods[key]

## Постоянные улучшения из юрты: id -> уровень.
func apply_camp(camp: Dictionary) -> void:
	var up := func(id: String) -> int: return int(camp.get(id, 0))
	hero.max_hp += 12.0 * up.call("camp_hp")
	hero.hp = hero.max_hp
	mods.dmg += 0.06 * up.call("camp_dmg")
	mods.atk += 0.06 * up.call("camp_dmg")
	mods.armor *= pow(0.95, up.call("camp_armor"))
	mods.speed += 0.04 * up.call("camp_speed")
	mods.magnet += 0.25 * up.call("camp_magnet")
	mods.greed += 0.08 * up.call("camp_gold")

## Набор для тренировки: столько наград, сколько герой обычно собирает к боссу этой главы.
func practice_kit(n: int) -> void:
	n = mini(n, 6)   # дальше набор не растёт, иначе тренировка легче самой главы
	level = 18 + 5 * n
	while hero.slots.count("") > 1:
		take_reward(kit.filter(func(a: String) -> bool: return a not in hero.slots).pick_random())
	for i in 1 + n:
		take_item(roll_finds()[0])
	for id: String in Data.PRACTICE_KIT:
		if id not in hero.slots:
			take_reward(id)
	for i in 5 + 5 * n:
		var id := _roll_talent([]) if i % 2 == 0 else ""
		take_reward(id if id != "" else _roll_upgrade([]))

func take_reward(id: String, slot := -1) -> void:
	if Data.ABILITIES.has(id):
		if slot < 0:
			slot = hero.slots.find("")
		if slot < 0:
			slot = 3
		hero.slots[slot] = id
		hero.cds[slot] = 0.0
		return
	if Data.TALENTS.has(id):
		var skill: String = Data.TALENTS[id][0]
		talents[id] = tal(id) + 1
		levels[skill] = skill_level(skill) + 1
		learned += 1
		if is_super(skill):
			text(hero.position + Vector2(0, -90), tr("S_" + skill), Data.ABILITIES[skill].color, 33, 2.2)
			ring(hero.position, 260.0, Data.ABILITIES[skill].color)
			burst(hero.position, Data.ABILITIES[skill].color, 40)
			Sfx.play("win", 1.2)
			mastered.emit(skill)
		elif lacks_key(skill):
			tell("key", [tr(skill), tr(Data.KEYS[skill])])
		return
	if id in Data.FILLERS:
		match id:
			"feast": hero.hp = minf(hero.max_hp, hero.hp + hero.max_hp * 0.4)
			"drill":
				mods.dmg += 0.03
				mods.atk += 0.03
			"sinew":
				hero.max_hp += 8.0
				hero.hp += 8.0
		return
	owned[id] = int(owned.get(id, 0)) + 1
	match id:
		"power": mods.dmg += 0.15
		"haste": mods.cd *= 0.9
		"vigor":
			hero.max_hp += 30.0
			hero.hp += 30.0
		"boots": mods.speed += 0.12
		"long_hook": mods.hook += 0.3
		"pyre":
			mods.burn += 0.5
			mods.wall += 0.3
		"gale": mods.push += 0.3
		"resonance": mods.heal += 0.5
		"rage": mods.atk += 0.2
		"sharp": mods.aim += 0.35
		"armor": mods.armor *= 0.85
		"big_wall": mods.wall_len += 0.4
		"slam": mods.slam += 0.4
		"frostbite": mods.frost += 0.25
		"leech": mods.leech += 0.5
		"pierce": mods.pierce += 1
		"twin": mods.twin = 1
		"steam_heart": mods.steam += 0.35
		"echo": mods.echo += 0.15
		"catalyst": mods.catalyst += 0.25
		"phoenix": mods.revive += 1
		"magnet": mods.magnet += 0.45

# --- Эффекты ---

func shake(amount: float) -> void:
	if Save.shake:
		shake_amt = maxf(shake_amt, amount)

func particle(pos: Vector2, vel: Vector2, c: Color, life: float, size := 4.0) -> void:
	sparks.add(pos, vel, c, life, size)

func burst(pos: Vector2, c: Color, n: int) -> void:
	for i in n:
		particle(pos, Vector2.from_angle(randf() * TAU) * randf_range(60, 320), c, randf_range(0.25, 0.55))

func ring(pos: Vector2, r: float, c: Color) -> void:
	rings.append({"pos": pos, "r": r, "c": c, "t": 0.4})

func text(pos: Vector2, s: String, c: Color, size: int, life := 0.7) -> void:
	texts.append({"pos": pos, "s": s, "c": c, "size": size, "t": life})

func step_fx(delta: float) -> void:
	say_t = maxf(say_t - delta, 0.0)
	intro_t = maxf(intro_t - delta, 0.0)
	shards.step(delta)
	scenery.step(delta)
	time += delta
	dark = move_toward(dark, dark_to, delta * 0.8)
	shake_amt = move_toward(shake_amt, 0.0, delta * 28.0)
	stop_cd = maxf(stop_cd - delta, 0.0)
	_follow(delta)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt - cam
	sparks.step(delta)
	for o in texts:
		o.pos.y -= (12.0 if o.has("id") else 38.0) * delta
	for list: Array in [texts, bolts, rings, slashes, beams]:
		age(list, delta)

## Всё короткоживущее стареет здесь. Живые сдвигаются на место погасших в том же списке, без новых массивов.
static func age(list: Array, delta: float) -> void:
	var kept := 0
	for i in list.size():
		var o: Dictionary = list[i]
		o.t -= delta
		if o.t > 0.0:
			if kept < i:
				list[kept] = o
			kept += 1
	if kept < list.size():
		list.resize(kept)

## Левый верхний угол камеры. На поединке она смотрит между героем и боссом и не показывает лишнего за кругом.
func _cam_goal() -> Vector2:
	if bounds == ARENA:
		return (hero.position - VIEW / 2).clamp(Vector2(-40, -40), Vector2(2840, 1760) - VIEW)
	var c := eye - Vector2(640, 420)
	c = c.clamp(hero.position - SAFE.end, hero.position - SAFE.position)
	return c.clamp(bounds.position - Vector2(80, SAFE.position.y), bounds.end - Vector2(1200, 610))

func _follow(delta: float) -> void:
	if bounds != ARENA:
		var mid := hero.position.lerp(boss.position, 0.4) if boss else hero.position
		eye = eye.lerp(mid, 1.0 - exp(-3.0 * delta))
	var goal := _cam_goal()
	if goal.distance_to(cam_was) > 60.0:
		# Подмена, поединок: камера доезжает плавно, а не прыгает.
		slip += cam_was - goal
	cam_was = goal
	slip *= exp(-9.0 * delta)
	cam = ((goal + slip) / 2.0).round() * 2.0

func seen_by_cam(p: Vector2, margin := 60.0) -> bool:
	var at := p - cam
	return at.x >= -margin and at.y >= -margin and at.x < VIEW.x + margin and at.y < VIEW.y + margin

func _draw_drops() -> void:
	for d in drops:
		if not seen_by_cam(d.pos, 20.0):
			continue
		var tex: Texture2D = CHEST if d.what == "chest" else KUMIS if d.what == "kumis" else KAZY if d.what == "kazy" else GOLD[0 if d.value < 2 else 1 if d.value < 8 else 2]
		var s := tex.get_size() * 2.0
		var hop := 2.0 if sin(time * 4.0 + d.pos.x) > 0.4 else 0.0
		draw_texture_rect(tex, Rect2(((d.pos - s / 2.0) / 2.0).round() * 2.0 - Vector2(0, hop), s), false)

func _draw_strikes() -> void:
	for s in strikes:
		var k: float = 1.0 - s.t / s.life
		warn.draw_circle(s.pos, s.r, Color(1, 0.3, 0.2, 0.12 + 0.12 * k))
		warn.draw_circle(s.pos, s.r * k, Color(1, 0.3, 0.2, 0.18))
		warn.draw_arc(s.pos, s.r, 0, TAU, 40, Color(1, 0.35, 0.25, 0.85), 4.0)

## Стена теней вокруг поединка.
func _draw_duel() -> void:
	if bounds == ARENA:
		return
	var r := bounds.grow(10.0)
	# За стеной ночь: взгляд остаётся в круге.
	var all := Rect2(cam, VIEW).grow(20.0)
	var shade := Color(0.04, 0.02, 0.1, 0.62)
	for part: Rect2 in [Rect2(all.position, Vector2(all.size.x, r.position.y - all.position.y)), Rect2(all.position.x, r.end.y, all.size.x, all.end.y - r.end.y),
			Rect2(all.position.x, r.position.y, r.position.x - all.position.x, r.size.y), Rect2(r.end.x, r.position.y, all.end.x - r.end.x, r.size.y)]:
		if part.size.x > 0.0 and part.size.y > 0.0:
			draw_rect(part, shade)
	draw_rect(r, Color(0.35, 0.18, 0.62, 0.5), false, 10.0)
	var across := int(r.size.x / 26.0)
	var down := int(r.size.y / 26.0)
	for i in across + 1:
		_flame(FIRE, Vector2(r.position.x + r.size.x * i / across, r.position.y + 4), int(time * 9.0 + i * 1.7), 1.0, SHADE_FIRE)
	for i in range(1, down):
		for x: float in [r.position.x, r.end.x]:
			_flame(FIRE, Vector2(x, r.position.y + r.size.y * i / down), int(time * 9.0 + i * 2.1), 1.0, SHADE_FIRE)
	for i in across + 1:
		_flame(FIRE, Vector2(r.position.x + r.size.x * i / across, r.end.y + 8), int(time * 9.0 + i * 1.3), 1.0, SHADE_FIRE)

func _draw() -> void:
	if dark > 0.0:
		draw_rect(Rect2(cam, VIEW).grow(20), Color(0.03, 0.01, 0.09, 0.36 * dark))
	for p in pools:
		var a: float = clampf(p.t, 0.0, 1.0)
		for k: float in [1.0, 0.8, 0.55]:
			draw_circle(p.pos, p.r * k * (0.97 + 0.03 * sin(time * 4.0 + k * 9.0)), Color(p.get("c", Color(0.2, 0.06, 0.42)), 0.42 * a))
		draw_arc(p.pos, p.r, 0, TAU, 48, Color(p.get("edge", Color(0.65, 0.4, 1)), 0.75 * a), 3.0)
		if p.has("iron"):
			for i in 7:
				var at: Vector2 = ((p.pos + Vector2.from_angle(i * 2.4) * p.r * (0.25 + 0.6 * (i % 3) / 2.0)) / 2.0).round() * 2.0
				var up := 22.0 * a
				draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(6, 0), at + Vector2(0, -up - 2)]), Color("0e0a16"))
				draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(4, 0), at + Vector2(0, -up)]), Color("aaa6bd") if i % 2 else Color("6d6a85"))
	_draw_duel()
	fields.draw_ground(self)
	spirits.draw_ground(self)
	snares.draw_ground(self)
	places.draw_ground(self)
	if ascent:
		ascent.draw(self)
	_draw_drops()
	for w in walls:
		var a: float = clampf(w.t, 0.0, 1.0)
		var from: Vector2 = w.a if w.a.y < w.b.y else w.b
		var to: Vector2 = w.b if w.a.y < w.b.y else w.a
		var side := (to - from).orthogonal().normalized()
		draw_line(from, to, Color(Color("5e1a2b"), 0.8 * a), 14.0)
		draw_line(from, to, Color(Color("a32a35"), 0.7 * a), 8.0)
		# Сверху вниз: ближние языки перекрывают дальние.
		var n := maxi(int(from.distance_to(to) / 12.0), 2)
		for i in n:
			_flame(FIRE, from.lerp(to, i / float(n - 1)) + side * sin(i * 2.4) * 7.0, int(w.t * 12.0 + i * 2.3), a)
	for at in ground.torches:
		if dark < 0.5 and seen_by_cam(at):
			_flame(FIRE_SMALL, at + Vector2(0, -12), int(time * 10.0 + at.x), 1.0)
	if gear("cloak") and ward_t <= 0.0:
		draw_arc(hero.position, 30.0 + 2.0 * sin(time * 4.0), 0, TAU, 32, Color("8fdcff", 0.55), 4.0)
	if focus:
		draw_arc(focus.position, focus.radius + 9, 0, TAU, 28, Color("f2c14e", 0.8), 3.0)
	if hero.target and is_instance_valid(hero.target):
		draw_arc(hero.target.position, hero.target.radius + 9, 0, TAU, 28, Color(1, 0.35, 0.35, 0.8), 3.0)
	elif hero.wish == Vector2.ZERO and hero.position.distance_to(hero.goal) > 12.0:
		draw_arc(hero.goal, 9, 0, TAU, 20, Color(0.4, 1, 0.8, 0.6), 3.0)

func _flame(tex: Texture2D, p: Vector2, frame: int, a: float, c := Color.WHITE) -> void:
	var s := Vector2(tex.get_width() / 6.0, tex.get_height())
	draw_texture_rect_region(tex, Rect2(((p + Vector2(-s.x, 4.0 - s.y * 2.0)) / 2.0).round() * 2.0, s * 2.0), Rect2(posmod(frame, 6) * s.x, 0, s.x, s.y), Color(c, a))

func draw_arrow(ci: CanvasItem, tip: Vector2, dir: Vector2, c: Color) -> void:
	ci.draw_set_transform(tip, dir.angle(), Vector2(2, 2))
	ci.draw_texture(ARROW, Vector2(-16, -3.5), c)
	ci.draw_set_transform(Vector2.ZERO)

func _light(pos: Vector2, r: float, c: Color) -> void:
	if not seen_by_cam(pos, r):
		return
	glow.draw_texture_rect(light_tex, Rect2(pos - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _draw_glow() -> void:
	_light(hero.position, 200.0, Color(0.3, 0.42, 0.45, 0.2))
	for at in ground.torches:
		_light(at, 180.0 + 6.0 * sin(time * 9.0 + at.x), Color(1, 0.45, 0.18, 0.3 * (1.0 - 0.85 * dark)))
	fields.draw_glow(_light)
	spirits.draw_glow(_light)
	snares.draw_glow(_light)
	places.draw_glow(_light)
	if ascent:
		ascent.draw_glow(_light)
	for d in drops:
		if d.what == "kazy":
			_light(d.pos, 70.0, Color(0.45, 0.85, 0.35, 0.3))
	if boss:
		_light(boss.position, 130.0, Color(Color(0.45, 0.25, 0.9) if boss.shield > 0 else Color(1, 0.75, 0.3), 0.4 * boss.veil))
	for w in walls:
		for i in 4:
			_light(w.a.lerp(w.b, i / 3.0), 105.0, Color(1, 0.42, 0.12, 0.26 * minf(1.0, 4.0 / walls.size()) * clampf(w.t, 0.0, 1.0)))
	# В горящей толпе огни складываются, поэтому каждый светит слабее.
	var burning := 0
	for e in enemies:
		if e.burn_t > 0.0 and e.visible:
			burning += 1
	var heat := 0.4 * minf(1.0, 5.0 / maxf(burning, 1.0))
	for e in enemies:
		if e.elite:
			_light(e.position, 100.0, Color(1, 0.75, 0.25, 0.45))
		if e.burn_t > 0.0:
			_light(e.position, 75.0, Color(1, 0.45, 0.15, heat))
		elif e.chill_t > 0.0:
			_light(e.position, 60.0, Color(0.35, 0.65, 1, 0.35))
	for s in shots:
		_light(s.pos, 34.0 if s.fire else 22.0, Color(1, 0.5, 0.15, 0.9) if s.fire else (Color(0.4, 0.9, 0.8, 0.5) if s.ours else Color(1, 0.3, 0.45, 0.7)))
	for b in bolts:
		_light(b.b, 110.0, Color(0.65, 0.45, 1, b.t / 0.22 * 0.6 * minf(1.0, 5.0 / bolts.size())))
	for r in rings:
		_light(r.pos, r.r * 1.4, Color(r.c, r.t * 1.1))

func _spin(tex: Texture2D, at: Vector2, a: float, c: Color) -> void:
	fx.draw_set_transform((at / 2.0).round() * 2.0, snappedf(a, PI / 4.0), Vector2(2, 2))
	fx.draw_texture(tex, -tex.get_size() / 2.0, c)
	fx.draw_set_transform(Vector2.ZERO)

## Серп: след клинка, толстый в середине и острый к краям.
func _crescent(at: Vector2, dir: Vector2, r: float, half: float, c: Color) -> void:
	var out := PackedVector2Array()
	var back := PackedVector2Array()
	var from := dir.angle()
	for i in 13:
		var k := i / 6.0 - 1.0
		var d := Vector2.from_angle(from + half * k)
		out.append(at + d * r)
		back.append(at + d * r * (0.62 + 0.36 * absf(k)))
	back.reverse()
	fx.draw_colored_polygon(out + back, c)

func _draw_fx() -> void:
	shards.draw(fx)
	for s in slashes:
		var k: float = 1.0 - s.t / 0.18
		if s.thrust:
			# Выпад: острый клин вдоль копья, гаснет от древка к острию.
			var o: Vector2 = s.dir.orthogonal() * 11.0 * (1.0 - k)
			var from: Vector2 = hero.position + s.dir * s.r * (0.25 + 0.4 * k)
			fx.draw_colored_polygon(PackedVector2Array([from, from.lerp(hero.position + s.dir * s.r, 0.7) + o, hero.position + s.dir * (s.r + 8.0), from.lerp(hero.position + s.dir * s.r, 0.7) - o]), Color(s.c, 0.85 * (1.0 - k * k)))
			continue
		var half: float = s.half * (0.35 + 0.65 * k)
		var mid: Vector2 = s.dir.rotated((k - 1.0) * s.half * 0.65 * s.side) if s.half < PI else s.dir
		_crescent(hero.position + Vector2(0, 2), mid, s.r, minf(half, 3.1), Color(s.c, 0.85 * (1.0 - k * k)))
	for s in strikes:
		var s2 := BOULDER.get_size() * 2.0
		var up: float = s.t * 900.0
		if s.has("venom"):
			if up < 420.0:
				for i in 3:
					var r := 14.0 - i * 4.0
					fx.draw_rect(Rect2(((s.pos - Vector2(0, up + i * 14.0)) / 2.0).round() * 2.0 - Vector2(r, r) / 2.0, Vector2(r, r)), Color("9fd86b") if i else Color("4f9a4a"))
		elif s.has("iron"):
			continue
		elif s.has("ember"):
			_spin(Hero.WEAPON.pot, s.pos - Vector2(0, up * 0.6), time * 9.0, Color(1, 0.8, 0.5))
		elif up < 620.0:
			fx.draw_texture_rect(BOULDER, Rect2(((s.pos - s2 / 2.0 - Vector2(0, up)) / 2.0).round() * 2.0, s2), false)
	for o in rolls:
		var side := 1.0 if o.vel.x >= 0.0 else -1.0
		fx.draw_set_transform((o.pos / 2.0).round() * 2.0, snappedf(side * o.t * -9.0, PI / 4.0), Vector2(3, 3))
		fx.draw_texture(BOULDER, -BOULDER.get_size() / 2.0, Color(1.25, 0.95, 0.8))
		fx.draw_set_transform(Vector2.ZERO)
	fields.draw_air(fx)
	spirits.draw_air(fx)
	snares.draw_air(fx)
	for h in hooks:
		var span: Vector2 = h.pos - hero.position
		var links := int(span.length() / 10.0)
		for i in links:
			var p := ((hero.position + span * (i + 0.5) / links) / 2.0).round() * 2.0
			fx.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("120c1c"))
			fx.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("f2c14e") if i % 2 else Color("8a4b1e"))
		fx.draw_set_transform(h.pos, span.angle(), Vector2(3, 3))
		fx.draw_texture(HOOK, Vector2(-5, -5.5))
		fx.draw_set_transform(Vector2.ZERO)
	for s in shots:
		var c := Color("e0523f") if s.fire else (Color("5fd6b8") if s.ours else Color("9a5fe0"))
		var d: Vector2 = s.vel.normalized()
		# След: быстрый снаряд тянет за собой длинный сужающийся хвост.
		var tail: float = minf(s.vel.length() * 0.13, s.pos.distance_to(s.from))
		if tail > 12.0:
			var o := d.orthogonal() * (4.0 if s.kind != "staff" else 6.0)
			fx.draw_colored_polygon(PackedVector2Array([s.pos - d * 6.0 + o, s.pos - d * tail, s.pos - d * 6.0 - o]), Color(c, 0.4))
			fx.draw_line(s.pos - d * 6.0, s.pos - d * tail * 0.6, Color(c.lightened(0.5), 0.6), 2.0)
		var tone := Color(1, 0.8, 0.5) if s.fire else Color(0.6, 0.9, 1.5) if s.ice else Color.WHITE
		if s.kind == "knives":
			_spin(Hero.WEAPON.knives, s.pos, time * 26.0, tone)
			continue
		if s.kind == "pot":
			var k: float = 1.0 - s.t / s.life
			_spin(Hero.WEAPON.pot, s.pos - Vector2(0, sin(k * PI) * 46.0), time * 9.0, tone)
			continue
		if s.kind == "staff":
			for i in 3:
				var o := maxf(8.0 - i * 2.0, 4.0)
				fx.draw_rect(Rect2(((s.pos - d * i * 9.0 + Vector2(0, sin(time * 14.0 + i) * 3.0)) / 2.0).round() * 2.0 - Vector2(o, o), Vector2(o, o) * 2.0), [Color("d3b0ff"), Color("9a5fe0"), Color("5b2f8f")][i])
			fx.draw_rect(Rect2((s.pos / 2.0).round() * 2.0 - Vector2(2, 2), Vector2(4, 4)), Color("fff0a8") if not s.fire else Color("ff8a3d"))
			continue
		if s.kind == "note":
			# Звук кобыза: три расходящиеся дуги.
			for i in 3:
				_crescent(s.pos - d * (16.0 + 13.0 * i), d, 26.0 - 6.0 * i, 0.9, Color(tone if s.fire or s.ice else Color("d9b8ff") if s.ours else Color("ff7ab0"), minf(s.t * 6.0, 1.0) * (0.9 - 0.25 * i)))
			continue
		if s.kind == "wave":
			_crescent(s.pos - d * 26.0, d, 34.0, 1.0, Color(tone if s.fire or s.ice else Color("bfe9ff"), minf(s.t * 6.0, 1.0)))
			continue
		draw_arrow(fx, s.pos + d * 8.0, d, Color(1, 0.8, 0.5) if s.fire else Color(0.6, 0.9, 1.5) if s.ice else (Color.WHITE if s.ours else Color(1.0, 0.65, 1.3)))
	for b in beams:
		var k: float = b.t / 0.28
		for layer: Array in [[52.0, Color("e0523f"), 0.35], [30.0, Color("f2c14e"), 0.7], [12.0, Color("fff0a8"), 1.0]]:
			fx.draw_line(b.a, b.b, Color(layer[1], layer[2] * k), layer[0] * (0.4 + 0.6 * k))
	for b in bolts:
		var pts := PackedVector2Array()
		for i in 9:
			var j := Vector2(randf_range(-9, 9), randf_range(-9, 9)) if i > 0 and i < 8 else Vector2.ZERO
			pts.append(b.a.lerp(b.b, i / 8.0) + j)
		fx.draw_polyline(pts, Color(0.8, 0.65, 1.0, b.t / 0.22 * (0.35 + 0.65 * Save.flash)), 4.0)
	for r in rings:
		var k: float = 1.0 - r.t / 0.4
		fx.draw_arc(r.pos, r.r * sqrt(k), 0, TAU, 48, Color(r.c, (1.0 - k) * (0.35 + 0.65 * Save.flash)), 5.0)
	sparks.draw(fx, Rect2(cam, VIEW).grow(16.0))
