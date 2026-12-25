class_name Data
## Баланс игры в одном месте: способности, усиления, враги, главы, юрта.

## Награда: редкость (0 обычная, 1 редкая, 2 легендарная) и сколько раз её можно взять.
const UPGRADES := {
	"power": [0, 4], "haste": [0, 4], "vigor": [0, 4], "boots": [0, 4], "long_hook": [0, 2],
	"pyre": [0, 4], "gale": [0, 3], "resonance": [1, 3],
	"rage": [0, 4], "sharp": [0, 3], "armor": [0, 4], "big_wall": [0, 2], "slam": [0, 4],
	"frostbite": [1, 2], "leech": [1, 3], "pierce": [1, 2], "twin": [1, 1], "steam_heart": [1, 2],
	"echo": [1, 2], "catalyst": [2, 1], "phoenix": [2, 1], "magnet": [0, 3],
}
const RARITY_WEIGHT := [6.0, 3.0, 1.2]
const RARITY_COLOR := [Color("e8d6ad"), Color("7cc7ff"), Color("ffb347")]
const REROLLS := 2
## Когда все бонусы разобраны: маленькие награды без предела. Значок берётся у похожего бонуса.
const FILLERS := {"feast": "vigor", "drill": "sharp", "sinew": "armor"}
## Опыт для первых уровней: они приносят способности, поэтому приходят быстро.
const XP_FIRST: Array[int] = [5, 8, 12]
## Ниже этой доли перезарядка не опускается, сколько бонусов ни собери.
const CD_FLOOR := 0.6

const ABILITIES := {
	"hook": {"cd": 4.5, "range": 460.0, "dmg": 12.0, "color": Color("f2c14e")},
	"wall": {"cd": 7.0, "range": 420.0, "dmg": 0.0, "color": Color("ff7a33")},
	"push": {"cd": 4.5, "range": 230.0, "dmg": 8.0, "color": Color("9be8d8")},
	"frost": {"cd": 7.0, "range": 440.0, "dmg": 8.0, "color": Color("7cc7ff")},
	"chain": {"cd": 4.5, "range": 460.0, "dmg": 17.0, "color": Color("c9a2ff")},
	"tornado": {"cd": 7.0, "range": 500.0, "dmg": 7.0, "color": Color("bfe9dd")},
	"drum": {"cd": 7.5, "range": 185.0, "dmg": 15.0, "color": Color("e58a5a")},
	"rain": {"cd": 7.5, "range": 480.0, "dmg": 8.0, "color": Color("b9dd8a")},
	"idol": {"cd": 6.5, "range": 380.0, "dmg": 28.0, "color": Color("a9abc4")},
	"swap": {"cd": 5.5, "range": 480.0, "dmg": 20.0, "color": Color("f08fd0")},
	"mark": {"cd": 6.0, "range": 520.0, "dmg": 10.0, "color": Color("ff6b6b")},
	"dash": {"cd": 4.0, "range": 250.0, "dmg": 12.0, "color": Color("ffe3a6")},
	"call": {"cd": 9.5, "range": 300.0, "dmg": 10.0, "color": Color("9fc6ff")},
	"ward": {"cd": 10.0, "range": 150.0, "dmg": 26.0, "color": Color("ffd27a")},
	"trap": {"cd": 6.5, "range": 380.0, "dmg": 30.0, "color": Color("d8d2e6")},
	"sand": {"cd": 10.0, "range": 150.0, "dmg": 6.0, "color": Color("e8c98a")},
}

## Прокачка способностей: улучшение -> [способность, сколько раз можно взять].
## Четыре любых улучшения доводят способность до SKILL_MAX, и она становится супер-версией.
const SKILL_MAX := 5
## Свой предмет у каждой способности. До предпоследнего уровня она растёт свободно, а супер-версию открывает он, любого уровня.
const KEYS := {"hook": "string", "wall": "flint", "push": "bell", "frost": "shard", "chain": "staff", "tornado": "cloak",
	"drum": "stone", "rain": "fang", "idol": "bone", "swap": "mirror", "mark": "bowl", "dash": "hourglass", "call": "horn", "ward": "buckler",
	"trap": "lasso", "sand": "scarf"}
## Больше стольких лучников толпа сразу не присылает: от их стрел гибли раньше всего.
const ARCHER_MAX := 4
## То же для змей: они плюют ядом издалека.
const VIPER_MAX := 5
## Железных воинов тоже немного: каждого надо сначала поджечь, заморозить или оглушить.
const IRON_MAX := 9
## Сороки и жезтырнак берут хитростью, а не числом.
const MAGPIE_MAX := 2
const CLAW_MAX := 4
## Всадники носятся по всему полю, а знаменосец торопит остальных: больше двух знамён не нужно.
const HORSEMAN_MAX := 4
const BANNER_MAX := 2
## Награда золотом за победу, по главам.
const WIN_GOLD := [100, 150, 200, 230, 260, 300, 340, 380, 500]
## Сложность, от лёгкой к тяжёлой. foe: толпа, boss: поединок, gold: золото за забег.
## speed: бег врагов, haste: как быстро они замахиваются, pace: темп босса,
## stagger: сколько босс лежит без покрова, rage: на какой доле здоровья он впадает в ярость, food: как редко падает казы.
## firm: сколько секунд после падения способности не берут покров босса. lead: насколько точно он бьёт на опережение.
## start: с какой доли толпа начинает ночь, полную силу она набирает за RAMP секунд.
const DIFFICULTY := {
	"easy": {"foe_hp": 0.85, "foe_bite": 0.65, "boss_hp": 0.8, "boss_bite": 0.7, "crowd": 0.85, "gold": 0.8,
		"speed": 1.0, "haste": 1.0, "pace": 1.0, "firm": 2.0, "lead": 0.5, "stagger": 1.0, "rage": 0.5, "food": 1.0, "start": 1.0},
	"normal": {"foe_hp": 1.05, "foe_bite": 1.1, "boss_hp": 1.1, "boss_bite": 0.76, "crowd": 1.05, "gold": 1.0,
		"speed": 1.0, "haste": 1.0, "pace": 1.05, "firm": 4.0, "lead": 1.0, "stagger": 1.0, "rage": 0.5, "food": 1.0, "start": 1.0},
	"hard": {"foe_hp": 1.55, "foe_bite": 2.0, "boss_hp": 1.3, "boss_bite": 1.1, "crowd": 1.25, "gold": 1.5,
		"speed": 1.12, "haste": 1.2, "pace": 1.2, "firm": 5.5, "lead": 1.0, "stagger": 0.75, "rage": 0.65, "food": 1.4, "start": 0.8},
	"nightmare": {"foe_hp": 1.9, "foe_bite": 2.5, "boss_hp": 1.55, "boss_bite": 1.5, "crowd": 1.4, "gold": 2.0,
		"speed": 1.2, "haste": 1.35, "pace": 1.35, "firm": 6.5, "lead": 1.0, "stagger": 0.6, "rage": 0.8, "food": 1.8, "start": 0.8},
}
const RAMP := 210.0
## Кошмар открывает победа в последней главе истории.
const STORY_LENGTH := 9
const ACT_SIZE := 3

## Сложности, которые игрок может выбрать, если прошёл столько глав.
static func difficulties(cleared: int) -> Array:
	return DIFFICULTY.keys().slice(0, 4 if cleared >= STORY_LENGTH else 3)

## Место сложности в списке: чем больше, тем труднее.
static func grade(id: String) -> int:
	return DIFFICULTY.keys().find(id)
## Во сколько раз больнее бьют враги, по главам.
## Во втором акте враги сами сильнее и коварнее, поэтому множитель чуть ниже, чем в ставке хана.
const BITE := [1.0, 1.12, 1.5, 1.4, 1.45, 1.5, 1.85, 1.9, 1.95]
const RANK_MAX := 3
## Комбо -> какие пары способностей его дают. По этой таблице игра подсказывает сочетания.
const PAIRS := {
	"FIREHOOK": [["hook", "wall"], ["swap", "wall"]], "SPREAD": [["push", "wall"]], "FIRESTORM": [["tornado", "wall"]],
	"FIRERAIN": [["rain", "wall"]], "DETONATE": [["drum", "wall"]], "FIREDASH": [["dash", "wall"]], "STEAM": [["frost", "wall"]],
	"SHATTER": [["frost", "push"]], "CONDUCT": [["chain", "frost"]], "ICESTORM": [["tornado", "frost"]], "HAIL": [["rain", "frost"]],
	"ICEHOOK": [["push", "frost"], ["hook", "frost"]], "SHARDS": [["drum", "frost"]], "ICEDASH": [["dash", "frost"]],
	"THUNDER": [["chain", "tornado"]], "ROD": [["chain", "idol"]], "RESOUND": [["drum", "idol"]], "GUST": [["push", "tornado"]],
	"VOLLEY": [["rain", "mark"]], "STORMHUNT": [["chain", "mark"]], "BORDER": [["push", "idol"]],
	"FIREWOLF": [["call", "wall"]], "ICEWOLF": [["call", "frost"]], "HOWL": [["call", "drum"]], "PREY": [["call", "mark"]],
	"FIREWARD": [["ward", "wall"]], "ICEWARD": [["ward", "frost"]], "VOLTWARD": [["ward", "chain"]],
	"FIRETRAP": [["trap", "wall"]], "ICETRAP": [["trap", "frost"]], "BAIT": [["trap", "push"], ["trap", "hook"]],
	"GLASS": [["sand", "wall"]], "BURAN": [["sand", "frost"]], "DRYSTORM": [["sand", "chain"]], "QUICKSAND": [["sand", "trap"]],
}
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
	"call_more": ["call", 2], "call_dmg": ["call", 2], "call_time": ["call", 1],
	"ward_power": ["ward", 2], "ward_dmg": ["ward", 2], "ward_area": ["ward", 1],
	"trap_more": ["trap", 2], "trap_dmg": ["trap", 2], "trap_area": ["trap", 1],
	"sand_area": ["sand", 2], "sand_dmg": ["sand", 2], "sand_time": ["sand", 1],
}

## Персонажи: цена в золоте, стартовая способность, набор, из которого приходят остальные, прибавка здоровья и свойства.
## Свойства с основой 1 умножаются, остальные прибавляются (World.mods).
## Оружие героев. reach: дальность, gap: секунд между атаками, dmg: урон одного попадания.
## bow: чем дальше цель, тем больнее. knives: пролетают насквозь и возвращаются. staff: духи сами ищут врага.
## mace: удар по дуге, каждый третий отбрасывает. pot: горшок с огнём взрывается у цели. claws: быстрые взмахи, четвёртый пускает волну.
## lance: длинный выпад, сила растёт с разгоном коня; на полном скаку копыта сбивают мелочь.
## kobyz: звук летит сквозь врагов, каждая четвёртая нота поднимает духа.
const WEAPONS := {
	"bow": {"reach": 340.0, "gap": 0.6, "dmg": 9.0},
	"knives": {"reach": 250.0, "gap": 0.7, "dmg": 6.5},
	"staff": {"reach": 330.0, "gap": 0.6, "dmg": 12.0},
	"mace": {"reach": 104.0, "gap": 0.72, "dmg": 19.0, "arc": 1.15},
	"pot": {"reach": 280.0, "gap": 0.8, "dmg": 11.0, "blast": 62.0},
	"claws": {"reach": 92.0, "gap": 0.36, "dmg": 10.5, "arc": 0.95},
	"kobyz": {"reach": 280.0, "gap": 0.66, "dmg": 6.0, "ghost": 4.0},
	"lance": {"reach": 150.0, "gap": 0.62, "dmg": 16.0, "half": 20.0, "hoof": 9.0, "walk": 0.95, "ride": 1.7},
}
const MELEE := ["mace", "claws", "lance"]

const HEROES := {
	"mergen": {"weapon": "bow", "cost": 0, "start": ["hook"], "pool": ["hook", "wall", "push", "rain", "mark", "tornado", "call"], "hp": 30, "mods": {"aim": 0.25, "atk": 1.1}},
	"aisulu": {"weapon": "knives", "cost": 300, "start": ["rain"], "pool": ["rain", "tornado", "push", "frost", "mark", "dash", "sand"], "hp": 0, "mods": {"arrows": 1, "dmg": 0.8}},
	"baksy": {"weapon": "staff", "cost": 450, "start": ["chain"], "pool": ["chain", "frost", "drum", "swap", "tornado", "idol"], "hp": -15, "mods": {"dmg": 1.35, "cd": 0.88, "atk": 0.7}},
	"batyr": {"weapon": "mace", "cost": 600, "start": ["push"], "pool": ["push", "hook", "idol", "drum", "wall", "dash", "ward"], "hp": 70, "mods": {"armor": 0.78, "slam": 1.5, "speed": 0.92}},
	"otshy": {"weapon": "pot", "cost": 800, "start": ["wall"], "pool": ["wall", "tornado", "rain", "drum", "hook", "chain", "trap"], "hp": 0, "mods": {"burn": 1.7, "wall": 1.4, "ember": 3}},
	"barys": {"weapon": "claws", "cost": 1000, "start": ["dash"], "pool": ["dash", "mark", "swap", "chain", "frost", "push"], "hp": 0, "mods": {"speed": 1.18, "crit": 0.2, "atk": 1.15, "armor": 0.84}},
	"kobyz": {"weapon": "kobyz", "cost": 1200, "start": ["call"], "pool": ["call", "ward", "mark", "drum", "chain", "frost"], "hp": -20, "mods": {"spirit": 1.3}},
	"tomiris": {"weapon": "lance", "cost": 1400, "start": ["sand"], "pool": ["sand", "trap", "push", "dash", "mark", "wall"], "hp": 35, "mods": {"speed": 1.2, "armor": 0.84}},
}

## Предметы из сундуков. В сумке BAG мест, подходящая пара сама соединяется в предмет из RECIPES.
const BAG := 4
const SKIP_HEAL := 50.0   # за отказ от предмета
const ITEMS := ["mirror", "hourglass", "flint", "shard", "string", "bone", "cloak", "bell", "bowl", "fang", "staff", "stone", "horn", "buckler", "flask", "spur", "lasso", "scarf"]
## Трофеи: пары у них нет, а в сундуках они появляются после своего подвига (Chronicle.PRIZES).
const TROPHIES := ["paw", "bead", "plume", "amulet"]
const RECIPES := {
	"eye": ["mirror", "hourglass"], "storm": ["flint", "shard"], "tengri": ["string", "bone"],
	"samruk": ["cloak", "bell"], "wolf": ["bowl", "fang"], "crown": ["staff", "stone"],
	"clan": ["horn", "buckler"], "tulpar": ["flask", "spur"], "steppe": ["lasso", "scarf"],
}

const ENEMIES := {
	"shade": {"hp": 14.0, "radius": 13.0, "mass": 0.6, "speed": 96.0, "score": 3, "xp": 1, "color": Color("5b2f8f")},
	"bones": {"hp": 26.0, "radius": 14.0, "mass": 0.8, "speed": 78.0, "score": 4, "xp": 1, "color": Color("aaa6bd")},
	"alpha": {"hp": 4400.0, "radius": 32.0, "mass": 5.0, "speed": 135.0, "score": 300, "xp": 0, "color": Color("55447a")},
	"stone": {"hp": 6400.0, "radius": 38.0, "mass": 6.0, "speed": 62.0, "score": 400, "xp": 0, "color": Color("6d6a85")},
	"raider": {"hp": 45.0, "radius": 17.0, "mass": 1.0, "speed": 118.0, "score": 10, "xp": 2, "color": Color("c2486a")},
	"archer": {"hp": 32.0, "radius": 15.0, "mass": 0.8, "speed": 100.0, "score": 15, "xp": 3, "color": Color("a05cc9")},
	"khan": {"hp": 5300.0, "radius": 34.0, "mass": 5.0, "speed": 82.0, "score": 500, "xp": 0, "color": Color("5b2f77")},
	"aidahar": {"hp": 8400.0, "radius": 40.0, "mass": 6.0, "speed": 72.0, "score": 600, "xp": 0, "color": Color("1f8a84")},
	"albasty": {"hp": 10500.0, "radius": 30.0, "mass": 4.5, "speed": 125.0, "score": 700, "xp": 0, "color": Color("c98a2b")},
	"dev": {"hp": 12500.0, "radius": 40.0, "mass": 7.0, "speed": 82.0, "score": 800, "xp": 0, "color": Color("a8623f")},
	"iron": {"hp": 12800.0, "radius": 40.0, "mass": 7.0, "speed": 105.0, "score": 900, "xp": 0, "color": Color("6d6a85")},
	"shadow": {"hp": 12500.0, "radius": 28.0, "mass": 4.6, "speed": 165.0, "score": 1000, "xp": 0, "color": Color("5b2f8f")},
	"kempir": {"hp": 18500.0, "radius": 42.0, "mass": 7.0, "speed": 100.0, "score": 1500, "xp": 0, "color": Color("541d30")},
	"ironclad": {"hp": 60.0, "radius": 17.0, "mass": 1.3, "speed": 86.0, "score": 28, "xp": 5, "color": Color("aaa6bd")},
	"moth": {"hp": 11.0, "radius": 11.0, "mass": 0.4, "speed": 158.0, "score": 4, "xp": 1, "color": Color("9a5fe0")},
	"viper": {"hp": 34.0, "radius": 15.0, "mass": 0.8, "speed": 92.0, "score": 18, "xp": 3, "color": Color("4f6f4a")},
	"mirage": {"hp": 42.0, "radius": 15.0, "mass": 0.8, "speed": 112.0, "score": 20, "xp": 3, "color": Color("5b2f8f")},
	"wolf": {"hp": 30.0, "radius": 16.0, "mass": 0.8, "speed": 185.0, "score": 15, "xp": 2, "color": Color("aaa6bd")},
	"imp": {"hp": 26.0, "radius": 14.0, "mass": 0.7, "speed": 140.0, "score": 15, "xp": 2, "color": Color("e0523f")},
	"guard": {"hp": 70.0, "radius": 18.0, "mass": 1.2, "speed": 84.0, "score": 25, "xp": 5, "color": Color("6d6a85")},
	"shaman": {"hp": 50.0, "radius": 16.0, "mass": 0.9, "speed": 92.0, "score": 30, "xp": 6, "color": Color("4f6f4a")},
	"bear": {"hp": 1300.0, "radius": 36.0, "mass": 3.4, "speed": 108.0, "score": 250, "xp": 45, "color": Color("80583a")},
	"boar": {"hp": 1100.0, "radius": 32.0, "mass": 3.0, "speed": 128.0, "score": 250, "xp": 45, "color": Color("5a3e30")},
	"eagle": {"hp": 950.0, "radius": 30.0, "mass": 2.4, "speed": 140.0, "score": 280, "xp": 50, "color": Color("c98a2b")},
	"giant": {"hp": 1700.0, "radius": 38.0, "mass": 4.0, "speed": 84.0, "score": 320, "xp": 60, "color": Color("a8623f")},
	"magpie": {"hp": 22.0, "radius": 12.0, "mass": 0.5, "speed": 172.0, "score": 20, "xp": 2, "color": Color("263a56")},
	"claw": {"hp": 54.0, "radius": 16.0, "mass": 0.9, "speed": 118.0, "score": 26, "xp": 4, "color": Color("c98a2b")},
	"horseman": {"hp": 58.0, "radius": 20.0, "mass": 1.2, "speed": 165.0, "score": 28, "xp": 4, "color": Color("3f5d7a")},
	"banner": {"hp": 62.0, "radius": 17.0, "mass": 1.0, "speed": 96.0, "score": 32, "xp": 6, "color": Color("a32a35")},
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
			[160, {"shade": 6, "raider": 2, "wolf": 3, "archer": 1, "imp": 1, "magpie": 0.4}],
			[205, {"shade": 7, "raider": 3, "wolf": 2, "archer": 1, "imp": 2, "brute": 0.6}]],
		"events": [[45, "ring", "shade", 14], [80, "elite", "raider"], [130, "ring", "wolf", 7], [150, "elite", "wolf"], [185, "ring", "shade", 26], [215, "elite", "brute"]]},
	{"boss": "stone", "time": 300.0, "scale": 1.0, "rate": [1.3, 3.5], "crowd": [24, 76],
		"mix": [
			[0, {"bones": 1}],
			[25, {"bones": 5, "shade": 3, "archer": 1}],
			[70, {"bones": 7, "shade": 4, "raider": 1.2, "guard": 0.4, "archer": 0.5}],
			[130, {"bones": 6, "guard": 2, "shaman": 0.7, "imp": 2, "magpie": 0.4}],
			[190, {"bones": 7, "shade": 4, "brute": 0.8, "archer": 2, "shaman": 0.6, "banner": 0.35}],
			[250, {"bones": 8, "guard": 2, "brute": 1, "imp": 2, "shaman": 0.7, "archer": 1}]],
		"events": [[40, "ring", "bones", 12], [90, "elite", "raider"], [120, "ring", "imp", 8], [150, "elite", "brute"], [200, "ring", "bones", 30], [230, "elite", "shaman"], [262, "elite", "brute"], [270, "ring", "guard", 9]]},
	{"boss": "khan", "time": 360.0, "scale": 1.6, "rate": [1.5, 4.0], "crowd": [34, 90],
		"mix": [
			[0, {"shade": 3, "bones": 2}],
			[25, {"shade": 4, "bones": 3, "raider": 2, "wolf": 1}],
			[80, {"shade": 5, "wolf": 3, "archer": 2, "imp": 1}],
			[140, {"bones": 6, "raider": 3, "guard": 2, "shaman": 0.7, "horseman": 1}],
			[210, {"shade": 6, "bones": 3, "brute": 1, "imp": 3, "archer": 1, "magpie": 0.4}],
			[290, {"shade": 6, "bones": 5, "raider": 2, "wolf": 2, "guard": 1, "brute": 1.2, "shaman": 0.6, "archer": 1.5, "horseman": 0.8, "banner": 0.35}]],
		"events": [[40, "ring", "wolf", 9], [70, "elite", "raider"], [115, "ring", "shade", 22], [150, "elite", "guard"], [190, "ring", "imp", 10], [215, "elite", "brute"], [250, "ring", "bones", 32], [285, "elite", "shaman"], [310, "ring", "wolf", 14], [330, "elite", "brute"], [340, "elite", "guard"]]},
	{"boss": "aidahar", "time": 330.0, "scale": 1.7, "rate": [1.4, 4.0], "crowd": [26, 86],
		"mix": [
			[0, {"shade": 1}],
			[35, {"shade": 6, "viper": 1.2, "raider": 1.5}],
			[80, {"shade": 6, "viper": 2, "wolf": 3}],
			[140, {"bones": 6, "viper": 2, "guard": 1.5, "imp": 2, "claw": 1}],
			[200, {"shade": 7, "viper": 2, "raider": 2, "shaman": 0.7, "brute": 0.8, "horseman": 1.2}],
			[270, {"shade": 7, "bones": 3, "viper": 2.5, "wolf": 2, "brute": 1, "imp": 2, "claw": 1}]],
		"events": [[50, "ring", "shade", 16], [75, "elite", "viper"], [110, "ring", "wolf", 10], [145, "elite", "brute"], [180, "ring", "viper", 7], [215, "elite", "guard"], [245, "ring", "shade", 32], [280, "elite", "viper"], [305, "elite", "brute"]]},
	{"boss": "albasty", "time": 360.0, "scale": 1.9, "rate": [1.4, 4.1], "crowd": [26, 88],
		"mix": [
			[0, {"shade": 1}],
			[30, {"shade": 6, "mirage": 2, "archer": 1}],
			[80, {"shade": 6, "mirage": 2.5, "wolf": 2, "viper": 1}],
			[145, {"bones": 6, "mirage": 2.5, "shaman": 0.8, "guard": 1.5, "claw": 1.2}],
			[215, {"shade": 7, "mirage": 3, "imp": 3, "viper": 1.5, "magpie": 0.4, "banner": 0.35}],
			[295, {"shade": 7, "bones": 3, "mirage": 3, "wolf": 2, "brute": 1, "archer": 1.5, "shaman": 0.6}]],
		"events": [[55, "ring", "mirage", 7], [80, "elite", "wolf"], [120, "ring", "shade", 26], [150, "elite", "mirage"], [190, "ring", "wolf", 12], [220, "elite", "shaman"], [255, "ring", "mirage", 14], [290, "elite", "brute"], [325, "ring", "shade", 34], [340, "elite", "mirage"]]},
	{"boss": "dev", "time": 390.0, "scale": 2.0, "rate": [1.4, 4.2], "crowd": [26, 92],
		"mix": [
			[0, {"shade": 3, "bones": 1}],
			[35, {"bones": 6, "raider": 1.5, "imp": 1.2}],
			[85, {"bones": 6, "guard": 2, "imp": 2, "archer": 1, "horseman": 1}],
			[150, {"shade": 6, "raider": 3, "brute": 1, "viper": 1.5, "claw": 1}],
			[225, {"bones": 7, "guard": 2, "imp": 3, "shaman": 0.8, "mirage": 1.5, "magpie": 0.4}],
			[310, {"bones": 6, "shade": 4, "brute": 1.5, "guard": 1.5, "imp": 2.5, "viper": 1.5, "mirage": 1.5, "banner": 0.35}]],
		"events": [[55, "ring", "shade", 16], [80, "elite", "guard"], [120, "ring", "imp", 11], [155, "elite", "brute"], [195, "ring", "bones", 32], [230, "elite", "raider"], [270, "ring", "guard", 10], [300, "elite", "brute"], [340, "ring", "imp", 14], [365, "elite", "brute"]]},
	{"boss": "iron", "time": 390.0, "scale": 2.8, "rate": [1.4, 4.2], "crowd": [26, 92],
		"mix": [
			[0, {"shade": 3, "moth": 1}],
			[35, {"bones": 6, "ironclad": 0.6, "raider": 1.5}],
			[85, {"bones": 7, "ironclad": 1.2, "wolf": 1.5, "archer": 1, "claw": 1}],
			[150, {"shade": 6, "ironclad": 2, "moth": 4, "guard": 1.5, "horseman": 1.2}],
			[225, {"bones": 7, "ironclad": 2, "imp": 3, "shaman": 0.8, "brute": 1, "magpie": 0.4}],
			[310, {"bones": 6, "moth": 5, "ironclad": 2.5, "brute": 1.5, "imp": 2, "viper": 1.5}]],
		"events": [[50, "ring", "bones", 16], [80, "elite", "raider"], [120, "ring", "moth", 24], [155, "elite", "ironclad"], [195, "ring", "wolf", 13], [230, "elite", "brute"], [270, "ring", "ironclad", 9], [300, "elite", "guard"], [340, "ring", "moth", 40], [365, "elite", "brute"]]},
	{"boss": "shadow", "time": 390.0, "scale": 3.0, "rate": [1.5, 4.3], "crowd": [28, 94],
		"mix": [
			[0, {"shade": 3, "moth": 1}],
			[30, {"shade": 5, "moth": 4, "mirage": 1.2}],
			[85, {"moth": 6, "mirage": 2, "archer": 1.2, "raider": 2}],
			[150, {"shade": 6, "mirage": 2.5, "ironclad": 1.5, "shaman": 0.8, "claw": 1.2}],
			[225, {"moth": 7, "mirage": 2.5, "wolf": 3, "viper": 1.5, "banner": 0.4}],
			[310, {"shade": 5, "moth": 6, "mirage": 3, "ironclad": 1.5, "brute": 1.2, "archer": 1.5}]],
		"events": [[50, "ring", "moth", 20], [80, "elite", "mirage"], [120, "ring", "shade", 28], [155, "elite", "wolf"], [195, "ring", "mirage", 12], [230, "elite", "shaman"], [270, "ring", "moth", 42], [300, "elite", "ironclad"], [340, "ring", "mirage", 16], [365, "elite", "brute"]]},
	{"boss": "kempir", "time": 420.0, "scale": 3.2, "rate": [1.5, 4.4], "crowd": [28, 96],
		"mix": [
			[0, {"shade": 3, "moth": 2}],
			[30, {"moth": 5, "bones": 4, "raider": 2}],
			[85, {"moth": 6, "ironclad": 1.0, "viper": 1.2, "wolf": 1.5}],
			[155, {"shade": 6, "mirage": 2, "imp": 3, "guard": 1.5, "shaman": 0.7, "claw": 1.2, "magpie": 0.4}],
			[235, {"moth": 7, "ironclad": 2, "brute": 1.2, "archer": 1.5, "viper": 1.5, "horseman": 1.2, "banner": 0.4}],
			[330, {"moth": 6, "shade": 4, "ironclad": 2, "mirage": 2, "brute": 1.5, "imp": 2, "shaman": 0.6}]],
		"events": [[50, "ring", "shade", 20], [80, "elite", "raider"], [120, "ring", "moth", 30], [155, "elite", "guard"], [195, "ring", "imp", 13], [230, "elite", "ironclad"], [270, "ring", "ironclad", 10], [300, "elite", "mirage"], [335, "ring", "moth", 46], [365, "elite", "brute"], [395, "elite", "shaman"]]},
]
## Отдельный режим без конца: враги всех глав, босс каждые FOREVER_STEP секунд, земля меняется после каждого.
const FOREVER := {"time": 360.0, "scale": 1.0, "rate": [1.2, 4.0], "crowd": [26, 90], "events": [],
	"mix": [
		[0, {"shade": 1}],
		[25, {"shade": 5, "raider": 2}],
		[70, {"shade": 5, "raider": 2, "wolf": 2, "imp": 1}],
		[150, {"bones": 5, "shade": 3, "archer": 1.5, "guard": 1}],
		[230, {"bones": 5, "raider": 2, "wolf": 2, "imp": 2, "shaman": 0.6, "magpie": 0.4}],
		[300, {"shade": 6, "bones": 4, "brute": 0.8, "archer": 1.5, "guard": 1.5}],
		[420, {"shade": 6, "bones": 5, "raider": 2, "wolf": 2, "guard": 1, "brute": 1.2, "shaman": 0.7, "archer": 1.5, "imp": 1.5, "horseman": 1, "banner": 0.35}]]}
const FOREVER_STEP := 240.0
## Через сколько секунд в бесконечной ночи приходит окружение или вожак.
const EVENT_STEP := 40.0
const BOSSES := ["alpha", "stone", "khan", "aidahar", "albasty", "dev", "iron", "shadow", "kempir"]
## Бесконечная ночь после победы: боссы приходят по кругу через столько секунд.
const ENDLESS_STEP := 240.0
## После босса столько секунд никто не приходит.
const BREATHER := 12.0
## Казы на карте: как часто появляются, сколько лежит сразу и какую долю здоровья возвращают.
const FOOD_STEP := 32.0
const FOOD_MAX := 3
const FOOD_HEAL := 0.35
## Ниже этой доли здоровья казы появляется раньше и ближе.
const FOOD_LOW := 0.35
## Враги, о которых игроку стоит рассказать при первой встрече.
const NEWCOMERS := ["bones", "wolf", "imp", "guard", "shaman", "viper", "mirage", "ironclad", "moth", "magpie", "claw", "horseman", "banner"]
const PRACTICE_KIT := ["power", "haste", "vigor", "pyre", "rage", "pierce", "armor"]

## Постоянные улучшения в юрте: сколько уровней и цена первого, дальше цена растёт.
const CAMP := {
	"camp_hp": [5, 60], "camp_dmg": [5, 80], "camp_armor": [4, 90],
	"camp_speed": [3, 70], "camp_magnet": [3, 50], "camp_gold": [4, 80], "camp_reroll": [2, 120],
}

static func is_thing(id: String) -> bool:
	return id in ITEMS or id in RECIPES or id in TROPHIES

## Рецепт, в который входит предмет.
static func recipe_of(id: String) -> String:
	for r: String in RECIPES:
		if id in RECIPES[r]:
			return r
	return ""

static func partner_of(id: String) -> String:
	var parts: Array = RECIPES[recipe_of(id)]
	return parts[1] if parts[0] == id else parts[0]

## Какие комбо способность даёт вместе с остальными.
static func combos_of(id: String, others: Array) -> Array[String]:
	var out: Array[String] = []
	for c: String in PAIRS:
		for p: Array in PAIRS[c]:
			if c not in out and (p[0] == id and p[1] in others or p[1] == id and p[0] in others):
				out.append(c)
	return out

## Плата за забег: после PURSE_SOFT каждая следующая бляшка стоит всё меньше, поэтому долгий фарм невыгоден.
const PURSE_SOFT := 150.0
static func purse(gold: float) -> int:
	var raw := gold / 4.0
	return int(raw if raw <= PURSE_SOFT else PURSE_SOFT + 4.0 * (sqrt(raw - PURSE_SOFT + 4.0) - 2.0))

static func camp_cost(id: String, level: int) -> int:
	return int(CAMP[id][1]) * (level + 1)

## Сколько золота нужно, чтобы с этого уровня подняться на следующий.
static func xp_need(level: int) -> int:
	if level <= XP_FIRST.size():
		return XP_FIRST[level - 1]
	# После 25 уровня награды приходят реже, иначе в бесконечной ночи выбор мешал бы бою.
	return 5 + level * 4 + maxi(level - 25, 0) ** 2 / 2

# --- Глубина забега ---

## Руны: раз в RUNE_STEP секунд одна загорается на карте и лежит RUNE_LIFE. sec 0 действует сразу.
const RUNE_FIRST := 40.0
const RUNE_STEP := 90.0
const RUNE_LIFE := 25.0
const RUNES := {
	"rage": {"sec": 12.0, "color": Color("e0523f")},
	"wind": {"sec": 14.0, "color": Color("5fd6b8")},
	"shade": {"sec": 8.0, "color": Color("9a5fe0")},
	"spirit": {"sec": 5.0, "color": Color("8fdcff")},
	"bounty": {"sec": 0.0, "color": Color("f2c14e")},
}
const PLACES := ["shrine", "trader", "barrow", "captive", "lair", "fire"]
## Звери логова: кого можно встретить на землях каждого акта.
const LAIR := ["bear", "boar", "eagle", "giant"]
const LAIR_ACT := [["bear", "boar"], ["bear", "boar", "eagle"], ["boar", "eagle", "giant"]]
const CURSES := ["frail", "thirst", "heavy", "herd"]
const GIFTS := ["chests", "wisdom", "might"]

## Клятвы: усложнение по желанию и прибавка к золоту. Не больше OATH_MAX сразу.
const OATH_MAX := 3
const OATH_FROM := 3   # сколько глав нужно пройти, чтобы они открылись
const OATHS := {"hunger": 0.15, "pack": 0.2, "veil": 0.15, "swift": 0.2, "glass": 0.2, "silent": 0.1, "dusk": 0.2, "fury": 0.2}

## Цена у торговца в золоте этого забега.
static func price(id: String, level: int) -> int:
	return {"spare": 20 + 3 * level, "meal": 15 + 2 * level}.get(id, 60 + 12 * level)

# --- Восхождение ---

const TIERS := 12
const STAGES := 10
## Ярусы с боссами, счёт с нуля: середина горы и вершина.
const BOSS_TIERS := [5, 11]
const SEALS := 8
const LAPS := 4
## После этих ярусов привала нет: подъём только начался.
const NO_HALT := [0]
## Задача яруса: сколько секунд длится и насколько густа толпа.
const TRIALS := {
	"hold": {"time": 60.0, "crowd": 1.15}, "leader": {"crowd": 0.7}, "fire": {"time": 55.0, "crowd": 0.9},
	"seals": {"crowd": 0.35}, "race": {"crowd": 0.6}, "boss": {}, "pair": {},
}
const ASCENT_GIFTS := ["skill", "item", "gold", "life"]
const PERILS := ["herd", "frail", "heavy", "swift"]
## Золото за первую победу на ступени и за повторную.
static func stage_gold(stage: int, first: bool) -> int:
	return 100 + 30 * stage if first else 50
