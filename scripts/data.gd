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

const ENEMIES := {
	"shade": {"hp": 14.0, "radius": 13.0, "mass": 0.6, "speed": 96.0, "score": 3, "xp": 1, "color": Color("5b2f8f")},
	"bones": {"hp": 26.0, "radius": 14.0, "mass": 0.8, "speed": 78.0, "score": 4, "xp": 1, "color": Color("aaa6bd")},
	"alpha": {"hp": 3000.0, "radius": 32.0, "mass": 5.0, "speed": 135.0, "score": 300, "xp": 0, "color": Color("55447a")},
	"stone": {"hp": 4200.0, "radius": 38.0, "mass": 6.0, "speed": 62.0, "score": 400, "xp": 0, "color": Color("6d6a85")},
	"raider": {"hp": 45.0, "radius": 17.0, "mass": 1.0, "speed": 118.0, "score": 10, "xp": 2, "color": Color("c2486a")},
	"archer": {"hp": 32.0, "radius": 15.0, "mass": 0.8, "speed": 100.0, "score": 15, "xp": 3, "color": Color("a05cc9")},
	"khan": {"hp": 4600.0, "radius": 34.0, "mass": 5.0, "speed": 82.0, "score": 500, "xp": 0, "color": Color("5b2f77")},
	"wolf": {"hp": 30.0, "radius": 16.0, "mass": 0.8, "speed": 185.0, "score": 15, "xp": 2, "color": Color("aaa6bd")},
	"imp": {"hp": 26.0, "radius": 14.0, "mass": 0.7, "speed": 140.0, "score": 15, "xp": 2, "color": Color("e0523f")},
	"guard": {"hp": 70.0, "radius": 18.0, "mass": 1.2, "speed": 84.0, "score": 25, "xp": 5, "color": Color("6d6a85")},
	"shaman": {"hp": 50.0, "radius": 16.0, "mass": 0.9, "speed": 92.0, "score": 30, "xp": 6, "color": Color("4f6f4a")},
	"brute": {"hp": 140.0, "radius": 29.0, "mass": 1.7, "speed": 70.0, "score": 40, "xp": 10, "color": Color("8a3b52")},
}

## Главы. mix: с какой секунды кого и с каким весом выпускать; rate: врагов в секунду в начале и в конце;
## events: кольцо окружает героя, elite несёт сундук. После time секунд выходит boss.
const CHAPTERS: Array[Dictionary] = [
	{"boss": "alpha", "time": 240.0, "scale": 1.1, "rate": [1.1, 3.3], "crowd": [26, 70],
		"mix": [
			[0, {"shade": 1}],
			[25, {"shade": 5, "raider": 2}],
			[60, {"shade": 5, "raider": 2, "wolf": 2}],
			[110, {"shade": 6, "raider": 2, "imp": 2, "archer": 1}],
			[160, {"shade": 6, "raider": 2, "wolf": 3, "archer": 1, "imp": 1}],
			[205, {"shade": 7, "raider": 3, "wolf": 2, "archer": 1, "imp": 2, "brute": 0.6}]],
		"events": [[45, "ring", "shade", 14], [80, "elite", "raider"], [130, "ring", "wolf", 7], [150, "elite", "wolf"], [185, "ring", "shade", 26], [215, "elite", "brute"]]},
	{"boss": "stone", "time": 300.0, "scale": 1.25, "rate": [1.3, 3.5], "crowd": [30, 80],
		"mix": [
			[0, {"bones": 1}],
			[25, {"bones": 5, "shade": 3, "archer": 1}],
			[70, {"bones": 7, "shade": 3, "raider": 1.5, "guard": 0.6, "archer": 0.8}],
			[130, {"bones": 6, "guard": 2, "shaman": 0.7, "imp": 2}],
			[190, {"bones": 7, "shade": 4, "brute": 0.8, "archer": 2, "shaman": 0.6}],
			[250, {"bones": 8, "guard": 2, "brute": 1, "imp": 2, "shaman": 0.7, "archer": 1}]],
		"events": [[40, "ring", "bones", 12], [90, "elite", "raider"], [120, "ring", "imp", 8], [150, "elite", "brute"], [200, "ring", "bones", 30], [230, "elite", "shaman"], [270, "ring", "guard", 9], [285, "elite", "brute"]]},
	{"boss": "khan", "time": 360.0, "scale": 1.5, "rate": [1.5, 4.0], "crowd": [34, 90],
		"mix": [
			[0, {"shade": 3, "bones": 2}],
			[25, {"shade": 4, "bones": 3, "raider": 2, "wolf": 1}],
			[80, {"shade": 5, "wolf": 3, "archer": 2, "imp": 1}],
			[140, {"bones": 6, "raider": 3, "guard": 2, "shaman": 0.7}],
			[210, {"shade": 6, "bones": 3, "brute": 1, "imp": 3, "archer": 1}],
			[290, {"shade": 6, "bones": 5, "raider": 2, "wolf": 2, "guard": 1, "brute": 1.2, "shaman": 0.6, "archer": 1.5}]],
		"events": [[40, "ring", "wolf", 9], [70, "elite", "raider"], [115, "ring", "shade", 22], [150, "elite", "guard"], [190, "ring", "imp", 10], [215, "elite", "brute"], [250, "ring", "bones", 32], [285, "elite", "shaman"], [310, "ring", "wolf", 14], [330, "elite", "brute"], [340, "elite", "guard"]]},
]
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

static func camp_cost(id: String, level: int) -> int:
	return int(CAMP[id][1]) * (level + 1)

## Сколько золота нужно, чтобы с этого уровня подняться на следующий.
static func xp_need(level: int) -> int:
	return 5 + level * 4
