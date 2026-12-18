class_name IconButton
extends Button
## Simgeli tıknaz düğme; isteğe bağlı alt yazı. Basınca içerik çöker (görsel basma durumu).

var icon_id := ""
var caption := ""
var icon_scale := 0.32
var icon_color := UiTheme.WHITE
var caption_size := 26

static func make(id: String, color: Color, size: Vector2, cap := "", cap_size := 26) -> IconButton:
	var b := IconButton.new()
	b.icon_id = id
	b.caption = cap
	b.caption_size = cap_size
	b.custom_minimum_size = size * 0.88
	UiTheme.style_button(b, color, 30)
	return b

func _ready() -> void:
	pressed.connect(Sfx.tap)

func _draw() -> void:
	var down := 7.0 if is_pressed() or (toggle_mode and button_pressed) else 0.0
	var sz := size
	var base := sz.y - 10.0
	var has_cap := caption != ""
	var ic := Vector2(sz.x * 0.5, (base * (0.42 if has_cap else 0.5)) + down)
	var r := minf(sz.x, base) * (icon_scale if not has_cap else icon_scale * 0.85)
	var col := icon_color if not disabled else Color(1, 1, 1, 0.4)
	Icons.draw(self, icon_id, ic, r, col)
	if has_cap:
		var cap := tr(caption)
		var f := UiTheme.bold()
		var fs := UiTheme.fs(caption_size)
		var w := f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while w > sz.x - 16 and fs > 14:
			fs -= 2
			w = f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2((sz.x - w) * 0.5, base * 0.86 + down)
		draw_string_outline(f, pos, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.3))
		draw_string(f, pos, cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
