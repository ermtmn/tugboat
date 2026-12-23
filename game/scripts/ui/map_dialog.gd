class_name MapDialog
extends UiDialog
## Liman seçimi: haftalık etkinlik + 6 liman (seviyeyle açılır). Her kartta haritanın küçük planı.

func _init() -> void:
	title = "HARİTA SEÇ"
	panel_size = Vector2(1640, 0)

func _build(c: VBoxContainer) -> void:
	var ev := Maps.current_event()
	var ev_open: bool = int(Profile.level().level) >= Maps.EVENT_LEVEL
	# etkinlik şeridi
	var eb := Button.new()
	eb.custom_minimum_size = Vector2(0, 144)
	var sel_ev: bool = Profile.event_mode and ev_open
	_style(eb, ev.color, sel_ev)
	c.add_child(eb)
	var eh := HBoxContainer.new()
	eh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	eh.offset_left = 24
	eh.offset_right = -24
	eh.add_theme_constant_override("separation", 20)
	eh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eb.add_child(eh)
	var ic := UiDialog.icon("crown", ev.color, 70)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eh.add_child(ic)
	var ev_v := VBoxContainer.new()
	ev_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ev_v.add_theme_constant_override("separation", -14)
	ev_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eh.add_child(ev_v)
	var left := Maps.event_seconds_left()
	ev_v.add_child(UiTheme.label(tr("HAFTALIK ETKİNLİK · %d gün %d sa kaldı") % [left / 86400, (left % 86400) / 3600], 24, ev.color, true))
	ev_v.add_child(UiTheme.label(Loc.up(tr(ev.name)), 44, UiTheme.WHITE, true))
	ev_v.add_child(UiTheme.label(tr(ev.desc) + " · " + tr("×1,5 para, kupa değişmez"), 24, Color(1, 1, 1, 0.75)))
	if not ev_open:
		eb.disabled = true
		var lk := UiTheme.label(tr("SEVİYE %d'de açılır") % Maps.EVENT_LEVEL, 30, UiTheme.YELLOW, true)
		lk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		eh.add_child(lk)
	eb.pressed.connect(func():
		Sfx.play("select", -6.0)
		Profile.event_mode = true
		Profile.save()
		close())
	# limanlar
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	c.add_child(grid)
	for id in Maps.ORDER:
		grid.add_child(_map_card(id))

func _style(b: Button, col: Color, sel: bool) -> void:
	var sb := UiTheme.box(Color(1, 1, 1, 0.07), 24)
	var ss := UiTheme.box(Color(col.r, col.g, col.b, 0.22), 24)
	for k in ["left", "right", "top", "bottom"]:
		ss.set("border_width_" + k, 5)
	ss.border_color = UiTheme.YELLOW
	var use := ss if sel else sb
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(k, use)
	b.focus_mode = Control.FOCUS_NONE

func _map_card(id: String) -> Control:
	var md := Maps.get_map(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(520, 312)
	_style(b, md.color, Profile.map == id and not Profile.event_mode)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 14
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(_preview(id))
	var nl := UiTheme.label(Loc.up(tr(md.name)), 34, UiTheme.WHITE, true)
	nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(nl)
	var dl := UiTheme.label(md.desc, 20, Color(1, 1, 1, 0.72))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	var lv := Maps.unlock_level(id)
	if Profile.level().level < lv:
		b.disabled = true
		var cover := ColorRect.new()
		cover.color = Color(0.02, 0.05, 0.1, 0.7)
		cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cover)
		var lv_box := VBoxContainer.new()
		lv_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lv_box.alignment = BoxContainer.ALIGNMENT_CENTER
		lv_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lv_box)
		var lk := UiDialog.icon("lock", UiTheme.WHITE, 56)
		lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lv_box.add_child(lk)
		var ll := UiTheme.label(tr("SEVİYE %d") % lv, 34, UiTheme.YELLOW, true)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv_box.add_child(ll)
	b.pressed.connect(func():
		Sfx.play("select", -6.0)
		Profile.map = id
		Profile.event_mode = false
		Profile.save()
		close())
	return b

## Haritanın küçük planı: oyundaki küçük haritayla aynı çizim
func _preview(id: String) -> Control:
	var w := SimWorld.new()
	w.map_def = Maps.get_map(id)
	w.hazard.r = float(w.map_def.get("hazard_r", SimWorld.HAZARD_RADIUS))
	w._build_default_arena()
	if float(w.map_def.hazard) > 1.5:
		w.hazard.state = "active"
		w.hazard.pos = Vector2(-20, 10)
	var mm := Minimap.new()
	mm.world = w
	mm.custom_minimum_size = Vector2(0, 128)
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w.map_def.get("night", false):
		mm.modulate = Color(0.45, 0.5, 0.8)
	if float(w.map_def.wind) > 0.0:
		var wi := UiDialog.icon("wind", Color("cfe8ff"), 46)
		wi.position = Vector2(10, 8)
		mm.add_child(wi)
	return mm
