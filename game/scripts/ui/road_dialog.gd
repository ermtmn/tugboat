class_name RoadDialog
extends UiDialog
## Ödül yolu: her seviyenin ödülü (römorkör, güçlendirme, liman, boya ya da para) yatay şeritte.

func _init() -> void:
	title = "ÖDÜL YOLU"
	panel_size = Vector2(1700, 0)

func _build(c: VBoxContainer) -> void:
	var lv := Profile.level()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	c.add_child(top)
	top.add_child(UiTheme.label(tr("SEVİYE %d") % lv.level, 36, UiTheme.YELLOW, true))
	var bar := UiTheme.bar(UiTheme.YELLOW, Vector2(500, 24))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value = lv.frac * 100.0
	top.add_child(bar)
	top.add_child(UiTheme.label(tr("%d / %d XP") % [lv.into, lv.need], 26, Color(1, 1, 1, 0.7)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(UiTheme.label("Maç oyna, XP topla, ödülleri aç", 24, Color(1, 1, 1, 0.6)))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 380)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.add_child(sc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	sc.add_child(row)
	var cur_card: Control = null
	for L in range(2, Economy.ROAD_LEN + 1):
		var r := Economy.reward_at(L)
		var got: bool = L <= lv.level
		var next: bool = L == lv.level + 1
		var big: bool = r.type != "coins"
		var col := UiTheme.GREEN.darkened(0.5) if got else (Color(1, 0.82, 0.25, 0.28) if next else Color(1, 1, 1, 0.07))
		var card := UiDialog.card(col, 24)
		card.custom_minimum_size = Vector2(230 if big else 170, 340)
		row.add_child(card)
		if next:
			cur_card = card
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 10)
		card.add_child(v)
		var ll := UiTheme.label(str(L), 44, UiTheme.YELLOW if next else UiTheme.WHITE, true)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(ll)
		var icc := UiTheme.YELLOW
		if r.type == "paint":
			icc = Economy.paint(r.id)[2].lightened(0.15)
		elif r.type == "map":
			icc = Maps.get_map(r.id).color
		elif r.type == "class":
			icc = ShipClasses.DATA[r.id].role_color
		var ic := UiDialog.icon(Economy.reward_icon(r), icc, 84 if big else 60)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var tl := UiTheme.label(Economy.reward_text(r), 24 if big else 26, UiTheme.WHITE, true)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(180 if big else 130, 0)
		tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(tl)
		var stt := UiTheme.label("AÇILDI ✓" if got else ("SIRADAKİ" if next else ""), 22, UiTheme.GREEN if got else UiTheme.YELLOW, true)
		stt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(stt)
	if cur_card != null:
		_scroll_to.call_deferred(sc, cur_card)

func _scroll_to(sc: ScrollContainer, card: Control) -> void:
	await get_tree().process_frame
	sc.scroll_horizontal = int(maxf(card.position.x - 260.0, 0.0))
