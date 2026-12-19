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
	t09_fog_untargetable()
	t10_fog_cancels_flight()
	t11_anchor_holds()
	t13_determinism()
	t_full_match_smoke()
	t_score()
	t_online_helpers()
	t15_reef_sinks()
	t16_water_cannon()
	t17_only_reefs_sink()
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
	check(broke == "asiri_yuk", "halat aşırı yükten koptu (sebep: %s)" % broke)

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

func t09_fog_untargetable() -> void:
	print("F-T09 sisteki gemi")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "A", false)
	var b := w.add_ship(ShipClasses.STANDARD, Vector2(10, 0), PI, "B", false)
	b.ability = ShipClasses.ABILITY_FOG
	w.use_ability(b)
	check(w.select_target(a) == null, "sisli gemi hedeflenemedi")

func t10_fog_cancels_flight() -> void:
	print("F-T10 atış sırasında hedef sise giriyor")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.SUPPORT, Vector2(0, 0), 0.0, "A", false)
	var b := w.add_ship(ShipClasses.STANDARD, Vector2(22, 0), PI, "B", false)
	b.ability = ShipClasses.ABILITY_FOG
	w.fire_or_release(a)
	w.step(DT)
	w.use_ability(b)
	run(w, 0.5)
	var reason := ""
	for e in w.events:
		if e.type == "rope_broken":
			reason = e.reason
	check(a.rope_out == null and reason == "iptal", "atış iptal edildi (%s)" % reason)

func t11_anchor_holds() -> void:
	print("F-T11 çapa atmış gemiyi 3 rakip çekiyor")
	var w := empty_world()
	var t := w.add_ship(ShipClasses.STANDARD, Vector2.ZERO, 0.0, "T", false)
	t.ability = ShipClasses.ABILITY_ANCHOR
	var pullers: Array[SimBody] = []
	for i in 3:
		var p := Vector2.from_angle(TAU * i / 3.0) * 12.0
		pullers.append(w.add_ship(ShipClasses.HEAVY, p, (-p).angle(), "P%d" % i, false))
	for s in pullers:
		w.fire_or_release(s)
	run(w, 0.45)
	w.use_ability(t)
	var start := t.pos
	var moved := 0.0
	for k in int(1.9 / DT):
		for s in pullers:
			s.reel = true
			s.input_dir = (s.pos - t.pos).normalized()
		w.step(DT)
		moved = maxf(moved, t.pos.distance_to(start))
	check(moved <= 0.5, "çapalı gemi ≤ 0,5 m kaydı (%.3f m)" % moved)

func t13_determinism() -> void:
	print("F-T13 aynı tohum aynı sonuç")
	var h1 := _match_hash(42, 20.0)
	var h2 := _match_hash(42, 20.0)
	check(h1 == h2, "iki koşu aynı (%s)" % h1.substr(0, 12))

func _match_hash(seed_: int, seconds: float) -> String:
	var w := SimWorld.new()
	w.setup_match(ShipClasses.STANDARD, ShipClasses.ABILITY_WATER, 1, seed_, true)
	run(w, seconds)
	var s := ""
	for b in w.ships:
		s += "%.4f,%.4f,%.2f;" % [b.pos.x, b.pos.y, b.hp]
	return s.md5_text()

func t_full_match_smoke() -> void:
	print("Duman testi: botlarla tam maç")
	for d in 3:
		var w := SimWorld.new()
		w.setup_match(ShipClasses.HEAVY, ShipClasses.ABILITY_SHIELD, d, 7 + d, false)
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
	w.setup_match(ShipClasses.STANDARD, ShipClasses.ABILITY_WATER, 2, 1, false)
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
		w.setup_match(ShipClasses.STANDARD, ShipClasses.ABILITY_WATER, 1, 1000 + m, true)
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
	print("F-T15 kayalığa itilen gemi batar, iten puanı alır")
	var w := empty_world()
	w.rocks = [{"pos": Vector2(10, 0), "r": 2.0}]
	var t := w.add_ship(ShipClasses.LIGHT, Vector2(4, 0), 0.0, "T", false)
	var a := w.add_ship(ShipClasses.HEAVY, Vector2(-4, 0), 0.0, "A", false)
	t.spawn_protect = 0.0
	a.spawn_protect = 0.0
	var sank := false
	for k in int(5.0 / DT):
		a.input_dir = Vector2.RIGHT
		w.step(DT)
		if not t.in_race():
			sank = true
			break
	check(sank, "kayalığa değen gemi battı")
	check(a.stat_elims >= 1 or t.last_hitter == a, "batma iten gemiye yazıldı")

func t16_water_cannon() -> void:
	print("F-T16 su topu önündeki gemiyi iter")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.STANDARD, Vector2(0, 0), 0.0, "A", false)
	var t := w.add_ship(ShipClasses.STANDARD, Vector2(10, 1), 0.0, "T", false)
	var side := w.add_ship(ShipClasses.STANDARD, Vector2(0, 12), 0.0, "S", false)
	for b in [a, t, side]:
		b.spawn_protect = 0.0
	a.ability = ShipClasses.ABILITY_WATER
	w.use_ability(a)
	var x0 := t.pos.x
	var s0 := side.pos
	run(w, 2.0)
	check(t.pos.x - x0 > 3.0, "öndeki gemi itildi (%.1f m)" % (t.pos.x - x0))
	check(side.pos.distance_to(s0) < 0.5, "yandaki gemi etkilenmedi")

func t17_only_reefs_sink() -> void:
	print("F-T17 çarpışma ve mayın batırmaz, yalnız kayalık batırır")
	var w := empty_world()
	var a := w.add_ship(ShipClasses.LIGHT, Vector2(0, 0), 0.0, "A", false)
	a.spawn_protect = 0.0
	var m0 := 1.0 / a.inv_mass()
	for k in ["carpisma", "mayin", "girdap"]:
		w.apply_damage(a, 999.0, null, k)
	check(a.in_race(), "ağır hasara rağmen batmadı")
	check(1.0 / a.inv_mass() < m0 * 0.7, "hasarlı römorkör daha kolay itilir")
	w.apply_damage(a, 1.0, null, "kaya")
	check(not a.in_race(), "kayalık batırdı")
