extends Node
## Замер отрисовки тяжёлой сцены: godot --windowed --disable-vsync res://tests/perf.tscn

func _ready() -> void:
	Save.persist = false
	Save.set_window(false)
	get_window().unfocusable = true
	var t0 := Time.get_ticks_msec()
	var w := World.new()
	add_child(w)
	print("создание арены, мс: ", Time.get_ticks_msec() - t0)
	for i in 14:
		var e := w.spawn(["raider", "archer", "brute"][i % 3], Vector2(150 + i * 70, 200 + (i % 4) * 90))
		e.burn_t = 99.0 if i % 2 else 0.0
	w.walls.append({"a": Vector2(500, 200), "b": Vector2(700, 400), "t": 99.0})
	for i in 30:
		await get_tree().process_frame
	var start := Time.get_ticks_usec()
	for i in 300:
		await get_tree().process_frame
	print("мс на кадр: %.2f, вызовов отрисовки: %d" % [(Time.get_ticks_usec() - start) / 300000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
