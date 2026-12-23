extends Node
## Sanal oyuncu (--robot <maç sayısı>): arayüzü gerçek dokunuş olaylarıyla kullanır, yalnız ekranda
## gördüğü rakiplere insan gecikmesiyle tepki verir; takıldığı ve hoşlanmayacağı yerleri "R|" satırlarıyla yazar.

const PT := 1080.0 / 390.0          ## tuval birimi / iPhone puntosu (390 pt yükseklik)
var t := 0.0
var rng := RandomNumberGenerator.new()
var shots := ""
var skill := 1.0
var seen_ui := {}

func out(kind: String, msg: String) -> void:
	print("R|%s|%.1f|%s" % [kind, t, msg])

func _ready() -> void:
	process_priority = -10
	rng.seed = 7
	var a := OS.get_cmdline_user_args()
	if "--robotseed" in a:
		rng.seed = int(a[a.find("--robotseed") + 1])
	if "--robotshots" in a:
		shots = a[a.find("--robotshots") + 1]
	# başsız kipte --resolution yok sayılıyor (kare ekran çıkıyordu): telefon/iPad boyutunu biz veririz
	var sz := Vector2i(2532, 1170)
	if "--robotsize" in a:
		var q: PackedStringArray = a[a.find("--robotsize") + 1].split("x")
		sz = Vector2i(int(q[0]), int(q[1]))
	if DisplayServer.get_name() == "headless":
		get_window().size = sz
	_run(int(a[a.find("--robot") + 1]))

func _process(d: float) -> void:
	t += d

func wait(s: float) -> void:
	var e := t + s
	while t < e:
		await get_tree().process_frame

func main() -> Node:
	return get_tree().root.get_node("Main")

func scr() -> Node:
	return main().current

func snap(n: String) -> void:
	if shots != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, n])

# ------------------------------------------------------------------ parmak

func to_win(p: Vector2) -> Vector2:
	return get_tree().root.get_screen_transform() * p

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = to_win(p)
	e.pressed = down
	Input.parse_input_event(e)

func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to_win(p)
	Input.parse_input_event(e)

func finger(i: int, p: Vector2) -> void:
	touch(i, p, true)
	await wait(0.09)
	touch(i, p, false)
	await get_tree().process_frame

func all_ctl(root: Node) -> Array:
	return root.find_children("*", "Control", true, false).filter(func(c): return c.is_visible_in_tree() and not c.is_queued_for_deletion())

func label_of(b: Control) -> String:
	if b is Button and b.text != "":
		return b.tr(b.text).strip_edges()
	var s := PackedStringArray()
	for l in b.find_children("*", "Label", true, false):
		s.append(l.tr(l.text))
	return " ".join(s)

func find_btn(txt: String) -> BaseButton:
	var hit: BaseButton = null
	for c in all_ctl(get_tree().root):
		if c is BaseButton and not c.disabled and label_of(c).contains(txt):
			hit = c
	return hit

func find_icon(id: String) -> BaseButton:
	var hit: BaseButton = null
	for c in all_ctl(get_tree().root):
		if c is IconButton and c.icon_id == id:
			hit = c
	return hit

## İnsan gibi: düğmenin ortasına yakın bir yere basar; düğme tepki vermezse not eder
func tap(b: BaseButton, what: String) -> bool:
	if b == null:
		out("YOK", "düğme bulunamadı: " + what)
		return false
	var r := b.get_global_rect()
	var p := r.get_center() + Vector2(rng.randf_range(-0.25, 0.25) * r.size.x, rng.randf_range(-0.25, 0.25) * r.size.y)
	if not get_viewport().get_visible_rect().has_point(p):
		out("HATA", "düğme ekran dışında: %s %s" % [what, r])
	var st := {"ok": false}
	var cb := func(): st.ok = true
	b.pressed.connect(cb)
	await finger(0, p)
	await wait(0.05)
	if is_instance_valid(b) and b.pressed.is_connected(cb):
		b.pressed.disconnect(cb)
	if not st.ok:
		out("HATA", "dokunuş işlemedi: " + what)
	return st.ok

# ------------------------------------------------------------------ ekran denetimi

func audit(screen: String) -> void:
	await get_tree().process_frame
	if seen_ui.has(screen):
		return
	seen_ui[screen] = true
	var vr := get_viewport().get_visible_rect()
	var small := []
	var tiny := []
	var off := []
	var clip := []
	for c in all_ctl(get_tree().root):
		var r: Rect2 = c.get_global_rect()
		if c is Label and c.text.strip_edges() != "":
			var fs: float = c.get_theme_font_size("font_size") * c.get_global_transform().get_scale().y
			if fs / PT < 9.5:
				small.append("%.1f:%s" % [fs / PT, c.tr(c.text).left(22)])
			var insc := false
			var up: Node = c
			while up != null and not insc:
				insc = up is ScrollContainer
				up = up.get_parent()
			if not insc and not vr.grow(2).encloses(r) and vr.intersects(r):
				off.append(c.tr(c.text).left(22))
			var par: Control = c.get_parent() as Control
			while par != null and not (par is Button or par is ScrollContainer):
				par = par.get_parent() as Control
			if par is Button and c.get_parent().name != "Dot" and not par.get_global_rect().grow(3).encloses(r):
				clip.append(c.tr(c.text).left(26))
		elif c is BaseButton and c.mouse_filter == Control.MOUSE_FILTER_STOP:
			var m := minf(r.size.x, r.size.y) / PT
			if m < 32.0:
				tiny.append("%.0fpt:%s" % [m, label_of(c).left(16)])
			var sp: Node = c
			while sp != null and not sp is ScrollContainer:
				sp = sp.get_parent()
			if sp == null and not vr.grow(2).encloses(r) and vr.intersects(r):
				off.append("[" + label_of(c).left(16) + "]")
	if not small.is_empty():
		small.sort()
		out("KÜÇÜKYAZI", "%s (%d): %s" % [screen, small.size(), ", ".join(small.slice(0, 7))])
	if not tiny.is_empty():
		out("KÜÇÜKDÜĞME", "%s (%d): %s" % [screen, tiny.size(), ", ".join(tiny.slice(0, 8))])
	if not off.is_empty():
		out("TAŞMA", "%s ekrandan: %s" % [screen, ", ".join(off.slice(0, 8))])
	if not clip.is_empty():
		out("TAŞMA", "%s düğmeden: %s" % [screen, ", ".join(clip.slice(0, 8))])
	await snap(screen)

# ------------------------------------------------------------------ oturum

func _run(n: int) -> void:
	await get_tree().process_frame
	out("EKRAN", "tuval %s, pencere %s" % [get_viewport().get_visible_rect().size, get_window().size])
	await wait(1.5)
	for k in n:
		if not (scr() is MenuScreen or scr() is GameScene):
			out("HATA", "beklenmeyen ekran")
			break
		if scr() is MenuScreen:
			await lobby(k)
		var g = scr()
		if not (g is GameScene):
			out("HATA", "maç başlamadı")
			break
		await play(g, k)
		await finish(g, k)
	out("BİTTİ", "oturum %.0f sn, seviye %d, kupa %d, para %d" % [t, Profile.level().level, Profile.trophies, Profile.coins])
	get_tree().quit()

func visit(txt: String, screen: String) -> void:
	if not await tap(find_btn(txt), txt):
		return
	await wait(0.6)
	await audit(screen)

func close_dlg(screen: String) -> void:
	await wait(rng.randf_range(0.4, 1.0))
	await tap(find_icon("close"), "kapat " + screen)
	await wait(0.4)

func lobby(k: int) -> void:
	await wait(0.8)
	await name_dialog()
	await audit("lobi_ilk" if k == 0 else "lobi")
	if k == 1:
		await visit(tr("SEZON"), "sezon"); await close_dlg("sezon")
		await visit(tr("ÖDÜL YOLU"), "odul_yolu"); await close_dlg("odul_yolu")
		await visit(tr("MAĞAZA"), "magaza"); await close_dlg("magaza")
		await visit(tr("HARİTA"), "harita"); await close_dlg("harita")
		await visit(tr("LİG"), "ligler"); await close_dlg("ligler")
		await visit(tr("RÖMORKÖR SEÇ"), "secim")
		await tap(find_btn(tr("TAMAM")), "TAMAM"); await wait(0.5)
		if find_icon("settings") != null:
			await tap(find_icon("settings"), "ayarlar"); await wait(0.5); await audit("ayarlar"); await close_dlg("ayarlar")
	if k >= 1:
		await visit(tr("GÖREVLER"), "gorevler")
		for i in 5:
			var b := find_btn(tr("AL  +%d").split("%")[0].strip_edges())
			if b == null or b.disabled or not label_of(b).contains("+"):
				break
			await tap(b, "ödül al"); await wait(0.5)
		await close_dlg("gorevler")
		await visit(tr("GELİŞTİR"), "gelistir")
		for u in Economy.UPGRADE_ORDER:
			var c := Economy.upgrade_cost(int(Profile.upgrades[u]))
			if c > 0 and Profile.coins >= c:
				var b2 := find_btn(UiDialog._fmt(c))
				if b2 != null:
					var lv: int = Profile.upgrades[u]
					await tap(b2, "geliştir " + u); await wait(0.4)
					out("İLERLEME", "%d. maçtan sonra geliştirme alındı (%d para)" % [Profile.matches, c])
		await close_dlg("gelistir")
	await tap(find_btn(tr("OYNA")), "OYNA")
	await wait(1.4)

## Ad penceresi açıksa bir insan gibi adını yazar; bağlantı yoksa kapatır
func name_dialog() -> void:
	for c in all_ctl(get_tree().root):
		if c is LineEdit:
			out("AKIŞ", "ad penceresi çıktı: %d maç oynandıktan sonra" % Profile.matches)
			await audit("ad_penceresi")
			await finger(0, c.get_global_rect().get_center())
			for ch in "Kaptan Ali":
				var e := InputEventKey.new()
				e.unicode = ch.unicode_at(0)
				e.pressed = true
				Input.parse_input_event(e)
				await wait(0.12)
			if c.text != "Kaptan Ali":
				out("HATA", "ad yazılamadı: '%s'" % c.text)
			await tap(find_btn(tr("KAYDET")), "KAYDET")
			await wait(14.0)
			await audit("ad_sonuc")
			if find_btn(tr("KAYDET")) != null:
				await tap(find_icon("close"), "ad penceresini kapat")
				await wait(0.5)
			return

# ------------------------------------------------------------------ maç

func on_screen(g: GameScene, p: Vector2) -> bool:
	var v := MeshUtil.v3(p, 1.0)
	return not g.camera.is_position_behind(v) and get_viewport().get_visible_rect().grow(-20).has_point(g.camera.unproject_position(v))

func reef_dir(w: SimWorld, p: Vector2) -> Vector2:
	var A := SimWorld.ARENA
	var best := Vector2(0, -1); var bd := p.y - A.position.y
	if p.x - A.position.x < bd: bd = p.x - A.position.x; best = Vector2(-1, 0)
	if A.end.x - p.x < bd: bd = A.end.x - p.x; best = Vector2(1, 0)
	return best * maxf(bd, 0.01)

func play(g: GameScene, k: int) -> void:
	var w := g.world
	var p := w.player
	var tag := "maç%d" % (k + 1)
	var m := {"rope": 0, "hit": 0, "hooked": 0.0, "blind": 0.0, "blind_max": 0.0, "first": -1.0, "toasts": {}, "cause": "", "stuck": 0.0, "drops": 0}
	var c := g.controls
	var home := Vector2(c.size.x * 0.17, c.size.y * 0.72)
	var joy_on := false
	var next_think := 0.0
	var want := Vector2.ZERO
	var cur := Vector2.ZERO
	var target: SimBody = null
	var last_hp: float = p.hp
	var was_att := false
	var shot_done := {}
	var began := t
	var wig := 1.0
	while is_instance_valid(g) and not w.finished:
		await get_tree().process_frame
		if not is_instance_valid(g): return
		if g._countdown > 0.0: continue
		if t - began > 200.0:
			out("HATA", tag + " bitmedi"); break
		var dt := get_process_delta_time()
		for tw in g.toast_box.get_children():
			for l in tw.find_children("*", "Label", true, false):
				if not m.toasts.has(l.text): m.toasts[l.text] = w.time
		if p.ghost or not p.alive:
			if m.cause == "":
				m.cause = "%s %.0f. sn" % [p.last_hitter.display_name if p.last_hitter != null and w.time - p.last_hit_time < 5.0 else "kendi hatası", w.time]
				if joy_on: touch(1, home, false); joy_on = false
				await wait(1.2)
				await audit("elendin")
				if not w.finished:
					await tap(find_btn(tr("SONUCU GÖR")), "SONUCU GÖR")
				await wait(0.5)
			continue
		var hooked := false
		for r in w.ropes:
			if r.state == SimRope.State.ATTACHED and r.target == p: hooked = true
		if hooked:
			m.hooked += dt
			if not shot_done.has("hook"): shot_done.hook = 1; await audit("yakalandin")
		var vis := []
		for o in w.ships:
			if o != p and o.in_race() and on_screen(g, o.pos): vis.append(o)
		if vis.is_empty():
			m.blind += dt; m.blind_max = maxf(m.blind_max, m.blind)
		else: m.blind = 0.0
		var att: bool = p.rope_out != null and p.rope_out.state == SimRope.State.ATTACHED
		if att and not was_att and p.rope_out.target.is_ship():
			m.hit += 1
			if m.first < 0.0: m.first = w.time
		was_att = att
		if p.vel.length() < 0.8 and want.length() > 0.5: m.stuck += dt
		if t >= next_think:
			next_think = t + (rng.randf_range(0.22, 0.4) if not hooked else 0.13)   # insan tepki süresi
			var rd := reef_dir(w, p.pos)
			vis.sort_custom(func(x, y): return x.pos.distance_to(p.pos) < y.pos.distance_to(p.pos))
			target = vis[0] if not vis.is_empty() else null
			if hooked:
				wig = -wig
				want = (-rd.normalized()).rotated(wig * 1.5)
			elif att and p.rope_out.target.is_ship():
				var trd := reef_dir(w, p.pos)
				want = trd.normalized() if trd.length() > 9.0 else trd.normalized().rotated(1.75)
			elif rd.length() < 7.0:
				want = (-rd.normalized() + (Vector2(0, 6) - p.pos).normalized() * 0.6).normalized()
			elif target != null:
				want = (target.pos - p.pos).normalized().rotated(rng.randf_range(-0.25, 0.25))
			else:
				want = (Vector2(0, 6) - p.pos).normalized()   # kimse yok: ortaya
			for b in w.bodies:
				if b.alive and b.kind == SimBody.Kind.MINE and b.pos.distance_to(p.pos) < 6.0 and rng.randf() < 0.75:
					want = (want + (p.pos - b.pos).normalized() * 1.4).normalized()
			var bs := c._buttons()
			if target != null and not att and not hooked and p.rope_cd <= 0.0 and p.pos.distance_to(target.pos) < p.cls.rope_range * 0.85 and rng.randf() < 0.6:
				m.rope += 1
				finger(2, c.get_global_transform_with_canvas() * (bs.rope.c + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50))))
			elif target != null and p.ability_cd <= 0.0 and p.pos.distance_to(target.pos) < 8.5 and absf(p.forward().angle_to(target.pos - p.pos)) < 0.6:
				finger(2, c.get_global_transform_with_canvas() * bs.ability.c)
		cur = cur.move_toward(want, dt * 7.0)
		var base: Vector2 = c.get_global_transform_with_canvas() * home
		if not joy_on:
			touch(1, base, true); joy_on = true
		drag(1, base + cur * 140.0)
		if want.length() > 0.5 and w.time > 2.0 and c.joy.length() < 0.05 and cur.length() > 0.5:
			m.drops += 1
		if k == 0 and w.time > 3.0: await audit("egitim")
		if k >= 1 and w.time > 6.0: await audit("mac")
	if joy_on: touch(1, home, false)
	var tl := []
	for x in m.toasts: tl.append("%s@%.0f" % [x, m.toasts[x]])
	if not is_instance_valid(g): return
	out("MAÇ", "%s %s rakip=%s sıra=%d eleme=%d süre=%.0f halat=%d/%d ilkYakalama=%.0f yakalı=%.0fsn kimseYok=%.0fsn takılı=%.0fsn joyKopma=%d ölüm=%s hasar=%s" % [tag, g.config.get("map", ""), ["Kolay", "Orta", "Zor"][w.difficulty], p.elim_rank, p.stat_elims, w.time, m.hit, m.rope, m.first, m.hooked, m.blind_max, m.stuck, m.drops, m.cause, str(p.dmg_by).replace(" ", "")])
	if k < 3: out("MESAJ", tag + ": " + " / ".join(tl))

func finish(g: GameScene, k: int) -> void:
	await wait(1.0)
	var before := t
	if not is_instance_valid(g) or not g.end_layer.visible:
		out("HATA", "sonuç ekranı açılmadı")
	await wait(1.2)
	await audit("sonuc_egitim" if k == 0 else "sonuc")
	var ts := []
	await wait(4.0)
	if is_instance_valid(g):
		for l in g.toast_box.find_children("*", "Label", true, false): ts.append(l.text)
	if not ts.is_empty(): out("MESAJ", "sonuç ekranında: " + " / ".join(ts))
	out("İLERLEME", "maç %d sonrası seviye %d, kupa %d, para %d, sezon %d" % [Profile.matches, Profile.level().level, Profile.trophies, Profile.coins, Profile.season_pts])
	var dbl := find_btn(tr("2 KAT PARA"))
	if dbl != null and k % 3 == 1:
		var c0 := Profile.coins
		await tap(dbl, "2 kat para"); await wait(0.6)
		if Profile.coins <= c0: out("HATA", "2 kat para eklenmedi")
	if k % 3 == 2:
		await tap(find_btn(tr("TEKRAR OYNA")), "TEKRAR OYNA")
	else:
		await tap(find_btn(tr("ANA MENÜ")), "ANA MENÜ")
	await wait(1.0)
