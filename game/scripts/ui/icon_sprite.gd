class_name IconSprite
extends Control
## Düğme olmayan simge (etiket yanında).

var icon_id := ""
var color := UiTheme.WHITE

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	Icons.draw(self, icon_id, size * 0.5, minf(size.x, size.y) * 0.42, color)
