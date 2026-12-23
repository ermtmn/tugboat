class_name UiTheme
## Mobil oyun arayüz stili: kalın yuvarlak yazı (Baloo 2), tıknaz renkli düğmeler.

const ORANGE := Color("ff8a1f")
const TEAL := Color("1fb5c4")
const YELLOW := Color("ffd23f")
const NAVY := Color("0f2a44")
const NAVY_LIGHT := Color("1d4568")
const RED := Color("ff4d4d")
const GREEN := Color("4cd964")
const PURPLE := Color("8c5cff")
const WHITE := Color("fffaf0")

static var _font: FontVariation
static var _bold: FontVariation
static var _theme: Theme

static func font() -> Font:
	if _font == null:
		var base: FontFile = load("res://assets/fonts/Baloo2.ttf")
		_font = FontVariation.new()
		_font.base_font = base
		_font.variation_opentype = {"wght": 600}
		_bold = FontVariation.new()
		_bold.base_font = base
		_bold.variation_opentype = {"wght": 800}
	return _font

static func bold() -> Font:
	font()
	return _bold

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 32
	t.set_color("font_color", "Label", WHITE)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.45))
	t.set_constant("outline_size", "Label", 0)
	_theme = t
	return t

static func box(color: Color, radius := 24, shadow := 0, shadow_color := Color(0, 0, 0, 0.25)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.border_width_bottom = shadow
		sb.border_color = shadow_color
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.anti_aliasing = true
	return sb

## Tıknaz mobil düğme: alt kenarda koyu "kalınlık", basınca çöker.
static func style_button(b: Button, color: Color, font_size := 40, text_color := WHITE) -> void:
	# sade "premium" görünüm: ince kalınlık + yumuşak gölge
	var normal := box(color, 22, 5, color.darkened(0.3))
	var hover := box(color.lightened(0.06), 22, 5, color.darkened(0.3))
	var pressed := box(color.darkened(0.06), 22, 1, color.darkened(0.3))
	pressed.content_margin_top = 16
	var disabled := box(color.darkened(0.5), 22, 3, Color(0, 0, 0, 0.3))
	for sb in [normal, hover]:
		_soft_shadow(sb)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", fs(font_size))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, text_color)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.25))
	b.add_theme_constant_override("outline_size", 6 if text_color == WHITE else 0)

static func button(text: String, color: Color, font_size := 40, min_size := Vector2(0, 110), text_color := WHITE) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size * Vector2(0.9, 0.85)
	style_button(b, color, font_size, text_color)
	b.pressed.connect(Sfx.tap)
	return b

## Seçilebilir düğme (grup içinde biri sarı)
static func toggle(text: String, group: ButtonGroup, on: bool, fs: int) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	style_button(b, NAVY_LIGHT, fs)
	var sel := box(YELLOW, 28, 10, YELLOW.darkened(0.4))
	sel.content_margin_top = 19
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_color_override("font_pressed_color", NAVY)
	b.add_theme_color_override("font_hover_pressed_color", NAVY)
	b.pressed.connect(func(): Sfx.play("select", -6.0))
	return b

## Mobilde şık görünüm için yazılar tasarım boyutunun %80'i (en az 28 px ≈ 10 pt; 22 iPhone'da 8 pt kalıyordu, ADR-0041)
const TEXT_SCALE := 0.8

static func fs(size: int) -> int:
	return maxi(28, int(round(size * TEXT_SCALE)))

static func label(text: String, size := 32, color := WHITE, is_bold := false, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	if is_bold:
		l.add_theme_font_override("font", bold())
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	return l

static func _soft_shadow(sb: StyleBoxFlat) -> void:
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)

## Yarı saydam "cam" yüzey: ince açık kenar, yumuşak gölge (lobi için)
static func glass(radius := 26, alpha := 0.62) -> StyleBoxFlat:
	var sb := box(Color(0.03, 0.09, 0.16, alpha), radius)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(1, 1, 1, 0.1)
	_soft_shadow(sb)
	return sb

## Cam düğme (ikincil işlevler)
static func style_glass_button(b: Button, font_size := 32) -> void:
	var n := glass(24, 0.6)
	var h := glass(24, 0.72)
	var p := glass(24, 0.8)
	p.content_margin_top = 16
	for k in [["normal", n], ["hover", h], ["pressed", p], ["hover_pressed", p], ["disabled", n]]:
		b.add_theme_stylebox_override(k[0], k[1])
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", bold())
	b.add_theme_font_size_override("font_size", fs(font_size))

static func panel(color := Color(0.06, 0.16, 0.27, 0.94), radius := 30) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(color, radius, 4, Color(0, 0, 0, 0.3))
	_soft_shadow(sb)
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 24
	sb.content_margin_bottom = 28
	p.add_theme_stylebox_override("panel", sb)
	return p

## Telefon çentiği/yuvarlak köşeler için güvenli alan payı (viewport birimlerinde)
static func safe_margins(vp: Viewport) -> Dictionary:
	var m := {"left": 40.0, "right": 40.0, "top": 24.0, "bottom": 24.0}
	if not OS.has_feature("mobile"):
		return m
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or safe.size.x <= 0:
		return m
	var vs := vp.get_visible_rect().size
	var kx := vs.x / float(screen.x)
	var ky := vs.y / float(screen.y)
	m.left = maxf(m.left, safe.position.x * kx + 16.0)
	m.top = maxf(m.top, safe.position.y * ky + 8.0)
	m.right = maxf(m.right, (screen.x - safe.end.x) * kx + 16.0)
	m.bottom = maxf(m.bottom, (screen.y - safe.end.y) * ky + 8.0)
	return m

## Yuvarlak köşeli ilerleme çubuğu
static func bar(color: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := int(size.y * 0.5)
	var bg := box(Color(0, 0, 0, 0.35), r)
	var fill := box(color, r)
	for sb in [bg, fill]:
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		sb.content_margin_left = 0
		sb.content_margin_right = 0
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b
