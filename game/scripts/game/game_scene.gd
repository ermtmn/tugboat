class_name GameScene
extends Node3D
## Bir maç: simülasyonu çalıştırır, 2.5D sahneyi ve arayüzü çizer.

signal exit_to_menu
signal restart

const DT := 1.0 / 60.0

var config := {"class": ShipClasses.STANDARD, "ability": ShipClasses.ABILITY_TURBO, "difficulty": 1}
var world: SimWorld
var ship_views := {}
var object_views := {}
var pier_views: Array[MeshInstance3D] = []
var rope_views: Array[MeshInstance3D] = []
var rope_mat: StandardMaterial3D
var camera: Camera3D
var cam_focus := Vector2.ZERO
var hazard_ring: MeshInstance3D
var hazard_disc: MeshInstance3D
var hazard_mat: ShaderMaterial
var effects: Array[Dictionary] = []
var sea_mat: ShaderMaterial

# arayüz
var hud: CanvasLayer
var controls: TouchControls
var hp_bar: ProgressBar
var hp_label: Label
var info_label: Label
var toast_box: VBoxContainer
var end_panel: PanelContainer
var ghost_panel: PanelContainer
var fast_forward := false
var _end_shown := false
var _key_rope := false
var _key_ability := false

func _ready() -> void:
	world = SimWorld.new()
	world.setup_match(config["class"], config["ability"], config["difficulty"], randi())
	if config.get("autopilot", false):
		world.bots[world.player.id] = BotAI.new(2, 99)
	_build_environment()
	_build_arena()
	for s in world.ships:
		var v := ShipView.new()
		add_child(v)
		v.setup(s)
		ship_views[s.id] = v
	rope_mat = MeshUtil.mat(Color(0.85, 0.75, 0.5), 0.9)
	_build_hud()
	cam_focus = world.player.pos

# ------------------------------------------------------------------ sahne

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.62, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.9)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.far = 400.0
	add_child(camera)
	camera.current = true

func _build_arena() -> void:
	var r := SimWorld.ARENA
	# deniz
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size.x + 120.0, r.size.y + 120.0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = _sea_shader()
	pm.material = sea_mat
	sea.mesh = pm
	sea.position = Vector3(r.get_center().x, -0.05, r.get_center().y)
	add_child(sea)
	# rıhtım duvarları
	var stone := MeshUtil.mat(Color(0.3, 0.29, 0.28), 0.95)
	var top := MeshUtil.mat(Color(0.36, 0.33, 0.3), 0.95)
	var t := 4.0
	for spec in [
		[Vector3(r.size.x + 2 * t, 1.6, t), Vector3(r.get_center().x, 0.6, r.position.y - t * 0.5)],
		[Vector3(r.size.x + 2 * t, 1.6, t), Vector3(r.get_center().x, 0.6, r.end.y + t * 0.5)],
		[Vector3(t, 1.6, r.size.y), Vector3(r.position.x - t * 0.5, 0.6, r.get_center().y)],
		[Vector3(t, 1.6, r.size.y), Vector3(r.end.x + t * 0.5, 0.6, r.get_center().y)],
	]:
		add_child(MeshUtil.box(spec[0], stone, spec[1]))
		add_child(MeshUtil.box(Vector3(spec[0].x, 0.2, spec[0].z), top, spec[1] + Vector3(0, 0.9, 0)))
	# kayalar
	var rock_mat := MeshUtil.mat(Color(0.33, 0.31, 0.3), 1.0)
	for rk in world.rocks:
		var s := MeshUtil.sphere(rk.r, rock_mat, MeshUtil.v3(rk.pos, 0.2))
		s.scale = Vector3(1.0, 0.7, 1.0)
		add_child(s)
		var s2 := MeshUtil.sphere(rk.r * 0.6, rock_mat, MeshUtil.v3(rk.pos + Vector2(rk.r * 0.4, -rk.r * 0.3), 0.9))
		add_child(s2)
	# iskeleler
	var wood := MeshUtil.mat(Color(0.55, 0.38, 0.22), 0.9)
	for p in world.piers:
		var rc: Rect2 = p.rect
		var mi := MeshUtil.box(Vector3(rc.size.x, 1.0, rc.size.y), wood, MeshUtil.v3(rc.get_center(), 0.6))
		add_child(mi)
		pier_views.append(mi)
	# nesneler
	for b in world.bodies:
		if b.is_ship():
			continue
		var n := Node3D.new()
		match b.kind:
			SimBody.Kind.BUOY:
				n.add_child(MeshUtil.cylinder(b.radius, 1.4, MeshUtil.mat(Color(0.9, 0.2, 0.15)), Vector3(0, 0.4, 0)))
				n.add_child(MeshUtil.cylinder(b.radius * 1.02, 0.35, MeshUtil.mat(Color.WHITE), Vector3(0, 0.6, 0)))
			SimBody.Kind.BARGE:
				var bm := MeshUtil.box(Vector3(b.half_len * 2.0 + b.radius * 2.0, 1.2, b.radius * 2.0), MeshUtil.mat(Color(0.45, 0.33, 0.25)), Vector3(0, 0.3, 0))
				n.add_child(bm)
				n.add_child(MeshUtil.box(Vector3(2.4, 1.2, 2.2), MeshUtil.mat(Color(0.2, 0.45, 0.7)), Vector3(-1.2, 1.4, 0)))
				n.add_child(MeshUtil.box(Vector3(2.4, 1.2, 2.2), MeshUtil.mat(Color(0.8, 0.5, 0.15)), Vector3(1.4, 1.4, 0)))
			SimBody.Kind.MINE:
				n.add_child(MeshUtil.sphere(b.radius, MeshUtil.mat(Color(0.15, 0.15, 0.17), 0.4), Vector3(0, 0.3, 0)))
				var lamp := MeshUtil.sphere(0.22, MeshUtil.mat(Color(1, 0.1, 0.1), 0.3, Color(1, 0, 0)), Vector3(0, 1.05, 0))
				lamp.name = "Lamp"
				n.add_child(lamp)
				for k in 6:
					var spike := MeshUtil.cylinder(0.08, 0.5, MeshUtil.mat(Color(0.3, 0.3, 0.32)))
					var ang := TAU * k / 6.0
					spike.position = Vector3(cos(ang) * b.radius, 0.3, sin(ang) * b.radius)
					spike.rotation = Vector3(0, -ang, PI * 0.5)
					n.add_child(spike)
		add_child(n)
		object_views[b.id] = n
	# girdap
	hazard_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = SimWorld.HAZARD_RADIUS - 0.4
	tm.outer_radius = SimWorld.HAZARD_RADIUS + 0.4
	tm.rings = 48
	var ring_mat := MeshUtil.mat(Color(1, 0.2, 0.15, 0.8), 0.5, Color(1, 0.1, 0.05))
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = ring_mat
	hazard_ring.mesh = tm
	hazard_ring.visible = false
	add_child(hazard_ring)
	hazard_disc = MeshInstance3D.new()
	var dm := PlaneMesh.new()
	dm.size = Vector2.ONE * SimWorld.HAZARD_RADIUS * 2.0
	hazard_mat = ShaderMaterial.new()
	hazard_mat.shader = _whirl_shader()
	dm.material = hazard_mat
	hazard_disc.mesh = dm
	hazard_disc.visible = false
	add_child(hazard_disc)

func _sea_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform float time_s = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float w = sin(p.x * 0.35 + time_s * 1.2) * 0.5 + sin(p.y * 0.42 - time_s * 0.9) * 0.5;
	float w2 = sin((p.x + p.y) * 0.9 + time_s * 2.0);
	vec3 deep = vec3(0.07, 0.32, 0.48);
	vec3 light = vec3(0.16, 0.5, 0.62);
	vec3 col = mix(deep, light, 0.5 + 0.25 * w);
	col += vec3(0.08) * smoothstep(0.85, 1.0, w2) ;
	ALBEDO = col;
}
"""
	return sh

func _whirl_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float time_s = 0.0;
uniform float strength = 1.0;
void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float a = atan(c.y, c.x);
	float spiral = sin(a * 4.0 + r * 14.0 - time_s * 6.0);
	float mask = smoothstep(1.0, 0.7, r);
	vec3 col = mix(vec3(0.05, 0.15, 0.25), vec3(0.75, 0.9, 1.0), 0.5 + 0.5 * spiral);
	col = mix(col, vec3(0.02, 0.05, 0.1), smoothstep(0.35, 0.0, r));
	ALBEDO = col;
	ALPHA = mask * 0.85 * strength;
}
"""
	return sh

# ------------------------------------------------------------------ arayüz

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	var top := HBoxContainer.new()
	top.position = Vector2(30, 24)
	top.add_theme_constant_override("separation", 18)
	root.add_child(top)
	var pv := VBoxContainer.new()
	top.add_child(pv)
	hp_label = Label.new()
	hp_label.add_theme_font_size_override("font_size", 30)
	pv.add_child(hp_label)
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(420, 34)
	hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.85, 0.35)
	hp_bar.add_theme_stylebox_override("fill", fill)
	pv.add_child(hp_bar)

	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 40)
	info_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	info_label.offset_top = 20
	info_label.offset_bottom = 80
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_constant_override("outline_size", 8)
	info_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(info_label)

	var menu_btn := Button.new()
	menu_btn.text = "MENÜ"
	menu_btn.add_theme_font_size_override("font_size", 28)
	menu_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.offset_left = -190
	menu_btn.offset_right = -30
	menu_btn.offset_top = 24
	menu_btn.offset_bottom = 88
	menu_btn.pressed.connect(func(): exit_to_menu.emit())
	root.add_child(menu_btn)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_box.offset_top = 110
	toast_box.offset_bottom = 420
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)

	controls = TouchControls.new()
	root.add_child(controls)
	controls.ability_name = ShipClasses.ABILITIES[world.player.ability].name
	controls.rope_pressed.connect(func(): world.fire_or_release(world.player))
	controls.ability_pressed.connect(func(): world.use_ability(world.player))

	var gwrap := CenterContainer.new()
	gwrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	gwrap.offset_top = -300
	gwrap.offset_bottom = -40
	gwrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gwrap)
	ghost_panel = _panel(gwrap, Vector2(900, 200))
	var gv := VBoxContainer.new()
	ghost_panel.add_child(gv)
	var gl := Label.new()
	gl.text = "Elendin! Hayalet olarak şamandıra, mavna ve mayınlara halat atabilirsin."
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD
	gl.add_theme_font_size_override("font_size", 30)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(gl)
	var gh := HBoxContainer.new()
	gh.alignment = BoxContainer.ALIGNMENT_CENTER
	gh.add_theme_constant_override("separation", 20)
	gv.add_child(gh)
	_btn(gh, "Sonucu gör", func(): fast_forward = true)
	_btn(gh, "Yeniden başla", func(): restart.emit())
	ghost_panel.visible = false

	var ewrap := CenterContainer.new()
	ewrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ewrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ewrap)
	end_panel = _panel(ewrap, Vector2(900, 0))
	end_panel.visible = false

func _panel(parent: Control, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.1, 0.18, 0.92)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = sz
	parent.add_child(p)
	return p

func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 80)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _toast(text: String, col := Color.WHITE, dur := 2.5) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(l)
	if toast_box.get_child_count() > 4:
		toast_box.get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(dur)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func _show_end() -> void:
	_end_shown = true
	ghost_panel.visible = false
	controls.enabled = false
	var sc := world.compute_score(world.player)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	end_panel.add_child(v)
	var t := Label.new()
	t.text = "KAZANDIN!" if sc.rank == 1 else "%d. oldun" % sc.rank
	t.add_theme_font_size_override("font_size", 72)
	t.add_theme_color_override("font_color", Color(1, 0.8, 0.3) if sc.rank == 1 else Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var rows := [
		["Sıralama", sc.placement], ["Elemeler", sc.elims], ["Verilen hasar", sc.damage],
		["Tehlikeye çarptırma", sc.hazard], ["Hayatta kalma", sc.survival],
	]
	for r in rows:
		var h := HBoxContainer.new()
		var a := Label.new()
		a.text = r[0]
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_theme_font_size_override("font_size", 32)
		var b := Label.new()
		b.text = str(r[1])
		b.add_theme_font_size_override("font_size", 32)
		h.add_child(a)
		h.add_child(b)
		v.add_child(h)
	var m := Label.new()
	m.text = "Zorluk (%s) ×%s" % [SimWorld.DIFFICULTY_NAMES[world.difficulty], str(sc.multiplier).replace(".", ",")]
	m.add_theme_font_size_override("font_size", 28)
	m.modulate = Color(1, 1, 1, 0.7)
	v.add_child(m)
	var tot := Label.new()
	tot.text = "PUAN: %d" % sc.total
	tot.add_theme_font_size_override("font_size", 60)
	tot.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0))
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tot)
	var note := Label.new()
	note.text = "Online sıralama listesi sonraki adımda eklenecek."
	note.add_theme_font_size_override("font_size", 24)
	note.modulate = Color(1, 1, 1, 0.55)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	var h2 := HBoxContainer.new()
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	h2.add_theme_constant_override("separation", 24)
	v.add_child(h2)
	_btn(h2, "Tekrar oyna", func(): restart.emit())
	_btn(h2, "Menü", func(): exit_to_menu.emit())
	end_panel.visible = true

# ------------------------------------------------------------------ döngü

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE, KEY_J:
				world.fire_or_release(world.player)
			KEY_E, KEY_K:
				world.use_ability(world.player)
			KEY_ESCAPE:
				exit_to_menu.emit()

func _physics_process(_delta: float) -> void:
	var p := world.player
	if config.get("autopilot", false):
		for i in (8 if fast_forward and not world.finished else 1):
			world.step(DT)
		_consume_events()
		if world.finished and not _end_shown:
			_show_end()
		return
	var kb := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	p.input_dir = kb.normalized() if kb != Vector2.ZERO else controls.joy
	p.reel = controls.reel_held or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_L)
	var steps := 8 if fast_forward and not world.finished else 1
	for i in steps:
		world.step(DT)
	_consume_events()
	if world.finished and not _end_shown:
		_show_end()

func _consume_events() -> void:
	for e in world.events:
		match e.type:
			"eliminated":
				var s: SimBody = e.ship
				var by: SimBody = e.by
				var txt := "%s elendi" % s.display_name
				if by != null:
					txt = "%s, %s'i eledi" % [by.display_name, s.display_name]
				_toast(txt, Color(1, 0.6, 0.4) if not s.is_player else Color(1, 0.3, 0.3))
				_spawn_effect(s.pos, Color(1, 0.5, 0.1), 5.0)
				if s.is_player:
					ghost_panel.visible = not world.finished
			"hazard_warning":
				_toast("GİRDAP GELİYOR!", Color(1, 0.35, 0.3), 2.0)
			"mine":
				_spawn_effect(e.pos, Color(1, 0.6, 0.1), SimWorld.MINE_RADIUS)
			"collision":
				if e.speed > 5.0:
					_spawn_effect(e.pos, Color(1, 1, 0.8), 1.5)
			"pier_broken":
				_toast("İskele kırıldı!", Color(0.9, 0.8, 0.6))
			"rope_broken":
				if e.ship == world.player and e.reason == "asiri_yuk":
					_toast("Halat koptu: aşırı yük", Color(1, 0.8, 0.5), 1.5)
	world.events.clear()

func _spawn_effect(p: Vector2, col: Color, radius: float) -> void:
	var m := MeshUtil.mat(Color(col, 0.7), 0.5, col)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var s := MeshUtil.sphere(1.0, m, MeshUtil.v3(p, 0.5))
	add_child(s)
	effects.append({"node": s, "t": 0.0, "dur": 0.5, "r": radius, "mat": m})

func _process(delta: float) -> void:
	var t := world.time
	sea_mat.set_shader_parameter("time_s", t)
	hazard_mat.set_shader_parameter("time_s", t)
	for id in ship_views:
		ship_views[id].sync(t, delta)
	for b in world.bodies:
		if b.is_ship() or not object_views.has(b.id):
			continue
		var n: Node3D = object_views[b.id]
		n.visible = b.alive
		n.position = MeshUtil.v3(b.pos, sin(t * 2.0 + b.id) * 0.06)
		n.rotation.y = -b.heading
		if b.kind == SimBody.Kind.MINE:
			n.get_node("Lamp").visible = fmod(t, 1.0) < 0.5
	for i in world.piers.size():
		pier_views[i].visible = world.piers[i].alive
	_sync_ropes()
	_sync_hazard(t)
	_sync_effects(delta)
	_sync_camera(delta)
	_sync_hud()

func _sync_ropes() -> void:
	while rope_views.size() < world.ropes.size():
		var mi := MeshUtil.cylinder(0.09, 1.0, rope_mat.duplicate(), Vector3.ZERO, 6)
		add_child(mi)
		rope_views.append(mi)
	for i in rope_views.size():
		var mi := rope_views[i]
		if i >= world.ropes.size():
			mi.visible = false
			continue
		var r := world.ropes[i]
		var a := MeshUtil.v3(r.owner.pos, 1.1)
		var b := MeshUtil.v3(r.hook_pos(), 0.9)
		var d := b - a
		var len := d.length()
		if len < 0.05:
			mi.visible = false
			continue
		mi.visible = true
		mi.position = (a + b) * 0.5
		var up := d / len
		var basis := Basis()
		var x := up.cross(Vector3.FORWARD)
		if x.length() < 0.01:
			x = up.cross(Vector3.RIGHT)
		x = x.normalized()
		basis = Basis(x, up, x.cross(up).normalized())
		mi.basis = basis.scaled(Vector3(1, len, 1))
		var k := clampf(r.tension / maxf(r.fmax, 0.01), 0.0, 1.0)
		var m: StandardMaterial3D = mi.mesh.material
		m.albedo_color = Color(0.85, 0.75, 0.5).lerp(Color(1, 0.25, 0.15), k)

func _sync_hazard(t: float) -> void:
	var h := world.hazard
	var pos := MeshUtil.v3(h.pos, 0.08)
	hazard_ring.visible = h.state == "warn" or h.state == "active"
	hazard_disc.visible = h.state == "active"
	hazard_ring.position = pos + Vector3(0, 0.1, 0)
	if h.state == "warn":
		hazard_ring.visible = fmod(t, 0.4) < 0.25
	hazard_disc.position = pos
	hazard_mat.set_shader_parameter("strength", clampf(h.t, 0.0, 1.0) if h.state == "active" else 0.0)

func _sync_effects(delta: float) -> void:
	for e in effects.duplicate():
		e.t += delta
		var k: float = e.t / e.dur
		var n: Node3D = e.node
		n.scale = Vector3.ONE * lerpf(0.3, e.r, k)
		e.mat.albedo_color.a = 0.7 * (1.0 - k)
		if k >= 1.0:
			n.queue_free()
			effects.erase(e)

func _sync_camera(delta: float) -> void:
	var p := world.player
	var target := p.pos + p.vel * 0.4
	target.x = clampf(target.x, -32.0, 32.0)
	target.y = clampf(target.y, -14.0, 16.0)
	cam_focus = cam_focus.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	var f := MeshUtil.v3(cam_focus)
	camera.position = f + Vector3(0, 46, 30)
	camera.look_at(f, Vector3.UP)

func _sync_hud() -> void:
	var p := world.player
	hp_bar.max_value = p.max_hp
	hp_bar.value = p.hp
	hp_label.text = "%s · %s · Can %d" % [p.display_name, p.cls.name, int(ceil(p.hp))]
	var left := int(maxf(0.0, SimWorld.TIME_LIMIT - (world.end_time if world.finished else world.time)))
	info_label.text = "Kalan %d/8 · %d:%02d" % [world.race_count(), left / 60, left % 60]
	if p.rope_out != null:
		controls.rope_label = "BIRAK"
		controls.rope_ready = 1.0
	else:
		controls.rope_label = "HALAT"
		controls.rope_ready = 1.0 - p.rope_cd / maxf(p.cls.rope_cd, 0.01)
	var ab: Dictionary = ShipClasses.ABILITIES[p.ability]
	controls.ability_ready = 1.0 - p.ability_cd / ab.cooldown
