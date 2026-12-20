class_name LeagueDialog
extends UiDialog
## Ligler: kupa sınırları, şu anki lig ve rakip zorluğu.

func _init() -> void:
	title = "LİGLER"
	panel_size = Vector2(1300, 0)

func _build(c: VBoxContainer) -> void:
	var lg := Economy.league(Profile.trophies)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	c.add_child(top)
	top.add_child(UiDialog.icon("trophy", lg.color, 64))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -6)
	top.add_child(tv)
	var tl := UiTheme.label(tr("%d KUPA") % Profile.trophies, 44, UiTheme.WHITE, true)
	tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tv.add_child(tl)
	tv.add_child(UiTheme.label(tr("En yüksek: %d") % Profile.best_trophies, 24, Color(1, 1, 1, 0.6)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	if int(lg.next) > 0:
		var nv := VBoxContainer.new()
		nv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(nv)
		nv.add_child(UiTheme.label(tr("Sonraki lige %d kupa") % (int(lg.next) - Profile.trophies), 26, UiTheme.YELLOW, true))
		var bar := UiTheme.bar(lg.color, Vector2(360, 18))
		bar.value = float(lg.frac) * 100.0
		nv.add_child(bar)
	var info := UiTheme.label("İlk 4 kupa kazandırır, son sıralar kupa kaybettirir (Bronz ligde kayıp yok). Lig yükseldikçe rakipler zorlaşır, puanın da artar.", 24, Color(1, 1, 1, 0.75))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(info)
	var diff_names := ["Kolay rakipler", "Orta rakipler", "Zor rakipler"]
	for i in Economy.LEAGUES.size():
		var L: Array = Economy.LEAGUES[i]
		var cur: bool = i == int(lg.index)
		var card := UiDialog.card(Color(L[2].r, L[2].g, L[2].b, 0.25) if cur else Color(1, 1, 1, 0.06), 20)
		c.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		card.add_child(h)
		h.add_child(UiDialog.icon("trophy", L[2], 40))
		var nl := UiTheme.label(Loc.up(tr(L[0])), 32, L[2], true)
		nl.custom_minimum_size = Vector2(220, 0)
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.add_child(nl)
		var ml := UiTheme.label(tr("%d+ kupa") % int(L[1]), 26, UiTheme.WHITE, true)
		ml.custom_minimum_size = Vector2(220, 0)
		ml.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.add_child(ml)
		var dl := UiTheme.label(diff_names[int(L[3])], 26, Color(1, 1, 1, 0.75))
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(dl)
		if cur:
			h.add_child(UiTheme.label("BURADASIN", 24, UiTheme.YELLOW, true))
