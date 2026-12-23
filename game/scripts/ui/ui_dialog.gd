class_name UiDialog
extends Control
## Ortak tam ekran pencere: karartma, başlık, kapat düğmesi ve içerik kutusu.
## Alt sınıflar _build(content) yazar; refresh() içeriği baştan kurar.

signal closed

var title := ""
var panel_size := Vector2(1500, 0)
var content: VBoxContainer
var _panel: PanelContainer
var _body: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	_panel = UiTheme.panel()
	_panel.custom_minimum_size = panel_size
	cc.add_child(_panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 16)
	_panel.add_child(_body)
	var head := HBoxContainer.new()
	_body.add_child(head)
	var t := UiTheme.label(title, 56, UiTheme.YELLOW, true, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_head_extra(head)
	var x := IconButton.make("close", UiTheme.RED, Vector2(116, 116))
	x.pressed.connect(close)
	head.add_child(x)
	refresh()
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)

func refresh() -> void:
	if content != null:
		content.queue_free()
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	_body.add_child(content)
	_build(content)

func _build(_c: VBoxContainer) -> void:
	pass

## Başlık satırına ek (ör. para göstergesi)
func _head_extra(_h: HBoxContainer) -> void:
	pass

func close() -> void:
	Sfx.tap()
	closed.emit()
	queue_free()

# ------------------------------------------------------------------ küçük yapı taşları

static func coin_pill(amount: int, size := 34) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := IconSprite.new()
	ic.icon_id = "coin"
	ic.color = UiTheme.YELLOW
	ic.custom_minimum_size = Vector2(size + 6, size + 6)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var l := UiTheme.label(_fmt(amount), size, UiTheme.WHITE, true)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	return h

static func _fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

static func icon(id: String, col: Color, sz: float) -> IconSprite:
	var ic := IconSprite.new()
	ic.icon_id = id
	ic.color = col
	ic.custom_minimum_size = Vector2(sz, sz)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic

static func card(col := Color(1, 1, 1, 0.07), radius := 24) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiTheme.box(col, radius)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	return p

## Ödüllü teklif düğmesi: Reklamsız pakette video simgesi yok
static func offer_button(text: String, col: Color, min_size := Vector2(300, 108), fs := 30) -> Button:
	var b := UiTheme.button(("    " if not Profile.remove_ads else "") + TranslationServer.translate(text), col, fs, min_size)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if not Profile.remove_ads:
		var ic := icon("video", UiTheme.WHITE, 40)
		ic.position = Vector2(16, min_size.y * 0.5 - 20)
		ic.size = Vector2(40, 40)
		b.add_child(ic)
	return b
