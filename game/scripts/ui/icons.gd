class_name Icons
## Vektör simgeler (yazı yerine simge: Apple HIG "Use symbols that communicate the actions").
## draw(ci, id, merkez, yarıçap, renk). Bütün şekiller -1..1 biriminde çizilir.

static func draw(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color, shadow := true) -> void:
	if shadow:
		_draw_one(ci, id, c + Vector2(0, s * 0.08), s, Color(0, 0, 0, 0.28 * col.a))
	_draw_one(ci, id, c, s, col)

static func _p(c: Vector2, s: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p[0], p[1]) * s)
	return out

static func _draw_one(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	var w := maxf(2.0, s * 0.16)
	match id:
		"rope":
			# halat: S biçiminde kıvrılan kalın, bükülü halat (eğik örgü telleri) ve ucunda göz (ilmik)
			var path := PackedVector2Array()
			for k in 25:
				var t := float(k) / 24.0
				var x := lerpf(-0.72, 0.28, t)
				var y := lerpf(0.72, -0.34, t) + sin(t * PI * 1.6) * 0.22
				path.append(c + Vector2(x, y) * s)
			_braid(ci, path, s * 0.17, col)
			# uçta göz (ilmik): düzgün halka + bağlama sargısı
			var eye_c := c + Vector2(0.5, -0.56) * s
			ci.draw_arc(eye_c, s * 0.24, 0, TAU, 28, col, s * 0.15, true)
			var tip := path[path.size() - 1]
			ci.draw_line(tip, eye_c + Vector2(-0.12, 0.17) * s, col, s * 0.3, true)
		"release":
			ci.draw_arc(c + Vector2(0.22, -0.22) * s, s * 0.52, 0.5, TAU - 0.4, 40, col, w, true)
			ci.draw_line(c + Vector2(-0.3, 0.3) * s, c + Vector2(-0.85, 0.85) * s, col, w, true)
			ci.draw_line(c + Vector2(-0.95, -0.2) * s, c + Vector2(-0.45, -0.7) * s, col, w * 0.7, true)
			ci.draw_line(c + Vector2(0.2, 0.95) * s, c + Vector2(0.7, 0.45) * s, col, w * 0.7, true)
		"reel":
			ci.draw_arc(c, s * 0.62, -PI * 0.75, PI * 0.9, 40, col, w, true)
			var a := PI * 0.9
			var tip := c + Vector2.from_angle(a) * s * 0.62
			var tang := Vector2.from_angle(a + PI * 0.5)
			var nrm := Vector2.from_angle(a)
			ci.draw_colored_polygon(PackedVector2Array([tip + tang * s * 0.38, tip + nrm * s * 0.3 - tang * s * 0.05, tip - nrm * s * 0.3 - tang * s * 0.05]), col)
			ci.draw_circle(c, s * 0.2, col)
		"su", "water":
			# su damlası + jet çizgileri
			var drop := []
			for k in 17:
				var a := PI * 0.5 + (k / 16.0 - 0.5) * PI * 1.5
				drop.append([0.18 + cos(a) * 0.5, 0.25 + sin(a) * 0.5])
			drop.push_front([0.18, -0.95])
			ci.draw_colored_polygon(_p(c, s, drop), col)
			for k in 3:
				var y := -0.45 + k * 0.4
				ci.draw_line(c + Vector2(-0.95, y) * s, c + Vector2(-0.5, y) * s, col, w * 0.6, true)
		"turbo", "lightning":
			ci.draw_colored_polygon(_p(c, s, [[0.2, -1.0], [-0.6, 0.15], [-0.05, 0.15], [-0.25, 1.0], [0.6, -0.2], [0.05, -0.2], [0.35, -1.0]]), col)
		"kalkan", "shield":
			var pts := [[0.0, -0.95], [0.75, -0.65], [0.7, 0.05], [0.45, 0.55], [0.0, 0.95], [-0.45, 0.55], [-0.7, 0.05], [-0.75, -0.65]]
			ci.draw_colored_polygon(_p(c, s, pts), col)
			ci.draw_polyline(_p(c, s * 0.55, pts + [pts[0]]), Color(0, 0, 0, 0.25 * col.a), w * 0.5, true)
		"capa", "anchor":
			ci.draw_arc(c + Vector2(0, -0.72) * s, s * 0.18, 0, TAU, 20, col, w * 0.8, true)
			ci.draw_line(c + Vector2(0, -0.55) * s, c + Vector2(0, 0.85) * s, col, w, true)
			ci.draw_line(c + Vector2(-0.4, -0.25) * s, c + Vector2(0.4, -0.25) * s, col, w, true)
			ci.draw_arc(c + Vector2(0, 0.15) * s, s * 0.72, PI * 0.12, PI * 0.88, 30, col, w, true)
			for sd in [-1.0, 1.0]:
				var e := c + Vector2.from_angle(PI * 0.5 - sd * PI * 0.38) * s * 0.72 + Vector2(0, 0.15) * s
				ci.draw_colored_polygon(PackedVector2Array([e + Vector2(sd * 0.22, -0.2) * s, e + Vector2(-sd * 0.12, -0.08) * s, e + Vector2(sd * 0.05, 0.12) * s]), col)
		"kesici", "scissors":
			ci.draw_arc(c + Vector2(-0.45, 0.55) * s, s * 0.26, 0, TAU, 24, col, w * 0.8, true)
			ci.draw_arc(c + Vector2(0.45, 0.55) * s, s * 0.26, 0, TAU, 24, col, w * 0.8, true)
			ci.draw_colored_polygon(_p(c, s, [[-0.3, 0.35], [0.6, -0.95], [0.7, -0.85], [-0.15, 0.42]]), col)
			ci.draw_colored_polygon(_p(c, s, [[0.3, 0.35], [-0.6, -0.95], [-0.7, -0.85], [0.15, 0.42]]), col)
		"sis", "cloud":
			ci.draw_circle(c + Vector2(-0.42, 0.15) * s, s * 0.38, col)
			ci.draw_circle(c + Vector2(0.05, -0.15) * s, s * 0.5, col)
			ci.draw_circle(c + Vector2(0.5, 0.18) * s, s * 0.36, col)
			ci.draw_rect(Rect2(c + Vector2(-0.42, 0.15) * s, Vector2(0.92, 0.38) * s), col)
		"pause":
			ci.draw_rect(Rect2(c + Vector2(-0.55, -0.7) * s, Vector2(0.38, 1.4) * s), col)
			ci.draw_rect(Rect2(c + Vector2(0.17, -0.7) * s, Vector2(0.38, 1.4) * s), col)
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector2.from_angle(a)
				ci.draw_colored_polygon(PackedVector2Array([c + (d * 0.95 + d.orthogonal() * 0.17) * s, c + (d * 0.95 - d.orthogonal() * 0.17) * s,
					c + (d * 0.5 - d.orthogonal() * 0.25) * s, c + (d * 0.5 + d.orthogonal() * 0.25) * s]), col)
			ci.draw_arc(c, s * 0.48, 0, TAU, 32, col, s * 0.36, true)
		"trophy":
			ci.draw_colored_polygon(_p(c, s, [[-0.6, -0.85], [0.6, -0.85], [0.5, -0.1], [0.2, 0.25], [-0.2, 0.25], [-0.5, -0.1]]), col)
			ci.draw_arc(c + Vector2(-0.6, -0.45) * s, s * 0.28, PI * 0.5, PI * 1.5, 16, col, w * 0.7, true)
			ci.draw_arc(c + Vector2(0.6, -0.45) * s, s * 0.28, -PI * 0.5, PI * 0.5, 16, col, w * 0.7, true)
			ci.draw_rect(Rect2(c + Vector2(-0.1, 0.2) * s, Vector2(0.2, 0.4) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.45, 0.58) * s, Vector2(0.9, 0.3) * s), col)
		"boat":
			ci.draw_colored_polygon(_p(c, s, [[-0.95, 0.15], [0.95, 0.15], [0.7, 0.65], [-0.8, 0.65]]), col)
			ci.draw_rect(Rect2(c + Vector2(-0.45, -0.35) * s, Vector2(0.75, 0.5) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.85) * s, Vector2(0.22, 0.5) * s), col)
		"back":
			ci.draw_polyline(_p(c, s, [[0.35, -0.7], [-0.35, 0.0], [0.35, 0.7]]), col, w * 1.2, true)
		"close":
			ci.draw_line(c + Vector2(-0.6, -0.6) * s, c + Vector2(0.6, 0.6) * s, col, w * 1.2, true)
			ci.draw_line(c + Vector2(0.6, -0.6) * s, c + Vector2(-0.6, 0.6) * s, col, w * 1.2, true)
		"play":
			ci.draw_colored_polygon(_p(c, s, [[-0.45, -0.75], [0.75, 0.0], [-0.45, 0.75]]), col)
		"sound", "sound_off":
			ci.draw_colored_polygon(_p(c, s, [[-0.85, -0.3], [-0.45, -0.3], [0.05, -0.75], [0.05, 0.75], [-0.45, 0.3], [-0.85, 0.3]]), col)
			if id == "sound":
				ci.draw_arc(c + Vector2(0.05, 0) * s, s * 0.42, -0.8, 0.8, 16, col, w * 0.7, true)
				ci.draw_arc(c + Vector2(0.05, 0) * s, s * 0.75, -0.8, 0.8, 16, col, w * 0.7, true)
			else:
				ci.draw_line(c + Vector2(0.3, -0.35) * s, c + Vector2(0.9, 0.35) * s, col, w * 0.8, true)
				ci.draw_line(c + Vector2(0.3, 0.35) * s, c + Vector2(0.9, -0.35) * s, col, w * 0.8, true)
		"music", "music_off":
			ci.draw_line(c + Vector2(-0.3, 0.55) * s, c + Vector2(-0.3, -0.7) * s, col, w * 0.7, true)
			ci.draw_line(c + Vector2(0.55, 0.35) * s, c + Vector2(0.55, -0.9) * s, col, w * 0.7, true)
			ci.draw_colored_polygon(_p(c, s, [[-0.3, -0.7], [0.55, -0.9], [0.55, -0.6], [-0.3, -0.4]]), col)
			ci.draw_circle(c + Vector2(-0.48, 0.58) * s, s * 0.24, col)
			ci.draw_circle(c + Vector2(0.37, 0.38) * s, s * 0.24, col)
			if id == "music_off":
				ci.draw_line(c + Vector2(-0.85, -0.85) * s, c + Vector2(0.85, 0.85) * s, col, w * 0.8, true)
		"vibrate":
			ci.draw_rect(Rect2(c + Vector2(-0.32, -0.75) * s, Vector2(0.64, 1.5) * s), col, false, w * 0.7)
			for sd in [-1.0, 1.0]:
				ci.draw_polyline(_p(c, s, [[sd * 0.55, -0.45], [sd * 0.75, -0.2], [sd * 0.55, 0.05], [sd * 0.75, 0.3], [sd * 0.55, 0.55]]), col, w * 0.5, true)
		"star":
			var st := []
			for i in 10:
				var r := 1.0 if i % 2 == 0 else 0.45
				var a := -PI * 0.5 + TAU * i / 10.0
				st.append([cos(a) * r, sin(a) * r])
			ci.draw_colored_polygon(_p(c, s, st), col)
		"flag":
			ci.draw_line(c + Vector2(-0.6, -0.9) * s, c + Vector2(-0.6, 0.9) * s, col, w * 0.8, true)
			ci.draw_colored_polygon(_p(c, s, [[-0.55, -0.85], [0.75, -0.55], [-0.55, -0.1]]), col)
		"coin":
			ci.draw_circle(c, s * 0.9, col)
			ci.draw_arc(c, s * 0.66, 0, TAU, 32, col.darkened(0.25), w * 0.55, true)
			ci.draw_rect(Rect2(c + Vector2(-0.12, -0.42) * s, Vector2(0.24, 0.84) * s), col.darkened(0.25))
		"gift":
			ci.draw_rect(Rect2(c + Vector2(-0.8, -0.2) * s, Vector2(1.6, 1.05) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.92, -0.5) * s, Vector2(1.84, 0.36) * s), col)
			ci.draw_arc(c + Vector2(-0.28, -0.62) * s, s * 0.26, PI * 0.9, PI * 2.1, 16, col, w * 0.7, true)
			ci.draw_arc(c + Vector2(0.28, -0.62) * s, s * 0.26, PI * 0.9, PI * 2.1, 16, col, w * 0.7, true)
			ci.draw_rect(Rect2(c + Vector2(-0.1, -0.5) * s, Vector2(0.2, 1.35) * s), Color(0, 0, 0, 0.25 * col.a))
		"wrench":
			ci.draw_line(c + Vector2(-0.65, 0.65) * s, c + Vector2(0.2, -0.2) * s, col, w * 1.6, true)
			ci.draw_arc(c + Vector2(0.38, -0.38) * s, s * 0.38, PI * 0.95, PI * 2.55, 20, col, w * 1.1, true)
			ci.draw_circle(c + Vector2(-0.65, 0.65) * s, s * 0.2, col)
		"map":
			ci.draw_colored_polygon(_p(c, s, [[-0.9, -0.6], [-0.3, -0.85], [0.3, -0.6], [0.9, -0.85], [0.9, 0.6], [0.3, 0.85], [-0.3, 0.6], [-0.9, 0.85]]), col)
			ci.draw_line(c + Vector2(-0.3, -0.85) * s, c + Vector2(-0.3, 0.6) * s, Color(0, 0, 0, 0.3 * col.a), w * 0.5)
			ci.draw_line(c + Vector2(0.3, -0.6) * s, c + Vector2(0.3, 0.85) * s, Color(0, 0, 0, 0.3 * col.a), w * 0.5)
		"bag":
			ci.draw_colored_polygon(_p(c, s, [[-0.8, -0.35], [0.8, -0.35], [0.7, 0.9], [-0.7, 0.9]]), col)
			ci.draw_arc(c + Vector2(0, -0.35) * s, s * 0.4, PI, TAU, 16, col, w * 0.8, true)
		"list":
			for i in 3:
				var y := -0.6 + i * 0.6
				ci.draw_circle(c + Vector2(-0.7, y) * s, s * 0.15, col)
				ci.draw_line(c + Vector2(-0.35, y) * s, c + Vector2(0.85, y) * s, col, w * 0.9, true)
		"lock":
			ci.draw_rect(Rect2(c + Vector2(-0.7, -0.1) * s, Vector2(1.4, 1.0) * s), col)
			ci.draw_arc(c + Vector2(0, -0.15) * s, s * 0.42, PI, TAU, 16, col, w * 0.9, true)
			ci.draw_line(c + Vector2(-0.42, -0.15) * s, c + Vector2(-0.42, -0.05) * s, col, w * 0.9)
			ci.draw_line(c + Vector2(0.42, -0.15) * s, c + Vector2(0.42, -0.05) * s, col, w * 0.9)
		"video":
			ci.draw_rect(Rect2(c + Vector2(-0.9, -0.6) * s, Vector2(1.8, 1.2) * s), col)
			ci.draw_colored_polygon(_p(c, s, [[-0.25, -0.35], [0.4, 0.0], [-0.25, 0.35]]), Color(0, 0, 0, 0.45 * col.a))
		"wind":
			ci.draw_polyline(_p(c, s, [[-0.9, -0.3], [0.4, -0.3], [0.6, -0.5], [0.45, -0.75]]), col, w * 0.8, true)
			ci.draw_polyline(_p(c, s, [[-0.9, 0.05], [0.7, 0.05], [0.9, 0.3], [0.7, 0.55]]), col, w * 0.8, true)
			ci.draw_line(c + Vector2(-0.6, 0.4) * s, c + Vector2(0.2, 0.4) * s, col, w * 0.8, true)
		"arrow":
			ci.draw_line(c + Vector2(-0.8, 0) * s, c + Vector2(0.45, 0) * s, col, w * 1.1, true)
			ci.draw_colored_polygon(_p(c, s, [[0.9, 0.0], [0.25, -0.5], [0.25, 0.5]]), col)
		"bell":
			ci.draw_colored_polygon(_p(c, s, [[-0.8, 0.45], [-0.55, 0.1], [-0.5, -0.35], [-0.25, -0.68], [0.0, -0.78], [0.25, -0.68], [0.5, -0.35], [0.55, 0.1], [0.8, 0.45]]), col)
			ci.draw_circle(c + Vector2(0, 0.66) * s, s * 0.2, col)
		"crown":
			ci.draw_colored_polygon(_p(c, s, [[-0.9, 0.6], [-0.9, -0.5], [-0.45, 0.0], [0.0, -0.75], [0.45, 0.0], [0.9, -0.5], [0.9, 0.6]]), col)
		_:
			ci.draw_circle(c, s * 0.5, col)


## Bükülü halat: yol boyunca eğik, aralıklı teller (örgü görünümü)
static func _braid(ci: CanvasItem, path: PackedVector2Array, hw: float, col: Color) -> void:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	var step := hw * 1.05
	var dist := 0.0
	var i := 1
	var seg_start := 0.0
	var dk := step * 0.5
	while i < path.size():
		var a := path[i - 1]
		var b := path[i]
		var L := a.distance_to(b)
		while dk <= seg_start + L:
			var p := a.lerp(b, (dk - seg_start) / maxf(L, 0.0001))
			var d := (b - a).normalized()
			var n := d.orthogonal()
			var sk := d * hw * 0.75
			var w2 := d * step * 0.36
			var top := p + n * hw + sk
			var bot := p - n * hw - sk
			ci.draw_colored_polygon(PackedVector2Array([top - w2, top + w2, bot + w2, bot - w2]), col)
			dk += step
		seg_start += L
		i += 1
