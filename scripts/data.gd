class_name Data
## Баланс игры в одном месте: способности, усиления, враги, главы, юрта.

const START := ["hook", "wall", "push"]
## Награда: редкость (0 обычная, 1 редкая, 2 легендарная) и сколько раз её можно взять.
const UPGRADES := {
	"power": [0, 99], "haste": [0, 5], "vigor": [0, 99], "boots": [0, 4], "long_hook": [0, 2],
	"pyre": [0, 4], "gale": [0, 3], "resonance": [1, 3],
	"rage": [0, 4], "sharp": [0, 3], "armor": [0, 4], "big_wall": [0, 2], "slam": [0, 4],
	"frostbite": [1, 2], "leech": [1, 3], "pierce": [1, 2], "twin": [1, 1], "steam_heart": [1, 2],
	"echo": [1, 2], "catalyst": [2, 1], "phoenix": [2, 1], "magnet": [0, 3],
}
const RARITY_WEIGHT := [6.0, 3.0, 1.2]
const RARITY_COLOR := [Color("e8d6ad"), Color("7cc7ff"), Color("ffb347")]
const REROLLS := 2

const ABILITIES := {
	"hook": {"cd": 4.5, "range": 460.0, "dmg": 14.0, "color": Color("f2c14e")},
	"wall": {"cd": 7.0, "range": 420.0, "dmg": 0.0, "color": Color("ff7a33")},
	"push": {"cd": 4.5, "range": 230.0, "dmg": 10.0, "color": Color("9be8d8")},
	"frost": {"cd": 7.0, "range": 440.0, "dmg": 10.0, "color": Color("7cc7ff")},
	"chain": {"cd": 4.5, "range": 460.0, "dmg": 24.0, "color": Color("c9a2ff")},
	"tornado": {"cd": 7.0, "range": 500.0, "dmg": 10.0, "color": Color("bfe9dd")},
	"drum": {"cd": 7.5, "range": 185.0, "dmg": 20.0, "color": Color("e58a5a")},
	"rain": {"cd": 7.5, "range": 480.0, "dmg": 12.0, "color": Color("b9dd8a")},
	"idol": {"cd": 6.5, "range": 380.0, "dmg": 36.0, "color": Color("a9abc4")},
	"swap": {"cd": 5.5, "range": 480.0, "dmg": 24.0, "color": Color("f08fd0")},
	"mark": {"cd": 6.0, "range": 520.0, "dmg": 12.0, "color": Color("ff6b6b")},
	"dash": {"cd": 4.0, "range": 250.0, "dmg": 14.0, "color": Color("ffe3a6")},
}

## Прокачка способностей: улучшение -> [способность, сколько раз можно взять].
## Четыре любых улучшения доводят способность до SKILL_MAX, и она становится супер-версией.
const SKILL_MAX := 5
const TALENTS := {
	"hook_many": ["hook", 2], "hook_dmg": ["hook", 2], "hook_hot": ["hook", 1],
	"wall_hurt": ["wall", 2], "wall_cd": ["wall", 2], "wall_cross": ["wall", 1],
	"push_wide": ["push", 2], "push_dmg": ["push", 2], "push_chill": ["push", 1],
	"frost_area": ["frost", 2], "frost_dmg": ["frost", 2], "frost_stun": ["frost", 1],
	"chain_jump": ["chain", 2], "chain_dmg": ["chain", 2], "chain_fork": ["chain", 1],
	"tornado_time": ["tornado", 2], "tornado_dmg": ["tornado", 2], "tornado_twin": ["tornado", 1],
	"drum_area": ["drum", 2], "drum_dmg": ["drum", 2], "drum_heal": ["drum", 1],
	"rain_area": ["rain", 2], "rain_dmg": ["rain", 2], "rain_time": ["rain", 2],
	"idol_more": ["idol", 2], "idol_dmg": ["idol", 2], "idol_time": ["idol", 1],
	"swap_area": ["swap", 2], "swap_dmg": ["swap", 2], "swap_fire": ["swap", 1],
	"mark_more": ["mark", 2], "mark_dmg": ["mark", 2], "mark_area": ["mark", 2],
	"dash_dmg": ["dash", 2], "dash_cd": ["dash", 2], "dash_fire": ["dash", 1],
}

## Персонажи: цена в золоте, стартовые способности, прибавка здоровья и свойства.
## Свойства с основой 1 умножаются, остальные прибавляются (World.mods).
const HEROES := {
	"mergen": {"cost": 0, "start": ["hook", "wall", "push"], "hp": 30, "mods": {"aim": 0.25, "atk": 1.1}},
	"aisulu": {"cost": 300, "start": ["rain", "wall", "push"], "hp": 0, "mods": {"arrows": 1, "pierce": 1, "dmg": 0.8}},
	"baksy": {"cost": 450, "start": ["frost", "chain", "drum"], "hp": -15, "mods": {"dmg": 1.35, "cd": 0.88, "atk": 0.7}},
	"batyr": {"cost": 600, "start": ["hook", "push", "idol"], "hp": 70, "mods": {"armor": 0.85, "slam": 1.5, "speed": 0.92}},
	"otshy": {"cost": 800, "start": ["wall", "tornado", "hook"], "hp": 0, "mods": {"burn": 1.7, "wall": 1.4, "ember": 3}},
	"barys": {"cost": 1000, "start": ["dash", "mark", "swap"], "hp": -25, "mods": {"speed": 1.18, "crit": 0.2, "atk": 1.15}},
}

## Предметы из сундуков. В сумке BAG мест, подходящая пара сама соединяется в предмет из RECIPES.
const BAG := 4
const SKIP_GOLD := 60   # за отказ от предмета
const ITEMS := ["mirror", "hourglass", "flint", "shard", "string", "bone", "cloak", "bell", "bowl", "fang", "staff", "stone"]
const RECIPES := {
	"eye": ["mirror", "hourglass"], "storm": ["flint", "shard"], "tengri": ["string", "bone"],
	"samruk": ["cloak", "bell"], "wolf": ["bowl", "fang"], "crown": ["staff", "stone"],
}

const ENEMIES := {
	"shade": {"hp": 14.0, "radius": 13.0, "mass": 0.6, "speed": 96.0, "score": 3, "xp": 1, "color": Color("5b2f8f")},
	"bones": {"hp": 26.0, "radius": 14.0, "mass": 0.8, "speed": 78.0, "score": 4, "xp": 1, "color": Color("aaa6bd")},
	"alpha": {"hp": 4200.0, "radius": 32.0, "mass": 5.0, "speed": 135.0, "score": 300, "xp": 0, "color": Color("55447a")},
	"stone": {"hp": 6400.0, "radius": 38.0, "mass": 6.0, "speed": 62.0, "score": 400, "xp": 0, "color": Color("6d6a85")},
	"raider": {"hp": 45.0, "radius": 17.0, "mass": 1.0, "speed": 118.0, "score": 10, "xp": 2, "color": Color("c2486a")},
	"archer": {"hp": 32.0, "radius": 15.0, "mass": 0.8, "speed": 100.0, "score": 15, "xp": 3, "color": Color("a05cc9")},
	"khan": {"hp": 7200.0, "radius": 34.0, "mass": 5.0, "speed": 82.0, "score": 500, "xp": 0, "color": Color("5b2f77")},
	"wolf": {"hp": 30.0, "radius": 16.0, "mass": 0.8, "speed": 185.0, "score": 15, "xp": 2, "color": Color("aaa6bd")},
	"imp": {"hp": 26.0, "radius": 14.0, "mass": 0.7, "speed": 140.0, "score": 15, "xp": 2, "color": Color("e0523f")},
	"guard": {"hp": 70.0, "radius": 18.0, "mass": 1.2, "speed": 84.0, "score": 25, "xp": 5, "color": Color("6d6a85")},
	"shaman": {"hp": 50.0, "radius": 16.0, "mass": 0.9, "speed": 92.0, "score": 30, "xp": 6, "color": Color("4f6f4a")},
	"brute": {"hp": 140.0, "radius": 29.0, "mass": 1.7, "speed": 70.0, "score": 40, "xp": 10, "color": Color("8a3b52")},
}

## Главы. mix: с какой секунды кого и с каким весом выпускать; rate: врагов в секунду в начале и в конце;
## events: кольцо окружает героя, elite несёт сундук. После time секунд выходит boss.
const CHAPTERS: Array[Dictionary] = [
	{"boss": "alpha", "time": 240.0, "scale": 1.4, "rate": [1.1, 3.3], "crowd": [26, 70],
		"mix": [
			[0, {"shade": 1}],
			[25, {"shade": 5, "raider": 2}],
			[60, {"shade": 5, "raider": 2, "wolf": 2}],
			[110, {"shade": 6, "raider": 2, "imp": 2, "archer": 1}],
			[160, {"shade": 6, "raider": 2, "wolf": 3, "archer": 1, "imp": 1}],
			[205, {"shade": 7, "raider": 3, "wolf": 2, "archer": 1, "imp": 2, "brute": 0.6}]],
		"events": [[45, "ring", "shade", 14], [80, "elite", "raider"], [130, "ring", "wolf", 7], [150, "elite", "wolf"], [185, "ring", "shade", 26], [215, "elite", "brute"]]},
	{"boss": "stone", "time": 300.0, "scale": 1.4, "rate": [1.3, 3.5], "crowd": [30, 80],
		"mix": [
			[0, {"bones": 1}],
			[25, {"bones": 5, "shade": 3, "archer": 1}],
			[70, {"bones": 7, "shade": 3, "raider": 1.5, "guard": 0.6, "archer": 0.8}],
			[130, {"bones": 6, "guard": 2, "shaman": 0.7, "imp": 2}],
			[190, {"bones": 7, "shade": 4, "brute": 0.8, "archer": 2, "shaman": 0.6}],
			[250, {"bones": 8, "guard": 2, "brute": 1, "imp": 2, "shaman": 0.7, "archer": 1}]],
		"events": [[40, "ring", "bones", 12], [90, "elite", "raider"], [120, "ring", "imp", 8], [150, "elite", "brute"], [200, "ring", "bones", 30], [230, "elite", "shaman"], [270, "ring", "guard", 9], [285, "elite", "brute"]]},
	{"boss": "khan", "time": 360.0, "scale": 2.05, "rate": [1.5, 4.0], "crowd": [34, 90],
		"mix": [
			[0, {"shade": 3, "bones": 2}],
			[25, {"shade": 4, "bones": 3, "raider": 2, "wolf": 1}],
			[80, {"shade": 5, "wolf": 3, "archer": 2, "imp": 1}],
			[140, {"bones": 6, "raider": 3, "guard": 2, "shaman": 0.7}],
			[210, {"shade": 6, "bones": 3, "brute": 1, "imp": 3, "archer": 1}],
			[290, {"shade": 6, "bones": 5, "raider": 2, "wolf": 2, "guard": 1, "brute": 1.2, "shaman": 0.6, "archer": 1.5}]],
		"events": [[40, "ring", "wolf", 9], [70, "elite", "raider"], [115, "ring", "shade", 22], [150, "elite", "guard"], [190, "ring", "imp", 10], [215, "elite", "brute"], [250, "ring", "bones", 32], [285, "elite", "shaman"], [310, "ring", "wolf", 14], [330, "elite", "brute"], [340, "elite", "guard"]]},
]
## Отдельный режим без конца: враги всех глав, босс каждые 150 секунд, земля меняется после каждого.
const FOREVER := {"time": 360.0, "scale": 1.0, "rate": [1.2, 4.0], "crowd": [26, 90], "events": [],
	"mix": [
		[0, {"shade": 1}],
		[25, {"shade": 5, "raider": 2}],
		[70, {"shade": 5, "raider": 2, "wolf": 2, "imp": 1}],
		[150, {"bones": 5, "shade": 3, "archer": 1.5, "guard": 1}],
		[230, {"bones": 5, "raider": 2, "wolf": 2, "imp": 2, "shaman": 0.6}],
		[300, {"shade": 6, "bones": 4, "brute": 0.8, "archer": 1.5, "guard": 1.5}],
		[420, {"shade": 6, "bones": 5, "raider": 2, "wolf": 2, "guard": 1, "brute": 1.2, "shaman": 0.7, "archer": 1.5, "imp": 1.5}]]}
const FOREVER_STEP := 150.0
## Через сколько секунд в бесконечной ночи приходит окружение или вожак.
const EVENT_STEP := 40.0
const BOSSES := ["alpha", "stone", "khan"]
## Бесконечная ночь после победы: боссы приходят по кругу через столько секунд.
const ENDLESS_STEP := 120.0
## Враги, о которых игроку стоит рассказать при первой встрече.
const NEWCOMERS := ["bones", "wolf", "imp", "guard", "shaman"]
const PRACTICE_KIT := ["power", "haste", "vigor", "pyre", "rage", "power", "pierce", "vigor", "armor", "rage", "slam"]

## Постоянные улучшения в юрте: сколько уровней и цена первого, дальше цена растёт.
const CAMP := {
	"camp_hp": [5, 60], "camp_dmg": [5, 80], "camp_armor": [4, 90],
	"camp_speed": [3, 70], "camp_magnet": [3, 50], "camp_gold": [4, 80], "camp_reroll": [2, 120],
}

## Рецепт, в который входит предмет.
static func recipe_of(id: String) -> String:
	for r: String in RECIPES:
		if id in RECIPES[r]:
			return r
	return ""

static func partner_of(id: String) -> String:
	var parts: Array = RECIPES[recipe_of(id)]
	return parts[1] if parts[0] == id else parts[0]

static func camp_cost(id: String, level: int) -> int:
	return int(CAMP[id][1]) * (level + 1)

## Сколько золота нужно, чтобы с этого уровня подняться на следующий.
static func xp_need(level: int) -> int:
	# После 25 уровня награды приходят реже, иначе в бесконечной ночи выбор мешал бы бою.
	return 5 + level * 4 + maxi(level - 25, 0) ** 2 / 2
