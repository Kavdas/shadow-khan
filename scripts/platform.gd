extends Node
## Единственное место, где игра знает о магазине.
## Если установлен аддон GodotSteam, появится синглтон "Steam"; без него всё тихо пропускается.

var steam: Object = null

func _ready() -> void:
	if not Engine.has_singleton("Steam"):
		return
	var s := Engine.get_singleton("Steam")
	var res: Variant = s.call("steamInitEx")
	if res is Dictionary and int(res.get("status", -1)) == 0:
		steam = s
	else:
		push_warning("Steam не запустился: %s" % str(res))

func _process(_delta: float) -> void:
	if steam:
		steam.call("run_callbacks")

func unlock(id: String) -> void:
	if steam:
		steam.call("setAchievement", id)
		steam.call("storeStats")
