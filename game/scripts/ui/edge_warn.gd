class_name EdgeWarn
extends Control
## Ekran kenarı uyarısı (ADR-0042): kayalığa hızla yaklaşırken tehlikenin geldiği kenar kızarır.

var dir := Vector2.ZERO      ## tehlikenin ekrandaki yönü
var strength := 0.0          ## 0..1
var col := Color(1.0, 0.16, 0.1)
var _shown := 0.0
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_t += delta
	var was := _shown
	_shown = move_toward(_shown, strength, delta * (6.0 if strength > _shown else 2.5))
	if _shown > 0.0 or was > 0.0:
		queue_redraw()

func _draw() -> void:
	if _shown <= 0.01:
		return
	var s := size
	var d := s.y * 0.2
	var a := _shown * (0.72 + 0.14 * sin(_t * 14.0))
	for e in [[Vector2.LEFT, Vector2.ZERO, Vector2(0, s.y), Vector2(d, 0)], [Vector2.RIGHT, Vector2(s.x, 0), s, Vector2(-d, 0)],
			[Vector2.UP, Vector2.ZERO, Vector2(s.x, 0), Vector2(0, d)], [Vector2.DOWN, Vector2(0, s.y), s, Vector2(0, -d)]]:
		var w: float = clampf(dir.dot(e[0]) * 1.3, 0.0, 1.0) * a
		if w <= 0.01:
			continue
		var o := Color(col, w)
		var z := Color(col, 0.0)
		draw_polygon(PackedVector2Array([e[1], e[2], e[2] + e[3], e[1] + e[3]]), PackedColorArray([o, o, z, z]))
