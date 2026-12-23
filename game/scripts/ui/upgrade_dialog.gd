class_name UpgradeDialog
extends UiDialog
## Tekne geliştirme (motor, gövde, vinç; 5 kademe) ve gövde boyaları. Geliştirmeler bütün römorkörlere işler.

var _coins_holder: HBoxContainer

func _init() -> void:
	title = "GELİŞTİR"
	panel_size = Vector2(1500, 0)

func _head_extra(h: HBoxContainer) -> void:
	_coins_holder = HBoxContainer.new()
	_coins_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_coins_holder)

func _build(c: VBoxContainer) -> void:
	for ch in _coins_holder.get_children():
		ch.queue_free()
	_coins_holder.add_child(UiDialog.coin_pill(Profile.coins, 38))
	var sub := UiTheme.label("Geliştirmeler bütün römorkörlerine işler", 24, Color(1, 1, 1, 0.65))
	c.add_child(sub)
	for u in Economy.UPGRADE_ORDER:
		var d: Dictionary = Economy.UPGRADES[u]
		var lv := int(Profile.upgrades.get(u, 0))
		var card := UiDialog.card()
		c.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 22)
		card.add_child(h)
		var ic := UiDialog.icon(d.icon, UiTheme.YELLOW, 64)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 6)
		h.add_child(tv)
		var nh := HBoxContainer.new()
		nh.add_theme_constant_override("separation", 16)
		tv.add_child(nh)
		nh.add_child(UiTheme.label(Loc.up(tr(d.name)), 34, UiTheme.WHITE, true))
		nh.add_child(UiTheme.label(tr("KADEME %d / %d") % [lv, Economy.UPGRADE_MAX], 26, UiTheme.YELLOW, true))
		tv.add_child(UiTheme.label(d.desc, 24, Color(1, 1, 1, 0.7)))
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 8)
		tv.add_child(pips)
		for i in Economy.UPGRADE_MAX:
			var pp := PanelContainer.new()
			pp.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.YELLOW if i < lv else Color(1, 1, 1, 0.15), 8))
			pp.custom_minimum_size = Vector2(70, 16)
			pips.add_child(pp)
		var cost := Economy.upgrade_cost(lv)
		if cost < 0:
			var mx := UiTheme.label("EN ÜST", 30, UiTheme.GREEN, true)
			mx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(mx)
		else:
			var can := Profile.coins >= cost
			var b := UiTheme.button("", UiTheme.GREEN if can else UiTheme.NAVY_LIGHT, 32, Vector2(260, 112))
			var bh := UiDialog.coin_pill(cost, 34)
			bh.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			bh.grow_horizontal = Control.GROW_DIRECTION_BOTH
			bh.grow_vertical = Control.GROW_DIRECTION_BOTH
			b.add_child(bh)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var uid: String = u
			b.pressed.connect(func():
				if Profile.buy_upgrade(uid):
					Sfx.play("levelup", -4.0)
					Sfx.haptic(40, 0.8)
				else:
					Sfx.play("beep", -6.0)
					Ads.notice(tr("Yeterli paran yok"))
				refresh())
			h.add_child(b)
	# boyalar
	c.add_child(UiTheme.label("GÖVDE BOYASI", 30, UiTheme.WHITE, true))
	# tek satır, yana kaydırılır: standart boyalar + kazanılmış sezon boyaları (sezon boyaları başta)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, 204)
	c.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	sc.add_child(row)
	for p in Season.PAINTS:
		if Profile.owned_paints.has(p[0]):
			row.add_child(_swatch([p[0], p[1], p[2], 0]))
	for p in Economy.PAINTS:
		row.add_child(_swatch(p))

func _swatch(p: Array) -> Control:
	var id: String = p[0]
	var owned := Profile.owned_paints.has(id)
	var sel := Profile.paint == id
	var b := Button.new()
	b.custom_minimum_size = Vector2(224, 186)
	b.focus_mode = Control.FOCUS_NONE
	var sb := UiTheme.box(Color(1, 1, 1, 0.07), 22)
	if sel:
		for k in ["left", "right", "top", "bottom"]:
			sb.set("border_width_" + k, 5)
		sb.border_color = UiTheme.YELLOW
	for k in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(k, sb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var dot := PanelContainer.new()
	var dsb := UiTheme.box(p[2], 32)
	dsb.border_color = Color(1, 1, 1, 0.6)
	for k in ["left", "right", "top", "bottom"]:
		dsb.set("border_width_" + k, 3)
	dot.add_theme_stylebox_override("panel", dsb)
	dot.custom_minimum_size = Vector2(64, 64)
	dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(dot)
	var nl := UiTheme.label(p[1], 18, Color(1, 1, 1, 0.8), true)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.custom_minimum_size = Vector2(212, 0)
	v.add_child(nl)
	if owned:
		var s := UiTheme.label("SEÇİLİ" if sel else "SEÇ", 20, UiTheme.YELLOW if sel else UiTheme.WHITE, true)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	elif int(p[3]) > 0:
		var cp := UiDialog.coin_pill(int(p[3]), 22)
		cp.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(cp)
	else:
		var lk := UiTheme.label(tr("SEVİYE %d") % Economy.unlock_level("paint", id), 20, UiTheme.YELLOW, true)
		lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lk)
	b.pressed.connect(func():
		if Profile.owned_paints.has(id):
			Profile.paint = id
			Profile.save()
			Sfx.play("select", -6.0)
		elif int(p[3]) > 0:
			if Profile.buy_paint(id):
				Sfx.play("levelup", -4.0)
			else:
				Sfx.play("beep", -6.0)
				Ads.notice(tr("Yeterli paran yok"))
		else:
			Ads.notice(tr("SEVİYE %d'de açılır") % Economy.unlock_level("paint", id))
		refresh())
	return b
