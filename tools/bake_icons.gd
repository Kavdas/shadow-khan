extends Node
## godot res://tools/bake_icons.tscn: контуры из icon_shapes.gd -> tools/icons_raw.png. Дальше их раскрашивает make_art.py.

func _ready() -> void:
	var ids: Array = Data.ABILITIES.keys() + Data.UPGRADES.keys() + Data.ITEMS + Data.RECIPES.keys()
	var vp := SubViewport.new()
	vp.size = Vector2i(24 * ids.size(), 24)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var n := Node2D.new()
	vp.add_child(n)
	n.draw.connect(func() -> void:
		for i in ids.size():
			var col: Color = Data.ABILITIES[ids[i]].color if Data.ABILITIES.has(ids[i]) else Data.RARITY_COLOR[Data.UPGRADES[ids[i]][0]] if Data.UPGRADES.has(ids[i]) else Color.WHITE
			n.draw_set_transform(Vector2(24 * i + 12, 12), 0.0, Vector2.ONE * 0.5)
			IconShapes.draw(n, ids[i], Vector2.ZERO, 17.0, col))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://tools/icons_raw.png")
	var f := FileAccess.open("res://tools/icons.txt", FileAccess.WRITE)
	f.store_string("\n".join(ids))
	f.close()
	get_tree().quit()
