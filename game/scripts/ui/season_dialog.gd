class_name SeasonDialog
extends UiDialog
## Aylık sezon yolu ve haftalık lig ödülü (ADR-0040).

func _init() -> void:
	title = "SEZON"
	panel_size = Vector2(1660, 0)

func _build(c: VBoxContainer) -> void:
	Profile.ensure_season()
	Profile.ensure_week()
	var sp := Season.paint_of(Profile.season_id)
	var step := Season.step_of(Profile.season_pts)
	# --- sezon
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	c.add_child(top)
	var dot := PanelContainer.new()
	var sb := UiTheme.box(sp[2], 45)
	for k in ["left", "right", "top", "bottom"]:
		sb.set("border_width_" + k, 5)
	sb.border_color = UiTheme.WHITE
	dot.add_theme_stylebox_override("panel", sb)
	dot.custom_minimum_size = Vector2(90, 90)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(dot)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	top.add_child(tv)
	var nl := UiTheme.label(tr("Bu ayın boyası: %s") % tr(sp[1]), 36, UiTheme.WHITE, true)
	nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tv.add_child(nl)
	tv.add_child(UiTheme.label("Maç oyna, puan topla. Boya yalnız bu ay kazanılır, sonra hep senindir.", 24, Color(1, 1, 1, 0.7)))
	var dl := UiTheme.label(tr("%d gün kaldı") % Season.days_left(), 30, UiTheme.YELLOW, true)
	dl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(dl)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 18)
	c.add_child(bh)
	var bar := UiTheme.bar(UiTheme.PURPLE, Vector2(1200, 24))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value = clampf(float(Profile.season_pts) / float(Season.STEPS * Season.STEP_POINTS), 0.0, 1.0) * 100.0
	bh.add_child(bar)
	bh.add_child(UiTheme.label(tr("%d / %d puan") % [mini(Profile.season_pts, Season.STEPS * Season.STEP_POINTS), Season.STEPS * Season.STEP_POINTS], 26, Color(1, 1, 1, 0.8), true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	c.add_child(row)
	for i in range(1, Season.STEPS + 1):
		var got := i <= step
		var last := i == Season.STEPS
		var cell := UiDialog.card(UiTheme.GREEN.darkened(0.5) if got else (Color(1, 0.82, 0.25, 0.25) if i == step + 1 else Color(1, 1, 1, 0.07)), 18)
		cell.custom_minimum_size = Vector2(0, 170)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(cell.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 6
		(cell.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 6
		row.add_child(cell)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(v)
		var a := UiTheme.label(str(i), 24, UiTheme.YELLOW if i == step + 1 else Color(1, 1, 1, 0.7), true)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(a)
		var ic := UiDialog.icon("flag" if last else "coin", sp[2].lightened(0.15) if last else UiTheme.YELLOW, 46)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var b := UiTheme.label("✓" if got else (tr("BOYA") if last else str(Season.COINS[i - 1])), 24, UiTheme.WHITE, true)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(b)
	# --- haftalık lig ödülü
	var lg := Economy.league(Profile.trophies)
	var card := UiDialog.card(Color(lg.color.r, lg.color.g, lg.color.b, 0.18), 24)
	c.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	card.add_child(h)
	h.add_child(UiDialog.icon("trophy", lg.color, 70))
	var wv := VBoxContainer.new()
	wv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wv.add_theme_constant_override("separation", 2)
	h.add_child(wv)
	wv.add_child(UiTheme.label("HAFTALIK LİG ÖDÜLÜ", 32, UiTheme.WHITE, true))
	if Profile.week_reward > 0:
		wv.add_child(UiTheme.label("Geçen haftanın ödülü hazır", 26, UiTheme.GREEN, true))
		var tk := UiTheme.button(tr("AL  +%d") % Profile.week_reward, UiTheme.GREEN, 34, Vector2(280, 112))
		tk.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tk.pressed.connect(func():
			Profile.claim_week()
			Sfx.play("levelup", -6.0)
			refresh())
		h.add_child(tk)
	else:
		var left := Maps.event_seconds_left()
		wv.add_child(UiTheme.label(tr("Bu hafta %d / %d maç · %d gün %d sa sonra dağıtılır") % [mini(Profile.week_matches, Season.WEEK_MATCHES), Season.WEEK_MATCHES, left / 86400, (left % 86400) / 3600], 26, Color(1, 1, 1, 0.8)))
		var pv := UiDialog.coin_pill(Season.WEEK_COINS[int(lg.index)], 38)
		pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pv)
