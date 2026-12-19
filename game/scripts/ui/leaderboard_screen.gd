class_name LeaderboardScreen
extends Control
## Online sıralama: Haftalık / Tüm zamanlar, 100'erli sayfalar, "Benim sıram".

signal back

var _weekly := true
var _rows: Array = []
var _list: VBoxContainer
var _scroll: ScrollContainer
var _status: Label
var _me: Label
var _more: Button
var _tab_w: Button
var _tab_a: Button
var _loading := false
var _my_row: Control = null
var _gen := 0

static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.theme()
	var bg := ColorRect.new()
	bg.color = UiTheme.NAVY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := UiTheme.safe_margins(get_viewport())
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = m.left
	root.offset_right = -m.right
	root.offset_top = m.top
	root.offset_bottom = -m.bottom
	root.add_theme_constant_override("separation", 16)
	add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	root.add_child(top)
	var bk := IconButton.make("back", UiTheme.NAVY_LIGHT, Vector2(100, 100))
	bk.pressed.connect(func(): back.emit())
	top.add_child(bk)
	var t := UiTheme.label("SIRALAMA", 72, UiTheme.YELLOW, true, 16)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var g := ButtonGroup.new()
	_tab_w = _tab("HAFTALIK", g, true)
	_tab_w.toggled.connect(func(on): if on: _switch(true))
	top.add_child(_tab_w)
	_tab_a = _tab("TÜM ZAMANLAR", g, false)
	_tab_a.toggled.connect(func(on): if on: _switch(false))
	top.add_child(_tab_a)

	var head := _row_box(Color(0, 0, 0, 0))
	_fill_row(head, "#", tr("AD"), tr("GEMİ"), "", tr("PUAN"), Color(1, 1, 1, 0.55), 26)
	root.add_child(head)

	var card := PanelContainer.new()
	var csb := UiTheme.box(Color(0.04, 0.12, 0.21), 28)
	csb.content_margin_left = 8
	csb.content_margin_right = 8
	card.add_theme_stylebox_override("panel", csb)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(card)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 4)
	_scroll.add_child(lv)
	_status = UiTheme.label("", 36, Color(1, 1, 1, 0.7))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_status)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	lv.add_child(_list)
	_more = UiTheme.button("DAHA FAZLA GÖSTER", UiTheme.NAVY_LIGHT, 34, Vector2(0, 96))
	_more.visible = false
	_more.pressed.connect(func(): _load_more())
	lv.add_child(_more)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 20)
	root.add_child(bottom)
	_me = UiTheme.label("", 36, UiTheme.WHITE, true)
	_me.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_me.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(_me)
	var nm := UiTheme.button("ADIMI DEĞİŞTİR", UiTheme.NAVY_LIGHT, 32, Vector2(340, 96))
	nm.pressed.connect(_rename)
	bottom.add_child(nm)
	var mine := UiTheme.button("BENİM SIRAM", UiTheme.ORANGE, 36, Vector2(360, 96))
	mine.pressed.connect(_find_me)
	bottom.add_child(mine)
	Online.name_changed.connect(_reload)
	_reload()

func _tab(text: String, g: ButtonGroup, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = g
	b.button_pressed = on
	b.custom_minimum_size = Vector2(0, 100)
	UiTheme.style_button(b, UiTheme.NAVY_LIGHT, 34)
	var sel := UiTheme.box(UiTheme.YELLOW, 28, 10, UiTheme.YELLOW.darkened(0.35))
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_color_override("font_pressed_color", UiTheme.NAVY)
	b.add_theme_color_override("font_hover_pressed_color", UiTheme.NAVY)
	return b

func _path() -> String:
	return "lb/wk/" + Online.week_id() if _weekly else "lb/all"

func _switch(weekly: bool) -> void:
	if weekly == _weekly:
		return
	_weekly = weekly
	_reload()

func _reload() -> void:
	_gen += 1
	_rows.clear()
	_my_row = null
	for c in _list.get_children():
		c.queue_free()
	_more.visible = false
	_status.text = "Yükleniyor…"
	_status.visible = true
	_update_me()
	await _load_more()

func _load_more() -> void:
	if _loading:
		return
	_loading = true
	var gen := _gen
	var below: int = _rows.back().s if not _rows.is_empty() else -1
	var got: Array = await Online.fetch(_path(), below)
	_loading = false
	if gen != _gen or not is_instance_valid(self):
		return
	if got.size() == 1 and got[0] == null:
		_status.text = "Bağlantı kurulamadı. İnternetini kontrol et."
		_status.visible = true
		return
	var seen := {}
	for r in _rows:
		seen[r.uid] = true
	var added := 0
	for r in got:
		if seen.has(r.uid):
			continue
		_rows.append(r)
		_add_row(_rows.size(), r)
		added += 1
	_status.visible = _rows.is_empty()
	if _rows.is_empty():
		_status.text = "Bu hafta henüz kimse yok. İlk sen ol!" if _weekly else "Henüz kimse yok. İlk sen ol!"
	_more.visible = got.size() >= Online.PAGE and added > 0

func _row_box(color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiTheme.box(color, 16)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	return p

func _fill_row(p: PanelContainer, rank: String, name: String, cls: String, diff: String, score: String, col: Color, fs := 36) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	var specs := [[rank, 130, HORIZONTAL_ALIGNMENT_CENTER, true], [name, 0, HORIZONTAL_ALIGNMENT_LEFT, true],
		[cls, 230, HORIZONTAL_ALIGNMENT_LEFT, false], [diff, 1, HORIZONTAL_ALIGNMENT_LEFT, false],
		[score, 230, HORIZONTAL_ALIGNMENT_RIGHT, true]]
	for s in specs:
		var l := UiTheme.label(s[0], fs, col, s[3])
		l.horizontal_alignment = s[2]
		l.clip_text = true
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if s[1] == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size = Vector2(s[1], 0)
		h.add_child(l)

func _add_row(rank: int, r: Dictionary) -> void:
	var mine: bool = r.uid == Online.uid and Online.uid != ""
	var hid: bool = Online.hidden.has(r.uid)
	var bgc := UiTheme.YELLOW if mine else (Color(1, 1, 1, 0.06) if rank % 2 == 0 else Color(0, 0, 0, 0))
	var p := _row_box(bgc)
	var col := UiTheme.NAVY if mine else UiTheme.WHITE
	var cls_id: String = ShipClasses.ORDER[clampi(r.c, 0, 3)]
	_fill_row(p, str(rank), tr("(gizlendi)") if hid else r.n, tr(ShipClasses.DATA[cls_id].name), "", fmt(r.s), col)
	if not mine and not hid:
		# ⚑ uygunsuz adı bildir / gizle (App Store 1.2: kullanıcı içeriği için bildirme ve engelleme)
		var fl := IconButton.make("flag", Color(0, 0, 0, 0), Vector2(64, 56))
		fl.icon_color = Color(1, 1, 1, 0.35)
		fl.icon_scale = 0.22
		var uid_: String = r.uid
		var nm: String = r.n
		fl.pressed.connect(func(): _ask_report(uid_, nm))
		(p.get_child(0) as HBoxContainer).add_child(fl)
	else:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(64, 56)
		(p.get_child(0) as HBoxContainer).add_child(sp)
	if rank <= 3 and not mine:
		var lbl: Label = p.get_child(0).get_child(0)
		lbl.add_theme_color_override("font_color", [UiTheme.YELLOW, Color("c9d6df"), Color("e0955a")][rank - 1])
	_list.add_child(p)
	if mine:
		_my_row = p

func _update_me() -> void:
	var best: int = int(Online.best_week.get(Online.week_id(), 0)) if _weekly else Online.best_all
	if Online.player_name == "":
		_me.text = "Sıralamaya girmek için bir maç bitir ve ad seç."
	elif best <= 0:
		_me.text = tr("%s · %s skorun yok") % [Online.player_name, tr("bu hafta") if _weekly else tr("henüz")]
	else:
		_me.text = tr("%s · en iyi skorun %s") % [Online.player_name, fmt(best)]
		var gen := _gen
		var rk: int = await Online.rank_of(_path(), best)
		if gen == _gen and is_instance_valid(self) and rk > 0:
			_me.text = tr("%s · %d. sıra · %s puan") % [Online.player_name, rk, fmt(best)] if rk <= Online.RANK_CAP else tr("%s · %d+ · %s puan") % [Online.player_name, Online.RANK_CAP, fmt(best)]

func _find_me() -> void:
	var tries := 0
	while _my_row == null and _more.visible and tries < 20:
		await _load_more()
		tries += 1
	if _my_row != null:
		await get_tree().process_frame
		_scroll.ensure_control_visible(_my_row)
		_scroll.scroll_vertical = int(maxf(0.0, _my_row.position.y - _scroll.size.y * 0.4))

func _ask_report(target: String, name: String) -> void:
	var d := Control.new()
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.add_child(cc)
	var pn := UiTheme.panel()
	pn.custom_minimum_size = Vector2(820, 0)
	cc.add_child(pn)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	pn.add_child(v)
	var t := UiTheme.label(tr("\"%s\" adını bildir?") % name, 44, UiTheme.YELLOW, true)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(t)
	var info := UiTheme.label("Uygunsuz ya da hakaret içeren adları bildir. Ad senin listende gizlenir, biz de inceleriz.", 30, Color(1, 1, 1, 0.8))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var no := UiTheme.button("VAZGEÇ", UiTheme.NAVY_LIGHT, 38, Vector2(280, 100))
	no.pressed.connect(func(): d.queue_free())
	h.add_child(no)
	var hide_b := UiTheme.button("SADECE GİZLE", UiTheme.NAVY_LIGHT, 34, Vector2(320, 100))
	hide_b.pressed.connect(func():
		Online.hide(target)
		d.queue_free()
		_reload())
	h.add_child(hide_b)
	var yes := UiTheme.button("BİLDİR", UiTheme.RED, 38, Vector2(280, 100))
	yes.pressed.connect(func():
		d.queue_free()
		await Online.report(target, name)
		_reload())
	h.add_child(yes)
	add_child(d)

func _rename() -> void:
	var d := NameDialog.new()
	add_child(d)
