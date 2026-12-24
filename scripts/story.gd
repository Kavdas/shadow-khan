class_name Story
extends Control
## Сцена истории: крупный кадр и строки под ним. Листает и пропускает её main.gd.

const TEX := {"dark": preload("res://art/story_dark.png"), "wolf": preload("res://art/story_wolf.png"), "barrow": preload("res://art/story_barrow.png"),
	"camp": preload("res://art/story_camp.png"), "kaisar": preload("res://art/story_kaisar.png"),
	"lake": preload("res://art/story_lake.png"), "forest": preload("res://art/story_forest.png"), "forge": preload("res://art/story_forge.png"), "chain": preload("res://art/story_chain.png"),
	"gorge": preload("res://art/story_gorge.png"), "mirror": preload("res://art/story_mirror.png"), "womb": preload("res://art/story_womb.png"),
	"free": preload("res://art/story_free.png"), "dawn": preload("res://art/story_dawn.png")}
## Сцена -> страницы: кадр и ключ текста. in_N идёт перед главой, out_N после победы.
const SCENES := {
	"in_0": [["dark", "ST_0_1"], ["dark", "ST_0_2"], ["dark", "ST_0_3"], ["wolf", "ST_0_4"]],
	"out_0": [["wolf", "ST_0_5"], ["barrow", "ST_0_6"]],
	"in_1": [["barrow", "ST_1_1"], ["barrow", "ST_1_2"]],
	"out_1": [["barrow", "ST_1_3"], ["camp", "ST_1_4"]],
	"in_2": [["camp", "ST_2_1"], ["camp", "ST_2_2"]],
	"out_2": [["kaisar", "ST_2_3"], ["kaisar", "ST_2_4"], ["kaisar", "ST_2_5"]],
	"in_3": [["lake", "ST_3_1"], ["lake", "ST_3_2"]],
	"out_3": [["lake", "ST_3_3"], ["forest", "ST_3_4"]],
	"in_4": [["forest", "ST_4_1"], ["forest", "ST_4_2"]],
	"out_4": [["forest", "ST_4_3"], ["forge", "ST_4_4"]],
	"in_5": [["forge", "ST_5_1"], ["forge", "ST_5_2"]],
	"out_5": [["forge", "ST_5_3"], ["chain", "ST_5_4"], ["chain", "ST_5_5"]],
	"in_6": [["gorge", "ST_6_1"], ["gorge", "ST_6_2"]],
	"out_6": [["gorge", "ST_6_3"], ["mirror", "ST_6_4"]],
	"in_7": [["mirror", "ST_7_1"], ["mirror", "ST_7_2"], ["mirror", "ST_7_3"]],
	"out_7": [["mirror", "ST_7_4"], ["womb", "ST_7_5"]],
	"in_8": [["womb", "ST_8_1"], ["womb", "ST_8_2"], ["womb", "ST_8_3"]],
	"out_8": [["womb", "ST_8_4"], ["free", "ST_8_5"], ["free", "ST_8_6"], ["dawn", "ST_8_7"], ["dawn", "ST_8_8"]],
}
const LETTERS := 48.0   # букв в секунду
const FRAME := Rect2(0, 24, 1280, 464)

signal ended

var id := ""
var page := 0
var shown := 0.0
var t := 0.0
var text := Label.new()
var foot := Label.new()

func _init(scene: String) -> void:
	id = scene

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	for l: Label in [text, foot]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(l)
	text.name = "Text"
	text.position = Vector2(170, 520)
	text.size = Vector2(940, 130)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_color_override("font_color", Color("f5ecd8"))
	foot.position = Vector2(170, 676)
	foot.size = Vector2(940, 26)
	foot.add_theme_font_override("font", preload("res://fonts/small.ttf"))
	foot.add_theme_font_size_override("font_size", 18)
	foot.add_theme_color_override("font_color", Color("aaa6bd"))
	foot.text = tr("STORY_KEYS")
	_open()

func _open() -> void:
	shown = 0.0
	text.text = tr(SCENES[id][page][1])
	text.visible_characters = 0

func _process(d: float) -> void:
	t += d
	shown += d * LETTERS
	text.visible_characters = -1 if shown >= text.text.length() else int(shown)
	queue_redraw()

## Первое нажатие дописывает строку, второе открывает следующую.
func next() -> void:
	if shown < text.text.length():
		shown = text.text.length()
		text.visible_characters = -1
	elif page + 1 < SCENES[id].size():
		page += 1
		_open()
	else:
		ended.emit()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("120c1c"))
	draw_texture_rect(TEX[SCENES[id][page][0]], FRAME, false)
	for y: float in [FRAME.position.y - 4.0, FRAME.end.y]:
		draw_rect(Rect2(0, y, 1280, 4), Color("c98a2b"))
	if SCENES[id][page][0] == "kaisar":
		# Напротив Кайсара стоит герой, выбранный игроком.
		var tex: Texture2D = Hero.SKINS[Save.hero]
		var s := Vector2(tex.get_width() / float(Hero.COLS), tex.get_height() / 2.0)
		draw_set_transform(Vector2(1104, FRAME.position.y + 448), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(tex, Rect2(Vector2(-s.x / 2.0, -s.y) * Hero.fit(tex, 8), s * Hero.fit(tex, 8)), Rect2(Vector2.ZERO, s))
		draw_set_transform(Vector2.ZERO)
	if SCENES[id][page][0] == "mirror":
		# Из зеркала смотрит тень выбранного героя, сам он стоит спиной к раме.
		var dark: Texture2D = Boss.look("shadow", Data.HEROES[Save.hero].weapon)
		var s := Vector2(dark.get_width() / float(Boss.COLS), dark.get_height() / 2.0)
		draw_texture_rect_region(dark, Rect2(Vector2(640 - s.x * 2.0, FRAME.position.y + 400 - s.y * 4.0), s * 4.0), Rect2(Vector2.ZERO, s))
		var skin: Texture2D = Hero.SKINS[Save.hero]
		var h := Vector2(skin.get_width() / float(Hero.COLS), skin.get_height() / 2.0)
		draw_texture_rect_region(skin, Rect2(Vector2(250 - h.x * 2.0, FRAME.position.y + 452 - h.y * 4.0), h * 4.0), Rect2(Vector2.ZERO, h))
	# Искры костра оживляют кадр.
	for i in 22:
		var life := fposmod(t * (0.08 + (i % 5) * 0.02) + i * 0.137, 1.0)
		var at := Vector2(fposmod(i * 173.0, 1280.0) + sin(t * 0.8 + i) * 16.0, FRAME.end.y - life * 380.0)
		draw_rect(Rect2((at / 4.0).round() * 4.0, Vector2(4, 4)), Color(Color("f2c14e") if life < 0.5 else Color("e0523f"), 0.9 - life * 0.8))
