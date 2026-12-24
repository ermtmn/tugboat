class_name SimWorld
extends RefCounted
## Maç simülasyonu: hareket, halat, çarpışma, hasar, girdap, mayın, eleme.
## Görüntüden bağımsızdır; testler bunu doğrudan çalıştırır.
## Kurallar: docs/faz1/01-fizik-kural-kitabi.md

## Catch & Capital büyük liman havuzu: rıhtım (üst), iki mendirek (yanlar), dış mendirek + şamandıralı bariyer (alt)
## Liman havuzu (ADR-0033: C&C büyük liman HW 56 → 70, mendirek ağzı 12 m güneyde)
const HARBOR_HW := 70.0
const ARENA := Rect2(-69.5, -27.25, 139.0, 66.5)
const CENTER := Vector2(0, 6)
const HARBOR_Z_OFFSET := -21.25   ## liman modelinde z = sim y + 21,25
const INCOMING_CAP := 20.0        ## kN, bir gövdeye gelen toplam halat kuvveti (§4.5)
const MAX_SPEED_FACTOR := 2.0     ## §3.6
const LAT_KEEP_PER_SEC := 0.15    ## yan kayma her saniye %85 azalır
const RESTITUTION := 0.3
const HIT_COOLDOWN := 0.5
const SPAWN_PROTECT := 3.0
const OVERLOAD_RATIO := 1.5       ## yay kuvveti talebi Fmax'ın 1,5 katını 0,75 s aşarsa kopar (v0.2)
const MISS_COOLDOWN := 1.0
const TIME_LIMIT := 120.0   ## ADR-0037: 4 dk → 2 dk
const PLACEMENT_POINTS := [1000, 700, 500, 350, 200, 150, 100, 50]
const DIFFICULTY_MULT := [0.5, 1.0, 1.6]
const DIFFICULTY_NAMES := ["Kolay", "Orta", "Zor"]
const BOT_NAMES := ["Poyraz", "Lodos", "Karayel", "Yıldız", "Mehtap", "Fırtına", "Kuzey"]
const SHIP_COLORS := [
	Color(0.95, 0.45, 0.15), Color(0.25, 0.6, 0.95), Color(0.3, 0.8, 0.4), Color(0.85, 0.3, 0.75),
	Color(0.95, 0.85, 0.2), Color(0.2, 0.85, 0.85), Color(0.6, 0.45, 0.95), Color(0.9, 0.3, 0.3),
]

const HAZARD_RADIUS := 9.0
const HAZARD_WARN := 3.0
const HAZARD_ACTIVE := 7.0
const HAZARD_DPS := 12.0
const MINE_RADIUS := 6.0
const MINE_DAMAGE := 30.0

var bodies: Array[SimBody] = []
var ships: Array[SimBody] = []
var ropes: Array[SimRope] = []
var rocks: Array[Dictionary] = []     ## {pos: Vector2, r: float}
var piers: Array[Dictionary] = []     ## {rect: Rect2, hp: float, alive: bool}
var events: Array[Dictionary] = []    ## görüntü katmanı tüketir
var rng := RandomNumberGenerator.new()
var time := 0.0
var difficulty := 1
var player: SimBody = null
var bots := {}                        ## ship.id -> BotAI
var finished := false
var end_time := 0.0
var winner: SimBody = null

var hazard_enabled := true
var zone_enabled := true
## Liman / etkinlik (ADR-0036)
var map_id := Maps.DEFAULT
var map_def: Dictionary = Maps.DATA[Maps.DEFAULT]
var mods := {}
## Yeni oyuncuya destek 0..1 (ADR-0041): oyuncu daha az hasar alır, rakipler daha çabuk batar
var ease := 0.0
var wind := Vector2.ZERO           ## m/s² tüm teknelere (fırtına)
var _wind_t := 0.0
var hazard := {"state": "idle", "t": 8.0, "pos": Vector2.ZERO, "r": HAZARD_RADIUS}

var _next_id := 1
var _hit_times := {}
var _assist_times := {}

# ------------------------------------------------------------------ kurulum

## Eğitim maçı: 3 yavaş, saldırmayan bot; oyuncu az hasar alır ve batmaz (ilk maç kazanılsın)
var tutorial := false
## Eğitim maçı kolaylıkları (ADR-0035)
const TUTORIAL_BOT_HP := 0.5
const TUTORIAL_REEF_MULT := 2.0
var _reef_hits := {}          ## bu adımda kayalığa değen gemi id → [gemi, çarpma hızı]

## Kayalık şerit (ADR-0030, 0043): havuzun dört kenarını çevreleyen tek parça taş dolgu (güneyde dalgakıran).
## Çarpışma için şerit boyunca sık dizilmiş çemberlerle temsil edilir; değen tekne batar.
const REEF_BAND := 3.2          ## şeridin duvardan suya taşma genişliği (m)
const REEF_SOUTH_END := 36.05   ## güney şeridinin suya bakan kenarı (ARENA.end.y − REEF_BAND)
const REEF_STEP := 1.4

static func reef_band() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r := REEF_BAND * 0.5 + 0.1
	var a := ARENA
	var x := a.position.x + r
	while x <= a.end.x - r + 0.01:
		out.append({"pos": Vector2(x, a.position.y + REEF_BAND * 0.5), "r": r})
		out.append({"pos": Vector2(x, a.end.y - REEF_BAND * 0.5), "r": r})
		x += REEF_STEP
	var y := a.position.y + REEF_BAND + REEF_STEP * 0.6
	while y <= REEF_SOUTH_END:
		out.append({"pos": Vector2(a.position.x + REEF_BAND * 0.5, y), "r": r})
		out.append({"pos": Vector2(a.end.x - REEF_BAND * 0.5, y), "r": r})
		y += REEF_STEP
	return out

const WATER_RANGE := 18.0
const WATER_HALF_ANGLE := 24.0
const WATER_FORCE := 30.0

## opts: map, mods, upgrades (oyuncu), bot_upgrades (kademe), paint
func setup_match(player_class: String, player_perk: String, diff: int, seed_: int, player_is_bot := false, opts := {}) -> void:
	rng.seed = seed_
	difficulty = diff
	ease = 0.0 if player_is_bot else clampf(float(opts.get("ease", 0.0)), 0.0, 1.0)
	map_id = String(opts.get("map", Maps.DEFAULT))
	map_def = Maps.get_map(map_id)
	mods = opts.get("mods", {})
	hazard.r = float(map_def.get("hazard_r", HAZARD_RADIUS))
	if float(map_def.wind) > 0.0:
		wind = Vector2.from_angle(rng.randf() * TAU) * float(map_def.wind)
		_wind_t = rng.randf_range(16.0, 22.0)
	var up_player: Dictionary = opts.get("upgrades", {})
	var bot_up := float(opts.get("bot_upgrades", 0))      # kesirli: 1,5 → rakiplerin yarısı 1., yarısı 2. kademe
	var bot_skill := float(opts.get("bot_skill", diff))
	if mods.has("all_class"):
		player_class = String(mods.all_class)
	_build_default_arena()
	var n := 4 if tutorial else 8
	var classes: Array = ShipClasses.ORDER
	for i in n:
		var ang := PI * 0.5 + TAU * float(i) / float(n)
		var p := CENTER + Vector2(cos(ang) * 38.0, sin(ang) * 15.0)
		var head := (CENTER - p).angle()
		var s: SimBody
		if i == 0 and not player_is_bot:
			s = add_ship(player_class, p, head, "Sen", true, player_perk, up_player)
		else:
			var cid: String = classes[rng.randi_range(0, classes.size() - 1)]
			if mods.has("all_class"):
				cid = String(mods.all_class)
			var perk: String = ShipClasses.PERK_ORDER[rng.randi_range(0, ShipClasses.PERK_ORDER.size() - 1)]
			var bu := int(bot_up) + (1 if fposmod(bot_up, 1.0) > 0.0 and rng.randf() < fposmod(bot_up, 1.0) else 0)
			s = add_ship(cid, p, head, BOT_NAMES[i - 1] if i > 0 else "Deniz", false, perk, Economy.uniform_upgrades(bu))
			bots[s.id] = BotAI.new(float(BotAI.TUTORIAL) if tutorial else bot_skill, rng.randi())
			if tutorial:
				# eğitim (ADR-0035): botlar yarı dayanıklı, güçlendirmesiz
				s.cls = ShipClasses.stats(cid, "")
				s.max_hp *= TUTORIAL_BOT_HP
				s.hp = s.max_hp
			elif ease > 0.0:
				s.max_hp *= 1.0 - 0.2 * ease
				s.hp = s.max_hp
		s.color = SHIP_COLORS[i % SHIP_COLORS.size()]
		s.spawn_protect = SPAWN_PROTECT

func _build_default_arena() -> void:
	# kayalıklar: değen tekne batar (römorkörle itip ya da halatla sürükleyip rakibi buraya çarptır)
	rocks = []
	rocks.assign(reef_band())
	# rıhtımdan havuza uzanan beton iskele (kırılmaz)
	piers = []   # iskele kaldırıldı (ADR-0025)
	for isl in map_def.islands:   # kaya adacıkları (Taş Adalar)
		rocks.append({"pos": isl[0], "r": float(isl[1]), "island": true})
	for p in map_def.buoys:
		add_object(SimBody.Kind.BUOY, p)
	for bg in map_def.barges:
		add_object(SimBody.Kind.BARGE, bg[0], bg[1])
	for p in map_def.mines:
		add_object(SimBody.Kind.MINE, p)

func add_ship(class_id: String, p: Vector2, head: float, name_: String, is_player_: bool, perk := "", upgrades := {}) -> SimBody:
	var s := SimBody.new()
	s.id = _next_id
	_next_id += 1
	s.kind = SimBody.Kind.SHIP
	s.class_id = class_id
	s.perk = perk
	s.cls = ShipClasses.stats(class_id, perk, upgrades)
	s.upgrades = upgrades
	s.pos = p
	s.heading = head
	s.mass = s.cls.mass
	s.radius = s.cls.width * 0.5
	s.half_len = (s.cls.length - s.cls.width) * 0.5
	s.hp = s.cls.hp
	s.max_hp = s.cls.hp
	s.display_name = name_
	s.is_player = is_player_
	s.is_bot = not is_player_
	s.ability = ShipClasses.ABILITY_WATER
	bodies.append(s)
	ships.append(s)
	if is_player_:
		player = s
	return s

func add_object(kind: int, p: Vector2, head := 0.0) -> SimBody:
	var b := SimBody.new()
	b.id = _next_id
	_next_id += 1
	b.kind = kind
	b.pos = p
	b.heading = head
	b.pullable = true
	match kind:
		SimBody.Kind.BUOY:
			b.mass = 0.3
			b.radius = 0.8
		SimBody.Kind.BARGE:
			# terk edilmiş ahşap sandal (C&C p_rowboat)
			b.mass = 1.2
			b.radius = 0.9
			b.half_len = 2.1
		SimBody.Kind.MINE:
			b.mass = 0.5
			b.radius = 0.8
	bodies.append(b)
	return b

# ------------------------------------------------------------------ oyuncu işlemleri

func fire_or_release(s: SimBody) -> void:
	if not s.alive:
		return
	if s.rope_out != null:
		var r := s.rope_out
		if r.state == SimRope.State.FLYING:
			return   # kanca yoldayken ikinci basış halatı iptal etmesin (ADR-0042)
		if r.state == SimRope.State.ATTACHED and r.target.is_ship() and r.target.in_race():
			# savurma: bırakılan tekne kısa süre dümen tutmaz, hızıyla kayar (ADR-0030)
			r.target.stun_t = STUN_TIME
			r.target.last_hitter = s
			r.target.last_hit_time = time
		_break_rope(r, "birakildi")
		return
	if s.rope_cd > 0.0:
		return
	var t := select_target(s)
	if t == null:
		s.rope_cd = MISS_COOLDOWN
		_emit({"type": "rope_miss", "ship": s})
		return
	var r := SimRope.new()
	r.owner = s
	r.target = t
	r.fmax = s.cls.fmax * (0.5 if s.ghost else 1.0)
	r.fly_total = minf(s.pos.distance_to(t.pos) / SimRope.HOOK_SPEED, SimRope.MAX_FLY)
	s.rope_out = r
	ropes.append(r)
	_emit({"type": "rope_fired", "ship": s, "target": t})

## Su topu (her römorkörde)
func use_ability(s: SimBody) -> void:
	if not s.alive or s.ghost or s.ability_cd > 0.0:
		return
	var a: Dictionary = ShipClasses.ABILITIES[ShipClasses.ABILITY_WATER]
	s.ability = ShipClasses.ABILITY_WATER
	s.ability_cd = a.cooldown * float(mods.get("water_cd", 1.0))
	s.ability_t = a.duration
	s.water_hit_ids.clear()
	_emit({"type": "ability", "ship": s, "ability": s.ability})

## §4.1 akıllı hedef seçimi
func select_target(s: SimBody) -> SimBody:
	var rng_: float = s.cls.rope_range
	for cone_deg in [60.0, 120.0]:
		var best: SimBody = null
		var best_key := []
		for b in bodies:
			if b == s or not b.targetable():
				continue
			if s.ghost and b.is_ship():
				continue
			if tutorial and s.is_player and not b.is_ship():
				continue   # eğitim "kanca rakibe takılır" diyor: şamandıra/mayına gitmesin (ADR-0041)
			var d := s.pos.distance_to(b.pos)
			if d > rng_:
				continue
			var ang := absf(Geom.angle_diff(s.heading, (b.pos - s.pos).angle()))
			if ang > deg_to_rad(cone_deg):
				continue
			if not line_of_sight(s.pos, b.pos):
				continue
			var score := 0.6 * d / rng_ + 0.4 * ang / deg_to_rad(60.0)
			var key := [snappedf(score, 0.0001), 0 if b.is_ship() else 1, b.hp if b.is_ship() else 0.0, b.id]
			if best == null or _key_less(key, best_key):
				best = b
				best_key = key
		if best != null:
			return best
	return null

func _key_less(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] < b[i]:
			return true
		if a[i] > b[i]:
			return false
	return false

func line_of_sight(a: Vector2, b: Vector2) -> bool:
	for r in rocks:
		if Geom.segment_hits_circle(a, b, r.pos, r.r):
			return false
	for p in piers:
		if p.alive and Geom.segment_hits_rect(a, b, p.rect):
			return false
	return true

# ------------------------------------------------------------------ adım

func step(dt: float) -> void:
	time += dt
	_update_timers(dt)
	for s in ships:
		if finished:   # maç bitti: kimse sürmez, saldırmaz; tekneler süzülüp durur
			s.input_dir = Vector2.ZERO
			s.ability_t = 0.0
		elif s.alive and bots.has(s.id) and not s.ghost:
			bots[s.id].update(self, s, dt)
	_apply_controls(dt)
	_update_ropes(dt)
	if hazard_enabled and float(map_def.hazard) > 0.0:
		_update_hazard(dt)
	_update_zone(dt)
	_update_wind(dt)
	_water_jets(dt)
	_integrate(dt)
	_collide_bodies()
	_rope_barriers()
	_rope_limits()   # konum güncellendikten sonra da: halat boyu kesin sınır
	_collide_static()
	_sink_on_reefs(dt)
	_check_end()

## Daralan alan (ADR-0042): son 40 saniyede ya da 3 tekne kalınca oyun alanı ortaya doğru daralır.
## Dışarıda kalan tekne hasar alır; yarışın sonunda herkes yüz yüze gelir.
const ZONE_TIME := 80.0          ## en geç bu saniyede başlar
const ZONE_SHIPS := 3            ## ya da bu kadar tekne kalınca
const ZONE_SHIPS_MIN := 30.0
const ZONE_WARN := 3.0
const ZONE_SHRINK := 32.0        ## tam daralma süresi (s)
const ZONE_FROM := Vector2(99, 48)
const ZONE_TO := Vector2(25, 16)
const ZONE_DPS := Vector2(3.0, 10.0)   ## dışarıda saniyede: yavaş başlar, kaldıkça artar
const ZONE_DPS_RAMP := 10.0
var zone_on := false
var zone_t := 0.0
var zone_half := ZONE_FROM

## 1'in altı içeride, üstü dışarıda
func zone_e(p: Vector2) -> float:
	return ((p - CENTER) / zone_half).length() if zone_on else 0.0

func _update_zone(dt: float) -> void:
	if tutorial or finished or not zone_enabled:
		return
	if not zone_on:
		if time >= ZONE_TIME or (time >= ZONE_SHIPS_MIN and race_count() <= ZONE_SHIPS):
			zone_on = true
			zone_t = -ZONE_WARN
			_emit({"type": "zone_warning"})
		return
	zone_t += dt
	zone_half = ZONE_FROM.lerp(ZONE_TO, clampf(zone_t / ZONE_SHRINK, 0.0, 1.0))
	for s in ships:
		if not s.in_race() or zone_e(s.pos) <= 1.0:
			s.out_t = maxf(0.0, s.out_t - dt * 2.0)
		else:
			if s.out_t <= 0.0:
				_emit({"type": "zone_out", "ship": s})
			s.out_t += dt
			s.vel += (CENTER - s.pos).normalized() * 2.0 * dt
			apply_damage(s, lerpf(ZONE_DPS.x, ZONE_DPS.y, clampf(s.out_t / ZONE_DPS_RAMP, 0.0, 1.0)) * dt, null, "alan")

## Fırtına: rüzgâr bütün yarıştaki teknelere sabit ivme verir; yönü 16–22 s'de bir döner.
func _update_wind(dt: float) -> void:
	if float(map_def.wind) <= 0.0:
		return
	_wind_t -= dt
	if _wind_t <= 0.0:
		_wind_t = rng.randf_range(16.0, 22.0)
		wind = wind.rotated(rng.randf_range(0.9, 2.2) * (1.0 if rng.randf() < 0.5 else -1.0))
		_emit({"type": "wind_shift", "dir": wind})
	for s in ships:
		if s.in_race() and not s.anchored():
			s.vel += wind * dt

## Gergin halat (ADR-0033): iki gövde arasındaki halat, başka bir teknenin içinden geçemeyeceği bir engeldir.
## Halata dayanan tekne geri itilir; tepki halatın iki ucundaki gövdelere paylaştırılır.
const ROPE_BARRIER_PUSH := 0.3

func _rope_barriers() -> void:
	for r in ropes:
		if r.state != SimRope.State.ATTACHED or not r.target.alive:
			continue
		var a: Vector2 = r.owner.pos
		var b: Vector2 = r.target.pos
		if a.distance_to(b) < 1.0:
			continue
		for s in ships:
			if s == r.owner or s == r.target or not s.alive or s.ghost:
				continue
			var cp: Array = Geom.closest_points_segments(s.seg_a(), s.seg_b(), a, b)
			var ps: Vector2 = cp[0]
			var pr: Vector2 = cp[1]
			# uçlardaki gövdelerle zaten gövde çarpışması var; yalnız aradaki halata bak
			var t := (pr - a).dot(b - a) / (b - a).length_squared()
			if t < 0.08 or t > 0.92:
				continue
			var d := ps - pr
			var dist := d.length()
			var lim := s.radius + 0.25
			if dist >= lim:
				continue
			var n := d / dist if dist > 0.001 else (b - a).orthogonal().normalized()
			if dist <= 0.001 and n.dot(s.vel) > 0.0:
				n = -n
			s.pos += n * (lim - dist)
			var imp := _bounce(s, n)
			if imp > 0.0:
				var k := imp * ROPE_BARRIER_PUSH * s.mass
				r.owner.vel -= n * k * (1.0 - t) * r.owner.inv_mass()
				if r.target.kind != SimBody.Kind.MINE:
					r.target.vel -= n * k * t * r.target.inv_mass()
				if imp > 2.0:
					_emit({"type": "rope_bump", "ship": s, "pos": ps})

## Kayalığa değen gemi batar. Batıranın puanı: son çarpan ya da halatla sürükleyen.
## Kayalık hasarı (ADR-0031): değen tekne anında batmaz. Çarpma hızına göre darbe hasarı,
## kayaya sürtündükçe de saniye başına hasar alır; dayanıklılığı biterse batar.
const REEF_HIT_BASE := 10.0
const REEF_HIT_K := 3.5       ## çarpma hızı (m/s) başına ek darbe hasarı
const REEF_GRIND := 14.0      ## kayaya sürtünürken saniyede
const IDLE_VULN := 2.5       ## dümen tutmayan oyuncu daha çok hasar alır (ADR-0042)
const TOW_GUARD := 0.42      ## rakip çekerken kayaya sürtmek oyuncuya az hasar verir: hasarının %60'ı buradan geliyordu (ADR-0042)
const FLING_MULT := 2.0      ## oyuncunun BIRAK ile kayaya savurduğu tekneye çarpma hasarı (ADR-0042)
const REEF_HIT_CD := 0.5      ## aynı gemiye iki darbe arası (s)

func _sink_on_reefs(dt: float) -> void:
	for id in _reef_hits:
		var b: SimBody = _reef_hits[id][0]
		var imp: float = _reef_hits[id][1]
		if not b.in_race():
			continue
		var src: SimBody = b.last_hitter if b.last_hitter != null and time - b.last_hit_time < 5.0 else null
		var dmg := REEF_GRIND * dt
		var fling := src != null and src.is_player and b.stun_t > 0.0 and imp > 1.5
		if imp > 0.8 and b.reef_hit_cd <= 0.0:
			b.reef_hit_cd = REEF_HIT_CD
			dmg += (REEF_HIT_BASE + REEF_HIT_K * imp) * (FLING_MULT if fling else 1.0)
			if fling:
				_emit({"type": "fling", "ship": src, "target": b})
			_emit({"type": "reef", "ship": b, "pos": b.pos, "impact": imp})
		apply_damage(b, dmg, src, "kaya")
	_reef_hits.clear()

## Su topu (FiFi monitörü): önündeki konide kalan cisimleri jet yönünde iter, atan hafifçe geri teper.
func _water_jets(dt: float) -> void:
	for s in ships:
		if not s.in_race() or not s.ability_active(ShipClasses.ABILITY_WATER):
			continue
		var fwd := s.forward()
		var cos_lim := cos(deg_to_rad(WATER_HALF_ANGLE))
		for o in bodies:
			if o == s or not o.alive or o.ghost or o.kind == SimBody.Kind.MINE or o.inv_mass() <= 0.0:
				continue
			var d := o.pos - s.pos
			var dist := d.length()
			if dist < 0.5 or dist > WATER_RANGE:
				continue
			var dir := d / dist
			if fwd.dot(dir) < cos_lim:
				continue
			var push := (fwd + dir).normalized() * WATER_FORCE * float(mods.get("water_force", 1.0)) * (1.0 - 0.5 * dist / WATER_RANGE)
			o.vel += push * o.inv_mass() * dt
			if o.is_ship():
				o.last_hitter = s
				o.last_hit_time = time
				if not s.water_hit_ids.has(o.id):
					s.water_hit_ids[o.id] = true
					s.stat_water_hits += 1
		s.vel -= fwd * 2.5 * dt

func _update_timers(dt: float) -> void:
	for s in ships:
		if not s.alive:
			continue
		s.rope_cd = maxf(0.0, s.rope_cd - dt)
		s.ability_cd = maxf(0.0, s.ability_cd - dt)
		s.ability_t = maxf(0.0, s.ability_t - dt)
		s.untargetable_t = maxf(0.0, s.untargetable_t - dt)
		s.spawn_protect = maxf(0.0, s.spawn_protect - dt)
		s.stun_t = maxf(0.0, s.stun_t - dt)
		if s.in_race():
			if s.input_dir.length() > 0.3:
				s.steer_t += dt
				s.idle_t = 0.0
			elif s.is_player and time > SPAWN_PROTECT and not tutorial:
				s.idle_t += dt
		s.reef_hit_cd = maxf(0.0, s.reef_hit_cd - dt)

## Halatla yakalanmış tekne: motoru kısmen boşa döner (çekilip götürülebilsin)
const HOOKED_THRUST := 0.15
const HOOKED_DRAG := 0.4     ## çekilen teknenin su direnci çarpanı (motoru boşta, kolay sürüklenir)
const OWNER_REACTION := 0.35 ## çeken römorkör halat kuvvetinin yalnız bu kadarını hisseder (çeki kancası/vinç)
const STUN_TIME := 1.4
## Halattan kurtulma (ADR-0033): yakalanan, joystick'i sağa-sola sallar; yön değişimi göstergeyi doldurur
const STRUGGLE_GAIN := 0.045     ## yön değişimi (radyan) başına; hızlı sallamayla ~2–3 s, yavaşla ~4–5 s
const STRUGGLE_COMBO := 0.2      ## ritimli çırpınmanın seri başına ek kazancı (en çok 4 seri = +%80)
const STRUGGLE_DECAY := 0.12     ## saniyede boşalma
const ESCAPE_IMMUNE := 2.5       ## kurtulduktan sonra yeniden halat yemez (s)
const STUN_DRAG := 0.55      ## savrulan tekne hızını saniyede bu oranda korur

func _update_struggle(dt: float, hooked: Dictionary) -> void:
	for s in ships:
		if not hooked.has(s.id) or not s.in_race():
			s.struggle = 0.0
			s.steer_combo = 0
			s._last_in = Vector2.ZERO
			continue
		if s.input_dir.length() > 0.55:
			var d := s.input_dir.normalized()
			if s._last_in != Vector2.ZERO:
				var da := s._last_in.angle_to(d)
				s._swing_t += dt
				if s.is_player and absf(da) > 0.002:
					if signf(da) != signf(s._swing):   # yön değişti: ritim doğruysa seri artar
						s.steer_combo = mini(s.steer_combo + 1, 4) if absf(s._swing) > 0.7 and s._swing_t > 0.1 and s._swing_t < 0.55 else 0
						s._swing = 0.0
						s._swing_t = 0.0
					s._swing += da
				s.struggle += absf(da) * STRUGGLE_GAIN * (1.0 + STRUGGLE_COMBO * s.steer_combo)
			s._last_in = d
		s.struggle = maxf(0.0, s.struggle - STRUGGLE_DECAY * dt)
		if s.struggle >= 1.0:
			for r in ropes.duplicate():
				if r.target == s and r.state == SimRope.State.ATTACHED:
					_break_rope(r, "kurtuldu")
			s.struggle = 0.0
			s._last_in = Vector2.ZERO
			s.untargetable_t = ESCAPE_IMMUNE
			_emit({"type": "escaped", "ship": s})

func _apply_controls(dt: float) -> void:
	var hooked := {}
	for r in ropes:
		if r.state == SimRope.State.ATTACHED and r.target.is_ship():
			hooked[r.target.id] = true
	_update_struggle(dt, hooked)
	for s in bodies:
		if not s.alive:
			continue
		if not s.is_ship():
			var keep := 0.5 if s.kind == SimBody.Kind.BARGE else 0.35
			s.vel *= pow(keep, dt)
			continue
		if s.stun_t > 0.0:
			s.vel *= pow(STUN_DRAG, dt)
			continue
		var power := clampf(s.input_dir.length(), 0.0, 1.0)
		var vmax := s.vmax()
		var acc := s.accel()
		var speed := s.vel.length()
		if power > 0.05:
			var diff := Geom.angle_diff(s.heading, s.input_dir.angle())
			var turn := deg_to_rad(s.cls.turn) * (0.35 + 0.65 * minf(1.0, speed / vmax))
			s.heading = wrapf(s.heading + clampf(diff, -turn * dt, turn * dt), -PI, PI)
			var thrust := power * acc
			if absf(diff) > PI * 0.5:
				thrust *= 0.5
			if hooked.has(s.id):
				thrust *= HOOKED_THRUST
			s.vel += s.forward() * thrust * dt
		var fwd := s.forward()
		var side := fwd.orthogonal()
		var vf := s.vel.dot(fwd)
		var vl := s.vel.dot(side)
		vf -= (acc / vmax) * vf * dt * (HOOKED_DRAG if hooked.has(s.id) else 1.0)
		if power <= 0.05:
			vf -= signf(vf) * minf(absf(vf), 1.5 * dt)
		vl *= pow(LAT_KEEP_PER_SEC, dt)
		s.vel = fwd * vf + side * vl

func _update_ropes(dt: float) -> void:
	var forces := {}       ## body.id -> Vector2 (kN)
	var incoming := {}     ## body.id -> toplam gelen kuvvet büyüklüğü
	var pending := []      ## [rope, n, F]
	for r: SimRope in ropes.duplicate():
		var o := r.owner
		var t := r.target
		if not o.alive or not t.alive or (t.is_ship() and t.ghost):
			_break_rope(r, "eleme")
			continue
		if r.state == SimRope.State.FLYING:
			r.fly_t += dt
			if not t.targetable() or not line_of_sight(o.pos, t.pos):
				_break_rope(r, "iptal")
				continue
			if r.fly_t >= r.fly_total:
				r.state = SimRope.State.ATTACHED
				r.length = maxf(SimRope.MIN_LENGTH, o.pos.distance_to(t.pos))
				o.stat_ropes += 1
				_emit({"type": "rope_attached", "ship": o, "target": t})
			continue
		r.age += dt
		if r.age >= SimRope.MAX_AGE:
			_break_rope(r, "sure")
			continue
		var d := t.pos - o.pos
		var dist := d.length()
		if dist > o.cls.rope_range * SimRope.RANGE_BREAK_FACTOR:
			_break_rope(r, "mesafe")
			continue
		# vinç kendiliğinden çeki boyuna sarar (SAR düğmesi yok, ADR-0030)
		var tow := SimRope.TOW_LENGTH + o.half_len + o.radius + t.radius + (t.half_len if t.is_ship() else 0.0)
		if r.length > tow and dist - r.length < 0.6:
			r.length = maxf(tow, r.length - o.cls.reel * dt)
		r.tension = 0.0
		if dist > r.length and dist > 0.001:
			var n := d / dist
			var relv := (t.vel - o.vel).dot(n)
			var demand := SimRope.SPRING_K * (dist - r.length) + SimRope.DAMPING * relv
			var f := clampf(demand, 0.0, r.fmax)
			r.tension = f
			if f > 0.0:
				pending.append([r, n, f])
				incoming[t.id] = incoming.get(t.id, 0.0) + f
		else:
			r.overload_t = 0.0
	for item in pending:
		var r: SimRope = item[0]
		var n: Vector2 = item[1]
		var f: float = item[2]
		var total: float = incoming[r.target.id]
		if total > INCOMING_CAP:
			f *= INCOMING_CAP / total
			r.tension = f
		forces[r.target.id] = forces.get(r.target.id, Vector2.ZERO) - n * f
		forces[r.owner.id] = forces.get(r.owner.id, Vector2.ZERO) + n * f * (OWNER_REACTION if r.target.is_ship() else 1.0)
	for b in bodies:
		if forces.has(b.id):
			b.vel += forces[b.id] * b.inv_mass() * dt

## Halat lastik gibi uzamaz (ADR-0038): iki uç arası halat boyu + MAX_STRETCH'i geçemez.
## Geçerse iki gövde kütleleriyle orantılı geri çekilir ve birbirinden uzaklaşma hızları kesilir.
func _rope_limits() -> void:
	for r: SimRope in ropes:
		if r.state != SimRope.State.ATTACHED:
			continue
		var o := r.owner
		var t := r.target
		var d := t.pos - o.pos
		var dist := d.length()
		var lim := r.length + SimRope.MAX_STRETCH
		if dist <= lim or dist < 0.001:
			continue
		var n := d / dist
		var wo := o.inv_mass()
		var wt := t.inv_mass()
		var w := wo + wt
		if w <= 0.0:
			continue
		var ex := dist - lim
		o.pos += n * ex * (wo / w)
		t.pos -= n * ex * (wt / w)
		var sep := (t.vel - o.vel).dot(n)
		if sep > 0.0:
			o.vel += n * sep * (wo / w)
			t.vel -= n * sep * (wt / w)

func _break_rope(r: SimRope, reason: String) -> void:
	if not ropes.has(r):
		return
	ropes.erase(r)
	if r.owner.rope_out == r:
		r.owner.rope_out = null
	r.owner.rope_cd = r.owner.cls.rope_cd
	_emit({"type": "rope_broken", "ship": r.owner, "target": r.target, "reason": reason})

func _update_hazard(dt: float) -> void:
	hazard.t -= dt
	match hazard.state:
		"idle":
			if hazard.t <= 0.0:
				hazard.pos = _pick_hazard_pos()
				hazard.state = "warn"
				hazard.t = HAZARD_WARN
				_emit({"type": "hazard_warning", "pos": hazard.pos})
		"warn":
			if hazard.t <= 0.0:
				hazard.state = "active"
				hazard.t = HAZARD_ACTIVE
				_emit({"type": "hazard_active", "pos": hazard.pos})
		"active":
			var c: Vector2 = hazard.pos
			var rad: float = hazard.r
			for b in bodies:
				if not b.alive or b.ghost or b.anchored() or b.kind == SimBody.Kind.MINE:
					continue
				var d := c - b.pos
				var dist := d.length()
				if dist < rad * 1.8 and dist > 0.01:
					var n := d / dist
					var pull := 2.0 + 5.0 * (1.0 - dist / (rad * 1.8))
					b.vel += (n * pull + n.orthogonal() * 3.0) * dt
				if b.is_ship() and dist < rad:
					apply_damage(b, HAZARD_DPS * dt, null, "girdap")
			if hazard.t <= 0.0:
				hazard.state = "idle"
				hazard.t = rng.randf_range(9.0, 14.0) / float(map_def.hazard)
				_emit({"type": "hazard_end"})

func _pick_hazard_pos() -> Vector2:
	for i in 20:
		var p := CENTER + Vector2(rng.randf_range(-48, 48), rng.randf_range(-19, 19))
		var ok := true
		for r in rocks:
			if p.distance_to(r.pos) < HAZARD_RADIUS + r.r:
				ok = false
		if ok:
			return p
	return Vector2.ZERO

func _integrate(dt: float) -> void:
	for b in bodies:
		if not b.alive:
			continue
		if b.anchored():
			b.vel = Vector2.ZERO
			continue
		if b.is_ship():
			var cap := b.vmax() * MAX_SPEED_FACTOR
			if b.vel.length() > cap:
				b.vel = b.vel.normalized() * cap
		b.pos += b.vel * dt

# ------------------------------------------------------------------ çarpışma

func _collide_bodies() -> void:
	var n_b := bodies.size()
	for i in n_b:
		var a := bodies[i]
		if not a.alive or a.ghost:
			continue
		for j in range(i + 1, n_b):
			var b := bodies[j]
			if not b.alive or b.ghost:
				continue
			if a.kind == SimBody.Kind.MINE and b.kind == SimBody.Kind.MINE:
				continue
			var cp := Geom.closest_points_segments(a.seg_a(), a.seg_b(), b.seg_a(), b.seg_b())
			var pa: Vector2 = cp[0]
			var pb: Vector2 = cp[1]
			var delta := pb - pa
			var dist := delta.length()
			var rsum := a.radius + b.radius
			if dist >= rsum:
				continue
			if a.kind == SimBody.Kind.MINE or b.kind == SimBody.Kind.MINE:
				_explode_mine(a if a.kind == SimBody.Kind.MINE else b)
				continue
			var n := delta / dist if dist > 0.0001 else (b.pos - a.pos).normalized()
			if n == Vector2.ZERO:
				n = Vector2.RIGHT
			var ia := a.inv_mass()
			var ib := b.inv_mass()
			if ia + ib <= 0.0:
				continue
			var pen := rsum - dist
			a.pos -= n * pen * ia / (ia + ib)
			b.pos += n * pen * ib / (ia + ib)
			# itme: kendi yönünde ilerleyen gemi diğerini itiyor sayılır (kayalığa itince puan)
			if a.is_ship() and b.is_ship():
				if a.vel.dot(n) > 0.5 and a.vel.dot(n) > -b.vel.dot(n):
					b.last_hitter = a
					b.last_hit_time = time
				elif b.vel.dot(-n) > 0.5:
					a.last_hitter = b
					a.last_hit_time = time
			var relv := (b.vel - a.vel).dot(n)
			if relv >= 0.0:
				continue
			var jimp := -(1.0 + RESTITUTION) * relv / (ia + ib)
			a.vel -= n * jimp * ia
			b.vel += n * jimp * ib
			var impact := -relv
			_collision_damage(a, b, impact, pa + n * a.radius, n)

## §5 gemi–gemi ve gemi–nesne hasarı
func _collision_damage(a: SimBody, b: SimBody, v: float, contact: Vector2, n: Vector2) -> void:
	if v <= 3.0 or (not a.is_ship() and not b.is_ship()):
		return
	var key := "%d_%d" % [a.id, b.id]
	if time - _hit_times.get(key, -99.0) < HIT_COOLDOWN:
		return
	_hit_times[key] = time
	var base := 4.0 * (v - 3.0) * 2.0
	if a.is_ship():
		var dmg := base * b.mass / (a.mass + b.mass)
		if _is_bow(a, contact):
			dmg *= 0.5
		apply_damage(a, dmg, _damage_source(b), "carpisma", _source_scale(b))
	if b.is_ship():
		var contact_b := contact + n * 0.0
		var dmg_b := base * a.mass / (a.mass + b.mass)
		if _is_bow(b, contact_b):
			dmg_b *= 0.5
		apply_damage(b, dmg_b, _damage_source(a), "carpisma", _source_scale(a))
	_emit({"type": "collision", "a": a, "b": b, "speed": v, "pos": contact})

func _is_bow(s: SimBody, contact: Vector2) -> bool:
	var to := contact - s.pos
	if to.length() < 0.01:
		return false
	return absf(Geom.angle_diff(s.heading, to.angle())) <= deg_to_rad(30.0)

## Nesne çarptıysa hasar, onu halatla çeken gemiye yazılır
func _damage_source(b: SimBody) -> SimBody:
	if b.is_ship():
		return b
	for r in ropes:
		if r.target == b and r.state == SimRope.State.ATTACHED:
			return r.owner
	return null

func _source_scale(b: SimBody) -> float:
	var src := _damage_source(b)
	if src != null and not b.is_ship() and src.ghost:
		return 0.5
	return 1.0

func _collide_static() -> void:
	for b in bodies:
		if not b.alive or b.anchored():
			continue
		var worst := 0.0
		var pts := [b.seg_a(), b.seg_b()]
		# arena duvarları
		for p in pts:
			var corr := Vector2.ZERO
			if p.x - b.radius < ARENA.position.x:
				corr.x = ARENA.position.x - (p.x - b.radius)
			elif p.x + b.radius > ARENA.end.x:
				corr.x = ARENA.end.x - (p.x + b.radius)
			if p.y - b.radius < ARENA.position.y:
				corr.y = ARENA.position.y - (p.y - b.radius)
			elif p.y + b.radius > ARENA.end.y:
				corr.y = ARENA.end.y - (p.y + b.radius)
			if corr != Vector2.ZERO:
				b.pos += corr
				worst = maxf(worst, _bounce(b, corr.normalized()))
		# kayalar: gemi değerse batar (eğitimde oyuncu ve başlangıç korumasındakiler seker)
		for r in rocks:
			var q := Geom.closest_point_on_segment(r.pos, b.seg_a(), b.seg_b())
			var d: Vector2 = q - r.pos
			var dist := d.length()
			var rs: float = b.radius + r.r
			if dist < rs:
				var n := d / dist if dist > 0.001 else Vector2.RIGHT
				b.pos += n * (rs - dist)
				var imp_r := _bounce(b, n)
				if b.is_ship() and b.in_race() and b.spawn_protect <= 0.0:
					var prev: Array = _reef_hits.get(b.id, [b, 0.0])
					_reef_hits[b.id] = [b, maxf(prev[1], imp_r)]
		# iskeleler
		for pier in piers:
			if not pier.alive:
				continue
			var best_d := INF
			var best_q := Vector2.ZERO
			var best_p := Vector2.ZERO
			for k in 5:
				var p: Vector2 = b.seg_a().lerp(b.seg_b(), float(k) / 4.0)
				var q := Geom.closest_point_on_rect(p, pier.rect)
				var dd := p.distance_to(q)
				if dd < best_d:
					best_d = dd
					best_q = q
					best_p = p
			if best_d < b.radius:
				var n: Vector2 = (best_p - best_q).normalized() if best_d > 0.001 else (b.pos - pier.rect.get_center()).normalized()
				b.pos += n * (b.radius - best_d)
				var imp := _bounce(b, n)
				worst = maxf(worst, imp)
				if imp > 3.0:
					pier.hp -= 8.0 * (imp - 3.0) * b.mass
					if pier.hp <= 0.0:
						pier.alive = false
						_emit({"type": "pier_broken", "rect": pier.rect})
		if b.is_ship() and worst > 4.0:
			apply_damage(b, 2.0 * (worst - 4.0), null, "duvar")

func _bounce(b: SimBody, n: Vector2) -> float:
	var vn := b.vel.dot(n)
	if vn < 0.0:
		b.vel -= n * vn * (1.0 + RESTITUTION)
		return -vn
	return 0.0

func _explode_mine(m: SimBody) -> void:
	if not m.alive:
		return
	m.alive = false
	var src := _damage_source(m)
	for r in ropes.duplicate():
		if r.target == m or r.owner == m:
			_break_rope(r, "eleme")
	for b in bodies:
		if not b.alive or b == m or b.ghost or b.kind == SimBody.Kind.MINE:
			continue
		var d := b.pos - m.pos
		var dist := d.length()
		if dist < MINE_RADIUS:
			var n := d / dist if dist > 0.01 else Vector2.RIGHT
			b.vel += n * 12.0 * (1.0 - dist / MINE_RADIUS) * b.inv_mass() * minf(b.mass, 1.5)
			if b.is_ship():
				apply_damage(b, MINE_DAMAGE, src, "mayin")
	_emit({"type": "mine", "pos": m.pos})

# ------------------------------------------------------------------ hasar ve eleme

func apply_damage(t: SimBody, amount: float, source: SimBody, kind: String, scale := 1.0) -> void:
	if finished or not t.in_race() or amount <= 0.0 or t.spawn_protect > 0.0:
		return
	amount *= scale
	if t.is_player and not tutorial:
		if t.idle_t > BotAI.IDLE_BAIT:
			amount *= IDLE_VULN
		elif kind == "kaya" and t.rope_out != null and t.rope_out.state == SimRope.State.ATTACHED and t.rope_out.target.is_ship():
			amount *= TOW_GUARD
	if ease > 0.0:
		amount *= (1.0 - 0.45 * ease) if t.is_player else (1.0 + 0.35 * ease if source != null and source.is_player else 1.0)
	t.dmg_by[kind] = float(t.dmg_by.get(kind, 0.0)) + amount
	if source == t:
		source = null
	if source == null and kind != "carpisma":
		# çevre hasarı: hedefi halatla çeken gemiye yazılır (§ puan: tehlikeye çarptırma)
		for r in ropes:
			if r.target == t and r.state == SimRope.State.ATTACHED and r.owner.is_ship():
				source = r.owner
				var akey := "%d_%d" % [source.id, t.id]
				if time - _assist_times.get(akey, -99.0) > 3.0:
					_assist_times[akey] = time
					source.stat_hazard_assists += 1
				break
	if source != null and source.is_ship():
		source.stat_damage += minf(amount, t.hp)
		t.last_hitter = source
		t.last_hit_time = time
	if tutorial and t.is_player:
		amount *= 0.3
		t.hp = maxf(t.hp - amount, t.max_hp * 0.2) + amount   # eğitimde oyuncu batmaz
	# Kayalık her zaman batırır (ADR-0026). ADR-0037: bir rakibin darbesi de (çarpışma ya da onun
	# ittiği/sürüklediği tekneyle mayın) son darbe olabilir: gücü biten tekne vurularak batırılır.
	# Sahipsiz hasar (girdap, kimsenin itmediği mayın) dayanıklılığı %10'un altına indirmez.
	if tutorial and kind == "kaya" and not t.is_player:
		amount *= TUTORIAL_REEF_MULT
	var by_rival: bool = source != null and source.is_ship() and source != t and kind in ["carpisma", "mayin"]
	if (kind == "kaya" or kind == "alan" or by_rival) and not (tutorial and t.is_player):
		t.hp = maxf(t.hp - amount, 0.0)
	else:
		t.hp = maxf(t.hp - amount, t.max_hp * 0.1)
	if (kind != "girdap" and kind != "kaya" and kind != "alan") or amount >= 1.0:
		_emit({"type": "hit", "ship": t, "amount": amount, "kind": kind, "source": source})
	if t.hp <= 0.0:
		_eliminate(t)

func _eliminate(t: SimBody) -> void:
	t.hp = 0.0
	t.elim_rank = race_count()
	t.elim_time = time
	var killer: SimBody = null
	if t.last_hitter != null and t.last_hitter != t and time - t.last_hit_time < 4.0:
		killer = t.last_hitter
		killer.stat_elims += 1
	for r in ropes.duplicate():
		if r.owner == t or r.target == t:
			_break_rope(r, "eleme")
	if t.is_player:
		t.ghost = true
	else:
		t.alive = false
	_emit({"type": "eliminated", "ship": t, "by": killer, "rank": t.elim_rank})

func race_count() -> int:
	var c := 0
	for s in ships:
		if s.in_race():
			c += 1
	return c

func _check_end() -> void:
	if finished:
		return
	var alive_ships: Array[SimBody] = []
	for s in ships:
		if s.in_race():
			alive_ships.append(s)
	if alive_ships.size() <= 1 or (time >= TIME_LIMIT and not tutorial):
		finished = true
		end_time = time
		alive_ships.sort_custom(func(x: SimBody, y: SimBody) -> bool: return survivor_key(x) > survivor_key(y))
		for i in alive_ships.size():
			alive_ships[i].elim_rank = i + 1
			alive_ships[i].elim_time = time
		winner = alive_ships[0] if alive_ships.size() > 0 else null
		_emit({"type": "match_end", "winner": winner})

## Oyuncu elendikten sonra "Sonucu gör": maçı hemen bitirir. Oyuncunun sırası ve puanı
## elendiği anda belli olduğundan sonucu değişmez; kalan botlar can sırasına göre sıralanır.
func finish_now() -> void:
	if finished:
		return
	var alive_ships: Array[SimBody] = []
	for s in ships:
		if s.in_race():
			alive_ships.append(s)
	finished = true
	end_time = time
	alive_ships.sort_custom(func(x: SimBody, y: SimBody) -> bool: return survivor_key(x) > survivor_key(y))
	for i in alive_ships.size():
		alive_ships[i].elim_rank = i + 1
		alive_ships[i].elim_time = time
	winner = alive_ships[0] if alive_ships.size() > 0 else null
	_emit({"type": "match_end", "winner": winner})

## Süre bitince hayatta kalanların sırası (ADR-0037): önce eleme sayısı, sonra kalan dayanıklılık yüzdesi
## (mutlak can değil: ağır römorkör yalnız büyük canı yüzünden kazanmasın)
static func survivor_key(s: SimBody) -> float:
	return s.stat_elims * 1000.0 + s.hp / maxf(s.max_hp, 1.0) * 100.0

## Oyuncu savaşmadan ilk 3'e kaldıysa (hiç hasar vermedi ya da sürenin dörtte birinden az dümen tuttu)
## ödül ve puan 5. sıraya göre verilir; görünen sıra değişmez (ADR-0042).
const PASSIVE_RANK := 5

func is_passive(s: SimBody) -> bool:
	if tutorial or not s.is_player:
		return false
	var lived := s.elim_time if s.elim_rank > 0 else time
	return (s.stat_damage < 1.0 and s.stat_elims == 0) or s.steer_t < lived * 0.25

func reward_rank(s: SimBody) -> int:
	var rank := s.elim_rank if s.elim_rank > 0 else race_count()
	return maxi(rank, mini(PASSIVE_RANK, ships.size())) if is_passive(s) else rank

## docs/faz1/06 §3 puan sistemi
func compute_score(s: SimBody) -> Dictionary:
	var rank := s.elim_rank if s.elim_rank > 0 else race_count()
	var placement: int = PLACEMENT_POINTS[clampi(reward_rank(s) - 1, 0, 7)]
	var survive := minf(300.0, s.elim_time if s.elim_rank > 0 else time)
	var raw := placement + s.stat_elims * 150 + int(s.stat_damage * 2.0) + s.stat_hazard_assists * 100 + int(survive)
	var mult: float = DIFFICULTY_MULT[difficulty]
	return {
		"rank": rank,
		"placement": placement,
		"elims": s.stat_elims * 150,
		"damage": int(s.stat_damage * 2.0),
		"hazard": s.stat_hazard_assists * 100,
		"survival": int(survive),
		"multiplier": mult,
		"total": int(round(raw * mult)),
	}

func _emit(e: Dictionary) -> void:
	e["time"] = time
	events.append(e)
	if events.size() > 200:
		events = events.slice(events.size() - 200)
