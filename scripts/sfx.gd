extends Node
## Все звуки синтезированы заранее (tools/bake_sounds.gd и tools/make_sfx.py): запуск быстрый, вопросов с лицензиями нет.

## Записанные звуки и сколько у каждого вариантов: частые не повторяются подряд.
const FILES := {"w_bow": 3, "w_knives": 3, "w_staff": 3, "w_mace": 3, "w_pot": 3, "w_claws": 3, "w_kobyz": 3, "w_lance": 3, "hit": 3, "die": 3, "foe_shot": 3, "rock": 2}
const SINGLE: Array[String] = ["hook", "wall", "push", "frost", "chain", "dash", "tornado", "drum", "rain", "idol", "swap", "mark", "hurt", "combo", "boom", "ui", "win", "lose", "coin",
	"fall", "call", "ward", "trap", "snap", "sand", "voice_alpha", "voice_stone", "voice_khan", "voice_aidahar", "voice_albasty", "voice_dev", "voice_iron", "voice_shadow", "voice_kempir"]
## Темы, к которым с ростом орды добавляется второй слой барабанов.
const LAYERED: Array[String] = ["battle", "deep", "abyss"]
var heat := 0.0      # насколько жарко в бою, 0..1
var warmth := 0.0
var turn := 0
var bank := {}
var players: Array[AudioStreamPlayer] = []
var last := {}
var next := 0
var decks: Array[AudioStreamPlayer] = []
var song := ""
var fade: Tween = null
## Свой генератор: звук не должен влиять на случайность боя.
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for key: String in FILES:
		bank[key] = range(FILES[key]).map(func(i: int) -> AudioStream: return load("res://sounds/%s_%d.wav" % [key, i]))
	for key in SINGLE:
		bank[key] = [load("res://sounds/%s.wav" % key)]
	for i in 2:
		var d := AudioStreamPlayer.new()
		d.bus = "Music"
		d.volume_db = -60.0
		add_child(d)
		# В браузере тема не зацикливается сама: доиграв, запускаем её снова.
		d.finished.connect(func() -> void:
			if d == decks[0]:
				d.play())
		decks.append(d)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func play(key: String, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get(key, -1000)) < 45:
		return
	last[key] = now
	var p := players[next]
	next = (next + 1) % players.size()
	turn += 1
	p.stream = bank[key][turn % bank[key].size()]
	p.pitch_scale = pitch * rng.randf_range(0.94, 1.06)
	p.play()

## Плавно меняет тему. decks[0] всегда играет текущую.
func music(id: String) -> void:
	if id == song:
		return
	song = id
	decks.reverse()
	decks[0].stream = _tune(id)
	decks[0].volume_db = -30.0
	decks[0].play()
	_fade(0.0)

## Два слоя играют строго вместе. В браузере такой поток не поддержан, там остаётся один слой.
func _tune(id: String) -> AudioStream:
	var base: AudioStream = load("res://music/%s.ogg" % id)
	if id not in LAYERED or OS.has_feature("web"):
		return base
	var both := AudioStreamSynchronized.new()
	both.stream_count = 2
	both.set_sync_stream(0, base)
	both.set_sync_stream(1, load("res://music/%s_more.ogg" % id))
	both.set_sync_stream_volume(1, -60.0)
	warmth = 0.0
	return both

func _process(delta: float) -> void:
	warmth = move_toward(warmth, heat, delta * 0.25)
	if decks[0].stream is AudioStreamSynchronized:
		decks[0].stream.set_sync_stream_volume(1, linear_to_db(maxf(warmth, 0.001)))

## На паузе и при выборе награды музыка отступает на второй план.
func duck(quiet: bool) -> void:
	_fade(-9.0 if quiet else 0.0)

func _fade(level: float) -> void:
	if fade:
		fade.kill()
	fade = create_tween().set_parallel()
	fade.tween_property(decks[0], "volume_db", level, 0.8)
	fade.tween_property(decks[1], "volume_db", -60.0, 1.2)
	fade.chain().tween_callback(decks[1].stop)

func _exit_tree() -> void:
	for d in decks:
		d.stop()
		d.stream = null
