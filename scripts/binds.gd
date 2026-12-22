class_name Binds
## Клавиши четырёх способностей. Код: физическая клавиша, для кнопки мыши отрицательный номер.

const DEFAULTS := {
	"mouse": [KEY_Q, KEY_W, KEY_E, KEY_R],
	"wasd": [-MOUSE_BUTTON_RIGHT, KEY_Q, KEY_E, KEY_R],
}
## Заняты движением, стрельбой и паузой.
const RESERVED := {
	"mouse": [KEY_ESCAPE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_S, -MOUSE_BUTTON_LEFT, -MOUSE_BUTTON_RIGHT],
	"wasd": [KEY_ESCAPE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_W, KEY_A, KEY_S, KEY_D, -MOUSE_BUTTON_LEFT],
}

static func code(ev: InputEvent) -> int:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		return ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
	if ev is InputEventMouseButton and ev.pressed and ev.button_index not in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		return -ev.button_index
	return 0

static func current() -> Array:
	return Save.binds[Save.scheme]

static func label(c: int) -> String:
	if c < 0:
		return TranslationServer.translate("MOUSE_%d" % -c)
	if c == KEY_SPACE:
		return TranslationServer.translate("KEY_SPACE")
	return OS.get_keycode_string(c)

static func names() -> Array[String]:
	var out: Array[String] = []
	for c: int in current():
		out.append(label(c))
	return out

## Занятую другой способностью клавишу меняет местами. false, если клавиша зарезервирована.
static func assign(slot: int, c: int) -> bool:
	if c == 0 or c in RESERVED[Save.scheme]:
		return false
	var list := current()
	var other := list.find(c)
	if other >= 0:
		list[other] = list[slot]
	list[slot] = c
	Save.store()
	return true

static func reset() -> void:
	Save.binds[Save.scheme] = DEFAULTS[Save.scheme].duplicate()
	Save.store()

static func valid(list: Variant, scheme: String) -> bool:
	if not list is Array or list.size() != 4:
		return false
	for i in 4:
		if not list[i] is int or list[i] == 0 or list[i] in RESERVED[scheme] or list.count(list[i]) > 1:
			return false
	return true
