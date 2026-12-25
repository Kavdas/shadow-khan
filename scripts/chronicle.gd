class_name Chronicle
## Летопись: подвиги, поручения, мастерство героев и испытание дня. Всё, что она помнит, лежит в Save.

## Подвиг -> разовая награда золотом. Комбо и боссы добавляются в feats().
const FEATS := {
	"FIRST_WIN": 60, "STORY_END": 200, "SUPER": 30, "FORGE": 30, "KILLS_1": 50, "KILLS_2": 150, "ELITES": 60, "BEAR": 60, "LAIR": 100,
	"PLACES": 50, "FREED": 40, "RUNES": 50, "LEVEL": 60, "LEAN": 60, "CURSED": 60, "SWORN": 80, "HARD": 80, "NIGHTMARE": 150,
	"LONG_NIGHT": 80, "HEROES": 100, "TASKS": 80, "DAILY": 100, "MASTER": 150,
	"ASCENT": 80, "SUMMIT": 200,
}
## Кроме золота за эти подвиги дают предмет в сундуки или четвёртый облик героя.
const PRIZES := {"BEAR": "paw", "CURSED": "bead", "RUNES": "plume", "LAIR": "amulet"}
const LOOK_FEAT := {"mergen": "STORY_END", "aisulu": "LEAN", "baksy": "PLACES", "batyr": "HARD", "otshy": "SWORN", "barys": "ELITES",
	"kobyz": "FREED", "tomiris": "LONG_NIGHT"}
const COMBO_GOLD := 10
const BOSS_GOLD := 40
const COMBOS := ["FIREHOOK", "SPREAD", "FIRESTORM", "FIRERAIN", "DETONATE", "FIREDASH", "STEAM", "SHATTER", "CONDUCT", "ICESTORM", "HAIL", "ICEHOOK",
	"SHARDS", "ICEDASH", "THUNDER", "ROD", "RESOUND", "GUST", "VOLLEY", "STORMHUNT", "BORDER", "IMPACT", "HUNT", "POWDER",
	"FIREWOLF", "ICEWOLF", "HOWL", "PREY", "FIREWARD", "ICEWARD", "VOLTWARD",
	"FIRETRAP", "ICETRAP", "BAIT", "GLASS", "BURAN", "DRYSTORM", "QUICKSAND"]
## Подвиги, которые копятся годами: что считаем и сколько нужно.
const GOALS := {
	"KILLS_1": ["kill", 1000], "KILLS_2": ["kill", 10000], "ELITES": ["elite", 50], "BEAR": ["kill:bear", 1], "PLACES": ["place", 20],
	"FREED": ["place:captive", 5], "TASKS": ["task", 10], "DAILY": ["daily", 5],
}
## И те, что нужно успеть за одну ночь.
const NIGHT_GOALS := {"RUNES": ["rune", 5], "LEVEL": ["level", 40], "LONG_NIGHT": ["time", 10]}
const BEASTS := ["shade", "bones", "moth", "raider", "archer", "wolf", "imp", "guard", "shaman", "viper", "mirage", "ironclad", "magpie", "claw", "horseman", "banner", "brute", "bear", "boar", "eagle", "giant"]

## Вид поручения -> награда.
const TASKS := {"kill": 40, "combo": 40, "elite": 50, "place": 50, "rune": 50, "level": 60, "time": 60, "lean": 70, "vow": 80, "hero": 80}
const TASK_MAX := 3
const SWARM := ["shade", "bones", "moth"]
const HEAVY := ["guard", "shaman", "ironclad", "brute", "claw", "magpie", "horseman", "banner"]

## Опыт мастерства, с которого начинается каждое звание.
const RANKS := [0, 60, 150, 280, 450, 660, 910, 1200, 1540, 1940]
const RANK_GOLD := {2: 40, 4: 60, 6: 80, 8: 100, 9: 120}
const LOOK_RANK := [1, 3, 7]    # облики
const OPEN_RANK := [1, 5, 10]   # с какой способности из набора начинать

const DAILY_GOLD := 150
const DAILY_CAMP := 2           # юрта в испытании у всех одинаковая
const DAILY_REROLLS := 2

static var night := {}                      # счёт этой ночи
static var fresh: Array[Dictionary] = []    # новости, которые ещё не показали

static func feats() -> Dictionary:
	var out := {}
	for b: String in Data.BOSSES:
		out["BOSS_" + b] = BOSS_GOLD
	out.merge(FEATS)
	for c: String in COMBOS:
		out["COMBO_" + c] = COMBO_GOLD
	return out

static func feat_name(id: String) -> String:
	if id.begins_with("BOSS_"):
		return Loc.tr("F_BOSS") % Loc.tr(id)
	return Loc.tr("F_COMBO") % Loc.tr("C_" + id.trim_prefix("COMBO_")) if id.begins_with("COMBO_") else Loc.tr("F_" + id)

## Засчитывает подвиг. Награда приходит один раз.
static func earn(id: String) -> bool:
	var all := feats()
	if id in Save.feats or not all.has(id):
		return false
	Save.feats.append(id)
	Save.gold += all[id]
	_tell("FEAT", feat_name(id), all[id])
	if gift_name(id) != "":
		_tell("GIFT", gift_name(id), 0)
	Save.store()
	return true

## Чей облик открывает подвиг, или "".
static func dressed(id: String) -> String:
	var who: Variant = LOOK_FEAT.find_key(id)
	return who if who else ""

## Что подвиг даёт кроме золота.
static func gift_name(id: String) -> String:
	if PRIZES.has(id):
		return Loc.tr("GIFT_ITEM") % Loc.tr(PRIZES[id])
	return Loc.tr("GIFT_LOOK") % Loc.tr("H_" + dressed(id)) if dressed(id) != "" else ""

## Трофеи, которые уже попадаются в сундуках.
static func trophies() -> Array:
	return PRIZES.keys().filter(func(id: String) -> bool: return id in Save.feats).map(func(id: String) -> String: return PRIZES[id])

## Первые облики открывает звание, последний подвиг.
static func look_open(hero: String, i: int) -> bool:
	return rank_of(hero) >= LOOK_RANK[i] if i < LOOK_RANK.size() else LOOK_FEAT[hero] in Save.feats

static func _tell(kind: String, what: String, gold: int) -> void:
	fresh.append({"kind": kind, "what": what, "gold": gold})

## Подвиги за то, что игрок сделал раньше, чем появилась летопись.
static func catch_up() -> void:
	var old := Save.feats.size()
	var had := Save.gold
	for i in Save.cleared:
		Platform.unlock("BOSS_" + String(Data.CHAPTERS[i].boss))
	if Save.cleared >= Data.ACT_SIZE:
		Platform.unlock("FIRST_WIN")
	if Save.cleared >= Data.STORY_LENGTH:
		Platform.unlock("STORY_END")
	for how: String in Save.done.values():
		_brave(how)
	if not Save.best_times.is_empty() and Save.best_times.values().max() >= 600:
		Platform.unlock("LONG_NIGHT")
	if Save.heroes.size() >= Data.HEROES.size():
		Platform.unlock("HEROES")
	_check()
	if Save.feats.size() - old > 1:
		fresh.clear()
		_tell("FEAT", Loc.tr("CAUGHT_UP") % (Save.feats.size() - old), Save.gold - had)
	for q in Save.tasks:
		q.erase("wait")
	while Save.tasks.size() < TASK_MAX:
		Save.tasks.append(roll_task())
	Save.store()   # иначе перезапуск менял бы поручения

static func _brave(how: String) -> void:
	if Data.grade(how) >= Data.grade("hard"):
		Platform.unlock("HARD")
	if how == "nightmare":
		Platform.unlock("NIGHTMARE")

static func _check() -> void:
	if Data.LAIR.all(func(k: String) -> bool: return count("kill:" + k) > 0):
		Platform.unlock("LAIR")
	for id: String in GOALS:
		if count(GOALS[id][0]) >= GOALS[id][1]:
			Platform.unlock(id)
	for id: String in NIGHT_GOALS:
		if int(night.get(NIGHT_GOALS[id][0], 0)) >= NIGHT_GOALS[id][1]:
			Platform.unlock(id)

static func count(key: String) -> int:
	return int(Save.tally.get(key, 0))

static func begin() -> void:
	night.clear()
	for q in Save.tasks:
		q.erase("wait")

## Что-то случилось в бою: растут счётчики, поручения и подвиги.
static func note(what: String, arg := "") -> void:
	for key: String in [what] + ([what + ":" + arg] if arg != "" else []):
		night[key] = int(night.get(key, 0)) + 1
		Save.tally[key] = count(key) + 1
	for q: Dictionary in Save.tasks.duplicate():
		if q.kind == what and (q.arg == "" or q.arg == arg):
			_advance(q, int(night[what]) if what == "rune" else int(q.have) + 1)
	if what != "kill" or count("kill") % 50 == 0 or arg in Data.LAIR:
		_check()

## Показатель ночи: уровень героя или прожитые минуты.
static func reach(what: String, value: int) -> void:
	if value <= int(night.get(what, 0)):
		return
	night[what] = value
	for q: Dictionary in Save.tasks.duplicate():
		if q.kind == what:
			_advance(q, value)
	_check()

## Босс повержен: в главе, в испытании или в бесконечной ночи.
static func felled(hero: String, boss: String) -> void:
	Platform.unlock("BOSS_" + boss)
	for q: Dictionary in Save.tasks.duplicate():
		if q.kind == "hero" and q.arg == hero + ":" + boss:
			_advance(q, q.n)

## Глава пройдена.
static func won(world: World) -> void:
	var lean := int(night.get("kazy", 0)) == 0
	if lean:
		Platform.unlock("LEAN")
	if world.places.curse != "":
		Platform.unlock("CURSED")
	if world.oaths.size() >= Data.OATH_MAX:
		Platform.unlock("SWORN")
	_brave(world.rated)
	for q: Dictionary in Save.tasks.duplicate():
		if q.kind == "lean" and lean or q.kind == "vow" and world.oaths.size() >= 2:
			_advance(q, q.n)

static func _advance(q: Dictionary, have: int) -> void:
	# Пришедшее посреди ночи считается со следующей, поэтому за забег не больше трёх наград.
	if q.has("wait"):
		return
	q.have = clampi(have, q.have, q.n)
	if q.have < q.n:
		return
	var at := Save.tasks.find(q)
	var said := task_text(q)
	Save.gold += TASKS[q.kind]
	Save.tally["task"] = count("task") + 1
	Save.tasks[at] = roll_task()
	Save.tasks[at].wait = true
	_tell("TASK", said, TASKS[q.kind])
	_check()
	Save.store()

## Новое поручение, которое игрок может выполнить своими героями и в открытых главах. Виды не повторяются.
static func roll_task() -> Dictionary:
	var kinds := TASKS.keys().filter(func(k: String) -> bool: return not Save.tasks.any(func(q: Dictionary) -> bool: return q.kind == k))
	if Save.cleared < Data.OATH_FROM:
		kinds.erase("vow")
	var kind: String = kinds.pick_random()
	var q := {"kind": kind, "arg": "", "n": 1, "have": 0}
	match kind:
		"kill":
			q.arg = beasts_met().filter(func(k: String) -> bool: return k not in Data.LAIR).pick_random()
			q.n = 200 if q.arg in SWARM else 15 if q.arg in HEAVY else 50
		"combo":
			var can: Array[String] = ["IMPACT"]
			for c: String in Data.PAIRS:
				for h in Save.heroes:
					if c not in can and Data.PAIRS[c].any(func(p: Array) -> bool: return p[0] in Data.HEROES[h].pool and p[1] in Data.HEROES[h].pool):
						can.append(c)
			q.arg = can.pick_random()
			q.n = 60 if q.arg == "IMPACT" else 15
		"elite": q.n = 8
		"place": q.n = 4
		"rune": q.n = 3
		"level": q.n = 20 if Save.cleared < 3 else 28
		"time": q.n = 6
		"hero": q.arg = Save.heroes.pick_random() + ":" + String(Data.CHAPTERS[randi() % (mini(Save.cleared, Data.CHAPTERS.size() - 1) + 1)].boss)
	return q

static func task_text(q: Dictionary) -> String:
	match q.kind:
		"kill": return Loc.tr("Q_kill") % Loc.tr("E_" + q.arg)
		"combo": return Loc.tr("Q_combo") % Loc.tr("C_" + q.arg).to_lower()
		"hero": return Loc.tr("Q_hero") % [Loc.tr("H_" + q.arg.get_slice(":", 0)), Loc.tr("BOSS_" + q.arg.get_slice(":", 1))]
		"level", "time": return Loc.tr("Q_" + q.kind) % int(q.n)
	return Loc.tr("Q_" + q.kind)

## Поручение из файла сохранения могло испортиться.
static func valid_task(q: Variant) -> bool:
	if not (q is Dictionary and q.get("kind") is String and TASKS.has(q.kind) and q.get("arg") is String and q.get("n") is int and q.get("have") is int and q.n > 0):
		return false
	match q.kind:
		"kill": return q.arg in BEASTS
		"combo": return q.arg in COMBOS
		"hero": return Data.HEROES.has(q.arg.get_slice(":", 0)) and q.arg.get_slice(":", 1) in Data.BOSSES
	return q.arg == ""

static func swap_task(i: int) -> bool:
	if Save.swaps <= 0:
		return false
	Save.swaps -= 1
	Save.tasks[i] = roll_task()
	Save.store()
	return true

## Враги, которых игрок уже видел: убил или прошёл главу, где они живут.
static func beasts_met() -> Array:
	var out := {}
	for i in mini(Save.cleared + 1, Data.CHAPTERS.size()):
		if i < Save.cleared or i == 0:
			for part: Array in Data.CHAPTERS[i].mix:
				out.merge(part[1])
	return BEASTS.filter(func(k: String) -> bool: return out.has(k) or count("kill:" + k) > 0)

# --- Мастерство ---

static func rank_of(hero: String) -> int:
	var xp := int(Save.mastery.get(hero, 0))
	return RANKS.filter(func(need: int) -> bool: return xp >= need).size()

## Опыт за забег: время до десяти минут, боссы и победа. Дольше стоять ради опыта нет смысла.
static func lesson(world: World, win: bool) -> int:
	return int((minf(world.t, 600.0) / 6.0 + 15.0 * mini(world.bosses_met, 4) + (40.0 if win else 0.0)) * Data.DIFFICULTY[world.rated].gold)

static func train(hero: String, xp: int) -> void:
	var was := rank_of(hero)
	Save.mastery[hero] = mini(int(Save.mastery.get(hero, 0)) + maxi(xp, 0), RANKS[-1])
	for r in range(was + 1, rank_of(hero) + 1):
		Save.gold += RANK_GOLD.get(r, 0)
		_tell("RANK", Loc.tr("RANK_UP") % [Loc.tr("H_" + hero), r], RANK_GOLD.get(r, 0))
	if rank_of(hero) >= RANKS.size():
		Platform.unlock("MASTER")

# --- Испытание дня ---

static func today() -> String:
	return Time.get_date_string_from_system()

## Один и тот же день даёт всем одного героя, набор и клятвы. Кто не дошёл до главы, получает похожую из первого акта.
static func trial(date: String, cleared: int) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = ("khan" + date).hash()
	var draw := func(pool: Array) -> Variant: return pool.pop_at(dice.randi() % pool.size())
	var hero: String = draw.call(Data.HEROES.keys())
	var chapter: int = draw.call(range(Data.CHAPTERS.size()))
	var skills: Array = Data.HEROES[hero].pool.slice(1)
	var items: Array = Data.ITEMS.duplicate()
	var vows: Array = Data.OATHS.keys()
	return {"date": date, "seed": dice.seed, "hero": hero, "chapter": chapter if chapter <= cleared else chapter % Data.ACT_SIZE,
		"skill": draw.call(skills), "items": [draw.call(items), draw.call(items)], "oaths": [draw.call(vows), draw.call(vows), draw.call(vows)]}

## Лучший счёт сегодня. Новый день начинается с нуля.
static func daily_best(date: String) -> int:
	return int(Save.num(Save.daily.get("best", 0))) if Save.daily.get("date") == date else 0

## Дни идут только вперёд: перевод часов назад старую награду не вернёт.
static func daily_won(date: String) -> bool:
	return date <= _paid()

## За какой день награда получена последней.
static func _paid() -> String:
	var last: Variant = Save.daily.get("paid", Save.daily.get("date", "") if Save.daily.get("won", false) is bool and Save.daily.get("won", false) else "")
	return last if last is String else ""

## Записывает попытку и возвращает золото: его платят за первую победу дня.
static func close_trial(date: String, win: bool, score: int) -> int:
	var first := win and not daily_won(date)
	Save.daily = {"date": date, "best": maxi(score, daily_best(date)), "won": win or daily_won(date), "paid": date if first else _paid()}
	if first:
		Save.gold += DAILY_GOLD
		Save.tally["daily"] = count("daily") + 1
		_check()
	Save.store()
	return DAILY_GOLD if first else 0
