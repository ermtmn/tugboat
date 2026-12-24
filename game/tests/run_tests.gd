extends SceneTree
## Fizik kabul testleri — docs/faz1/01-fizik-kural-kitabi.md §10
## Çalıştırma: godot --headless --path game --script res://tests/run_tests.gd [-- --balance]

const DT := 1.0 / 60.0
var failures := 0
var passed := 0

func _init() -> void:
	t01_wall_blocks_target()
	t02_incoming_force_cap()
	t03_chain_stable()
	t04_mutual_ropes()
	t05_elimination_breaks_rope()
	t06_cornered_overload()
	t07_hit_cooldown()
	t08_heavy_head_on()
	t18_tow_to_reef()
	t19_perks_change_stats()
	t20_auto_reel()
	t21_reef_band_u_shape()
	t22_struggle_escape()
	t24_fair_play()
	t23_rope_barrier()
	t13_determinism()
	t_full_match_smoke()
	t_score()
	t_online_helpers()
	t15_reef_sinks()
	t16_water_cannon()
	t17_only_reefs_sink()
	t24_economy()
	t25_maps()
	t26_quests_daily()
	t27_rope_limit()
	t28_frozen_after_end()
	t29_clock_and_forfeit()
	t30_season_week()
	if "--balance" in OS.get_cmdline_user_args():
		t14_balance(int(_arg_value("--matches", "60")))
	print("\nSONUÇ: %d geçti, %d kaldı" % [passed, failures])
	quit(1 if failures > 0 else 0)

func _arg_value(name: String, default: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else default

func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  ✓ ", label)
	else:
		failures += 1
		print("  ✗ BAŞARISIZ: ", label)

func empty_world() -> SimWorld:
	var w := SimWorld.new()
	w.hazard_enabled = false
	return w

func run(w: SimWorld, seconds: float) -> void:
	for i in int(seconds / DT):
		w.step(DT)

func t01_wall_blocks_target() -> void:
	print("F-T01 duvar arkasındaki hedef")
	var w := empty_world()
	w.rocks = [{"pos": Vector2(9, 0), "r": 2.5}]
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "A", false)
	w.add_ship(ShipClasses.STANDARD, Vector2(17, 0), PI, "B", false)
	check(w.select_target(a) == null, "kaya arkasındaki gemi seçilmedi")
	w.rocks = []
	check(w.select_target(a) != null, "engel kalkınca seçildi")

func t02_incoming_force_cap() -> void:
	print("F-T02 7 gemi tek hafif gemiyi çekiyor")
	var w := empty_world()
	var light := w.add_ship(ShipClasses.LIGHT, Vector2.ZERO, 0.0, "L", false)
	var pullers: Array[SimBody] = []
	for i in 7:
		var ang := deg_to_rad(-90.0 + 30.0 * i)   # hepsi aynı yarıda: hafif gemi tek yöne çekilir
		var p := Vector2.from_angle(ang) * 15.0
		var s := w.add_ship(ShipClasses.HEAVY, p, (-p).angle(), "P%d" % i, false)
		pullers.append(s)
	for s in pullers:
		w.fire_or_release(s)
	var hooked := 0
	for s in pullers:
		if s.rope_out != null and s.rope_out.target == light:
			hooked += 1
	check(hooked == 7, "7 halat da hafif gemiyi hedefledi (%d)" % hooked)
	var max_total := 0.0
	var max_speed := 0.0
	for k in int(3.0 / DT):
		for s in pullers:
			s.reel = true
			s.input_dir = (s.pos - light.pos).normalized()
		w.step(DT)
		var total := 0.0
		for r in w.ropes:
			if r.target == light:
				total += r.tension
		max_total = maxf(max_total, total)
		max_speed = maxf(max_speed, light.vel.length())
	check(max_total <= SimWorld.INCOMING_CAP + 0.01, "gelen toplam kuvvet ≤ 20 kN (en çok %.2f)" % max_total)
	check(max_speed <= 28.0 + 0.01, "hafif gemi hızı ≤ 28 m/s (en çok %.2f)" % max_speed)

func t03_chain_stable() -> void:
	print("F-T03 A→B→C→D zinciri")
	var w := empty_world()
	var chain: Array[SimBody] = []
	for i in 4:
		chain.append(w.add_ship(ShipClasses.STANDARD, Vector2(-20 + i * 12, 0), PI, "C%d" % i, false))
	for i in 3:
		chain[i + 1].heading = PI
	# her gemi solundakine halat atar
	for i in range(1, 4):
		w.fire_or_release(chain[i])
	run(w, 0.5)
	for s in chain:
		s.reel = true
		s.input_dir = Vector2.RIGHT
	var ok := true
	for k in int(6.0 / DT):
		w.step(DT)
		for s in chain:
			if is_nan(s.pos.x) or not SimWorld.ARENA.grow(0.5).has_point(s.pos):
				ok = false
	check(ok, "simülasyon kararlı, hiçbir gemi arenadan çıkmadı")

func t04_mutual_ropes() -> void:
	print("F-T04 iki gemi birbirine aynı anda halat atıyor")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(-6, 0), 0.0, "A", false)
	var b := w.add_ship(ShipClasses.STANDARD, Vector2(6, 0), PI, "B", false)
	w.fire_or_release(a)
	w.fire_or_release(b)
	run(w, 0.5)
	check(a.rope_out != null and a.rope_out.state == SimRope.State.ATTACHED, "A'nın halatı bağlandı")
	check(b.rope_out != null and b.rope_out.state == SimRope.State.ATTACHED, "B'nin halatı bağlandı")

func t05_elimination_breaks_rope() -> void:
	print("F-T05 halatlı gemi eleniyor")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(-6, 0), 0.0, "A", false)
	w.add_ship(ShipClasses.STANDARD, Vector2(6, 0), PI, "B", false)
	w.fire_or_release(a)
	run(w, 0.5)
	w.apply_damage(a, 999.0, null, "kaya")   # yalnız kayalık batırır
	check(a.rope_out == null and w.ropes.is_empty(), "halat aynı adımda koptu")

func t06_cornered_overload() -> void:
	print("F-T06 duvara sıkışmış gemi çekiliyor")
	var w := empty_world()
	var t := w.add_ship(ShipClasses.HEAVY, Vector2(-50, 0), 0.0, "T", false)
	var a := w.add_ship(ShipClasses.HEAVY, Vector2(-36, 0), PI, "A", false)
	w.fire_or_release(a)
	run(w, 0.5)
	var broke := ""
	var inside := true
	for k in int(6.0 / DT):
		t.input_dir = Vector2.LEFT
		a.input_dir = Vector2.RIGHT
		a.reel = true
		w.step(DT)
		inside = inside and t.pos.x - t.radius >= SimWorld.ARENA.position.x - 0.05
		for e in w.events:
			if e.type == "rope_broken" and e.ship == a:
				broke = e.reason
		if broke != "":
			break
	check(inside, "sıkışan gemi duvarın içine girmedi")
	check(broke == "", "halat sıkışmada kolayca kopmadı (sebep: %s)" % broke)

func t07_hit_cooldown() -> void:
	print("F-T07 0,5 s içinde çok temas")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "A", false)
	var b := w.add_ship(ShipClasses.STANDARD, Vector2(7.6, 0), PI, "B", false)
	a.vel = Vector2(8, 0)
	b.vel = Vector2(-8, 0)
	var times: Array[float] = []
	for k in int(1.0 / DT):
		a.input_dir = Vector2.RIGHT
		b.input_dir = Vector2.LEFT
		w.events.clear()
		w.step(DT)
		for e in w.events:
			if e.type == "hit" and e.ship == a:
				times.append(e.time)
	var ok := true
	for i in range(1, times.size()):
		if times[i] - times[i - 1] < SimWorld.HIT_COOLDOWN - 0.001:
			ok = false
	check(times.size() >= 1 and ok, "hasarlar arası ≥ 0,5 s (%d hasar)" % times.size())

func t08_heavy_head_on() -> void:
	print("F-T08 iki ağır gemi kafa kafaya")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.HEAVY, Vector2(-4.95, 0), 0.0, "A", false)
	var b := w.add_ship(ShipClasses.HEAVY, Vector2(4.95, 0), PI, "B", false)
	a.vel = Vector2(8, 0)
	b.vel = Vector2(-8, 0)
	run(w, 0.1)
	var da := a.max_hp - a.hp
	var db := b.max_hp - b.hp
	check(da > 24.0 and da < 27.0 and absf(da - db) < 0.01, "her biri ~26 HP aldı (%.1f / %.1f)" % [da, db])

func t18_tow_to_reef() -> void:
	print("F-T18 halatla yakalanan, kaçmaya çalışan rakip kayalığa savrulur")
	# çeken kuzeydeki rıhtım kayalığına doğru hızlanır, kayalığa varmadan dümeni yana kırar
	for c in [[ShipClasses.STANDARD, ShipClasses.STANDARD, -9.0], [ShipClasses.LIGHT, ShipClasses.STANDARD, -9.0], [ShipClasses.STANDARD, ShipClasses.HEAVY, -9.0], [ShipClasses.HEAVY, ShipClasses.LIGHT, -10.0]]:
		var w := empty_world()
		w.rocks.assign(SimWorld.reef_band())
		var a := w.add_ship(c[0], Vector2(0, 4), PI * 0.5, "A", false)
		var t := w.add_ship(c[1], Vector2(0, 16), PI * 0.5, "T", false)
		w.fire_or_release(a)
		run(w, 0.5)
		var turned := false
		var hit_at := -1.0
		var hp0 := t.hp
		for k in int(16.0 / DT):
			t.input_dir = Vector2.DOWN        # hedef tam güç kaçmaya çalışır
			turned = turned or a.pos.y < c[2]
			a.input_dir = Vector2.RIGHT if turned else Vector2.UP
			w.step(DT)
			for e in w.events:
				if e.type == "reef" and e.ship == t and hit_at < 0.0:
					hit_at = w.time
			if hit_at > 0.0:
				break
		check(hit_at > 0.0 and t.hp < hp0 - 15.0 and a.hp == a.max_hp, "%s, kaçan %s'i kayalığa savurdu (%.1f s, hasar %.0f), kendisi çarpmadı" % [c[0], c[1], hit_at, hp0 - t.hp])

func t19_perks_change_stats() -> void:
	print("F-T19 güçlendirmeler değerleri değiştirir")
	var w := empty_world()
	var base := w.add_ship(ShipClasses.STANDARD, Vector2(-20, 0), 0.0, "B", false)
	var arm := w.add_ship(ShipClasses.STANDARD, Vector2(-10, 0), 0.0, "Z", false, ShipClasses.PERK_ARMOR)
	var eng := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "M", false, ShipClasses.PERK_ENGINE)
	var win := w.add_ship(ShipClasses.STANDARD, Vector2(10, 0), 0.0, "V", false, ShipClasses.PERK_WINCH)
	var rop := w.add_ship(ShipClasses.STANDARD, Vector2(20, 0), 0.0, "H", false, ShipClasses.PERK_ROPE)
	check(arm.max_hp > base.max_hp * 1.3 and arm.mass > base.mass * 1.15, "zırh: daha çok can ve kütle")
	check(eng.vmax() > base.vmax() * 1.1 and eng.accel() > base.accel(), "motor: daha hızlı")
	check(win.cls.fmax > base.cls.fmax * 1.3, "vinç: daha güçlü çekiş")
	check(rop.cls.rope_range > base.cls.rope_range * 1.25 and rop.cls.rope_cd < base.cls.rope_cd, "uzun halat: menzil ve sık atış")
	check(ShipClasses.DATA[ShipClasses.STANDARD].hp == 100.0, "sınıf tablosu değişmedi")

func t20_auto_reel() -> void:
	print("F-T20 halat kendiliğinden çeki boyuna sarılır")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(-8, 0), 0.0, "A", false)
	var t := w.add_ship(ShipClasses.STANDARD, Vector2(8, 0), PI, "T", false)
	w.fire_or_release(a)
	run(w, 0.5)
	var l0 := a.rope_out.length
	run(w, 6.0)
	check(a.rope_out != null and a.rope_out.length < l0 - 3.0, "halat kısaldı (%.1f → %.1f m)" % [l0, a.rope_out.length if a.rope_out != null else -1.0])
	check(t.pos.distance_to(a.pos) < 14.0, "hedef yakına çekildi (%.1f m)" % t.pos.distance_to(a.pos))

func t21_reef_band_u_shape() -> void:
	print("F-T21 kayalık dört kenarda: rıhtım, iki yan ve güney dalgakıran (ADR-0043)")
	var band := SimWorld.reef_band()
	var north := 0
	var west := 0
	var east := 0
	var south := 0
	for rk in band:
		var p: Vector2 = rk.pos
		if p.y < -24.0:
			north += 1
		elif p.x < -50.0:
			west += 1
		elif p.x > 50.0:
			east += 1
		if p.y > SimWorld.REEF_SOUTH_END:
			south += 1
	check(north > 60 and west > 25 and east > 25 and south > 60, "kuzey %d, batı %d, doğu %d, güney %d" % [north, west, east, south])

func t22_struggle_escape() -> void:
	print("F-T22 halata yakalanan, joystick'i sağa-sola sallayarak kurtulur; sabit tutan kurtulamaz")
	for wiggle in [true, false]:
		var w := empty_world()
		var a := w.add_ship(ShipClasses.STANDARD, Vector2(-8, 0), 0.0, "A", false)
		var t := w.add_ship(ShipClasses.STANDARD, Vector2(8, 0), PI, "T", false)
		a.spawn_protect = 0.0
		t.spawn_protect = 0.0
		w.fire_or_release(a)
		run(w, 0.6)
		var escaped_at := -1.0
		var side := 1.0
		for k in int(8.0 / DT):
			if wiggle and k % 12 == 0:      # saniyede 5 sallama
				side = -side
			t.input_dir = Vector2(0, side) if wiggle else Vector2.RIGHT
			w.step(DT)
			for e in w.events:
				if e.type == "escaped" and escaped_at < 0.0:
					escaped_at = w.time
			if escaped_at > 0.0:
				break
		if wiggle:
			check(escaped_at > 0.0 and escaped_at < 5.0 and a.rope_out == null and not t.targetable(), "sallayan kurtuldu (%.1f s) ve kısa süre yeniden yakalanamaz" % escaped_at)
		else:
			check(escaped_at < 0.0 and a.rope_out != null, "sabit tutan kurtulamadı")

func t24_fair_play() -> void:
	print("F-T24 savaşmayan ödüllenmez, uçan halat iptal olmaz, savurma bonusu, daralan alan (ADR-0042)")
	var w := SimWorld.new()
	w.setup_match(ShipClasses.STANDARD, "", 1, 4, false)
	var p := w.player
	p.elim_rank = 2
	p.elim_time = 100.0
	check(w.is_passive(p) and w.reward_rank(p) == 5, "hiç savaşmayan 2.'ye 5. sıra ödülü")
	p.steer_t = 60.0
	p.stat_damage = 40.0
	check(w.reward_rank(p) == 2, "savaşan 2.'ye 2. sıra ödülü")
	p.elim_rank = 7
	p.stat_damage = 0.0
	check(w.reward_rank(p) == 7, "alttaki sıra yükselmez")
	var w2 := empty_world()
	var a := w2.add_ship(ShipClasses.STANDARD, Vector2(-8, 0), 0.0, "A", true)
	var t := w2.add_ship(ShipClasses.STANDARD, Vector2(8, 0), PI, "T", false)
	t.spawn_protect = 0.0
	w2.fire_or_release(a)
	run(w2, 0.05)
	w2.fire_or_release(a)
	run(w2, 0.6)
	check(a.rope_out != null and a.rope_out.state == SimRope.State.ATTACHED, "kanca yoldayken ikinci basış halatı iptal etmez")
	var hit := []
	for stunned in [false, true]:
		var w3 := empty_world()
		w3.zone_enabled = false
		w3.rocks = [{"pos": Vector2(20, 0), "r": 3.0}]
		var a3 := w3.add_ship(ShipClasses.STANDARD, Vector2(-30, 0), 0.0, "A", true)
		var t3 := w3.add_ship(ShipClasses.STANDARD, Vector2(8, 0), 0.0, "T", false)
		t3.spawn_protect = 0.0
		t3.vel = Vector2(9, 0)
		t3.last_hitter = a3
		t3.last_hit_time = 0.0
		t3.stun_t = 1.4 if stunned else 0.0
		run(w3, 1.3)
		hit.append(t3.max_hp - t3.hp)
	check(hit[1] > hit[0] * 1.5 and hit[0] > 0.0, "savurulan tekne kayada daha çok hasar alır (%.0f → %.0f)" % hit)
	var w4 := empty_world()
	var a4 := w4.add_ship(ShipClasses.STANDARD, Vector2(60, 0), 0.0, "A", false)
	for i in 4: w4.add_ship(ShipClasses.STANDARD, Vector2(-6 + i * 5, 6), 0.0, "B%d" % i, false)
	a4.spawn_protect = 0.0
	w4.time = 79.0
	run(w4, 36.0)
	check(SimWorld.ZONE_DPS.x < 4.0 and SimWorld.ZONE_DPS.y > SimWorld.ZONE_DPS.x, "alan dışı hasarı yavaş başlar, artar")
	check(w4.zone_on and w4.zone_half.x < 30.0 and a4.hp < a4.max_hp * 0.6, "son 40 saniyede alan daralır, dışarıdaki hasar alır")
	check(Economy.bot_curve(99, 0) < 0.25 and Economy.bot_curve(105, 0) - Economy.bot_curve(95, 0) < 0.1 and is_equal_approx(Economy.bot_curve(2000, 0), 2.0), "rakip gücü lig sınırında sıçramaz")

func t23_rope_barrier() -> void:
	print("F-T23 iki tekne arasındaki halattan üçüncü tekne geçemez")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.HEAVY, Vector2(-7, 0), 0.0, "A", false)
	var t := w.add_ship(ShipClasses.HEAVY, Vector2(7, 0), 0.0, "T", false)
	var c := w.add_ship(ShipClasses.LIGHT, Vector2(0, -16), PI * 0.5, "C", false)
	for b in [a, t, c]:
		b.spawn_protect = 0.0
	w.fire_or_release(a)
	run(w, 0.8)
	var crossed := false
	for k in int(4.0 / DT):
		c.input_dir = Vector2.DOWN             # güneye (+y) doğru halatın içinden geçmeye çalışır
		a.input_dir = Vector2.ZERO
		t.input_dir = Vector2.ZERO
		w.step(DT)
		var ab := t.pos - a.pos
		var side := ab.cross(c.pos - a.pos)
		var tt := (c.pos - a.pos).dot(ab) / ab.length_squared()
		if side > 0.0 and tt > 0.1 and tt < 0.9 and a.rope_out != null:
			crossed = true
	check(a.rope_out != null and a.rope_out.target == t, "halat A ile T arasında bağlı kaldı")
	check(not crossed, "üçüncü tekne halatın öbür tarafına geçemedi (c.y=%.1f)" % c.pos.y)

func t13_determinism() -> void:
	print("F-T13 aynı tohum aynı sonuç")
	var h1 := _match_hash(42, 20.0)
	var h2 := _match_hash(42, 20.0)
	check(h1 == h2, "iki koşu aynı (%s)" % h1.substr(0, 12))

func _match_hash(seed_: int, seconds: float) -> String:
	var w := SimWorld.new()
	w.setup_match(ShipClasses.STANDARD, ShipClasses.PERK_ARMOR, 1, seed_, true)
	run(w, seconds)
	var s := ""
	for b in w.ships:
		s += "%.4f,%.4f,%.2f;" % [b.pos.x, b.pos.y, b.hp]
	return s.md5_text()

func t_full_match_smoke() -> void:
	print("Duman testi: botlarla tam maç")
	for d in 3:
		var w := SimWorld.new()
		w.setup_match(ShipClasses.HEAVY, ShipClasses.PERK_ENGINE, d, 7 + d, false)
		var steps := 0
		while not w.finished and steps < int((SimWorld.TIME_LIMIT + 1.0) / DT):
			w.player.input_dir = Vector2.ZERO
			w.step(DT)
			steps += 1
		var elim := 0
		for s in w.ships:
			if s.elim_rank > 0:
				elim += 1
		check(w.finished and elim == 8, "%s: maç bitti (%.0f s, kazanan %s)" % [SimWorld.DIFFICULTY_NAMES[d], w.time, w.winner.display_name if w.winner else "-"])

func t_score() -> void:
	print("Puan hesabı")
	var w := SimWorld.new()
	w.setup_match(ShipClasses.STANDARD, ShipClasses.PERK_ARMOR, 2, 1, false)
	w.player.steer_t = 100.0   # etkin oynadı
	var p := w.player
	p.elim_rank = 1
	p.elim_time = 120.0
	p.stat_elims = 3
	p.stat_damage = 150.0
	p.stat_hazard_assists = 2
	var sc := w.compute_score(p)
	# (1000 + 450 + 300 + 200 + 120) × 1,6 = 3312
	check(sc.total == 3312, "1. sıra, 3 eleme, 150 hasar, 2 tehlike, 120 s, Zor = 3312 (%d)" % sc.total)

func t14_balance(matches: int) -> void:
	print("F-T14 denge (%d maç, botlar)" % matches)
	var wins := {}
	var plays := {}
	for c in ShipClasses.ORDER:
		wins[c] = 0
		plays[c] = 0
	for m in matches:
		var w := SimWorld.new()
		w.setup_match(ShipClasses.STANDARD, ShipClasses.PERK_ARMOR, 1, 1000 + m, true)
		while not w.finished:
			w.step(DT)
		for s in w.ships:
			plays[s.class_id] += 1
		if w.winner:
			wins[w.winner.class_id] += 1
	for c in ShipClasses.ORDER:
		# her sınıfın, maçtaki payına göre beklenen kazanma oranı
		var share := float(plays[c]) / float(matches * 8)
		var win_rate := float(wins[c]) / float(matches)
		print("  %s: kazanma %.0f%%, kadro payı %.0f%%, oran %.2f" % [c, win_rate * 100.0, share * 100.0, win_rate / maxf(share, 0.001)])

## Sıralama yardımcıları: ISO hafta kimliği ve ad filtresi (ağ gerektirmez)
func t_online_helpers() -> void:
	var OnlineScript = load("res://scripts/online/online.gd")
	var u := func(y, mo, d, h, mi): return float(Time.get_unix_time_from_datetime_dict({"year": y, "month": mo, "day": d, "hour": h, "minute": mi, "second": 0}))
	var ok: bool = OnlineScript.week_id(u.call(2026, 12, 18, 12, 0)) == "2026-W51" \
		and OnlineScript.week_id(u.call(2026, 12, 20, 23, 59)) == "2026-W51" \
		and OnlineScript.week_id(u.call(2026, 12, 21, 0, 0)) == "2026-W52" \
		and OnlineScript.week_id(u.call(2027, 1, 1, 9, 0)) == "2026-W53" \
		and OnlineScript.week_id(u.call(2027, 1, 4, 0, 0)) == "2027-W01"
	check(ok, "SIR-01 hafta kimliği pazartesi 00:00 UTC (03:00 İstanbul) değişir")
	var good := ["Kaptan Ali", "Işık", "İsmail", "Reis_34", "Çakır-Deniz", "Ocak", "Gökhan"]
	var bad := ["ab", "Bu ad on altıdan uzun", "a/b", "sikko", "Orospu1", "FUCK you", "mal", "Admin"]
	var all_ok := true
	for n in good:
		if NameFilter.check(n) != "":
			all_ok = false
			print("   uygun sayılmadı: ", n, " → ", NameFilter.check(n))
	for n in bad:
		if NameFilter.check(n) == "":
			all_ok = false
			print("   engellenmedi: ", n)
	all_ok = all_ok and NameFilter.key("  Çakır  Deniz ") == "çakır deniz" and NameFilter.clean("İsmail") == "Ismail"
	check(all_ok, "SIR-02 ad filtresi ve anahtar")

func t15_reef_sinks() -> void:
	print("F-T15 kayalığa itilen gemi önce hasar alır, dayanırsa sonunda batar; iten puanı alır")
	var w := empty_world()
	w.rocks = [{"pos": Vector2(10, 0), "r": 2.0}]
	var t := w.add_ship(ShipClasses.LIGHT, Vector2(4, 0), 0.0, "T", false)
	var a := w.add_ship(ShipClasses.HEAVY, Vector2(-4, 0), 0.0, "A", false)
	t.spawn_protect = 0.0
	a.spawn_protect = 0.0
	var sank := false
	var first_hit_hp := -1.0
	for k in int(12.0 / DT):
		a.input_dir = Vector2.RIGHT
		w.step(DT)
		for e in w.events:
			if e.type == "reef" and first_hit_hp < 0.0:
				first_hit_hp = t.hp
		if not t.in_race():
			sank = true
			break
	check(first_hit_hp > 0.0, "ilk çarpmada batmadı, hasar aldı (kalan %.0f)" % first_hit_hp)
	check(sank, "kayalığa dayanan gemi sonunda battı")
	check(a.stat_elims >= 1 or t.last_hitter == a, "batma iten gemiye yazıldı")

func t16_water_cannon() -> void:
	print("F-T16 su topu önündeki gemiyi iter")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "A", false)
	var t := w.add_ship(ShipClasses.STANDARD, Vector2(10, 1), 0.0, "T", false)
	var side := w.add_ship(ShipClasses.STANDARD, Vector2(0, 12), 0.0, "S", false)
	for b in [a, t, side]:
		b.spawn_protect = 0.0
	w.use_ability(a)
	var x0 := t.pos.x
	var s0 := side.pos
	run(w, 2.0)
	check(t.pos.x - x0 > 3.0, "öndeki gemi itildi (%.1f m)" % (t.pos.x - x0))
	check(side.pos.distance_to(s0) < 0.5, "yandaki gemi etkilenmedi")

func t17_only_reefs_sink() -> void:
	print("F-T17 sahipsiz hasar batırmaz; kayalık ve rakibin darbesi batırır (ADR-0037)")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.LIGHT, Vector2(0, 0), 0.0, "A", false)
	a.spawn_protect = 0.0
	var m0 := 1.0 / a.inv_mass()
	for k in ["carpisma", "mayin", "girdap"]:
		w.apply_damage(a, 999.0, null, k)
	check(a.in_race(), "sahipsiz ağır hasara rağmen batmadı")
	check(1.0 / a.inv_mass() < m0 * 0.7, "hasarlı römorkör daha kolay itilir")
	w.apply_damage(a, 1.0, null, "kaya")
	check(a.in_race(), "küçük kaya hasarı hemen batırmaz")
	w.apply_damage(a, a.hp + 1.0, null, "kaya")
	check(not a.in_race(), "kayalık dayanıklılığı bitince batırır")
	# rakibin darbesi: gücü az tekne vurularak batar ve eleme vurana yazılır
	var b := w.add_ship(ShipClasses.HEAVY, Vector2(10, 0), 0.0, "B", false)
	var c := w.add_ship(ShipClasses.STANDARD, Vector2(20, 0), 0.0, "C", false)
	b.spawn_protect = 0.0
	c.spawn_protect = 0.0
	w.apply_damage(c, c.max_hp * 0.85, b, "carpisma")
	check(c.in_race(), "güçlü tekne tek darbede batmaz")
	w.apply_damage(c, c.max_hp * 0.2, b, "carpisma")
	check(not c.in_race() and b.stat_elims == 1, "gücü biten tekne rakibin darbesiyle batar, eleme vurana")
	var d := w.add_ship(ShipClasses.STANDARD, Vector2(30, 0), 0.0, "D", false)
	d.spawn_protect = 0.0
	w.apply_damage(d, 999.0, null, "girdap")
	check(d.in_race(), "girdap batırmaz")

func t24_economy() -> void:
	check(Economy.league_index(0) == 0 and Economy.league_index(99) == 0 and Economy.league_index(100) == 1 and Economy.league_index(5000) == 5, "E1 lig sınırları")
	check(Economy.trophy_delta(8, 50) == 0, "E2 Bronz ligde kupa kaybı yok")
	check(Economy.trophy_delta(8, 200) == -6 and Economy.trophy_delta(1, 200) == 12, "E3 sıraya göre kupa")
	check(Economy.trophy_delta(8, 101) == -6 and Economy.trophy_delta(8, 3) == 0, "E4 kupa eksiye düşmez")
	check(Economy.coins_for(1, 2) == 80 and Economy.coins_for(8, 0) == 10, "E5 maç parası")
	var m := Economy.upgrade_mul({"motor": 5, "zirh": 2, "vinc": 0})
	check(is_equal_approx(m.vmax, 1.2) and is_equal_approx(m.hp, 1.1) and is_equal_approx(m.fmax, 1.0), "E6 geliştirme çarpanları")
	var a := ShipClasses.stats(ShipClasses.STANDARD, "", {"motor": 5})
	check(is_equal_approx(a.vmax, 11.0 * 1.2), "E7 geliştirme sınıf değerine işler")
	check(Economy.upgrade_cost(0) == 150 and Economy.upgrade_cost(5) == -1, "E8 geliştirme fiyatı / en üst")
	check(Economy.reward_at(2).type == "class" and Economy.reward_at(13).type == "coins", "E9 ödül yolu")

## ADR-0036: limanlar ve etkinlik düzenleri
func t25_maps() -> void:
	var w := SimWorld.new()
	w.setup_match(ShipClasses.STANDARD, "", 1, 3, true, {"map": "adalar"})
	var isl := 0
	for r in w.rocks:
		if r.get("island", false):
			isl += 1
	check(isl == 5, "M1 Taş Adalar: 5 kaya adacığı")
	var mines := 0
	var w2 := SimWorld.new()
	w2.setup_match(ShipClasses.STANDARD, "", 1, 3, true, {"map": "mayin"})
	for b in w2.bodies:
		if b.kind == SimBody.Kind.MINE:
			mines += 1
	check(mines == 14, "M2 Mayınlı Körfez: 14 mayın")
	var w3 := SimWorld.new()
	w3.setup_match(ShipClasses.STANDARD, "", 1, 3, false, {"map": "liman", "mods": {"all_class": ShipClasses.HEAVY}})
	var all_heavy := true
	for sh in w3.ships:
		if sh.cls.name != "Ağır":
			all_heavy = false
	check(all_heavy, "M3 Ağır Siklet: herkes ağır römorkör")
	# fırtına: rüzgâr duran tekneyi sürükler
	var w4 := SimWorld.new()
	w4.setup_match(ShipClasses.STANDARD, "", 1, 3, false, {"map": "firtina"})
	w4.hazard_enabled = false
	for k in w4.bots.keys():
		w4.bots.erase(k)
	var p := w4.player
	p.spawn_protect = 0.0
	var p0 := p.pos
	run(w4, 2.0)
	check(p.pos.distance_to(p0) > 1.0 and w4.wind.length() > 2.0, "M4 fırtına rüzgârı tekneyi sürükler")
	# su savaşı: su topu bekleme süresi kısalır
	var w5 := SimWorld.new()
	w5.setup_match(ShipClasses.STANDARD, "", 1, 3, false, {"mods": {"water_cd": 0.33}})
	w5.use_ability(w5.player)
	check(w5.player.ability_cd < 3.0, "M5 Su Savaşı: kısa bekleme")
	# her harita kurulabilir ve kısa bir maç sorunsuz döner
	var ok := true
	for id in Maps.ORDER:
		var wm := SimWorld.new()
		wm.setup_match(ShipClasses.STANDARD, "", 1, 9, true, {"map": id, "bot_upgrades": 3})
		run(wm, 20.0)
		if wm.ships.size() != 8:
			ok = false
	check(ok, "M6 bütün haritalarda maç döner")

## ADR-0036: günlük görevler ve giriş ödülü hesapları
func t26_quests_daily() -> void:
	var a := Quests.generate("2026-12-20")
	var b := Quests.generate("2026-12-20")
	check(a.size() == 3 and str(a) == str(b), "Q1 günün görevleri tarihle sabit")
	var ids := {}
	for q in a:
		ids[q.id] = true
	check(ids.size() == 3, "Q2 aynı görev iki kez çıkmaz")
	check(Quests.days_between("2026-12-19", "2026-12-20") == 1 and Quests.days_between("2026-12-31", "2027-01-01") == 1, "Q3 gün farkı")
	check(Maps.week_index(1766275200.0) != Maps.week_index(1766275200.0 + 7 * 86400.0), "Q4 etkinlik her hafta değişir")


## ADR-0038: halat lastik gibi uzamaz
func t27_rope_limit() -> void:
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "A", false)
	var b := w.add_ship(ShipClasses.STANDARD, Vector2(10, 0), 0.0, "B", false)
	a.spawn_protect = 0.0
	b.spawn_protect = 0.0
	var r := SimRope.new()
	r.owner = a
	r.target = b
	r.fmax = a.cls.fmax
	r.state = SimRope.State.ATTACHED
	r.length = 10.0
	a.rope_out = r
	w.ropes.append(r)
	var worst := 0.0
	for i in 180:   # iki tekne de tam gaz zıt yönlere kaçmaya çalışır
		a.vel = Vector2(-12, 0)
		b.vel = Vector2(12, 0)
		w.step(DT)
		if w.ropes.has(r):
			worst = maxf(worst, a.pos.distance_to(b.pos) - r.length)
	check(w.ropes.has(r) and worst <= SimRope.MAX_STRETCH + 0.05, "R1 halat boyunun en fazla 2,5 m üstüne uzar (%.2f)" % worst)


## Maç bitince botlar saldırmaz, kimse hasar almaz
func t28_frozen_after_end() -> void:
	var w := SimWorld.new()
	w.setup_match(ShipClasses.STANDARD, "", 2, 5, true)
	w.hazard_enabled = false
	var t := 0
	while not w.finished and t < 60 * 200:
		w.step(DT)
		t += 1
	var hp := {}
	for sh in w.ships:
		hp[sh.id] = sh.hp
	for i in 240:
		w.step(DT)
	var same := true
	for sh in w.ships:
		if not is_equal_approx(sh.hp, hp[sh.id]):
			same = false
	check(w.finished and same, "B1 maç bittikten sonra kimse hasar almaz")


## ADR-0039: saat hilesi ve maçtan kaçma
func t29_clock_and_forfeit() -> void:
	check(Quests.parse_http_date(" Wed, 23 Dec 2026 13:02:11 GMT") == float(Time.get_unix_time_from_datetime_string("2026-12-23T13:02:11")), "C1 sunucu saati başlığı okunur")
	Quests.clock_trusted = false
	Quests.clock_offset = 0.0
	var t := Quests.today()
	check(not Quests.is_new_day(t) and Quests.is_new_day("2020-01-01") and Quests.is_new_day(""), "C2 yeni gün")
	check(not Quests.is_new_day("2099-01-01"), "C3 tarihi geri almak yeni gün saydırmaz")
	Quests.set_server_time(Time.get_unix_time_from_system() - 86400.0 * 3)
	check(Quests.days_between(Quests.today(), t) == 3, "C4 ileri alınmış cihaz saati sunucuya göre düzelir")
	check(Quests.is_new_day("2099-01-01"), "C5 ileri tarihte takılı kayıt sunucu saatiyle açılır")
	Quests.set_server_time(Time.get_unix_time_from_system())
	Quests.clock_trusted = false
	var P = load("res://scripts/core/profile.gd").new()
	P.matches = 10
	P.trophies = 200
	check(P.forfeit_loss(false) == -6 and P.forfeit_loss(true) == 0, "C6 yarıda çıkmak sonunculuk sayılır, etkinlikte bedelsiz")
	P.trophies = 40
	check(P.forfeit_loss(false) == 0, "C7 Bronz ligde çıkış bedelsiz")
	P.matches = 2
	P.trophies = 200
	check(P.forfeit_loss(false) == 0, "C8 ısınmada çıkış bedelsiz")
	P.free()


## ADR-0040: sezon, haftalık ödül, bildirim saati
func t30_season_week() -> void:
	check(Season.points(1, 2) == 28 and Season.points(8, 0) == 10, "S1 sezon puanı")
	check(Season.step_of(59) == 0 and Season.step_of(60) == 1 and Season.step_of(99999) == Season.STEPS, "S2 basamak")
	check(Season.COINS.size() == Season.STEPS - 1 and Season.PAINTS.size() == 12, "S3 ödül tablosu")
	check(Season.paint_of("2026-12")[0] == "s_aralik" and Economy.paint("s_aralik")[1] == "Yılbaşı Kırmızısı", "S4 aralık boyası")
	var P = load("res://scripts/core/profile.gd").new()
	P.trophies = 320
	P.week_id = Maps.week_index() - 1
	P.week_matches = 5
	P.ensure_week()
	check(P.week_reward == 250 and P.week_matches == 0, "S5 Altın ligde haftalık ödül")
	P.week_id = Maps.week_index() + 3
	P.week_matches = 9
	Quests.clock_trusted = false
	P.ensure_week()
	check(P.week_reward == 250 and P.week_matches == 9, "S6 geri alınan saat hafta ödülü vermez")
	P.week_reward = 0
	P.week_id = Maps.week_index() - 1
	P.week_matches = 4
	P.ensure_week()
	check(P.week_reward == 0, "S7 5 maç oynanmadıysa ödül yok")
	P.season_id = "2099-01"
	P.season_pts = 100
	P.ensure_season()
	check(P.season_pts == 100, "S8 geri alınan saat sezonu sıfırlamaz")
	P.season_id = "2020-01"
	P.ensure_season()
	check(P.season_pts == 0 and P.season_id == Season.current(), "S9 yeni ayda sezon sıfırlanır")
	P.free()
	check(Quests.seconds_until(18, 1, {"hour": 20, "minute": 0, "second": 0}) == 22 * 3600, "S10 bildirim ertesi gün 18:00")
