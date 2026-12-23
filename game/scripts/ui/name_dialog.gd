class_name NameDialog
extends Control
## Sıralama adı seçme penceresi (ilk skor gönderiminde ve "Adımı değiştir"de).

signal done(saved: bool)

var _edit: LineEdit
var _err: Label
var _save_btn: Button
var _box: MarginContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# Pencere ekranın üstüne yaslanır; klavye açılınca da KAYDET görünür kalsın diye
	# KAYDET yazı kutusunun hemen yanında, VAZGEÇ sağ üst köşede (X).
	_box = MarginContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_box.offset_left = -560
	_box.offset_right = 560
	_box.offset_top = 40
	add_child(_box)
	var p := UiTheme.panel()
	_box.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiTheme.label("KAPTAN ADIN", 56, UiTheme.YELLOW, true, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var cancel := IconButton.make("close", UiTheme.NAVY_LIGHT, Vector2(112, 112))
	cancel.pressed.connect(func():
		DisplayServer.virtual_keyboard_hide()
		done.emit(false)
		queue_free())
	head.add_child(cancel)
	var info := UiTheme.label("Sıralamada herkes bu adı görecek. Gerçek adını ya da soyadını yazma.", 30, Color(1, 1, 1, 0.8))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_edit = LineEdit.new()
	_edit.max_length = 16
	_edit.placeholder_text = "3–16 karakter"
	_edit.text = Online.player_name
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.custom_minimum_size = Vector2(0, 104)
	_edit.add_theme_font_size_override("font_size", UiTheme.fs(54))
	_edit.add_theme_font_override("font", UiTheme.bold())
	var sb := UiTheme.box(Color(1, 1, 1, 0.95), 20)
	_edit.add_theme_stylebox_override("normal", sb)
	_edit.add_theme_stylebox_override("focus", sb)
	_edit.add_theme_color_override("font_color", UiTheme.NAVY)
	_edit.add_theme_color_override("font_placeholder_color", Color(0, 0, 0, 0.35))
	_edit.add_theme_color_override("caret_color", UiTheme.NAVY)
	_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_edit.keep_editing_on_text_submit = false
	_edit.text_submitted.connect(func(_t): _on_save())
	_edit.text_changed.connect(func(_t): _err.text = "")
	row.add_child(_edit)
	_save_btn = UiTheme.button("KAYDET", UiTheme.GREEN, 44, Vector2(300, 122))
	_save_btn.pressed.connect(_on_save)
	row.add_child(_save_btn)
	_err = UiTheme.label("", 30, UiTheme.RED, true)
	_err.custom_minimum_size = Vector2(0, 40)
	v.add_child(_err)
	_edit.call_deferred("grab_focus")

## Klavye yüksekliğine göre pencereyi klavyenin üstünde tut
func _process(_d: float) -> void:
	var kh := DisplayServer.virtual_keyboard_get_height()
	if kh <= 0 or _box == null:
		_box.offset_top = 40.0 if _box != null else 0.0
		return
	var scale := get_viewport_rect().size.y / float(DisplayServer.window_get_size().y)
	var free_h := get_viewport_rect().size.y - kh * scale
	_box.offset_top = clampf((free_h - _box.size.y) * 0.5, 8.0, 40.0)

func _on_save() -> void:
	if _save_btn.disabled:
		return
	var bad := NameFilter.check(_edit.text)
	if bad != "":
		_err.text = bad
		return
	_save_btn.disabled = true
	_save_btn.text = "…"
	DisplayServer.virtual_keyboard_hide()
	var err: String = await Online.claim_name(_edit.text)
	if not is_instance_valid(self):
		return
	if err == "":
		done.emit(true)
		queue_free()
	else:
		_err.text = err
		_save_btn.disabled = false
		_save_btn.text = "KAYDET"
