extends Node
## Настройки и рекорд. Файл user://save.cfg подходит для Steam Cloud.

const PATH := "user://save.cfg"
var best := 0
var lang := "ru"
var trained := false
var volume := 0.7
var music := 0.6
var shake := true
var fullscreen := false
var auto_attack := true
## "mouse": бег правой кнопкой, QWER. "wasd": бег на WASD. Клавиши способностей лежат в binds.
var scheme := "mouse"
var binds := Binds.DEFAULTS.duplicate(true)
## Тесты выключают запись, чтобы не трогать сохранение игрока.
var persist := true

func _ready() -> void:
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "Music")
	lang = "ru" if OS.get_locale_language() in ["ru", "kk", "be", "uk", "ky"] else "en"
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		best = c.get_value("run", "best", 0)
		lang = c.get_value("opt", "lang", lang)
		trained = c.get_value("run", "trained", best > 0)
		volume = c.get_value("opt", "volume", volume)
		music = c.get_value("opt", "music", music)
		shake = c.get_value("opt", "shake", shake)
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
	c.set_value("opt", "lang", lang)
	c.set_value("opt", "volume", volume)
	c.set_value("opt", "music", music)
	c.set_value("opt", "shake", shake)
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
