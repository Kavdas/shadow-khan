class_name IconShapes
## Векторные значки способностей и усилений.

static func draw(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"mirror":
			ci.draw_arc(c + Vector2(0, -0.3) * s, 0.6 * s, 0, TAU, 28, col, 5.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.25, -0.1) * s, c + Vector2(0.2, -0.55) * s]), col, 4.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, 0.35) * s, c + Vector2(0, 1) * s]), col, 7.0)
		"hourglass":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.65, -0.85) * s, c + Vector2(0.65, -0.85) * s, c + Vector2(0, 0) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.65, 0.85) * s, c + Vector2(0, 0) * s, c + Vector2(0.65, 0.85) * s]), col)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.85, -0.95) * s, c + Vector2(0.85, -0.95) * s]), col, 5.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.85, 0.95) * s, c + Vector2(0.85, 0.95) * s]), col, 5.0)
		"flint":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, 0.8) * s, c + Vector2(-0.6, 0.1) * s, c + Vector2(0.1, -0.1) * s, c + Vector2(0.5, 0.4) * s, c + Vector2(0.2, 0.9) * s]), col)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0.3, -0.2) * s, c + Vector2(0.6, -0.9) * s]), col, 4.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0.6, 0) * s, c + Vector2(1, -0.4) * s]), col, 4.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, -0.35) * s, c + Vector2(-0.1, -0.95) * s]), col, 4.0)
		"shard":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -1) * s, c + Vector2(0.45, -0.3) * s, c + Vector2(0.15, 1) * s, c + Vector2(-0.35, 0.2) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.85, -0.1) * s, c + Vector2(-0.55, 0.1) * s, c + Vector2(-0.6, 0.9) * s, c + Vector2(-0.95, 0.5) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.7, 0.1) * s, c + Vector2(0.95, 0.4) * s, c + Vector2(0.65, 0.9) * s, c + Vector2(0.5, 0.5) * s]), col)
		"string":
			ci.draw_arc(c + Vector2(-0.5, 0) * s, 1 * s, -1.1, 1.1, 28, col, 5.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.05, -0.9) * s, c + Vector2(-0.55, 0) * s, c + Vector2(-0.05, 0.9) * s]), col, 3.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.95, 0) * s, c + Vector2(0.9, 0) * s]), col, 3.0)
		"bone":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.5, 0.5) * s, c + Vector2(0.5, -0.5) * s]), col, 7.0)
			ci.draw_circle(c + Vector2(-0.8, 0.45) * s, 0.27 * s, col)
			ci.draw_circle(c + Vector2(-0.45, 0.8) * s, 0.27 * s, col)
			ci.draw_circle(c + Vector2(0.8, -0.45) * s, 0.27 * s, col)
			ci.draw_circle(c + Vector2(0.45, -0.8) * s, 0.27 * s, col)
		"cloak":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.3, -0.9) * s, c + Vector2(0.3, -0.9) * s, c + Vector2(0.9, 0.8) * s, c + Vector2(0.35, 0.6) * s, c + Vector2(0, 0.95) * s, c + Vector2(-0.35, 0.6) * s, c + Vector2(-0.9, 0.8) * s]), col)
		"bell":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.25, -0.7) * s, c + Vector2(0.25, -0.7) * s, c + Vector2(0.55, -0.2) * s, c + Vector2(0.6, 0.4) * s, c + Vector2(0.9, 0.65) * s, c + Vector2(-0.9, 0.65) * s, c + Vector2(-0.6, 0.4) * s, c + Vector2(-0.55, -0.2) * s]), col)
			ci.draw_circle(c + Vector2(0, 0.85) * s, 0.2 * s, col)
			ci.draw_circle(c + Vector2(0, -0.85) * s, 0.17 * s, col)
		"bowl":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.95, -0.1) * s, c + Vector2(0.95, -0.1) * s, c + Vector2(0.6, 0.55) * s, c + Vector2(0.25, 0.7) * s, c + Vector2(0.4, 0.95) * s, c + Vector2(-0.4, 0.95) * s, c + Vector2(-0.25, 0.7) * s, c + Vector2(-0.6, 0.55) * s]), col)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.4, -0.3) * s, c + Vector2(-0.4, -0.8) * s]), col, 4.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, -0.3) * s, c + Vector2(0, -1) * s]), col, 4.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0.4, -0.3) * s, c + Vector2(0.4, -0.8) * s]), col, 4.0)
		"fang":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.6, -0.9) * s, c + Vector2(0.4, -0.9) * s, c + Vector2(0.45, -0.1) * s, c + Vector2(0.15, 0.5) * s, c + Vector2(-0.4, 1) * s, c + Vector2(-0.2, 0.2) * s]), col)
		"staff":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.7, 1) * s, c + Vector2(0.3, -0.35) * s]), col, 6.0)
			ci.draw_arc(c + Vector2(0.4, -0.5) * s, 0.42 * s, 0, TAU, 28, col, 5.0)
			ci.draw_circle(c + Vector2(0.4, -0.5) * s, 0.12 * s, col)
		"stone":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.6, 0.95) * s, c + Vector2(-0.75, -0.3) * s, c + Vector2(-0.3, -0.95) * s, c + Vector2(0.4, -0.9) * s, c + Vector2(0.75, -0.2) * s, c + Vector2(0.6, 0.95) * s]), col)
			ci.draw_circle(c + Vector2(-0.3, -0.35) * s, 0.12 * s, Color("1c1830"))
			ci.draw_circle(c + Vector2(0.3, -0.35) * s, 0.12 * s, Color("1c1830"))
		"eye":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-1, 0) * s, c + Vector2(-0.5, -0.5) * s, c + Vector2(0, -0.68) * s, c + Vector2(0.5, -0.5) * s, c + Vector2(1, 0) * s, c + Vector2(0.5, 0.5) * s, c + Vector2(0, 0.68) * s, c + Vector2(-0.5, 0.5) * s, c + Vector2(-1, 0) * s]), col, 4.0)
			ci.draw_circle(c + Vector2(0, 0) * s, 0.32 * s, col)
		"storm":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -1) * s, c + Vector2(0.5, -0.2) * s, c + Vector2(0.7, 0.3) * s, c + Vector2(0.4, 0.85) * s, c + Vector2(-0.4, 0.85) * s, c + Vector2(-0.7, 0.3) * s, c + Vector2(-0.35, -0.15) * s, c + Vector2(-0.2, 0.15) * s]), col)
		"tengri":
			ci.draw_polyline(PackedVector2Array([c + Vector2(0.25, -1) * s, c + Vector2(-0.35, 0) * s, c + Vector2(0.3, 0) * s, c + Vector2(-0.25, 1) * s]), col, 5.0)
			ci.draw_arc(c + Vector2(0, 0) * s, 0.9 * s, -1.0, 1.0, 28, col, 4.0)
			ci.draw_arc(c + Vector2(0, 0) * s, 0.9 * s, PI - 1.0, PI + 1.0, 28, col, 4.0)
		"samruk":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.4) * s, c + Vector2(0.3, -0.75) * s, c + Vector2(1, -0.8) * s, c + Vector2(0.75, 0.1) * s, c + Vector2(0.3, 0.35) * s, c + Vector2(0.25, 0.95) * s, c + Vector2(0, 0.6) * s, c + Vector2(-0.25, 0.95) * s, c + Vector2(-0.3, 0.35) * s, c + Vector2(-0.75, 0.1) * s, c + Vector2(-1, -0.8) * s, c + Vector2(-0.3, -0.75) * s]), col)
			ci.draw_circle(c + Vector2(0, -0.65) * s, 0.22 * s, col)
		"wolf":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.8, -1) * s, c + Vector2(-0.3, -0.5) * s, c + Vector2(0.3, -0.5) * s, c + Vector2(0.8, -1) * s, c + Vector2(0.85, 0) * s, c + Vector2(0.3, 0.55) * s, c + Vector2(0, 1) * s, c + Vector2(-0.3, 0.55) * s, c + Vector2(-0.85, 0) * s]), col)
			ci.draw_circle(c + Vector2(-0.35, -0.05) * s, 0.14 * s, Color("1c1830"))
			ci.draw_circle(c + Vector2(0.35, -0.05) * s, 0.14 * s, Color("1c1830"))
		"crown":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, 0.7) * s, c + Vector2(-0.95, -0.6) * s, c + Vector2(-0.45, 0) * s, c + Vector2(0, -0.9) * s, c + Vector2(0.45, 0) * s, c + Vector2(0.95, -0.6) * s, c + Vector2(0.9, 0.7) * s]), col)
			ci.draw_circle(c + Vector2(0, 0.3) * s, 0.17 * s, Color("1c1830"))
		"hook", "long_hook":
			ci.draw_line(c + Vector2(s, -s), c + Vector2(-s * 0.1, s * 0.1), col, 4.0)
			ci.draw_arc(c + Vector2(-s * 0.35, s * 0.25), s * 0.5, -0.6, PI + 0.6, 18, col, 5.0)
		"wall", "pyre":
			for i in 3:
				var x := (i - 1) * s * 0.65
				var h := s * (1.7 if i == 1 else 1.2)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x - s * 0.35, s * 0.8), c + Vector2(x, s * 0.8 - h), c + Vector2(x + s * 0.35, s * 0.8)]), col)
		"push", "gale":
			for i in 3:
				ci.draw_arc(c - Vector2(s, 0), s * (0.6 + i * 0.6), -0.7, 0.7, 16, col, 4.0)
		"frost":
			for i in 3:
				var d := Vector2.from_angle(i * PI / 3.0 + PI / 6.0) * s
				ci.draw_line(c - d, c + d, col, 4.0)
			ci.draw_arc(c, s * 0.5, 0, TAU, 6, col, 3.0)
		"chain", "power":
			ci.draw_polyline(PackedVector2Array([c + Vector2(s * 0.4, -s), c + Vector2(-s * 0.4, 0), c + Vector2(s * 0.4, 0), c + Vector2(-s * 0.4, s)]), col, 5.0)
		"boots":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, -s * 0.9), c + Vector2(s * 0.1, -s * 0.9), c + Vector2(s * 0.1, s * 0.15), c + Vector2(s * 0.9, s * 0.45), c + Vector2(s * 0.9, s * 0.8), c + Vector2(-s * 0.6, s * 0.8)]), col)
		"magnet":
			ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.62, PI, TAU, 20, col, 7.0)
			for k: float in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(k * s * 0.62, -s * 0.1), c + Vector2(k * s * 0.62, s * 0.55), col, 7.0)
				ci.draw_line(c + Vector2(k * s * 0.62, s * 0.7), c + Vector2(k * s * 0.62, s * 0.95), Color("f5ecd8"), 7.0)
		"dash":
			for i in 2:
				var o := c + Vector2((i - 0.7) * s * 0.8, 0)
				ci.draw_polyline(PackedVector2Array([o + Vector2(-s * 0.4, -s * 0.7), o + Vector2(s * 0.4, 0), o + Vector2(-s * 0.4, s * 0.7)]), col, 5.0)
		"haste":
			ci.draw_arc(c, s * 0.9, 0, TAU, 28, col, 4.0)
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, -s * 0.6), c, c + Vector2(s * 0.45, s * 0.2)]), col, 4.0)
		"vigor":
			ci.draw_line(c - Vector2(s * 0.8, 0), c + Vector2(s * 0.8, 0), col, 9.0)
			ci.draw_line(c - Vector2(0, s * 0.8), c + Vector2(0, s * 0.8), col, 9.0)
		"resonance":
			for i in 3:
				ci.draw_arc(c, s * (0.3 + i * 0.33), 0, TAU, 28, col, 3.0)
		"tornado":
			for i in 5:
				var h := i / 4.0
				ci.draw_line(c + Vector2(-s * (0.2 + 0.7 * h), s * (0.85 - 1.7 * h)), c + Vector2(s * (0.2 + 0.7 * h), s * (0.7 - 1.7 * h)), col, 4.5, true)
		"drum":
			ci.draw_arc(c, s * 0.9, 0, TAU, 32, col, 5.0, true)
			ci.draw_line(c - Vector2(s * 0.55, 0), c + Vector2(s * 0.55, 0), col, 3.0)
			ci.draw_line(c - Vector2(0, s * 0.55), c + Vector2(0, s * 0.55), col, 3.0)
		"rain", "twin", "pierce", "rage":
			var n := 1 if id == "pierce" else 3
			for i in n:
				var t := c + Vector2((i - (n - 1) / 2.0) * s * 0.7, s * 0.8 - absf(i - (n - 1) / 2.0) * s * 0.3)
				if id != "rain":
					t.y = 2.0 * c.y - t.y
				var up := Vector2(0, -1.0 if id == "rain" else 1.0) * s
				ci.draw_line(t, t + up * 1.4, col, 3.5)
				ci.draw_colored_polygon(PackedVector2Array([t - up * 0.15, t + up * 0.4 + Vector2(s * 0.25, 0), t + up * 0.4 - Vector2(s * 0.25, 0)]), col)
			if id == "pierce":
				ci.draw_arc(c + Vector2(0, s * 0.1), s * 0.5, 0, TAU, 24, col, 3.0, true)
		"idol":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.55, s * 0.9), c + Vector2(-s * 0.6, -s * 0.4), c + Vector2(0, -s), c + Vector2(s * 0.6, -s * 0.4), c + Vector2(s * 0.55, s * 0.9)]), col)
			for x: float in [-0.22, 0.22]:
				ci.draw_circle(c + Vector2(x * s, -s * 0.3), s * 0.1, Color("1c1830"))
		"swap":
			for k: float in [-1.0, 1.0]:
				var y := k * s * 0.4
				ci.draw_line(c + Vector2(-s * 0.8, y), c + Vector2(s * 0.8, y), col, 4.0)
				ci.draw_polyline(PackedVector2Array([c + Vector2(k * s * 0.4, y - s * 0.35), c + Vector2(k * s * 0.85, y), c + Vector2(k * s * 0.4, y + s * 0.35)]), col, 4.0, true)
		"mark", "sharp":
			ci.draw_arc(c, s * 0.65, 0, TAU, 28, col, 3.5, true)
			ci.draw_circle(c, s * 0.18, col)
			for i in 4:
				var d := Vector2.from_angle(i * TAU / 4)
				ci.draw_line(c + d * s * 0.45, c + d * s, col, 3.5)
		"armor":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.75, -s * 0.8), c + Vector2(s * 0.75, -s * 0.8), c + Vector2(s * 0.65, s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.65, s * 0.2)]), col)
		"big_wall":
			for i in 5:
				var x := (i - 2) * s * 0.45
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x - s * 0.25, s * 0.5), c + Vector2(x, -s * 0.5), c + Vector2(x + s * 0.25, s * 0.5)]), col)
		"slam":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.8), Vector2(s * 1.6, s * 0.7)), col)
			ci.draw_line(c, c + Vector2(0, s), col, 6.0)
		"frostbite":
			for i in 3:
				var x := (i - 1) * s * 0.6
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x - s * 0.25, -s * 0.8), c + Vector2(x + s * 0.25, -s * 0.8), c + Vector2(x, s * (0.9 if i == 1 else 0.4))]), col)
		"leech":
			ci.draw_circle(c + Vector2(0, s * 0.3), s * 0.55, col, true, -1.0, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.48, s * 0.05), c + Vector2(0, -s), c + Vector2(s * 0.48, s * 0.05)]), col)
		"steam_heart":
			for i in 3:
				ci.draw_circle(c + Vector2.from_angle(i * TAU / 3 - PI / 2) * s * 0.42, s * 0.45, col, true, -1.0, true)
		"echo":
			for i in 3:
				ci.draw_arc(c + Vector2((i - 1) * s * 0.45, 0), s * 0.5, 0, TAU, 24, Color(col, 1.0 - i * 0.3), 3.0, true)
		"catalyst":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.4, 0), c + Vector2(-s * 0.15, -s * 0.8), c + Vector2(s * 0.2, s * 0.8), c + Vector2(s * 0.45, 0), c + Vector2(s, 0)]), col, 4.0, true)
		"phoenix":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, s * 0.9), c + Vector2(-s * 0.5, -s * 0.1), c + Vector2(s * 0.7, -s), c + Vector2(s * 0.4, s * 0.2)]), col)
			ci.draw_line(c + Vector2(-s * 0.7, s * 0.9), c + Vector2(s * 0.4, -s * 0.6), Color("1c1830"), 2.5, true)
