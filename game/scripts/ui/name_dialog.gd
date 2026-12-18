class_name NameDialog
extends Control
## Sıralama adı seçme penceresi (ilk skor gönderiminde ve "Adımı değiştir"de).

signal done(saved: bool)

var _edit: LineEdit
var _err: Label
var _save_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# klavye açılınca pencere görünür kalsın diye üst yarıya yakın dursun
	cc.offset_bottom = -260
	add_child(cc)
	var p := UiTheme.panel()
	p.custom_minimum_size = Vector2(980, 0)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiTheme.label("SIRALAMA ADIN", 60, UiTheme.YELLOW, true, 12))
	var info := UiTheme.label("Listede herkes bu adı görecek. Gerçek adını ya da soyadını yazma.", 30, Color(1, 1, 1, 0.8))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	_edit = LineEdit.new()
	_edit.max_length = 16
	_edit.placeholder_text = "3–16 karakter"
	_edit.text = Online.player_name
	_edit.custom_minimum_size = Vector2(0, 110)
	_edit.add_theme_font_size_override("font_size", 52)
	_edit.add_theme_font_override("font", UiTheme.bold())
	var sb := UiTheme.box(Color(1, 1, 1, 0.95), 20)
	_edit.add_theme_stylebox_override("normal", sb)
	_edit.add_theme_stylebox_override("focus", sb)
	_edit.add_theme_color_override("font_color", UiTheme.NAVY)
	_edit.add_theme_color_override("font_placeholder_color", Color(0, 0, 0, 0.35))
	_edit.add_theme_color_override("caret_color", UiTheme.NAVY)
	_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_edit.text_submitted.connect(func(_t): _on_save())
	_edit.text_changed.connect(func(_t): _err.text = "")
	v.add_child(_edit)
	_err = UiTheme.label("", 30, UiTheme.RED, true)
	_err.custom_minimum_size = Vector2(0, 44)
	v.add_child(_err)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	var cancel := UiTheme.button("VAZGEÇ", UiTheme.NAVY_LIGHT, 40, Vector2(300, 110))
	cancel.pressed.connect(func():
		done.emit(false)
		queue_free())
	h.add_child(cancel)
	_save_btn = UiTheme.button("KAYDET", UiTheme.GREEN, 44, Vector2(360, 110))
	_save_btn.pressed.connect(_on_save)
	h.add_child(_save_btn)
	_edit.call_deferred("grab_focus")

func _on_save() -> void:
	if _save_btn.disabled:
		return
	var bad := NameFilter.check(_edit.text)
	if bad != "":
		_err.text = bad
		return
	_save_btn.disabled = true
	_save_btn.text = "…"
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
