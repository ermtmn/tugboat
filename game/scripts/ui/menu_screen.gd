class_name MenuScreen
extends Control
## Mobil ana ekran: solda dönen gemi önizlemesi ve sınıf seçimi, sağda yetenek, zorluk ve OYNA.

signal start_requested(config: Dictionary)
signal leaderboard_requested

var config := {"class": ShipClasses.STANDARD, "ability": ShipClasses.ABILITY_TURBO, "difficulty": 1}

var _class_i := 1
var _holder: Node3D
var _ship_node: Node3D
var _class_name: Label
var _class_desc: Label
var _bars := {}
var _sea_mat: ShaderMaterial
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.theme()
	_class_i = ShipClasses.ORDER.find(config["class"])
	_build_preview()
	var m := UiTheme.safe_margins(get_viewport())

	# başlık
	var title := VBoxContainer.new()
	title.position = Vector2(m.left + 10, m.top)
	title.add_theme_constant_override("separation", -40)
	add_child(title)
	title.add_child(UiTheme.label("TUGBOAT", 120, UiTheme.YELLOW, true, 24))
	title.add_child(UiTheme.label("ARENA", 96, UiTheme.WHITE, true, 24))

	# sol alt: sınıf seçici
	var left := VBoxContainer.new()
	left.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	left.offset_left = m.left
	left.offset_bottom = -m.bottom
	left.offset_top = -m.bottom - 420
	left.offset_right = m.left + 860
	left.add_theme_constant_override("separation", 10)
	add_child(left)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	left.add_child(row)
	var prev := UiTheme.button("<", UiTheme.NAVY_LIGHT, 56, Vector2(110, 110))
	prev.pressed.connect(func(): _change_class(-1))
	row.add_child(prev)
	var namebox := VBoxContainer.new()
	namebox.custom_minimum_size = Vector2(560, 0)
	namebox.add_theme_constant_override("separation", -14)
	row.add_child(namebox)
	_class_name = UiTheme.label("", 72, UiTheme.WHITE, true, 18)
	_class_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	namebox.add_child(_class_name)
	_class_desc = UiTheme.label("", 32, Color(1, 1, 1, 0.85), false, 10)
	_class_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	namebox.add_child(_class_desc)
	var next := UiTheme.button(">", UiTheme.NAVY_LIGHT, 56, Vector2(110, 110))
	next.pressed.connect(func(): _change_class(1))
	row.add_child(next)
	var stats := UiTheme.panel(Color(0.04, 0.14, 0.24, 0.8), 28)
	left.add_child(stats)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 6)
	stats.add_child(grid)
	for key in [["hiz", "Hız"], ["guc", "Çekiş gücü"], ["can", "Dayanıklılık"], ["halat", "Halat menzili"]]:
		var l := UiTheme.label(key[1], 26)
		l.custom_minimum_size = Vector2(230, 0)
		grid.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(480, 22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bg := UiTheme.box(Color(1, 1, 1, 0.15), 13)
		bg.content_margin_top = 0
		bg.content_margin_bottom = 0
		var fill := UiTheme.box(UiTheme.YELLOW, 13)
		fill.content_margin_top = 0
		fill.content_margin_bottom = 0
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		grid.add_child(bar)
		_bars[key[0]] = bar

	# sağ panel
	var right := UiTheme.panel()
	right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_right = -m.right
	right.offset_left = -m.right - 700
	right.offset_top = m.top
	right.offset_bottom = -m.bottom
	add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	right.add_child(rv)
	rv.add_child(UiTheme.label("YETENEK", 38, UiTheme.YELLOW, true))
	var ab_grid := GridContainer.new()
	ab_grid.columns = 2
	ab_grid.add_theme_constant_override("h_separation", 12)
	ab_grid.add_theme_constant_override("v_separation", 12)
	rv.add_child(ab_grid)
	var ab_group := ButtonGroup.new()
	for a in ShipClasses.ABILITY_ORDER:
		var d: Dictionary = ShipClasses.ABILITIES[a]
		var b := _choice("%s\n%s" % [d.name, d.desc], ab_group, config["ability"] == a, 26)
		b.custom_minimum_size = Vector2(300, 104)
		b.toggled.connect(func(on: bool):
			if on:
				config["ability"] = a)
		ab_grid.add_child(b)
	rv.add_child(UiTheme.label("ZORLUK", 38, UiTheme.YELLOW, true))
	var diff := HBoxContainer.new()
	diff.add_theme_constant_override("separation", 12)
	rv.add_child(diff)
	var dg := ButtonGroup.new()
	for i in 3:
		var b := _choice(["KOLAY", "ORTA", "ZOR"][i], dg, config["difficulty"] == i, 34)
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var di := i
		b.toggled.connect(func(on: bool):
			if on:
				config["difficulty"] = di)
		diff.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(spacer)
	var play := UiTheme.button("OYNA", UiTheme.ORANGE, 76, Vector2(0, 160))
	play.pressed.connect(func(): start_requested.emit(config.duplicate()))
	rv.add_child(play)
	var lb := UiTheme.button("SIRALAMA", UiTheme.TEAL, 40, Vector2(0, 100))
	lb.pressed.connect(func(): leaderboard_requested.emit())
	rv.add_child(lb)
	# çevrimdışı oynanmış maçın skoru varsa arka planda gönder
	if not Online.pending.is_empty() and Online.player_name != "":
		Online.flush()
	_refresh_class()

func _choice(text: String, group: ButtonGroup, on: bool, fs: int) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	UiTheme.style_button(b, UiTheme.NAVY_LIGHT, fs)
	var sel := UiTheme.box(UiTheme.YELLOW, 28, 10, UiTheme.YELLOW.darkened(0.4))
	sel.content_margin_top = 19
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_color_override("font_pressed_color", UiTheme.NAVY)
	b.add_theme_color_override("font_hover_pressed_color", UiTheme.NAVY)
	return b

func _change_class(d: int) -> void:
	_class_i = wrapi(_class_i + d, 0, ShipClasses.ORDER.size())
	config["class"] = ShipClasses.ORDER[_class_i]
	_refresh_class()

func _refresh_class() -> void:
	var d: Dictionary = ShipClasses.DATA[config["class"]]
	_class_name.text = d.name.to_upper()
	_class_desc.text = d.desc
	_bars.hiz.value = d.vmax / 14.0 * 100.0
	_bars.guc.value = d.fmax / 14.0 * 100.0
	_bars.can.value = d.hp / 140.0 * 100.0
	_bars.halat.value = d.rope_range / 26.0 * 100.0
	if _ship_node != null:
		_ship_node.queue_free()
	_ship_node = ModelLib.fit(d.model, d.length * 1.05, d.width * 1.05)
	_holder.add_child(_ship_node)

func _build_preview() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	svc.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	Ocean.setup(2.0, 0.6, true)
	var env := WorldEnvironment.new()
	env.environment = GameScene.make_environment()
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	root.add_child(sun)
	var sea := GameScene.make_ocean(Vector2(160, 160), Vector2i(120, 120))
	_sea_mat = sea.mesh.material
	root.add_child(sea)
	_holder = Node3D.new()
	_holder.position = Vector3(-5.6, 0, -2.6)
	root.add_child(_holder)
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	cam.position = Vector3(0, 13, 19)
	cam.look_at(Vector3(0, 0.5, -1), Vector3.UP)

func _process(delta: float) -> void:
	_t += delta
	Ocean.time = _t
	if _holder != null:
		_holder.rotation.y += delta * 0.35
		_holder.position.y = Ocean.height(_holder.position.x, _holder.position.z)
		var tl := Ocean.tilt(_holder.position.x, _holder.position.z, 0.0, 7.0, 2.6)
		_holder.rotation.z = tl.x
		_holder.rotation.x = -tl.y
	if _sea_mat != null:
		_sea_mat.set_shader_parameter("uT", _t)
