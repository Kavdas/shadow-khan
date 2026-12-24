extends Node
## Настройки и рекорд. Файл user://save.cfg подходит для Steam Cloud.

const PATH := "user://save.cfg"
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
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		best = c.get_value("run", "best", 0)
		cleared = clampi(int(c.get_value("run", "cleared", 0)), 0, Data.CHAPTERS.size())
		gold = maxi(int(c.get_value("run", "gold", 0)), 0)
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
				camp[id] = clampi(int(had.get(id, 0)), 0, Data.CAMP[id][0])
		lang = c.get_value("opt", "lang", lang)
		trained = c.get_value("run", "trained", best > 0)
		volume = c.get_value("opt", "volume", volume)
		music = c.get_value("opt", "music", music)
		shake = c.get_value("opt", "shake", shake)
		numbers = c.get_value("opt", "numbers", numbers)
		flash = clampf(float(c.get_value("opt", "flash", flash)), 0.0, 1.0)
		big = c.get_value("opt", "big", big)
		fullscreen = c.get_value("opt", "fullscreen", fullscreen)
		auto_attack = c.get_value("opt", "auto_attack", auto_attack)
		scheme = c.get_value("opt", "scheme", scheme)
		if not binds.has(scheme):
			scheme = "mouse"
		for id: String in binds:
			var list: Variant = c.get_value("binds", id, [])
			if Binds.valid(list, id):
				binds[id] = list
	apply()

## До 0.10 сложность была одна, нынешняя «обычная»: прежние победы и рекорд остаются за ней.
func _load_progress(c: ConfigFile) -> void:
	var old := cleared > 0 or best > 0
	var level: Variant = c.get_value("run", "difficulty", "normal" if old else "easy")
	difficulty = level if level is String and level in Data.difficulties(cleared) else "normal"
	var times: Variant = c.get_value("run", "best_times", {"normal": c.get_value("run", "best_time", 0)})
	var wins: Variant = c.get_value("run", "done", {})
	for id: String in Data.DIFFICULTY:
		if times is Dictionary and int(times.get(id, 0)) > 0:
			best_times[id] = int(times[id])
	for i in cleared:
		var how: Variant = wins.get(i, "normal") if wins is Dictionary else "normal"
		done[i] = how if how is String and Data.DIFFICULTY.has(how) else "normal"
	var vows: Variant = c.get_value("run", "oaths", [])
	if vows is Array and cleared >= Data.OATH_FROM:
		oaths.assign(Data.OATHS.keys().filter(func(id: String) -> bool: return id in vows).slice(0, Data.OATH_MAX))
	ascent = clampi(int(c.get_value("run", "ascent", 0)), 0, Data.STAGES)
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
	swaps = clampi(int(c.get_value("chronicle", "swaps", 1)), 0, 1)
	var xp: Dictionary = dict.call("mastery")
	var worn: Dictionary = dict.call("looks")
	var first: Dictionary = dict.call("opens")
	for id: String in Data.HEROES:
		if xp.get(id) is int:
			mastery[id] = clampi(xp[id], 0, Chronicle.RANKS[-1])
		var rank := Chronicle.rank_of(id)
		if worn.get(id) is int and worn[id] in [1, 2] and rank >= Chronicle.LOOK_RANK[worn[id]]:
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
	var err := c.save(PATH)
	if err != OK:
		push_warning("Не удалось сохранить настройки: %s" % error_string(err))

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
