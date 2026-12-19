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
var _bar_vals := {}
var _cam_zoom := 0.0

const BOAT_POS := Vector3(6.0, 0.0, -5.0)

# parmakla döndürme / yakınlaştırma (yörünge kamera)
var _yaw := 0.49
var _pitch := 0.33
var _dist := 21.0
var _idle := 99.0
var _touches := {}
var _pinch_d := 0.0

func _ready() -> void:
	if "--store" in OS.get_cmdline_user_args():   # geliştirme: mağaza ekran görüntüsü
		Online.player_name = "Reis" if TranslationServer.get_locale().begins_with("tr") else "Captain Rex"
		Online.best_all = 4820
		Profile.xp = 1340
		Profile.name_asked = true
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
	# ilk açılışta kaptan adını sor (bir kez; sonra profil kartından değiştirilir)
	if Online.player_name == "" and not Profile.name_asked and not "--shot" in OS.get_cmdline_user_args():
		Profile.name_asked = true
		Profile.save()
		call_deferred("add_child", NameDialog.new())
	if not Online.pending.is_empty() and Online.player_name != "":
		Online.flush()
	if "--closeup" in OS.get_cmdline_user_args():
		_dist = 9.0
		_pitch = 0.5
		_yaw = 2.6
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
	# yakınlaştırınca gölge geçişleri titremesin: tek kademeli, sınırlı mesafe, yüksek sapma
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 70.0
	_sun.shadow_bias = 0.08
	_sun.shadow_normal_bias = 2.0
	root.add_child(_sun)
	var sea := GameScene.make_ocean(Vector2(220, 160), Vector2i(110, 80) if Profile.quality == "high" else Vector2i(60, 44))
	sea.position = Vector3(0, 0, 10)
	_sea_mat = sea.mesh.material
	root.add_child(sea)
	var harbor: Node3D = load("res://assets/harbor/harbor.glb").instantiate()
	harbor.position = Vector3(0, 0, SimWorld.HARBOR_Z_OFFSET)
	ModelLib.strip_signs(harbor)
	ModelLib.strip_pier(harbor)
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
	var target := BOAT_POS + Vector3(0, 1.4, 0)
	var yaw := _yaw
	if _idle > 4.0:   # dokunulmadığında kamera yavaşça süzülür
		yaw += sin(_t * 0.15) * 0.06
	var d := _dist * lerpf(1.0, 0.8, z)
	var off := Vector3(sin(yaw) * cos(_pitch), sin(_pitch), cos(yaw) * cos(_pitch)) * d
	_cam.position = target + off
	if _cam.position.y < 0.8:
		_cam.position.y = 0.8
	_cam.look_at(target, Vector3.UP)

## Tek parmak sürükle = döndür, iki parmak kıstır = yakınlaştır, fare tekerleği = yakınlaştır.
## _input kullanılır (arayüz dokunuşu yutmasın); düğme/panel üstünde başlayan dokunuşlar sayılmaz.
var _ui_touches := {}

func _blocked_at(pos: Vector2) -> bool:
	for c in get_children():
		if c is NameDialog or c is SettingsDialog:
			return true
	var roots: Array = [_lobby] if _lobby.visible else [_picker]
	for r in roots:
		for n in (r as Node).find_children("*", "Control", true, false):
			var ctl := n as Control
			if ctl.is_visible_in_tree() and ctl.mouse_filter == Control.MOUSE_FILTER_STOP and (ctl is BaseButton or ctl is PanelContainer) and ctl.get_global_rect().has_point(pos):
				return true
	return false

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if _blocked_at(e.position):
				_ui_touches[e.index] = true
				return
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
			_ui_touches.erase(e.index)
		_pinch_d = 0.0
	elif e is InputEventScreenDrag:
		if _ui_touches.has(e.index) or not _touches.has(e.index):
			return
		_touches[e.index] = e.position
		_idle = 0.0
		if _touches.size() >= 2:
			var ks := _touches.keys()
			var dd: float = (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]])
			if _pinch_d > 0.0:
				_dist = clampf(_dist * _pinch_d / maxf(dd, 1.0), 9.0, 32.0)
			_pinch_d = dd
		else:
			_yaw -= e.relative.x * 0.006
			_pitch = clampf(_pitch + e.relative.y * 0.004, 0.08, 0.95)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = clampf(_dist * 0.92, 9.0, 32.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = clampf(_dist * 1.08, 9.0, 32.0)
	elif e is InputEventMagnifyGesture:
		_dist = clampf(_dist / e.factor, 9.0, 32.0)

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
	_idle += delta
	Ocean.time = _t
	var want := 1.0 if _picker.visible else 0.0
	_cam_zoom = move_toward(_cam_zoom, want, delta * 2.0)
	_place_camera()
	if _holder != null:

		_holder.position.y = Ocean.height(_holder.position.x, _holder.position.z) * 0.8
		var tl := Ocean.tilt(_holder.position.x, _holder.position.z, _holder.rotation.y, 14.0, 5.0)
		_holder.rotation.z = tl.x * 0.7
		_holder.rotation.x = -tl.y * 0.7
	if _sea_mat != null:
		_sea_mat.set_shader_parameter("uT", _t)

# ------------------------------------------------------------------ lobi arayüzü

func _build_top(m: Dictionary) -> void:
	# profil: küçük cam hap — seviye halkası, ad, ince XP çizgisi (dokununca ad değiştir)
	var prof := Button.new()
	UiTheme.style_glass_button(prof)
	prof.position = Vector2(m.left, m.top)
	prof.custom_minimum_size = Vector2(430, 96)
	prof.pressed.connect(func():
		Sfx.tap()
		add_child(NameDialog.new()))
	_lobby.add_child(prof)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 16)
	h.position = Vector2(14, 12)
	prof.add_child(h)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := UiTheme.box(Color(0, 0, 0, 0), 36)
	bsb.border_width_left = 4
	bsb.border_width_right = 4
	bsb.border_width_top = 4
	bsb.border_width_bottom = 4
	bsb.border_color = UiTheme.YELLOW
	bsb.content_margin_left = 0
	bsb.content_margin_right = 0
	bsb.content_margin_top = 0
	bsb.content_margin_bottom = 0
	badge.add_theme_stylebox_override("panel", bsb)
	badge.custom_minimum_size = Vector2(72, 72)
	h.add_child(badge)
	_level_lbl = UiTheme.label("1", 40, UiTheme.WHITE, true)
	_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(_level_lbl)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	_profile_name = UiTheme.label("", 34, UiTheme.WHITE, true)
	_profile_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_profile_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_profile_name)
	var xr := HBoxContainer.new()
	xr.add_theme_constant_override("separation", 12)
	xr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(xr)
	_xp_bar = UiTheme.bar(UiTheme.YELLOW, Vector2(200, 8))
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xr.add_child(_xp_bar)
	_xp_lbl = UiTheme.label("", 26, Color(1, 1, 1, 0.6))
	xr.add_child(_xp_lbl)

	_best_lbl = UiTheme.label("", 26, Color(1, 0.85, 0.3, 0.9), true)
	_best_lbl.position = Vector2(m.left + 18, m.top + 106)
	_lobby.add_child(_best_lbl)

	# sağ üst: yalnız simgeli yuvarlak cam düğmeler
	var tr_box := HBoxContainer.new()
	tr_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr_box.offset_right = -m.right
	tr_box.offset_top = m.top
	tr_box.offset_left = -m.right - 520
	tr_box.alignment = BoxContainer.ALIGNMENT_END
	tr_box.add_theme_constant_override("separation", 14)
	_lobby.add_child(tr_box)
	# dil: TR | EN
	var lang := PanelContainer.new()
	var lsb := UiTheme.glass(30, 0.6)
	lsb.content_margin_left = 6
	lsb.content_margin_right = 6
	lsb.content_margin_top = 6
	lsb.content_margin_bottom = 6
	lang.add_theme_stylebox_override("panel", lsb)
	lang.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr_box.add_child(lang)
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 4)
	lang.add_child(lh)
	var lg := ButtonGroup.new()
	var cur := TranslationServer.get_locale().substr(0, 2)
	for code in ["tr", "en"]:
		var b := _pill(code.to_upper(), lg, cur == code, Vector2(88, 82))
		var c: String = code
		b.toggled.connect(func(on_: bool):
			if on_ and c != TranslationServer.get_locale().substr(0, 2):
				Sfx.play("select", -8.0)
				Profile.lang = c
				Loc.apply(c)
				Profile.save())
		lh.add_child(b)
	var lb := IconButton.make("trophy", UiTheme.NAVY, Vector2(110, 110))
	UiTheme.style_glass_button(lb)
	lb.icon_color = UiTheme.YELLOW
	lb.icon_scale = 0.28
	lb.pressed.connect(func(): leaderboard_requested.emit())
	tr_box.add_child(lb)
	var st := IconButton.make("gear", UiTheme.NAVY, Vector2(110, 110))
	UiTheme.style_glass_button(st)
	st.icon_scale = 0.28
	st.pressed.connect(func():
		var d := SettingsDialog.new()
		d.closed.connect(_on_settings_closed)
		add_child(d))
	tr_box.add_child(st)

## Cam şerit içindeki seçilebilir hap düğme
func _pill(text: String, g: ButtonGroup, on: bool, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if text.length() == 2 else Node.AUTO_TRANSLATE_MODE_INHERIT
	b.toggle_mode = true
	b.button_group = g
	b.button_pressed = on
	b.custom_minimum_size = size
	var off := UiTheme.box(Color(0, 0, 0, 0), 28)
	var sel := UiTheme.box(Color(1, 1, 1, 0.92), 28)
	for k in [["normal", off], ["hover", off], ["disabled", off], ["pressed", sel], ["hover_pressed", sel]]:
		b.add_theme_stylebox_override(k[0], k[1])
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", UiTheme.bold())
	b.add_theme_font_size_override("font_size", UiTheme.fs(28))
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	b.add_theme_color_override("font_hover_color", UiTheme.WHITE)
	b.add_theme_color_override("font_pressed_color", UiTheme.NAVY)
	b.add_theme_color_override("font_hover_pressed_color", UiTheme.NAVY)
	return b

func _on_settings_closed() -> void:
	_sun.shadow_enabled = Profile.quality == "high"

func _build_bottom(m: Dictionary) -> void:
	# sol alt: römorkör kartı (cam)
	_boat_btn = Button.new()
	UiTheme.style_glass_button(_boat_btn)
	_boat_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_boat_btn.offset_left = m.left
	_boat_btn.offset_bottom = -m.bottom
	_boat_btn.offset_top = -m.bottom - 140
	_boat_btn.offset_right = m.left + 470
	_boat_btn.pressed.connect(func():
		Sfx.tap()
		_show_picker(true))
	_lobby.add_child(_boat_btn)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_theme_constant_override("separation", 0)
	bv.position = Vector2(104, 14)
	_boat_btn.add_child(bv)
	# solda tekne simgesi (sarı yuvarlak içinde): "dokun ve römorkörünü seç"
	var bi := PanelContainer.new()
	bi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bisb := UiTheme.box(UiTheme.YELLOW, 32)
	bisb.content_margin_left = 0
	bisb.content_margin_right = 0
	bisb.content_margin_top = 0
	bisb.content_margin_bottom = 0
	bi.add_theme_stylebox_override("panel", bisb)
	bi.position = Vector2(22, 38)
	bi.size = Vector2(64, 64)
	bi.custom_minimum_size = Vector2(64, 64)
	_boat_btn.add_child(bi)
	var bis := IconSprite.new()
	bis.icon_id = "boat"
	bis.color = UiTheme.NAVY
	bis.custom_minimum_size = Vector2(64, 64)
	bi.add_child(bis)
	bv.add_child(UiTheme.label("RÖMORKÖR SEÇ", 26, UiTheme.YELLOW, true))
	_boat_lbl = UiTheme.label("", 46, UiTheme.WHITE, true)
	bv.add_child(_boat_lbl)
	var ah := HBoxContainer.new()
	ah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ah.add_theme_constant_override("separation", 8)
	bv.add_child(ah)
	_ab_icon = IconSprite.new()
	_ab_icon.custom_minimum_size = Vector2(34, 34)
	(_ab_icon as IconSprite).color = UiTheme.YELLOW
	ah.add_child(_ab_icon)
	_ab_lbl = UiTheme.label("", 28, Color(1, 1, 1, 0.8))
	ah.add_child(_ab_lbl)
	var chg := IconSprite.new()
	chg.icon_id = "back"
	chg.rotation = PI
	chg.custom_minimum_size = Vector2(30, 30)
	chg.size = Vector2(30, 30)
	chg.pivot_offset = Vector2(15, 15)
	chg.position = Vector2(470 - 56, 55)
	chg.color = Color(1, 1, 1, 0.6)
	_boat_btn.add_child(chg)

	# sağ alt: ince zorluk seçici + OYNA
	var rv := VBoxContainer.new()
	rv.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	rv.offset_right = -m.right
	rv.offset_bottom = -m.bottom
	rv.offset_left = -m.right - 420
	rv.offset_top = -m.bottom - 230
	rv.alignment = BoxContainer.ALIGNMENT_END
	rv.add_theme_constant_override("separation", 14)
	_lobby.add_child(rv)
	if Profile.matches == 0:
		var hint := UiTheme.label("İlk maçın eğitim: adım adım öğreteceğiz", 26, Color(1, 1, 1, 0.85), true)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rv.add_child(hint)
		rv.move_child(hint, 0)
	var play := Button.new()
	play.text = "OYNA"
	play.custom_minimum_size = Vector2(0, 132)
	UiTheme.style_button(play, UiTheme.YELLOW, 76, UiTheme.NAVY)
	play.pressed.connect(func():
		Sfx.play("play")
		Sfx.haptic(30, 0.8)
		start_requested.emit(Profile.config()))
	rv.add_child(play)
	play.pivot_offset = Vector2(210, 66)
	var tw := play.create_tween().set_loops()
	tw.tween_property(play, "scale", Vector2(1.02, 1.02), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)

# ------------------------------------------------------------------ römorkör seçimi

func _build_picker(m: Dictionary) -> void:
	_picker = Control.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picker.visible = false
	add_child(_picker)
	# sol: sınıflar
	var lp := UiTheme.panel()
	var lp_sb := UiTheme.glass(30, 0.7)
	lp_sb.content_margin_left = 28
	lp_sb.content_margin_right = 28
	lp_sb.content_margin_top = 22
	lp_sb.content_margin_bottom = 24
	lp.add_theme_stylebox_override("panel", lp_sb)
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
	var rp := UiTheme.panel()
	var rp_sb := UiTheme.glass(30, 0.7)
	rp_sb.content_margin_left = 28
	rp_sb.content_margin_right = 28
	rp_sb.content_margin_top = 22
	rp_sb.content_margin_bottom = 24
	rp.add_theme_stylebox_override("panel", rp_sb)
	rp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rp.offset_right = -m.right
	rp.offset_left = -m.right - 640
	rp.offset_top = m.top
	_picker.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rp.add_child(rv)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(grid)
	for key in [["hiz", "Hız"], ["guc", "Çekiş gücü"], ["can", "Dayanıklılık"], ["halat", "Halat menzili"]]:
		var l := UiTheme.label(key[1], 28)
		l.custom_minimum_size = Vector2(210, 0)
		grid.add_child(l)
		var bar := UiTheme.bar(UiTheme.YELLOW, Vector2(280, 24))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		_bars[key[0]] = bar
		var vl := UiTheme.label("", 26, UiTheme.WHITE, true)
		vl.custom_minimum_size = Vector2(140, 0)
		vl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		grid.add_child(vl)
		_bar_vals[key[0]] = vl
	rv.add_child(UiTheme.label("GÜÇLENDİRME", 36, UiTheme.YELLOW, true))
	var ag := HBoxContainer.new()
	ag.add_theme_constant_override("separation", 12)
	rv.add_child(ag)
	var abg := ButtonGroup.new()
	for a in ShipClasses.PERK_ORDER:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		ag.add_child(col)
		var b := IconButton.make(ShipClasses.PERKS[a].icon, UiTheme.NAVY_LIGHT, Vector2(124, 108))
		b.toggle_mode = true
		b.button_group = abg
		b.button_pressed = Profile.perk == a
		col.add_child(b)
		var nl := UiTheme.label(ShipClasses.PERKS[a].name, 22, Color(1, 1, 1, 0.85), true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.custom_minimum_size = Vector2(124, 0)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(nl)
		var sel := UiTheme.box(UiTheme.PURPLE, 28, 10, UiTheme.PURPLE.darkened(0.4))
		sel.content_margin_top = 19
		b.add_theme_stylebox_override("pressed", sel)
		b.add_theme_stylebox_override("hover_pressed", sel)
		var aid: String = a
		b.toggled.connect(func(on: bool):
			if on:
				Profile.perk = aid
				Profile.save()
				_refresh())
	_ab_desc = UiTheme.label("", 30, UiTheme.WHITE, true)
	_ab_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ab_desc.custom_minimum_size = Vector2(560, 90)
	rv.add_child(_ab_desc)
	var wn := UiTheme.label("Her römorkörde SU TOPU vardır: önündeki tekneleri iter.", 24, Color(0.6, 0.9, 1.0, 0.9))
	wn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wn.custom_minimum_size = Vector2(560, 0)
	rv.add_child(wn)
	# sağ alt: TAMAM
	var ok := UiTheme.button("TAMAM", UiTheme.GREEN, 50, Vector2(380, 130))
	ok.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ok.offset_right = -m.right
	ok.offset_bottom = -m.bottom
	ok.offset_left = -m.right - 342
	ok.offset_top = -m.bottom - 110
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
	var ab: Dictionary = ShipClasses.PERKS[Profile.perk]
	var st := ShipClasses.stats(Profile.cls, Profile.perk)
	_boat_lbl.text = Loc.up(tr(d.name))
	_ab_lbl.text = tr(ab.name)
	(_ab_icon as IconSprite).icon_id = ab.icon
	_ab_icon.queue_redraw()
	_cls_desc.text = tr(d.desc)
	_ab_desc.text = "%s: %s" % [tr(ab.name), tr(ab.desc)]
	# çubuklar güçlendirmeli değeri gösterir; artış yeşil "+%" ile yazılır
	var rows := {"hiz": ["vmax", 16.5, "%.0f"], "guc": ["fmax", 19.0, "%.1f"], "can": ["hp", 190.0, "%.0f"], "halat": ["rope_range", 34.0, "%.0f m"]}
	for k in rows:
		var key: String = rows[k][0]
		var base := float(d[key])
		var val := float(st[key])
		_bars[k].value = val / float(rows[k][1]) * 100.0
		var lbl: Label = _bar_vals[k]
		lbl.text = rows[k][2] % val + ("  +%d%%" % roundi((val / base - 1.0) * 100.0) if val > base + 0.001 else "")
		lbl.add_theme_color_override("font_color", UiTheme.GREEN if val > base + 0.001 else UiTheme.WHITE)
	var lv := Profile.level()
	_level_lbl.text = str(lv.level)
	_profile_name.text = Online.player_name if Online.player_name != "" else tr("Kaptan adını yaz")
	_profile_name.add_theme_color_override("font_color", UiTheme.WHITE if Online.player_name != "" else UiTheme.YELLOW)
	_xp_bar.value = lv.frac * 100.0
	_xp_lbl.text = tr("%d / %d XP") % [lv.into, lv.need]
	_best_lbl.text = (tr("EN İYİ SKOR  %s") % LeaderboardScreen.fmt(Online.best_all)) if Online.best_all > 0 else ""
	if _ship_node == null or _ship_node.get_meta("cls", "") != Profile.cls:
		_set_boat()
		_ship_node.set_meta("cls", Profile.cls)
