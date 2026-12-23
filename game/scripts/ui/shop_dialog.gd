class_name ShopDialog
extends UiDialog
## Mağaza: Reklamsız paket (uygulama içi satın alma), bedava para (ödüllü reklam), geri yükleme.

var _coins_holder: HBoxContainer

func _init() -> void:
	title = "MAĞAZA"
	panel_size = Vector2(1400, 0)

func _ready() -> void:
	super._ready()
	Store.changed.connect(refresh)
	Store.refresh()

func _head_extra(h: HBoxContainer) -> void:
	_coins_holder = HBoxContainer.new()
	_coins_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_coins_holder)

func _build(c: VBoxContainer) -> void:
	for ch in _coins_holder.get_children():
		ch.queue_free()
	_coins_holder.add_child(UiDialog.coin_pill(Profile.coins, 38))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	c.add_child(row)
	# Reklamsız paket
	var ad := UiDialog.card(Color(1, 0.54, 0.12, 0.16), 28)
	ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad.custom_minimum_size = Vector2(0, 470)
	row.add_child(ad)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 12)
	ad.add_child(av)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 14)
	av.add_child(ah)
	ah.add_child(UiDialog.icon("crown", UiTheme.ORANGE, 60))
	ah.add_child(UiTheme.label("REKLAMSIZ", 46, UiTheme.WHITE, true))
	for t in ["Maç arası reklamlar tamamen kalkar", "2 kat para, kupa koruma ve günlük ödül ×2 video izlemeden alınır", "Bir kez al, bütün cihazlarında geri yükle"]:
		var lh := HBoxContainer.new()
		lh.add_theme_constant_override("separation", 12)
		av.add_child(lh)
		var ck := UiTheme.label("✓", 30, UiTheme.GREEN, true)
		ck.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		lh.add_child(ck)
		var tl := UiTheme.label(t, 26, Color(1, 1, 1, 0.85))
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lh.add_child(tl)
	var spc := Control.new()
	spc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	av.add_child(spc)
	if Profile.remove_ads:
		var own := UiTheme.label("SAHİPSİN ✓", 38, UiTheme.GREEN, true)
		own.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		av.add_child(own)
	else:
		var buy := UiTheme.button((tr("SATIN AL  %s") % Store.price) if Store.available() else tr("ŞU AN KULLANILAMIYOR"),
			UiTheme.ORANGE if Store.available() else UiTheme.NAVY_LIGHT, 36, Vector2(0, 116))
		buy.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		buy.pressed.connect(func(): Store.buy())
		av.add_child(buy)
	var rs := UiTheme.button("SATIN ALMALARI GERİ YÜKLE", UiTheme.NAVY_LIGHT, 24, Vector2(0, 104))
	rs.pressed.connect(func(): Store.restore())
	av.add_child(rs)
	# bedava para
	var fc := UiDialog.card(Color(0.3, 0.85, 0.4, 0.14), 28)
	fc.custom_minimum_size = Vector2(460, 470)
	row.add_child(fc)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 14)
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	fc.add_child(fv)
	var gi := UiDialog.icon("coin", UiTheme.YELLOW, 110)
	gi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fv.add_child(gi)
	var fl := UiTheme.label(tr("BEDAVA %d PARA") % Economy.FREE_COINS, 40, UiTheme.WHITE, true)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fv.add_child(fl)
	var left := Profile.offer_left("free_coins")
	var ll := UiTheme.label(tr("Bugün kalan: %d / %d") % [left, int(Economy.OFFER_LIMITS.free_coins)], 26, Color(1, 1, 1, 0.7))
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(ll)
	if left > 0:
		var b := UiDialog.offer_button("AL" if Profile.remove_ads else "İZLE VE AL", UiTheme.GREEN, Vector2(340, 116), 34)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			b.disabled = true
			if await Ads.rewarded("free_coins"):
				Profile.coins += Economy.FREE_COINS
				Profile.save()
				Sfx.play("levelup", -6.0)
			refresh())
		fv.add_child(b)
	else:
		var tm := UiTheme.label("Yarın yenilenir", 28, UiTheme.YELLOW, true)
		tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fv.add_child(tm)
