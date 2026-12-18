class_name TouchControls
extends Control
## Mobil dokunmatik kontroller: solda yüzen joystick, sağda HALAT / SAR / yetenek düğmeleri.
## Çoklu dokunuş desteklidir; masaüstü testlerinde fare tek parmak gibi davranır.

signal rope_pressed
signal ability_pressed

var joy := Vector2.ZERO       ## -1..1
var reel_held := false
var rope_label := "HALAT"
var rope_ready := 1.0         ## 0..1 bekleme dolumu
var ability_ready := 1.0
var ability_name := ""
var enabled := true
var margins := {"left": 40.0, "right": 40.0, "top": 24.0, "bottom": 24.0}

const JOY_RADIUS := 150.0
const KNOB_RADIUS := 62.0
var _joy_touch := -1
var _joy_center := Vector2.ZERO
var _joy_knob := Vector2.ZERO
var _reel_touch := -1
var _flash := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _home() -> Vector2:
	return Vector2(float(margins.left) + 230.0, size.y - float(margins.bottom) - 230.0)

func _buttons() -> Dictionary:
	var r: float = size.x - margins.right
	var b: float = size.y - margins.bottom
	return {
		"rope": {"c": Vector2(r - 165, b - 175), "r": 112.0, "col": UiTheme.ORANGE},
		"reel": {"c": Vector2(r - 410, b - 105), "r": 82.0, "col": UiTheme.TEAL},
		"ability": {"c": Vector2(r - 140, b - 430), "r": 82.0, "col": UiTheme.PURPLE},
	}

func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			var hit := _hit_button(p)
			if hit == "rope":
				rope_pressed.emit()
				_flash["rope"] = 0.15
			elif hit == "ability":
				ability_pressed.emit()
				_flash["ability"] = 0.15
			elif hit == "reel":
				_reel_touch = event.index
				reel_held = true
			elif p.x < size.x * 0.5 and p.y > size.y * 0.2 and _joy_touch == -1:
				_joy_touch = event.index
				_joy_center = p
				_joy_knob = p
				joy = Vector2.ZERO
		else:
			if event.index == _joy_touch:
				_joy_touch = -1
				joy = Vector2.ZERO
			if event.index == _reel_touch:
				_reel_touch = -1
				reel_held = false
	elif event is InputEventScreenDrag:
		if event.index == _joy_touch:
			var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			var d := p - _joy_center
			if d.length() > JOY_RADIUS:
				d = d.normalized() * JOY_RADIUS
			_joy_knob = _joy_center + d
			joy = d / JOY_RADIUS

func release_all() -> void:
	_joy_touch = -1
	_reel_touch = -1
	joy = Vector2.ZERO
	reel_held = false

func _hit_button(p: Vector2) -> String:
	var bs := _buttons()
	for k in bs:
		if p.distance_to(bs[k].c) <= bs[k].r * 1.15:
			return k
	return ""

func _process(delta: float) -> void:
	for k in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
	queue_redraw()

func _draw() -> void:
	if not enabled:
		return
	# joystick
	var c := _joy_center if _joy_touch != -1 else _home()
	var k := _joy_knob if _joy_touch != -1 else _home()
	draw_circle(c, JOY_RADIUS, Color(0.02, 0.1, 0.2, 0.28))
	draw_arc(c, JOY_RADIUS, 0, TAU, 64, Color(1, 1, 1, 0.55), 6.0, true)
	for i in 4:
		var a := i * PI * 0.5
		var tip := c + Vector2.from_angle(a) * (JOY_RADIUS - 22)
		var l := Vector2.from_angle(a + 2.6) * 16
		var r := Vector2.from_angle(a - 2.6) * 16
		draw_colored_polygon(PackedVector2Array([tip, tip + l, tip + r]), Color(1, 1, 1, 0.45))
	draw_circle(k + Vector2(0, 8), KNOB_RADIUS, Color(0, 0, 0, 0.25))
	draw_circle(k, KNOB_RADIUS, Color(1, 1, 1, 0.92))
	draw_circle(k, KNOB_RADIUS * 0.62, Color(0.85, 0.9, 0.95, 1.0))
	# düğmeler
	var bs := _buttons()
	_button(bs.rope.c, bs.rope.r, rope_label, rope_ready, bs.rope.col, _flash.has("rope"))
	_button(bs.reel.c, bs.reel.r, "SAR", 1.0, bs.reel.col, reel_held)
	_button(bs.ability.c, bs.ability.r, ability_name.to_upper(), ability_ready, bs.ability.col, _flash.has("ability"))

func _button(c: Vector2, r: float, label: String, ready: float, col: Color, pressed: bool) -> void:
	var depth := 4.0 if pressed else 12.0
	var top := c + Vector2(0, 12.0 - depth)
	draw_circle(c + Vector2(0, 12), r, col.darkened(0.45))
	draw_circle(top, r, col if ready >= 1.0 else col.darkened(0.25))
	draw_circle(top + Vector2(0, -r * 0.18), r * 0.78, Color(1, 1, 1, 0.12))
	if ready < 1.0:
		var pts := PackedVector2Array([top])
		var start := -PI * 0.5 + TAU * ready
		var steps := 40
		for i in steps + 1:
			pts.append(top + Vector2.from_angle(lerpf(start, -PI * 0.5 + TAU, float(i) / steps)) * r)
		draw_colored_polygon(pts, Color(0, 0, 0, 0.45))
	draw_arc(top, r, 0, TAU, 64, Color(1, 1, 1, 0.9), 5.0, true)
	var fs := 40 if label.length() <= 5 else (32 if label.length() <= 8 else 24)
	if r < 90:
		fs = int(fs * 0.85)
	_text(top, label, fs, Color.WHITE)

func _text(c: Vector2, s: String, fs: int, col: Color) -> void:
	var f := UiTheme.bold()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := c + Vector2(-w * 0.5, fs * 0.32)
	draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.35))
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
