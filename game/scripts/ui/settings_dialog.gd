class_name SettingsDialog
extends Control
## Ayarlar: ses, titreşim, grafik kalitesi, gizlilik politikası.

const PRIVACY_URL := "https://azaleasan.com/"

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
	var x := IconButton.make("close", UiTheme.RED, Vector2(100, 100))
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
	# grafik
	var gr := HBoxContainer.new()
	gr.add_theme_constant_override("separation", 16)
	v.add_child(gr)
	var gl := UiTheme.label("Grafik", 40, UiTheme.WHITE, true)
	gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gr.add_child(gl)
	var g := ButtonGroup.new()
	for q in [["low", "DÜŞÜK"], ["high", "YÜKSEK"]]:
		var b := UiTheme.toggle(q[1], g, Profile.quality == q[0], 32)
		b.custom_minimum_size = Vector2(210, 96)
		var qq: String = q[0]
		b.toggled.connect(func(on):
			if on:
				Profile.quality = qq
				Profile.save())
		gr.add_child(b)
	var note := UiTheme.label("Düşük: gölgeler kapalı, daha az pil kullanır.", 26, Color(1, 1, 1, 0.6))
	v.add_child(note)
	# dil
	var lr := HBoxContainer.new()
	lr.add_theme_constant_override("separation", 16)
	v.add_child(lr)
	var ll := UiTheme.label("Dil", 40, UiTheme.WHITE, true)
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lr.add_child(ll)
	var lg := ButtonGroup.new()
	var cur := TranslationServer.get_locale().substr(0, 2)
	for q in [["tr", "TÜRKÇE"], ["en", "ENGLISH"]]:
		var b := UiTheme.toggle(q[1], lg, cur == q[0], 30)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size = Vector2(210, 96)
		var code: String = q[0]
		b.toggled.connect(func(on):
			if on:
				Profile.lang = code
				Loc.apply(code)
				Profile.save())
		lr.add_child(b)
	var priv := UiTheme.button("GİZLİLİK POLİTİKASI", UiTheme.NAVY_LIGHT, 32, Vector2(0, 96))
	priv.pressed.connect(func(): OS.shell_open(PRIVACY_URL))
	v.add_child(priv)
	var ver := UiTheme.label(tr("Tugboat Arena %s · © Azaleasan") % ProjectSettings.get_setting("application/config/version", "0.1"), 24, Color(1, 1, 1, 0.45))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ver)

func _toggle_row(v: VBoxContainer, icon: String, text: String, on: bool, cb: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var ic := IconButton.make(icon if on or icon == "vibrate" else icon + "_off", UiTheme.NAVY_LIGHT, Vector2(96, 96))
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.focus_mode = Control.FOCUS_NONE
	h.add_child(ic)
	var l := UiTheme.label(text, 40, UiTheme.WHITE, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	var b := UiTheme.button("AÇIK" if on else "KAPALI", UiTheme.GREEN if on else UiTheme.NAVY_LIGHT, 34, Vector2(220, 96))
	b.pressed.connect(func():
		var now: bool = b.text != "AÇIK"
		b.text = "AÇIK" if now else "KAPALI"
		UiTheme.style_button(b, UiTheme.GREEN if now else UiTheme.NAVY_LIGHT, 34)
		if icon != "vibrate":
			ic.icon_id = icon if now else icon + "_off"
			ic.queue_redraw()
		cb.call(now))
	h.add_child(b)

func _close() -> void:
	closed.emit()
	queue_free()
