class_name TouchControls
extends Control
## Dokunmatik kontroller: solda yüzen joystick, sağda HALAT / SAR / YETENEK.
## Çoklu dokunuşu destekler. Masaüstünde fare, dokunma olarak gelir (emulate_touch_from_mouse).

signal rope_pressed
signal ability_pressed

var joy := Vector2.ZERO       ## -1..1
var reel_held := false
var rope_label := "HALAT"
var rope_ready := 1.0         ## 0..1 bekleme dolumu
var ability_ready := 1.0
var ability_name := ""
var enabled := true

const JOY_RADIUS := 130.0
var _joy_touch := -1
var _joy_center := Vector2.ZERO
var _joy_knob := Vector2.ZERO
var _reel_touch := -1
var _font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font

func _buttons() -> Dictionary:
	var s := size
	return {
		"rope": {"c": Vector2(s.x - 170, s.y - 170), "r": 95.0},
		"reel": {"c": Vector2(s.x - 390, s.y - 120), "r": 72.0},
		"ability": {"c": Vector2(s.x - 160, s.y - 400), "r": 72.0},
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
			elif hit == "ability":
				ability_pressed.emit()
			elif hit == "reel":
				_reel_touch = event.index
				reel_held = true
			elif p.x < size.x * 0.45 and _joy_touch == -1:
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
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _joy_touch:
			var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			var d := p - _joy_center
			if d.length() > JOY_RADIUS:
				d = d.normalized() * JOY_RADIUS
			_joy_knob = _joy_center + d
			joy = d / JOY_RADIUS
			queue_redraw()

func _hit_button(p: Vector2) -> String:
	var bs := _buttons()
	for k in bs:
		if p.distance_to(bs[k].c) <= bs[k].r * 1.1:
			return k
	return ""

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not enabled:
		return
	if _joy_touch != -1:
		draw_circle(_joy_center, JOY_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(_joy_center, JOY_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(_joy_knob, 52, Color(1, 1, 1, 0.45))
	else:
		var hint := Vector2(230, size.y - 230)
		draw_arc(hint, JOY_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.12), 3.0)
		_text(hint, "YÖN", 28, Color(1, 1, 1, 0.3))
	var bs := _buttons()
	_button(bs.rope.c, bs.rope.r, rope_label, rope_ready, Color(0.95, 0.6, 0.2))
	_button(bs.reel.c, bs.reel.r, "SAR", 1.0, Color(0.3, 0.7, 0.95), reel_held)
	_button(bs.ability.c, bs.ability.r, ability_name.to_upper(), ability_ready, Color(0.6, 0.4, 0.95))

func _button(c: Vector2, r: float, label: String, ready: float, col: Color, pressed := false) -> void:
	var base := col if ready >= 1.0 else col.darkened(0.6)
	draw_circle(c, r, Color(base, 0.55 if not pressed else 0.85))
	if ready < 1.0:
		draw_arc(c, r - 6, -PI * 0.5, -PI * 0.5 + TAU * ready, 48, Color(1, 1, 1, 0.8), 8.0)
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.6), 3.0)
	_text(c, label, 30 if label.length() < 7 else 24, Color.WHITE)

func _text(c: Vector2, s: String, fs: int, col: Color) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string_outline(_font, c + Vector2(-w * 0.5, fs * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.6))
	draw_string(_font, c + Vector2(-w * 0.5, fs * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
