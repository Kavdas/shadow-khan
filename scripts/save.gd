extends Node
## Настройки и рекорд. Файл user://save.cfg подходит для Steam Cloud.

const PATH := "user://save.cfg"
## Прошлая запись и недописанная новая. Повреждённый файл откладывается рядом с пометкой broken.
const SPARE := "user://save.bak.cfg"
const DRAFT := "user://save.tmp.cfg"
const LAYOUT: Array[String] = ["hook", "", "", ""]
var best := 0
## Сколько глав пройдено, золото для юрты и купленные там улучшения (id -> уровень).
var cleared := 0
var gold := 0
var camp := {}
## Рекорды бесконечной ночи в секундах: у каждой сложности свой.
var best_times := {}
## Выбранная сложность, лучшая пройденная у каждой главы (номер -> сложность) и просмотренные сцены.
var difficulty := "easy"
var done := {}
var seen: Array[String] = []
## Клятвы, которые игрок дал: действуют в главах и в бесконечной ночи.
var oaths: Array[String] = []
## Летопись: подвиги, счётчики за всё время, поручения и сколько из них можно сменить.
var feats: Array[String] = []
var tally := {}
var tasks: Array[Dictionary] = []
var swaps := 1
## Сколько ступеней горы пройдено.
var ascent := 0
## Мастерство героев, их облики, стартовые способности и испытание дня.
var mastery := {}
var looks := {}
var opens := {}
var daily := {}
## Привычные места стартовых способностей.
var layout: Array[String]:
	get:
		if not layouts.has(hero):
			layouts[hero] = home(hero)
		return layouts[hero]
	set(v):
		layouts[hero] = v
var layouts := {}
## Купленные персонажи и выбранный сейчас.
var heroes: Array[String] = ["mergen"]
var hero := "mergen"
var lang := "ru"
var trained := false
var volume := 0.7
var music := 0.6
var shake := true
## Числа урона, яркость вспышек и крупный текст в бою.
var numbers := true
var flash := 1.0
var big := false
var fullscreen := false
var auto_attack := true
## "mouse": бег правой кнопкой, QWER. "wasd": бег на WASD. Клавиши способностей лежат в binds.
var scheme := "mouse"
var binds := Binds.DEFAULTS.duplicate(true)
## Тесты выключают запись, чтобы не трогать сохранение игрока.
var persist := true
## Файл на диске цел: только такой можно откладывать про запас.
var sound := false

## Способность, с которой герой начинает ночь: другую открывает мастерство.
func opening(id: String) -> String:
	return opens.get(id, Data.HEROES[id].start[0])

## Места способностей перед забегом.
func slots() -> Array[String]:
	var out: Array[String] = []
	out.assign(layout.map(func(a: String) -> String: return opening(hero) if a == Data.HEROES[hero].start[0] else a))
	return out

## Стартовые места способностей персонажа.
static func home(id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(Data.HEROES[id].start + ["", "", ""])
	return out

func _ready() -> void:
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "Music")
	lang = "ru" if OS.get_locale_language() in ["ru", "kk", "be", "uk", "ky"] else "en"
	var c := read(PATH, SPARE)
	if c:
		restore(c)
	apply()

## Читает сохранение, а если оно повреждено или пропало, берёт прошлую запись.
func read(path: String, spare: String) -> ConfigFile:
	var c := _open(path)
	sound = c != null
	if c:
		return c
	if FileAccess.file_exists(path):
		push_warning("Сохранение повреждено, берём прошлую запись")
		DirAccess.copy_absolute(path, path.get_basename() + ".broken.cfg")
	return _open(spare)

## Обрыв питания оставляет пустой или обрезанный файл: он «открывается», но забега в нём нет.
static func _open(path: String) -> ConfigFile:
	var c := ConfigFile.new()
	return c if FileAccess.file_exists(path) and c.load(path) == OK and c.has_section("run") else null

## Число из файла: вместо мусора берём запасное значение.
static func num(v: Variant, spare := 0.0) -> float:
	return float(v) if (v is int or v is float) and is_finite(v) else spare

static func flag(v: Variant, spare: bool) -> bool:
	return v if v is bool else spare

func restore(c: ConfigFile) -> void:
	best = maxi(int(num(c.get_value("run", "best", 0))), 0)
	cleared = clampi(int(num(c.get_value("run", "cleared", 0))), 0, Data.CHAPTERS.size())
	gold = maxi(int(num(c.get_value("run", "gold", 0))), 0)
	_load_progress(c)
	var bought: Variant = c.get_value("run", "heroes", [])
	if bought is Array:
		for id: String in Data.HEROES:
			if id in bought and id not in heroes:
				heroes.append(id)
	var chosen: Variant = c.get_value("run", "hero", hero)
	if chosen is String and chosen in heroes:
		hero = chosen
	# До 0.8 раскладка была одна, для Мергена.
	var saved: Variant = c.get_value("opt", "layouts", {"mergen": c.get_value("opt", "layout", [])})
	if saved is Dictionary:
		for id: String in Data.HEROES:
			var places: Variant = saved.get(id)
			var own := home(id)
			if places is Array and places.size() == 4 and own.all(func(a: String) -> bool: return a in places):
				# До 0.9 у героя сразу было три способности: оставляем место только стартовой.
				own.assign(places.map(func(a: String) -> String: return a if a in Data.HEROES[id].start else ""))
				layouts[id] = own
	var had: Variant = c.get_value("run", "camp", {})
	if had is Dictionary:
		for id: String in Data.CAMP:
			camp[id] = clampi(int(num(had.get(id, 0))), 0, Data.CAMP[id][0])
	var tongue: Variant = c.get_value("opt", "lang", lang)
	if tongue is String and tongue in ["ru", "en"]:
		lang = tongue
	trained = flag(c.get_value("run", "trained", best > 0), best > 0)
	volume = clampf(num(c.get_value("opt", "volume", volume), volume), 0.0, 1.0)
	music = clampf(num(c.get_value("opt", "music", music), music), 0.0, 1.0)
	flash = clampf(num(c.get_value("opt", "flash", flash), flash), 0.0, 1.0)
	for key: String in ["shake", "numbers", "big", "fullscreen", "auto_attack"]:
		set(key, flag(c.get_value("opt", key, get(key)), get(key)))
	var how: Variant = c.get_value("opt", "scheme", scheme)
	if how is String and binds.has(how):
		scheme = how
	for id: String in binds:
		var list: Variant = c.get_value("binds", id, [])
		if Binds.valid(list, id):
			binds[id] = list

## До 0.10 сложность была одна, нынешняя «обычная»: прежние победы и рекорд остаются за ней.
func _load_progress(c: ConfigFile) -> void:
	var old := cleared > 0 or best > 0
	var level: Variant = c.get_value("run", "difficulty", "normal" if old else "easy")
	difficulty = level if level is String and level in Data.difficulties(cleared) else "normal"
	var times: Variant = c.get_value("run", "best_times", {"normal": c.get_value("run", "best_time", 0)})
	var wins: Variant = c.get_value("run", "done", {})
	for id: String in Data.DIFFICULTY:
		if times is Dictionary and int(num(times.get(id, 0))) > 0:
			best_times[id] = int(num(times[id]))
	for i in cleared:
		var how: Variant = wins.get(i, "normal") if wins is Dictionary else "normal"
		done[i] = how if how is String and Data.DIFFICULTY.has(how) else "normal"
	var vows: Variant = c.get_value("run", "oaths", [])
	if vows is Array and cleared >= Data.OATH_FROM:
		oaths.assign(Data.OATHS.keys().filter(func(id: String) -> bool: return id in vows).slice(0, Data.OATH_MAX))
	ascent = clampi(int(num(c.get_value("run", "ascent", 0))), 0, Data.STAGES)
	_load_chronicle(c)
	var scenes: Variant = c.get_value("run", "seen", [])
	if scenes is Array:
		seen.assign(scenes.filter(func(s: Variant) -> bool: return s is String))

## Файл можно править руками, поэтому берём только то, что похоже на правду.
func _load_chronicle(c: ConfigFile) -> void:
	var dict := func(key: String) -> Dictionary:
		var v: Variant = c.get_value("chronicle", key, {})
		return v if v is Dictionary else {}
	var had: Variant = c.get_value("chronicle", "feats", [])
	if had is Array:
		feats.assign(Chronicle.feats().keys().filter(func(id: String) -> bool: return id in had))
	var counts: Dictionary = dict.call("tally")
	for key: Variant in counts:
		if key is String and counts[key] is int:
			tally[key] = maxi(counts[key], 0)
	var list: Variant = c.get_value("chronicle", "tasks", [])
	if list is Array:
		tasks.assign(list.filter(Chronicle.valid_task).slice(0, Chronicle.TASK_MAX))
	swaps = clampi(int(num(c.get_value("chronicle", "swaps", 1), 1.0)), 0, 1)
	var xp: Dictionary = dict.call("mastery")
	var worn: Dictionary = dict.call("looks")
	var first: Dictionary = dict.call("opens")
	for id: String in Data.HEROES:
		if xp.get(id) is int:
			mastery[id] = clampi(xp[id], 0, Chronicle.RANKS[-1])
		var rank := Chronicle.rank_of(id)
		if worn.get(id) is int and worn[id] in [1, 2, 3] and Chronicle.look_open(id, worn[id]):
			looks[id] = worn[id]
		var at: int = Data.HEROES[id].pool.find(first.get(id))
		if at in [1, 2] and rank >= Chronicle.OPEN_RANK[at]:
			opens[id] = first[id]
	daily = dict.call("daily")

func apply() -> void:
	TranslationServer.set_locale(lang)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_volume_db(1, linear_to_db(maxf(music, 0.0001)))
	# В браузере полный экран разрешён только после действия игрока.
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		set_window(fullscreen)

func set_window(full: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)

func store() -> void:
	if not persist:
		return
	var c := ConfigFile.new()
	c.set_value("run", "best", best)
	c.set_value("run", "trained", trained)
	c.set_value("run", "cleared", cleared)
	c.set_value("run", "gold", gold)
	c.set_value("run", "camp", camp)
	c.set_value("run", "best_times", best_times)
	c.set_value("run", "difficulty", difficulty)
	c.set_value("run", "done", done)
	c.set_value("run", "seen", seen)
	c.set_value("run", "oaths", oaths)
	c.set_value("run", "ascent", ascent)
	c.set_value("run", "heroes", heroes)
	c.set_value("run", "hero", hero)
	for key: String in ["feats", "tally", "tasks", "swaps", "mastery", "looks", "opens", "daily"]:
		c.set_value("chronicle", key, get(key))
	c.set_value("opt", "layouts", layouts)
	c.set_value("opt", "lang", lang)
	c.set_value("opt", "volume", volume)
	c.set_value("opt", "music", music)
	c.set_value("opt", "shake", shake)
	c.set_value("opt", "numbers", numbers)
	c.set_value("opt", "flash", flash)
	c.set_value("opt", "big", big)
	c.set_value("opt", "fullscreen", fullscreen)
	c.set_value("opt", "auto_attack", auto_attack)
	c.set_value("opt", "scheme", scheme)
	for id: String in binds:
		c.set_value("binds", id, binds[id])
	var err := write(c, PATH, SPARE, DRAFT)
	if err != OK:
		push_warning("Не удалось сохранить настройки: %s" % error_string(err))

## Сначала пишет рядом, потом подменяет: сбой посреди записи не портит прежний файл.
func write(c: ConfigFile, path: String, spare: String, draft: String) -> Error:
	var err := c.save(draft)
	if err != OK:
		return err
	if sound and FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, spare)
	err = DirAccess.rename_absolute(draft, path)
	if err != OK:
		err = c.save(path)
	sound = err == OK
	return err

func submit_score(score: int) -> bool:
	if score <= best:
		return false
	best = score
	store()
	return true

## Дать клятву или отказаться от неё. Четвёртую не дают.
func vow(id: String) -> bool:
	if id in oaths:
		oaths.erase(id)
	elif oaths.size() < Data.OATH_MAX:
		oaths.append(id)
	else:
		return false
	store()
	return true

## Выбрать персонажа, а если он ещё не куплен, сначала купить.
func take_hero(id: String) -> bool:
	if id not in heroes:
		var cost: int = Data.HEROES[id].cost
		if gold < cost:
			return false
		gold -= cost
		heroes.append(id)
	hero = id
	store()
	return true

func buy(id: String) -> bool:
	var level := int(camp.get(id, 0))
	var cost := Data.camp_cost(id, level)
	if level >= int(Data.CAMP[id][0]) or gold < cost:
		return false
	gold -= cost
	camp[id] = level + 1
	store()
	return true
