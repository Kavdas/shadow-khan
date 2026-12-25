extends Node
## Собирает LICENSES.txt для всех сборок. Запуск: godot --headless res://tools/licenses.tscn -- <куда>.

func _ready() -> void:
	var out := "Shadow Khan\nCopyright (c) Kavdas. All rights reserved.\n\nThe game is built with Godot Engine and uses the fonts and components listed below.\n"
	var line := "\n" + "=".repeat(78) + "\n"
	out += line + "Godot Engine" + line + "\n" + Engine.get_license_text()
	out += line + "Fonts: DejaVu Sans" + line + "\n" + FileAccess.get_file_as_string("res://fonts/DejaVu-LICENSE.txt")
	out += line + "Fonts: Pixelify Sans" + line + "\n" + FileAccess.get_file_as_string("res://tools/PixelifySans-OFL.txt")
	out += line + "Third-party components of Godot Engine" + line
	for part in Engine.get_copyright_info():
		out += "\n" + part.name + "\n"
		for file in part.parts:
			for c in file.copyright:
				out += "    Copyright (c) %s\n" % c
			out += "    License: %s\n" % file.license
	var all := Engine.get_license_info()
	for id: String in all:
		out += line + "License: " + id + line + "\n" + all[id] + "\n"
	var to := OS.get_cmdline_user_args()[0]
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_string(out)
	f.close()
	print("Готово: %s, %d КБ" % [to, out.length() / 1024])
	get_tree().quit()
