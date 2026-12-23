class_name QuestsDialog
extends UiDialog
## Günlük giriş ödülü (7 günlük seri) ve günün 3 görevi.

var _coins_holder: HBoxContainer

func _init() -> void:
	title = "GÖREVLER"
	panel_size = Vector2(1500, 0)

func _head_extra(h: HBoxContainer) -> void:
	_coins_holder = HBoxContainer.new()
	_coins_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_coins_holder)

func _build(c: VBoxContainer) -> void:
	for ch in _coins_holder.get_children():
		ch.queue_free()
	_coins_holder.add_child(UiDialog.coin_pill(Profile.coins, 38))
	# günlük ödül
	var st := Profile.daily_status()
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 12)
	c.add_child(dh)
	var dt := UiTheme.label("GÜNLÜK ÖDÜL", 30, UiTheme.WHITE, true)
	dt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dt)
	dh.add_child(UiTheme.label("Her gün gir, ödül büyüsün", 24, Color(1, 1, 1, 0.6)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	c.add_child(row)
	for i in Quests.DAILY.size():
		var taken: bool = i < int(st.day) or (i == int(st.day) and not st.can)
		var today: bool = i == int(st.day) and st.can
		var cell := UiDialog.card(UiTheme.GREEN.darkened(0.45) if taken else (Color(1, 0.82, 0.25, 0.25) if today else Color(1, 1, 1, 0.07)), 20)
		cell.custom_minimum_size = Vector2(0, 130)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cell)
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(cv)
		var dl := UiTheme.label(tr("%d. GÜN") % (i + 1), 22, UiTheme.YELLOW if today else Color(1, 1, 1, 0.7), true)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(dl)
		var ic := UiDialog.icon("gift" if i == Quests.DAILY.size() - 1 else "coin", UiTheme.YELLOW, 44)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(ic)
		var al := UiTheme.label(("✓" if taken else str(Quests.DAILY[i])), 28, UiTheme.WHITE, true)
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		al.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cv.add_child(al)
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 18)
	c.add_child(bh)
	if st.can:
		var take := UiTheme.button(tr("AL  +%d") % int(st.amount), UiTheme.GREEN, 34, Vector2(300, 112))
		take.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		take.pressed.connect(func():
			Profile.claim_daily(false)
			Notify.after_claim()
			Sfx.play("levelup", -6.0)
			refresh())
		bh.add_child(take)
		if Profile.offer_left("daily_double") > 0:
			var dbl := UiDialog.offer_button(tr("2 KAT AL  +%d") % (int(st.amount) * 2), UiTheme.PURPLE, Vector2(400, 112), 32)
			dbl.pressed.connect(func():
				dbl.disabled = true
				if await Ads.rewarded("daily_double"):
					Profile.claim_daily(true)
					Notify.after_claim()
					Sfx.play("levelup", -6.0)
				refresh())
			bh.add_child(dbl)
	else:
		bh.add_child(UiTheme.label(tr("Yarın %d. gün ödülü seni bekliyor") % ((int(st.day) + 1) % Quests.DAILY.size() + 1), 26, Color(1, 1, 1, 0.7), true))
	# görevler
	var qh := HBoxContainer.new()
	c.add_child(qh)
	var qt := UiTheme.label("GÜNÜN GÖREVLERİ", 30, UiTheme.WHITE, true)
	qt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qh.add_child(qt)
	var now := Time.get_datetime_dict_from_system()
	var mins_left: int = (23 - int(now.hour)) * 60 + (59 - int(now.minute))
	qh.add_child(UiTheme.label(tr("Yenilenmesine %d sa %d dk") % [mins_left / 60, mins_left % 60], 24, Color(1, 1, 1, 0.6)))
	Profile.ensure_quests()
	for i in Profile.quest_list.size():
		var q: Dictionary = Profile.quest_list[i]
		var d := Quests.def(q.id)
		var card := UiDialog.card()
		c.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 20)
		card.add_child(h)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 6)
		h.add_child(tv)
		var tl := UiTheme.label(Quests.text(q.id), 30, UiTheme.WHITE, true)
		tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tv.add_child(tl)
		var ph := HBoxContainer.new()
		ph.add_theme_constant_override("separation", 14)
		tv.add_child(ph)
		var bar := UiTheme.bar(UiTheme.GREEN, Vector2(520, 20))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.value = float(q.prog) / float(d.goal) * 100.0
		ph.add_child(bar)
		var pl := UiTheme.label("%d / %d" % [int(q.prog), int(d.goal)], 24, Color(1, 1, 1, 0.75), true)
		pl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		ph.add_child(pl)
		if q.claimed:
			var ok := UiTheme.label("ALINDI ✓", 30, UiTheme.GREEN, true)
			ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(ok)
		elif int(q.prog) >= int(d.goal):
			var b := UiTheme.button(tr("AL  +%d") % int(d.coins), UiTheme.GREEN, 30, Vector2(250, 100))
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			var qi := i
			b.pressed.connect(func():
				if Profile.claim_quest(qi) > 0:
					Sfx.play("levelup", -6.0)
				refresh())
			h.add_child(b)
		else:
			var rw := UiDialog.coin_pill(int(d.coins), 30)
			rw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(rw)
