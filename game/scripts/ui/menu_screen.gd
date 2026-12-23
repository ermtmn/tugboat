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
var _league_btn: Button
var _league_icon: IconSprite
var _trophy_lbl: Label
var _league_lbl: Label
var _coin_btn: Button
var _coin_lbl: Label
var _side := {}          ## yan menü düğmeleri: id → {btn, dot}
var _map_lbl: Label
var _map_sub: Label
var _map_icon: IconSprite
var _bars := {}
var _cls_desc: Label
var _ab_desc: Label
var _bar_vals := {}
var _cam_zoom := 0.0

const BOAT_POS := Vector3(6.0, 0.0, -5.0)
## [model, konum (rıhtım üstü y=1.8), dönüş] — rıhtım ön yüzü z=-27.25, cepheler denize (+z) bakar
const LOBBY_BUILDINGS := [
	["res://assets/harbor/lobby/b_fuel.glb", Vector3(-6.5, 1.8, -30.2), 0.1],
	["res://assets/harbor/lobby/b_bank.glb", Vector3(5.5, 1.8, -34.0), 0.0],
	["res://assets/harbor/lobby/b_sg.glb", Vector3(20.5, 1.8, -33.0), -0.15],
]

# parmakla döndürme / yakınlaştırma (yörünge kamera)
var _yaw := 0.49
var _pitch := 0.24
var _dist := 21.0
var _idle := 99.0
var _touches := {}
var _pinch_d := 0.0

func _ready() -> void:
	if "--store" in OS.get_cmdline_user_args():   # geliştirme: mağaza ekran görüntüsü
		Online.player_name = "Reis" if TranslationServer.get_locale().begins_with("tr") else "Captain Rex"
		Online.best_all = 4820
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
	_build_side(m)
	_build_bottom(m)
	_build_picker(m)
	_refresh()
	Online.name_changed.connect(_refresh)
	Sfx.music("menu")
	# kaptan adını eğitim maçından sonra sor: önce oynasın (bir kez; sonra profil kartından değiştirilir)
	if Profile.matches > 0 and Online.player_name == "" and not Profile.name_asked and not "--shot" in OS.get_cmdline_user_args():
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
	var a := OS.get_cmdline_user_args()
	if "--dlg" in a:   # geliştirme: pencere ekran görüntüsü
		var d: UiDialog = {"season": SeasonDialog, "quests": QuestsDialog, "road": RoadDialog, "upgrade": UpgradeDialog, "shop": ShopDialog,
			"map": MapDialog, "league": LeagueDialog}[a[a.find("--dlg") + 1]].new()
		_open(d)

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
	ModelLib.strip_fuel_kiosk(harbor)   # yerine C&C'deki tabelalı kulübe konuyor
	CCMaterials.apply(harbor)
	root.add_child(harbor)
	# yalnız ana menüde: rıhtımda C&C'den banka (AZALEASAN BANK), sahil güvenlik (yazısız) ve akaryakıt (ADR-0034)
	var life := HarborLife.new()
	root.add_child(life)
	life.setup(BOAT_POS + Vector3(0, -1.0, -10), 15.0, 7 if Profile.quality == "high" else 4, [Vector3(-27.0, 1.8, -37.0)])
	for bd in LOBBY_BUILDINGS:
		var bm: Node3D = load(bd[0]).instantiate()
		CCMaterials.apply(bm)
		if String(bd[0]).ends_with("b_fuel.glb"):   # yalnız akaryakıt tabelası çevrilir (banka adı her dilde aynı)
			ModelLib.localize_signs(bm)
		bm.position = bd[1]
		bm.rotation.y = bd[2]
		root.add_child(ModelLib.merge_static(bm))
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
	_ship_node = TugKit.build(Profile.cls, d.length * 1.8, d.width * 1.8, Profile.upgrades)
	ModelLib.dress(_ship_node, Profile.flag(), _hull_text())
	ModelLib.set_paint(_ship_node, Profile.paint)
	_ship_node.set_meta("paint", Profile.paint)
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
	prof.custom_minimum_size = Vector2(430, 108)
	prof.pressed.connect(func():
		Sfx.tap()
		add_child(NameDialog.new()))
	_lobby.add_child(prof)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 16)
	h.position = Vector2(14, 14)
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
	v.add_theme_constant_override("separation", -4)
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
	_xp_bar = UiTheme.bar(UiTheme.YELLOW, Vector2(124, 8))
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xr.add_child(_xp_bar)
	_xp_lbl = UiTheme.label("", 24, Color(1, 1, 1, 0.6))
	xr.add_child(_xp_lbl)

	# profilin altında: lig ve kupa (dokununca lig tablosu)
	_league_btn = Button.new()
	UiTheme.style_glass_button(_league_btn)
	_league_btn.position = Vector2(m.left, m.top + 120)
	_league_btn.custom_minimum_size = Vector2(430, 92)
	_league_btn.pressed.connect(func(): _open(LeagueDialog.new()))
	_lobby.add_child(_league_btn)
	var lh2 := HBoxContainer.new()
	lh2.position = Vector2(18, 18)
	lh2.add_theme_constant_override("separation", 12)
	lh2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_league_btn.add_child(lh2)
	_league_icon = UiDialog.icon("trophy", UiTheme.YELLOW, 52)
	lh2.add_child(_league_icon)
	_trophy_lbl = UiTheme.label("0", 36, UiTheme.WHITE, true)
	_trophy_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lh2.add_child(_trophy_lbl)
	_league_lbl = UiTheme.label("", 28, UiTheme.YELLOW, true)
	_league_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lh2.add_child(_league_lbl)
	# üst orta: para (dokununca mağaza)
	_coin_btn = Button.new()
	UiTheme.style_glass_button(_coin_btn)
	_coin_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_coin_btn.offset_top = m.top
	_coin_btn.offset_left = -150
	_coin_btn.offset_right = 150
	_coin_btn.offset_bottom = m.top + 100
	_coin_btn.pressed.connect(func(): _open(ShopDialog.new()))
	_lobby.add_child(_coin_btn)
	var chh := HBoxContainer.new()
	chh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chh.alignment = BoxContainer.ALIGNMENT_CENTER
	chh.add_theme_constant_override("separation", 10)
	chh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_btn.add_child(chh)
	chh.add_child(UiDialog.icon("coin", UiTheme.YELLOW, 50))
	_coin_lbl = UiTheme.label("0", 40, UiTheme.WHITE, true)
	_coin_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	chh.add_child(_coin_lbl)
	var plus := PanelContainer.new()
	plus.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.GREEN, 20))
	plus.custom_minimum_size = Vector2(40, 40)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pl_ := UiTheme.label("+", 34, UiTheme.WHITE, true)
	pl_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.add_child(pl_)
	chh.add_child(plus)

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
		var b := _pill(code.to_upper(), lg, cur == code, Vector2(96, 92))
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

# ------------------------------------------------------------------ yan menü (ADR-0036)

const SIDE := [
	["quests", "list", "GÖREVLER", Color("4cd964")],
	["season", "crown", "SEZON", Color("b07cff")],
	["road", "star", "ÖDÜL YOLU", Color("ffd23f")],
	["upgrade", "wrench", "GELİŞTİR", Color("1fb5c4")],
	["shop", "bag", "MAĞAZA", Color("ff8a1f")],
]

func _build_side(m: Dictionary) -> void:
	if Profile.matches == 0:
		return   # eğitimden önce sade lobi
	var v := VBoxContainer.new()
	v.position = Vector2(m.left, m.top + 224)
	v.add_theme_constant_override("separation", 12)
	_lobby.add_child(v)
	for it in SIDE:
		var b := Button.new()
		UiTheme.style_glass_button(b)
		b.custom_minimum_size = Vector2(300, 104)
		v.add_child(b)
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 16
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var ic := UiDialog.icon(it[1], it[3], 46)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var l := UiTheme.label(it[2], 30, UiTheme.WHITE, true)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		# kırmızı nokta: alınacak ödül var
		var dot := PanelContainer.new()
		dot.name = "Dot"
		dot.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.RED, 18))
		dot.custom_minimum_size = Vector2(36, 36)
		dot.position = Vector2(300 - 30, -8)
		dot.size = Vector2(36, 36)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dl := UiTheme.label("!", 26, UiTheme.WHITE, true)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		dot.add_child(dl)
		dot.visible = false
		b.add_child(dot)
		var id: String = it[0]
		b.pressed.connect(func(): _open_side(id))
		_side[id] = {"btn": b, "dot": dot, "lbl": dl}

func _open_side(id: String) -> void:
	var d: UiDialog
	if id == "quests":
		d = QuestsDialog.new()
	elif id == "season":
		d = SeasonDialog.new()
	elif id == "road":
		d = RoadDialog.new()
	elif id == "upgrade":
		d = UpgradeDialog.new()
	else:
		d = ShopDialog.new()
	_open(d)

func _open(d: UiDialog) -> void:
	Sfx.tap()
	d.closed.connect(_refresh)
	add_child(d)

func _event_open() -> bool:
	return Profile.level().level >= Maps.EVENT_LEVEL

func _refresh_side() -> void:
	if _coin_lbl != null:
		_coin_lbl.text = UiDialog._fmt(Profile.coins)
	var lg := Economy.league(Profile.trophies)
	if _trophy_lbl != null:
		_trophy_lbl.text = str(Profile.trophies)
		_league_lbl.text = Loc.up(tr(lg.name)) + " " + tr("LİG")
		_league_lbl.add_theme_color_override("font_color", lg.color)
		_league_icon.color = lg.color
		_league_icon.queue_redraw()
	if _side.has("quests"):
		var n := Profile.quests_ready() + (1 if Profile.daily_status().can else 0)
		_side.quests.dot.visible = n > 0
		_side.quests.lbl.text = str(n)
		Profile.ensure_week()
		_side.season.dot.visible = Profile.week_reward > 0
		_side.season.lbl.text = "!"
		var can_up := false
		for u in Economy.UPGRADE_ORDER:
			var c := Economy.upgrade_cost(int(Profile.upgrades.get(u, 0)))
			if c > 0 and Profile.coins >= c:
				can_up = true
		_side.upgrade.dot.visible = can_up
		_side.upgrade.lbl.text = "!"
	if _map_lbl != null:
		if Profile.event_mode and _event_open():
			var ev := Maps.current_event()
			_map_sub.text = tr("HAFTALIK ETKİNLİK")
			_map_lbl.text = Loc.up(tr(ev.name))
			_map_icon.icon_id = "crown"
			_map_icon.color = ev.color
		else:
			var md := Maps.get_map(Profile.map)
			_map_sub.text = tr("HARİTA")
			_map_lbl.text = Loc.up(tr(md.name))
			_map_icon.icon_id = "map"
			_map_icon.color = md.color
		_map_icon.queue_redraw()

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
	_boat_btn.offset_top = -m.bottom - 160
	_boat_btn.offset_right = m.left + 470
	_boat_btn.pressed.connect(func():
		Sfx.tap()
		_show_picker(true))
	_lobby.add_child(_boat_btn)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_theme_constant_override("separation", 0)
	bv.position = Vector2(104, 12)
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
	bi.position = Vector2(22, 48)
	bi.size = Vector2(64, 64)
	bi.custom_minimum_size = Vector2(64, 64)
	_boat_btn.add_child(bi)
	var bis := IconSprite.new()
	bis.icon_id = "boat"
	bis.color = UiTheme.NAVY
	bis.custom_minimum_size = Vector2(64, 64)
	bi.add_child(bis)
	bv.add_child(UiTheme.label("RÖMORKÖR SEÇ", 24, UiTheme.YELLOW, true))
	_boat_lbl = UiTheme.label("", 42, UiTheme.WHITE, true)
	bv.add_child(_boat_lbl)
	var ah := HBoxContainer.new()
	ah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ah.add_theme_constant_override("separation", 8)
	bv.add_child(ah)
	_ab_icon = IconSprite.new()
	_ab_icon.custom_minimum_size = Vector2(30, 30)
	_ab_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(_ab_icon as IconSprite).color = UiTheme.YELLOW
	ah.add_child(_ab_icon)
	_ab_lbl = UiTheme.label("", 26, Color(1, 1, 1, 0.8))
	ah.add_child(_ab_lbl)
	var chg := IconSprite.new()
	chg.icon_id = "back"
	chg.rotation = PI
	chg.custom_minimum_size = Vector2(30, 30)
	chg.size = Vector2(30, 30)
	chg.pivot_offset = Vector2(15, 15)
	chg.position = Vector2(470 - 56, 65)
	chg.color = Color(1, 1, 1, 0.6)
	_boat_btn.add_child(chg)

	# sağ alt: ince zorluk seçici + OYNA
	var rv := VBoxContainer.new()
	rv.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	rv.offset_right = -m.right
	rv.offset_bottom = -m.bottom
	rv.offset_left = -m.right - 420
	rv.offset_top = -m.bottom - 380
	rv.alignment = BoxContainer.ALIGNMENT_END
	rv.add_theme_constant_override("separation", 14)
	_lobby.add_child(rv)
	if Profile.matches == 0:
		var hint := UiTheme.label("İlk maçın eğitim: adım adım öğreteceğiz", 26, Color(1, 1, 1, 0.85), true)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rv.add_child(hint)
		rv.move_child(hint, 0)
	if Profile.matches > 0:
		var mb := Button.new()
		UiTheme.style_glass_button(mb)
		mb.custom_minimum_size = Vector2(0, 96)
		mb.pressed.connect(func(): _open(MapDialog.new()))
		rv.add_child(mb)
		var mh := HBoxContainer.new()
		mh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mh.offset_left = 18
		mh.offset_right = -18
		mh.add_theme_constant_override("separation", 14)
		mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mb.add_child(mh)
		_map_icon = UiDialog.icon("map", UiTheme.TEAL, 52)
		_map_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mh.add_child(_map_icon)
		var mv := VBoxContainer.new()
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mv.add_theme_constant_override("separation", -6)
		mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mh.add_child(mv)
		_map_sub = UiTheme.label("", 22, UiTheme.YELLOW, true)
		mv.add_child(_map_sub)
		_map_lbl = UiTheme.label("", 36, UiTheme.WHITE, true)
		_map_lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		mv.add_child(_map_lbl)
		var chv := UiTheme.label("›", 56, Color(1, 1, 1, 0.6), true)
		chv.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		chv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mh.add_child(chv)
	var play := Button.new()
	play.text = "OYNA"
	play.custom_minimum_size = Vector2(0, 132)
	UiTheme.style_button(play, UiTheme.YELLOW, 76, UiTheme.NAVY)
	play.pressed.connect(func():
		Sfx.play("play")
		Sfx.haptic(30, 0.8)
		start_requested.emit(Profile.config(Profile.event_mode and _event_open())))
	rv.add_child(play)
	play.pivot_offset = Vector2(210, 66)
	var tw := play.create_tween().set_loops()
	tw.tween_property(play, "scale", Vector2(1.02, 1.02), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)

# ------------------------------------------------------------------ römorkör seçimi

## Tekne seçimi (tasarım B, ADR-0032): dört römorkör kartı yan yana, altta güçlendirmeler ve TAMAM.
var _cards := {}
var _thumbs := []         ## [SubViewport, tekne] — kaptan adı değişince bordalar yeniden yazılır
var _hull_shown := ""

## Bordada kaptan adı (ADR-0032)
func _hull_text() -> String:
	return Loc.up(Online.player_name)          ## sınıf → {"btn", "vals": {stat: Label}, "bars": {stat: ProgressBar}}
const STAT_ROWS := [["vmax", "Hız", "lightning", 16.5, "%.0f"], ["fmax", "Çekiş", "reel", 19.0, "%.1f"],
	["hp", "Dayanıklılık", "shield", 190.0, "%.0f"], ["rope_range", "Halat", "rope", 34.0, "%.0f m"]]

func _build_picker(m: Dictionary) -> void:
	_picker = Control.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker.mouse_filter = Control.MOUSE_FILTER_STOP
	_picker.visible = false
	add_child(_picker)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.09, 0.16, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picker.add_child(dim)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = m.left
	root.offset_right = -m.right
	root.offset_top = m.top
	root.offset_bottom = -m.bottom
	root.add_theme_constant_override("separation", 18)
	_picker.add_child(root)
	# başlık
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	root.add_child(top)
	var back := IconButton.make("back", UiTheme.NAVY_LIGHT, Vector2(112, 112))
	UiTheme.style_glass_button(back)
	back.pressed.connect(func(): _show_picker(false))
	top.add_child(back)
	var ttl := UiTheme.label("RÖMORKÖRÜNÜ SEÇ", 60, UiTheme.YELLOW, true)
	ttl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(ttl)
	# kartlar
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)
	var g := ButtonGroup.new()
	for id in ShipClasses.ORDER:
		row.add_child(_make_card(id, g))
	# alt: güçlendirmeler + TAMAM
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	root.add_child(bottom)
	var pl := VBoxContainer.new()
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pl.add_child(UiTheme.label("GÜÇLENDİRME", 28, Color(1, 1, 1, 0.75), true))
	var wn := UiTheme.label("+ her römorkörde su topu", 22, Color(0.6, 0.9, 1.0, 0.85))
	pl.add_child(wn)
	bottom.add_child(pl)
	pl.visible = get_viewport_rect().size.x >= 2150.0   # iPad'de (4:3) yer yok: TAMAM ekrandan taşıyordu (ADR-0041)
	var abg := ButtonGroup.new()
	for a in ShipClasses.PERK_ORDER:
		bottom.add_child(_make_perk_chip(a, abg))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sp)
	var ok := UiTheme.button("TAMAM", UiTheme.GREEN, 50, Vector2(330, 116))
	ok.pressed.connect(func(): _show_picker(false))
	bottom.add_child(ok)
	_ab_desc = null
	_cls_desc = null

func _card_style(sel: bool) -> StyleBoxFlat:
	var sb := UiTheme.glass(30, 0.72 if not sel else 0.8)
	if sel:
		sb.bg_color = Color(0.1, 0.16, 0.26, 0.92)
		sb.border_color = UiTheme.YELLOW
		for k in ["left", "right", "top", "bottom"]:
			sb.set("border_width_" + k, 5)
		sb.shadow_color = Color(1.0, 0.82, 0.25, 0.35)
		sb.shadow_size = 26
		sb.shadow_offset = Vector2.ZERO
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 20
	return sb

func _make_card(id: String, g: ButtonGroup) -> Control:
	var d: Dictionary = ShipClasses.DATA[id]
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = g
	b.button_pressed = Profile.cls == id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(380, 650)
	b.focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(k, _card_style(false))
	for k in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, _card_style(true))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22
	v.offset_right = -22
	v.offset_top = 18
	v.offset_bottom = -20
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	# teknenin canlı görüntüsü (kendi küçük 3B sahnesi, bir kez çizilir)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(0, 280)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	svc.add_child(sv)
	_boat_thumb(sv, id)
	# ad + rol etiketi
	var nh := HBoxContainer.new()
	nh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nh)
	var nm := UiTheme.label(Loc.up(tr(d.name)), 50, UiTheme.WHITE, true)
	nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nh.add_child(nm)
	var tag := PanelContainer.new()
	var tsb := UiTheme.box(d.role_color, 40)
	tsb.content_margin_left = 16
	tsb.content_margin_right = 16
	tsb.content_margin_top = 2
	tsb.content_margin_bottom = 2
	tag.add_theme_stylebox_override("panel", tsb)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UiTheme.label(d.role, 22, UiTheme.NAVY if id != ShipClasses.HEAVY else UiTheme.WHITE, true)
	tag.add_child(tl)
	nh.add_child(tag)
	var ds := UiTheme.label(d.desc, 24, Color(1, 1, 1, 0.75))
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ds)
	# özellik satırları
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(grid)
	var vals := {}
	var bars := {}
	for r in STAT_ROWS:
		var ic := IconSprite.new()
		ic.icon_id = r[2]
		ic.color = UiTheme.YELLOW
		ic.custom_minimum_size = Vector2(34, 34)
		grid.add_child(ic)
		var ln := UiTheme.label(r[1], 24, Color(1, 1, 1, 0.85))
		ln.custom_minimum_size = Vector2(150, 0)
		grid.add_child(ln)
		var bar := UiTheme.bar(UiTheme.YELLOW, Vector2(36, 18))   # dar ekranda (iPad, SE) kısalır
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		bars[r[0]] = bar
		var vl := UiTheme.label("", 24, UiTheme.WHITE, true)
		vl.custom_minimum_size = Vector2(130, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		grid.add_child(vl)
		vals[r[0]] = vl
	# seçiliyken üstte "SEÇİLİ" rozeti
	var badge := PanelContainer.new()
	var bsb := UiTheme.box(UiTheme.YELLOW, 40)
	bsb.content_margin_left = 18
	bsb.content_margin_right = 18
	badge.add_theme_stylebox_override("panel", bsb)
	badge.add_child(UiTheme.label("SEÇİLİ", 22, UiTheme.NAVY, true))
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	badge.offset_top = -20
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(badge)
	var cid := id
	b.toggled.connect(func(on: bool):
		if on:
			Sfx.play("select", -6.0)
			Profile.cls = cid
			Profile.save()
			_refresh())
	_cards[id] = {"btn": b, "vals": vals, "bars": bars, "badge": badge}
	if not Profile.unlocked("class", id):
		_lock_overlay(b, Economy.unlock_level("class", id), 30)
	return b

## Kilitli seçim: karartma, kilit ve "SEVİYE N" (dokununca bilgi)
func _lock_overlay(b: Button, lv: int, radius: int) -> void:
	b.disabled = true
	b.button_pressed = false
	var big := b.custom_minimum_size.y > 200
	var cover := Button.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.focus_mode = Control.FOCUS_NONE
	var sb := UiTheme.box(Color(0.02, 0.05, 0.1, 0.62 if big else 0.9), radius)
	for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		cover.add_theme_stylebox_override(k, sb)
	cover.pressed.connect(func():
		Sfx.play("beep", -8.0)
		Ads.notice(tr("SEVİYE %d'de açılır") % lv))
	b.add_child(cover)
	var box: BoxContainer = VBoxContainer.new() if big else HBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(box)
	var ic := UiDialog.icon("lock", UiTheme.WHITE, 64 if big else 36)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	var l := UiTheme.label(tr("SEVİYE %d") % lv, 38 if big else 28, UiTheme.YELLOW, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(l)

func _boat_thumb(sv: SubViewport, id: String) -> void:
	var d: Dictionary = ShipClasses.DATA[id]
	var root := Node3D.new()
	sv.add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.9)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 130, 0)
	sun.light_energy = 1.6
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -60, 0)
	fill.light_energy = 0.5
	root.add_child(fill)
	var b := TugKit.build(id, d.length * 1.6, d.width * 1.6, Profile.upgrades)
	ModelLib.dress(b, Profile.flag(), _hull_text())
	ModelLib.set_paint(b, Profile.paint)
	b.rotation.y = 3.05
	root.add_child(b)
	_thumbs.append([sv, b])
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	var k: float = 0.3 + 0.04 * float(d.length)        # büyük tekne biraz uzaktan
	cam.look_at_from_position(Vector3(17, 11, 21) * k, Vector3(0, 1.3, 0))

func _make_perk_chip(a: String, g: ButtonGroup) -> Control:
	var p: Dictionary = ShipClasses.PERKS[a]
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = g
	b.button_pressed = Profile.perk == a
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(334, 108)
	UiTheme.style_glass_button(b)
	var sel := UiTheme.box(UiTheme.PURPLE, 24, 6, UiTheme.PURPLE.darkened(0.4))
	for k in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, sel)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -12
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var ic := IconSprite.new()
	ic.icon_id = p.icon
	ic.custom_minimum_size = Vector2(44, 44)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var tv := VBoxContainer.new()
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.add_theme_constant_override("separation", -4)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(tv)
	tv.add_child(UiTheme.label(p.name, 26, UiTheme.WHITE, true))
	tv.add_child(UiTheme.label(p.short, 22, Color(1, 1, 1, 0.8)))
	var aid := a
	b.toggled.connect(func(on: bool):
		if on:
			Sfx.play("select", -6.0)
			Profile.perk = aid
			Profile.save()
			_refresh())
	if not Profile.unlocked("perk", a):
		_lock_overlay(b, Economy.unlock_level("perk", a), 24)
	return b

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
	_refresh_side()
	_boat_lbl.text = Loc.up(tr(d.name))
	_ab_lbl.text = tr(ab.name)
	(_ab_icon as IconSprite).icon_id = ab.icon
	_ab_icon.queue_redraw()
	# kartlar: güçlendirmeli değerler, artış yeşil "+%"
	for cid in _cards:
		var cd: Dictionary = ShipClasses.DATA[cid]
		var cs := ShipClasses.stats(cid, Profile.perk, Profile.upgrades)
		var card: Dictionary = _cards[cid]
		card.badge.visible = cid == Profile.cls
		for r in STAT_ROWS:
			var base := float(cd[r[0]])
			var val := float(cs[r[0]])
			(card.bars[r[0]] as ProgressBar).value = val / float(r[3]) * 100.0
			var lbl: Label = card.vals[r[0]]
			var up := val > base + 0.001
			lbl.text = (r[4] % val) + (" +%d%%" % roundi((val / base - 1.0) * 100.0) if up else "")
			lbl.add_theme_color_override("font_color", UiTheme.GREEN if up else UiTheme.WHITE)
	var lv := Profile.level()
	_level_lbl.text = str(lv.level)
	_profile_name.text = Online.player_name if Online.player_name != "" else tr("Kaptan adını yaz")
	_profile_name.add_theme_color_override("font_color", UiTheme.WHITE if Online.player_name != "" else UiTheme.YELLOW)
	_xp_bar.value = lv.frac * 100.0
	_xp_lbl.text = tr("%d / %d XP") % [lv.into, lv.need]
	if _ship_node == null or _ship_node.get_meta("cls", "") != Profile.cls or _ship_node.get_meta("paint", "") != Profile.paint:
		_set_boat()
		_ship_node.set_meta("cls", Profile.cls)
	if _hull_shown != _hull_text():
		_hull_shown = _hull_text()
		ModelLib.set_hull_name(_ship_node, _hull_shown)
		for t in _thumbs:
			ModelLib.set_hull_name(t[1], _hull_shown)
			(t[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
