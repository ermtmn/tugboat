class_name MenuScreen
extends Control
## Ana menü: gemi, yetenek ve zorluk seçimi.

signal start_requested(config: Dictionary)

var config := {"class": ShipClasses.STANDARD, "ability": ShipClasses.ABILITY_TURBO, "difficulty": 1}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.13, 0.22)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 60)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margin.add_child(v)

	var title := Label.new()
	title.text = "TUGBOAT ARENA"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(1.0, 0.75, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := Label.new()
	sub.text = "Deneme sürümü · Son ayakta kalan kazanır · 7 bota karşı"
	sub.add_theme_font_size_override("font_size", 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.7)
	v.add_child(sub)

	_section(v, "Gemi")
	var classes := []
	for c in ShipClasses.ORDER:
		var d: Dictionary = ShipClasses.DATA[c]
		classes.append([c, "%s\n%s\nHız %d · Can %d · Halat %d m" % [d.name, d.desc, d.vmax, d.hp, d.rope_range]])
	_choices(v, classes, "class", 150)
	_section(v, "Yetenek")
	var abil := []
	for a in ShipClasses.ABILITY_ORDER:
		var d: Dictionary = ShipClasses.ABILITIES[a]
		abil.append([a, "%s\n%s" % [d.name, d.desc]])
	_choices(v, abil, "ability", 110)
	_section(v, "Zorluk")
	_choices(v, [[0, "Kolay\npuan ×0,5"], [1, "Orta\npuan ×1"], [2, "Zor\npuan ×1,6"]], "difficulty", 100)

	var start := Button.new()
	start.text = "BAŞLA"
	start.custom_minimum_size = Vector2(0, 120)
	start.add_theme_font_size_override("font_size", 56)
	_style(start, Color(0.95, 0.55, 0.15))
	start.add_theme_color_override("font_color", Color(0.1, 0.06, 0.02))
	start.add_theme_color_override("font_hover_color", Color(0.1, 0.06, 0.02))
	start.pressed.connect(func(): start_requested.emit(config.duplicate()))
	v.add_child(start)
	var help := Label.new()
	help.text = "Dokunmatik: sol tarafta sürükle = yön · HALAT: at / bırak · SAR: basılı tut · Klavye: WASD/oklar, Boşluk, Shift, E"
	help.add_theme_font_size_override("font_size", 24)
	help.modulate = Color(1, 1, 1, 0.6)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(help)

func _section(parent: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	parent.add_child(l)

func _choices(parent: Control, items: Array, key: String, h: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var group := ButtonGroup.new()
	for it in items:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.text = it[1]
		b.custom_minimum_size = Vector2(0, h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 26)
		_style(b)
		b.button_pressed = config[key] == it[0]
		var value = it[0]
		b.toggled.connect(func(on: bool):
			if on:
				config[key] = value)
		row.add_child(b)

func _style(b: Button, base := Color(0.12, 0.22, 0.33)) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = base
	normal.set_corner_radius_all(12)
	var hover := normal.duplicate()
	hover.bg_color = base.lightened(0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.95, 0.6, 0.2)
	pressed.set_border_width_all(4)
	pressed.border_color = Color(1, 0.9, 0.6)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.06, 0.02))
	b.add_theme_color_override("font_hover_pressed_color", Color(0.1, 0.06, 0.02))
