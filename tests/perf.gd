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
	for i in 90:
		var e := w.spawn(["shade", "bones", "raider", "wolf", "brute"][i % 5], w.hero.position + Vector2.from_angle(i * 2.4) * (60.0 + i * 5.0))
		e.burn_t = 99.0 if i % 2 else 0.0
	w.walls.append({"a": w.hero.position + Vector2(-200, 90), "b": w.hero.position + Vector2(100, 90), "t": 99.0})
	w.running = true
	w.hero.max_hp = 1e9
	w.hero.hp = 1e9
	for i in 30:
		await get_tree().process_frame
	var start := Time.get_ticks_usec()
	for i in 300:
		await get_tree().process_frame
	print("мс на кадр: %.2f, вызовов отрисовки: %d" % [(Time.get_ticks_usec() - start) / 300000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
