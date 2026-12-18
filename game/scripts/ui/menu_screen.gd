class_name MenuScreen
extends Control
## Lobi (Brawl Stars / Clash Royale tarzı): ortada limanda yüzen seçili römorkör,
## sol üstte profil ve seviye, sağ üstte sıralama ve ayarlar, sol altta römorkör seçimi,
## sağ altta zorluk ve büyük OYNA düğmesi. Tekne/yetenek seçimi aynı 3D sahnenin önünde açılır.

signal start_requested(config: Dictionary)
signal leaderboard_requested

var _holder: Node3D
var _ship_node: Node3D
var _sea_mat: ShaderMaterial
var _cam: Camera3D
var _sun: DirectionalLight3D
var _t := 0.0
var _lobby: Control
var _picker: Control
var _boat_btn: Button
var _boat_lbl: Label
var _ab_lbl: Label
var _ab_icon: Control
var _profile_name: Label
var _level_lbl: Label
var _xp_bar: ProgressBar
var _xp_lbl: Label
var _best_lbl: Label
var _bars := {}
var _cls_desc: Label
var _ab_desc: Label
var _cam_zoom := 0.0

const BOAT_POS := Vector3(6.0, 0.0, -5.0)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.theme()
	_build_scene()
	var m := UiTheme.safe_margins(get_viewport())
	_lobby = Control.new()
	_lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lobby.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lobby)
	_build_top(m)
	_build_bottom(m)
	_build_picker(m)
	_refresh()
	Online.name_changed.connect(_refresh)
	Sfx.music("menu")
	if not Online.pending.is_empty() and Online.player_name != "":
		Online.flush()
	if "--picker" in OS.get_cmdline_user_args():   # geliştirme: ekran görüntüsü için
		_show_picker(true)
	if "--settings" in OS.get_cmdline_user_args():
		add_child(SettingsDialog.new())

# ------------------------------------------------------------------ 3D sahne

func _build_scene() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	svc.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	Ocean.setup(2.0, 0.6, true)
	var env := WorldEnvironment.new()
	env.environment = GameScene.make_environment()
	root.add_child(env)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-40, 140, 0)
	_sun.light_energy = 1.3
	_sun.shadow_enabled = Profile.quality == "high"
	root.add_child(_sun)
	var sea := GameScene.make_ocean(Vector2(220, 160), Vector2i(110, 80) if Profile.quality == "high" else Vector2i(60, 44))
	sea.position = Vector3(0, 0, 10)
	_sea_mat = sea.mesh.material
	root.add_child(sea)
	var harbor: Node3D = load("res://assets/harbor/harbor.glb").instantiate()
	harbor.position = Vector3(0, 0, SimWorld.HARBOR_Z_OFFSET)
	CCMaterials.apply(harbor)
	root.add_child(harbor)
	_holder = Node3D.new()
	_holder.position = BOAT_POS
	root.add_child(_holder)
	_cam = Camera3D.new()
	_cam.fov = 38
	_cam.far = 800
	root.add_child(_cam)
	_place_camera()

func _place_camera() -> void:
	var z := _cam_zoom
	var target := BOAT_POS + Vector3(0, 1.2, 0)
	var off := Vector3(9.0, 6.5, 17.0).lerp(Vector3(7.0, 5.0, 14.0), z)
	var sway := Vector3(sin(_t * 0.15) * 1.2, 0, cos(_t * 0.12) * 0.6)
	_cam.position = target + off + sway
	_cam.look_at(target + Vector3(0.0, 0.6 - z * 0.4, 0), Vector3.UP)

func _set_boat() -> void:
	var d: Dictionary = ShipClasses.DATA[Profile.cls]
	if _ship_node != null:
		_ship_node.queue_free()
	# lobide teknenin gerçek boyu (sınıfa göre) — 2,2 kat büyütülmüş oyun ölçüsü
	_ship_node = ModelLib.fit(d.model, d.length * 1.8, d.width * 1.8)
	ModelLib.dress(_ship_node, Profile.flag())
	_ship_node.rotation.y = 2.3
	_holder.add_child(_ship_node)

func _process(delta: float) -> void:
	_t += delta
	Ocean.time = _t
	var want := 1.0 if _picker.visible else 0.0
	_cam_zoom = move_toward(_cam_zoom, want, delta * 2.0)
	_place_camera()
	if _holder != null:
		if _picker.visible:
			_holder.rotation.y += delta * 0.4
		_holder.position.y = Ocean.height(_holder.position.x, _holder.position.z) * 0.8
		var tl := Ocean.tilt(_holder.position.x, _holder.position.z, _holder.rotation.y, 14.0, 5.0)
		_holder.rotation.z = tl.x * 0.7
		_holder.rotation.x = -tl.y * 0.7
	if _sea_mat != null:
		_sea_mat.set_shader_parameter("uT", _t)

# ------------------------------------------------------------------ lobi arayüzü

func _build_top(m: Dictionary) -> void:
	# profil: seviye rozeti + ad + XP çubuğu (dokununca ad değiştir)
	var prof := Button.new()
	UiTheme.style_button(prof, Color(0.06, 0.16, 0.27, 0.92), 30)
	prof.position = Vector2(m.left, m.top)
	prof.custom_minimum_size = Vector2(540, 128)
	prof.pressed.connect(func():
		Sfx.tap()
		add_child(NameDialog.new()))
	_lobby.add_child(prof)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 18)
	h.position = Vector2(20, 16)
	prof.add_child(h)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.TEAL, 50, 6, UiTheme.TEAL.darkened(0.4)))
	badge.custom_minimum_size = Vector2(84, 84)
	h.add_child(badge)
	_level_lbl = UiTheme.label("1", 50, UiTheme.WHITE, true, 10)
	_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(_level_lbl)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	_profile_name = UiTheme.label("", 42, UiTheme.WHITE, true, 8)
	_profile_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_profile_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_profile_name)
	_xp_bar = UiTheme.bar(UiTheme.YELLOW, Vector2(360, 22))
	v.add_child(_xp_bar)
	_xp_lbl = UiTheme.label("", 22, Color(1, 1, 1, 0.75))
	v.add_child(_xp_lbl)

	_best_lbl = UiTheme.label("", 28, UiTheme.YELLOW, true, 8)
	_best_lbl.position = Vector2(m.left + 14, m.top + 140)
	_lobby.add_child(_best_lbl)

	# başlık (ortada üst)
	var title := VBoxContainer.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = m.top - 6
	title.offset_left = -330
	title.offset_right = 330
	title.add_theme_constant_override("separation", -34)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lobby.add_child(title)
	var t1 := UiTheme.label("TUGBOAT", 92, UiTheme.YELLOW, true, 22)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_child(t1)
	var t2 := UiTheme.label("ARENA", 64, UiTheme.WHITE, true, 18)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_child(t2)

	# sağ üst: sıralama + ayarlar
	var tr := HBoxContainer.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_right = -m.right
	tr.offset_top = m.top
	tr.offset_left = -m.right - 340
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 16)
	_lobby.add_child(tr)
	var lb := IconButton.make("trophy", UiTheme.TEAL, Vector2(190, 130), "SIRALAMA", 24)
	lb.pressed.connect(func(): leaderboard_requested.emit())
	tr.add_child(lb)
	var st := IconButton.make("gear", UiTheme.NAVY_LIGHT, Vector2(130, 130))
	st.pressed.connect(func():
		var d := SettingsDialog.new()
		d.closed.connect(_on_settings_closed)
		add_child(d))
	tr.add_child(st)

func _on_settings_closed() -> void:
	_sun.shadow_enabled = Profile.quality == "high"

func _build_bottom(m: Dictionary) -> void:
	# sol alt: römorkör seçimi
	_boat_btn = Button.new()
	UiTheme.style_button(_boat_btn, Color(0.06, 0.16, 0.27, 0.92), 30)
	_boat_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_boat_btn.offset_left = m.left
	_boat_btn.offset_bottom = -m.bottom
	_boat_btn.offset_top = -m.bottom - 180
	_boat_btn.offset_right = m.left + 470
	_boat_btn.pressed.connect(func():
		Sfx.tap()
		_show_picker(true))
	_lobby.add_child(_boat_btn)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_theme_constant_override("separation", -6)
	bv.position = Vector2(30, 14)
	_boat_btn.add_child(bv)
	bv.add_child(UiTheme.label("RÖMORKÖRÜN", 28, UiTheme.YELLOW, true))
	_boat_lbl = UiTheme.label("", 66, UiTheme.WHITE, true, 14)
	bv.add_child(_boat_lbl)
	var ah := HBoxContainer.new()
	ah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ah.add_theme_constant_override("separation", 10)
	bv.add_child(ah)
	_ab_icon = IconSprite.new()
	_ab_icon.custom_minimum_size = Vector2(48, 48)
	ah.add_child(_ab_icon)
	_ab_lbl = UiTheme.label("", 32, Color(1, 1, 1, 0.9), true)
	ah.add_child(_ab_lbl)
	var chg := UiTheme.label("DEĞİŞTİR  >", 26, UiTheme.TEAL.lightened(0.3), true)
	chg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	chg.offset_left = -220
	chg.offset_top = -56
	chg.offset_right = -22
	chg.offset_bottom = -20
	chg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boat_btn.add_child(chg)

	# sağ alt: zorluk + OYNA
	var rv := VBoxContainer.new()
	rv.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	rv.offset_right = -m.right
	rv.offset_bottom = -m.bottom
	rv.offset_left = -m.right - 500
	rv.offset_top = -m.bottom - 290
	rv.alignment = BoxContainer.ALIGNMENT_END
	rv.add_theme_constant_override("separation", 14)
	_lobby.add_child(rv)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 10)
	rv.add_child(dh)
	var dg := ButtonGroup.new()
	for i in 3:
		var b := UiTheme.toggle(["KOLAY", "ORTA", "ZOR"][i], dg, Profile.difficulty == i, 32)
		b.custom_minimum_size = Vector2(0, 80)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var di := i
		b.toggled.connect(func(on: bool):
			if on:
				Profile.difficulty = di
				Profile.save())
		dh.add_child(b)
	var play := Button.new()
	play.text = "OYNA"
	play.custom_minimum_size = Vector2(0, 170)
	UiTheme.style_button(play, UiTheme.YELLOW, 100, UiTheme.NAVY)
	play.pressed.connect(func():
		Sfx.play("play")
		Sfx.haptic(30, 0.8)
		start_requested.emit(Profile.config()))
	rv.add_child(play)
	# OYNA hafifçe nefes alır (dikkat çeker)
	play.pivot_offset = Vector2(250, 85)
	var tw := play.create_tween().set_loops()
	tw.tween_property(play, "scale", Vector2(1.03, 1.03), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

# ------------------------------------------------------------------ römorkör seçimi

func _build_picker(m: Dictionary) -> void:
	_picker = Control.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picker.visible = false
	add_child(_picker)
	# sol: sınıflar
	var lp := UiTheme.panel(Color(0.06, 0.16, 0.27, 0.9), 32)
	lp.position = Vector2(m.left, m.top)
	lp.custom_minimum_size = Vector2(500, 0)
	_picker.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	lp.add_child(lv)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	lv.add_child(hb)
	var back := IconButton.make("back", UiTheme.NAVY_LIGHT, Vector2(96, 96))
	back.pressed.connect(func(): _show_picker(false))
	hb.add_child(back)
	hb.add_child(UiTheme.label("RÖMORKÖRLER", 46, UiTheme.YELLOW, true, 10))
	var g := ButtonGroup.new()
	var colors := {ShipClasses.LIGHT: Color("c8102e"), ShipClasses.STANDARD: Color("1d3557"), ShipClasses.HEAVY: Color("23282d"), ShipClasses.SUPPORT: Color("e2571e")}
	for id in ShipClasses.ORDER:
		var d: Dictionary = ShipClasses.DATA[id]
		var b := UiTheme.toggle(Loc.up(tr(d.name)), g, Profile.cls == id, 40)
		b.custom_minimum_size = Vector2(0, 112)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sw := ColorRect.new()
		sw.color = colors[id]
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.custom_minimum_size = Vector2(16, 64)
		sw.position = Vector2(-6, 18)
		b.add_child(sw)
		var cid: String = id
		b.toggled.connect(func(on: bool):
			if on:
				Profile.cls = cid
				Profile.save()
				_refresh())
		lv.add_child(b)
	_cls_desc = UiTheme.label("", 30, Color(1, 1, 1, 0.85))
	_cls_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cls_desc.custom_minimum_size = Vector2(420, 0)
	lv.add_child(_cls_desc)

	# sağ: özellikler + yetenek
	var rp := UiTheme.panel(Color(0.06, 0.16, 0.27, 0.9), 32)
	rp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rp.offset_right = -m.right
	rp.offset_left = -m.right - 640
	rp.offset_top = m.top
	_picker.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rp.add_child(rv)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(grid)
	for key in [["hiz", "Hız"], ["guc", "Çekiş gücü"], ["can", "Dayanıklılık"], ["halat", "Halat menzili"]]:
		var l := UiTheme.label(key[1], 28)
		l.custom_minimum_size = Vector2(210, 0)
		grid.add_child(l)
		var bar := UiTheme.bar(UiTheme.YELLOW, Vector2(330, 24))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		_bars[key[0]] = bar
	rv.add_child(UiTheme.label("YETENEK", 36, UiTheme.YELLOW, true))
	var ag := GridContainer.new()
	ag.columns = 5
	ag.add_theme_constant_override("h_separation", 10)
	rv.add_child(ag)
	var abg := ButtonGroup.new()
	for a in ShipClasses.ABILITY_ORDER:
		var b := IconButton.make(a, UiTheme.NAVY_LIGHT, Vector2(108, 108))
		b.toggle_mode = true
		b.button_group = abg
		b.button_pressed = Profile.ability == a
		var sel := UiTheme.box(UiTheme.PURPLE, 28, 10, UiTheme.PURPLE.darkened(0.4))
		sel.content_margin_top = 19
		b.add_theme_stylebox_override("pressed", sel)
		b.add_theme_stylebox_override("hover_pressed", sel)
		var aid: String = a
		b.toggled.connect(func(on: bool):
			if on:
				Profile.ability = aid
				Profile.save()
				_refresh())
		ag.add_child(b)
	_ab_desc = UiTheme.label("", 30, UiTheme.WHITE, true)
	_ab_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ab_desc.custom_minimum_size = Vector2(560, 90)
	rv.add_child(_ab_desc)
	# sağ alt: TAMAM
	var ok := UiTheme.button("TAMAM", UiTheme.GREEN, 56, Vector2(420, 150))
	ok.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ok.offset_right = -m.right
	ok.offset_bottom = -m.bottom
	ok.offset_left = -m.right - 420
	ok.offset_top = -m.bottom - 150
	ok.pressed.connect(func(): _show_picker(false))
	_picker.add_child(ok)

func _show_picker(on: bool) -> void:
	_picker.visible = on
	_lobby.visible = not on
	if not on:
		var tw := create_tween()
		_holder.rotation.y = fmod(_holder.rotation.y, TAU)
		tw.tween_property(_holder, "rotation:y", 0.0, 0.4)

func _refresh() -> void:
	var d: Dictionary = ShipClasses.DATA[Profile.cls]
	var ab: Dictionary = ShipClasses.ABILITIES[Profile.ability]
	_boat_lbl.text = Loc.up(tr(d.name))
	_ab_lbl.text = tr(ab.name)
	(_ab_icon as IconSprite).icon_id = Profile.ability
	_ab_icon.queue_redraw()
	_cls_desc.text = tr(d.desc)
	_ab_desc.text = "%s: %s" % [tr(ab.name), tr(ab.desc)]
	_bars.hiz.value = d.vmax / 14.0 * 100.0
	_bars.guc.value = d.fmax / 14.0 * 100.0
	_bars.can.value = d.hp / 140.0 * 100.0
	_bars.halat.value = d.rope_range / 26.0 * 100.0
	var lv := Profile.level()
	_level_lbl.text = str(lv.level)
	_profile_name.text = Online.player_name if Online.player_name != "" else tr("Kaptan")
	_xp_bar.value = lv.frac * 100.0
	_xp_lbl.text = tr("%d / %d XP") % [lv.into, lv.need]
	_best_lbl.text = (tr("EN İYİ SKOR  %s") % LeaderboardScreen.fmt(Online.best_all)) if Online.best_all > 0 else ""
	if _ship_node == null or _ship_node.get_meta("cls", "") != Profile.cls:
		_set_boat()
		_ship_node.set_meta("cls", Profile.cls)
