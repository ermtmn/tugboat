class_name SettingsDialog
extends Control
## Ayarlar: ses, titreşim, grafik kalitesi, gizlilik politikası.

const PRIVACY_URL := "https://azaleasan.com/tugboat/privacy/"

signal closed

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var p := UiTheme.panel()
	p.custom_minimum_size = Vector2(900, 0)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiTheme.label("AYARLAR", 64, UiTheme.YELLOW, true, 12)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := IconButton.make("close", UiTheme.RED, Vector2(112, 112))
	x.pressed.connect(_close)
	head.add_child(x)

	_toggle_row(v, "sound", "Ses efektleri", Profile.sound, func(on):
		Profile.sound = on
		Profile.save())
	_toggle_row(v, "music", "Müzik", Profile.music, func(on):
		Profile.music = on
		Profile.save())
	_toggle_row(v, "vibrate", "Titreşim", Profile.haptics, func(on):
		Profile.haptics = on
		Profile.save()
		Sfx.haptic(40))
	_toggle_row(v, "bell", "Ödül bildirimi", Profile.notify, func(on):
		Profile.notify = on
		Profile.save()
		if on:
			Notify.after_claim()
		else:
			Notify.schedule())
	var priv := UiTheme.button("GİZLİLİK POLİTİKASI", UiTheme.NAVY_LIGHT, 32, Vector2(0, 108))
	priv.pressed.connect(func(): OS.shell_open(PRIVACY_URL))
	v.add_child(priv)
	if Ads.privacy_options_required():   # AB: reklam izni tercihleri (Google UMP)
		var ap := UiTheme.button("REKLAM GİZLİLİK SEÇENEKLERİ", UiTheme.NAVY_LIGHT, 28, Vector2(0, 108))
		ap.pressed.connect(func(): Ads.show_privacy_options())
		v.add_child(ap)
	var del := UiTheme.button("VERİLERİMİ SİL", UiTheme.NAVY_LIGHT, 30, Vector2(0, 108))
	del.add_theme_color_override("font_color", Color(1, 0.55, 0.5))
	del.pressed.connect(_ask_delete)
	v.add_child(del)
	var sup := UiTheme.label("Destek ve bildirim: support@azaleasan.com", 26, Color(1, 1, 1, 0.6))
	sup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sup)
	var ver := UiTheme.label(tr("Tugboat Arena %s · © Azaleasan") % ProjectSettings.get_setting("application/config/version", "0.1"), 24, Color(1, 1, 1, 0.45))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ver)

func _toggle_row(v: VBoxContainer, icon: String, text: String, on: bool, cb: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var ic := IconButton.make(icon if on or icon in ["vibrate", "bell"] else icon + "_off", UiTheme.NAVY_LIGHT, Vector2(108, 108))
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.focus_mode = Control.FOCUS_NONE
	h.add_child(ic)
	var l := UiTheme.label(text, 40, UiTheme.WHITE, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	var b := UiTheme.button("AÇIK" if on else "KAPALI", UiTheme.GREEN if on else UiTheme.NAVY_LIGHT, 34, Vector2(220, 108))
	b.pressed.connect(func():
		var now: bool = b.text != "AÇIK"
		b.text = "AÇIK" if now else "KAPALI"
		UiTheme.style_button(b, UiTheme.GREEN if now else UiTheme.NAVY_LIGHT, 34)
		if not icon in ["vibrate", "bell"]:
			ic.icon_id = icon if now else icon + "_off"
			ic.queue_redraw()
		cb.call(now))
	h.add_child(b)

func _ask_delete() -> void:
	var d := Control.new()
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.add_child(cc)
	var pn := UiTheme.panel()
	pn.custom_minimum_size = Vector2(860, 0)
	cc.add_child(pn)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	pn.add_child(v)
	v.add_child(UiTheme.label("VERİLERİN SİLİNSİN Mİ?", 46, UiTheme.YELLOW, true))
	var info := UiTheme.label("Kaptan adın, sıralamadaki skorların, oyuncu hesabın, seviyen ve ilerlemen kalıcı olarak silinir. Bu işlem geri alınamaz.", 30, Color(1, 1, 1, 0.85))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var status := UiTheme.label("", 28, Color(1, 0.6, 0.55))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	var no := UiTheme.button("VAZGEÇ", UiTheme.NAVY_LIGHT, 36, Vector2(300, 112))
	no.pressed.connect(func(): d.queue_free())
	h.add_child(no)
	var yes := UiTheme.button("SİL", UiTheme.RED, 36, Vector2(300, 112))
	yes.pressed.connect(func():
		yes.disabled = true
		no.disabled = true
		status.text = tr("Siliniyor…")
		var ok: bool = await Online.delete_all()
		if ok:
			Profile.reset_progress()
			get_tree().reload_current_scene()
		else:
			status.text = tr("Silinemedi. İnternet bağlantını kontrol edip tekrar dene.")
			yes.disabled = false
			no.disabled = false)
	h.add_child(yes)
	add_child(d)

func _close() -> void:
	closed.emit()
	queue_free()
