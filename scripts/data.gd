class_name Data
## Баланс игры в одном месте: способности, усиления, враги, волны.

const START := ["hook", "wall", "push"]
## Награда: редкость (0 обычная, 1 редкая, 2 легендарная) и сколько раз её можно взять.
const UPGRADES := {
	"power": [0, 9], "haste": [0, 5], "vigor": [0, 9], "boots": [0, 4], "long_hook": [0, 2],
	"pyre": [0, 4], "gale": [0, 3], "resonance": [1, 3],
	"rage": [0, 4], "sharp": [0, 3], "armor": [0, 4], "big_wall": [0, 2], "slam": [0, 4],
	"frostbite": [1, 2], "leech": [1, 3], "pierce": [1, 2], "twin": [1, 1], "steam_heart": [1, 2],
	"echo": [1, 2], "catalyst": [2, 1], "phoenix": [2, 1],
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
	"raider": {"hp": 45.0, "radius": 17.0, "mass": 1.0, "speed": 118.0, "score": 10, "color": Color("c2486a")},
	"archer": {"hp": 32.0, "radius": 15.0, "mass": 0.8, "speed": 100.0, "score": 15, "color": Color("a05cc9")},
	"khan": {"hp": 1150.0, "radius": 34.0, "mass": 5.0, "speed": 82.0, "score": 500, "color": Color("5b2f77")},
	"wolf": {"hp": 30.0, "radius": 16.0, "mass": 0.8, "speed": 185.0, "score": 15, "color": Color("aaa6bd")},
	"imp": {"hp": 26.0, "radius": 14.0, "mass": 0.7, "speed": 140.0, "score": 15, "color": Color("e0523f")},
	"guard": {"hp": 70.0, "radius": 18.0, "mass": 1.2, "speed": 84.0, "score": 25, "color": Color("6d6a85")},
	"shaman": {"hp": 50.0, "radius": 16.0, "mass": 0.9, "speed": 92.0, "score": 30, "color": Color("4f6f4a")},
	"brute": {"hp": 140.0, "radius": 29.0, "mass": 1.7, "speed": 70.0, "score": 40, "color": Color("8a3b52")},
}

## Состав волн. После последней выходит хан.
const WAVES: Array[Dictionary] = [
	{"raider": 3},
	{"raider": 3, "wolf": 2},
	{"raider": 3, "archer": 2, "imp": 2},
	{"raider": 3, "archer": 1, "guard": 2, "brute": 1},
	{"raider": 3, "archer": 2, "wolf": 2, "shaman": 1, "brute": 1},
	{"raider": 4, "archer": 3, "guard": 1, "imp": 3, "shaman": 1, "brute": 2},
]
## В какой волне враг появляется впервые: игрок видит короткое пояснение.
const NEWCOMER := {2: "wolf", 3: "imp", 4: "guard", 5: "shaman"}
const BOSS_WAVE := 7
const PRACTICE_KIT := ["power", "haste", "vigor", "pyre", "rage"]
