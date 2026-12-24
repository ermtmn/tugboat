class_name BotAI
extends RefCounted
## Rakip gemi yapay zekâsı. Zorluk: 0 Kolay, 1 Orta, 2 Zor.
## İnsan üstü değildir: düşünme aralığı, nişan hatası ve dikkat payı zorlukla değişir (R-A08-01).

const PARAMS := [
	{"think": 0.6, "aim_deg": 25.0, "rope": 0.25, "ability": 0.25, "hazard": 0.5, "lead": 0.0, "power": 0.75},
	{"think": 0.35, "aim_deg": 12.0, "rope": 0.55, "ability": 0.5, "hazard": 0.85, "lead": 0.5, "power": 0.9},
	{"think": 0.18, "aim_deg": 4.0, "rope": 0.85, "ability": 0.8, "hazard": 1.0, "lead": 1.0, "power": 1.0},
	# eğitim: yavaş, halat atmaz, yetenek kullanmaz, tehlikeden zor kaçar
	{"think": 1.3, "aim_deg": 45.0, "rope": 0.0, "ability": 0.0, "hazard": 0.2, "lead": 0.0, "power": 0.32},
]
const TUTORIAL := 3
const IDLE_BAIT := 5.0       ## bu kadar saniye dümen tutmayan oyuncu öncelikli hedef olur
const TURN_DIST := 15.0      ## çekerken kayalığa bu kadar kala dümen kırılır

var p: Dictionary
var rng := RandomNumberGenerator.new()
var think_t := 0.0
var target: SimBody = null
var desired := Vector2.ZERO
var hold_time := 5.0
var retreat_t := 0.0

## diff kesirli olabilir (1,4 = Orta ile Zor arası): lig atlayınca rakipler bir anda sertleşmez (ADR-0042)
func _init(diff: float, seed_: int) -> void:
	var lo := clampi(int(diff), 0, 3)
	var f := clampf(diff - lo, 0.0, 1.0) if lo < 2 else 0.0
	p = PARAMS[lo].duplicate()
	if f > 0.0:
		for k in p:
			p[k] = lerpf(p[k], PARAMS[lo + 1][k], f)
	rng.seed = seed_
	think_t = rng.randf_range(0.0, p.think)
	# çırpınma becerisi: eğitim botu çırpınmaz; diğerleri bazen geç fark eder
	var ws := [0.35, 0.75, 1.0, 0.0]
	_wiggle_skill = lerpf(ws[lo], ws[mini(lo + 1, 3)], f)

func update(w: SimWorld, s: SimBody, dt: float) -> void:
	think_t -= dt
	retreat_t -= dt
	if think_t <= 0.0:
		think_t = p.think * rng.randf_range(0.8, 1.2)
		_think(w, s)
	s.input_dir = desired
	# halatla yakalandıysa çırpınarak kurtulmaya çalış (zorluğa göre)
	var hooked := false
	for r in w.ropes:
		if r.target == s and r.state == SimRope.State.ATTACHED and r.owner.is_ship():
			hooked = true
			break
	if not hooked:
		_hooked_for = 0.0
	else:
		_hooked_for += dt
	if hooked and _wiggle_skill > 0.0 and _hooked_for > 1.6 - _wiggle_skill:   # tepki gecikmesi
		_wiggle_t -= dt
		if _wiggle_t <= 0.0:
			_wiggle_t = rng.randf_range(0.3, 0.45) / _wiggle_skill
			_wiggle_side = -_wiggle_side
		var base := desired if desired.length() > 0.1 else s.forward()
		s.input_dir = base.normalized().rotated(_wiggle_side * 1.3)

var _wiggle_t := 0.0
var _wiggle_side := 1.0
var _wiggle_skill := 0.0
var _hooked_for := 0.0

func _think(w: SimWorld, s: SimBody) -> void:
	var avoid := _avoidance(w, s)
	if target == null or not target.in_race() or rng.randf() < 0.08:
		target = _pick_target(w, s)
	if target == null:
		desired = avoid.normalized() * p.power
		return

	var rope := s.rope_out
	var move := Vector2.ZERO
	var power: float = p.power

	if rope != null and rope.state == SimRope.State.ATTACHED:
		var t := rope.target
		var dist_t := s.pos.distance_to(t.pos)
		if rope.age > hold_time or s.hp < s.max_hp * 0.2:
			w.fire_or_release(s)
		elif t.is_ship():
			var danger := _danger_point(w, t)
			if danger != Vector2.INF and (t.pos.distance_to(danger) < 30.0 or t.idle_t > IDLE_BAIT):
				# kayalığa doğru hızlan, varmadan dümeni yana kır: çekilen tekne savrulup çarpar (ADR-0030)
				var to_d := danger - s.pos
				power = 1.0
				if to_d.length() > TURN_DIST:
					move = to_d.normalized()
				else:
					var side := to_d.orthogonal().normalized()
					if side.dot(-s.pos) < 0.0:
						side = -side     # havuzun ortasına doğru dön
					move = side
				# hedef kayalığa doğru savruluyorsa bırak: sersemleyip kayar
				var td := danger - t.pos
				if td.length() < 8.0 and t.vel.dot(td.normalized()) > 3.0:
					w.fire_or_release(s)
			else:
				# halatla kendini hedefe çek ve tam hızla çarp
				move = (t.pos - s.pos).normalized()
				power = 1.0
				if dist_t < 6.0:
					w.fire_or_release(s)
		else:
			# mayını/nesneyi rakibe savur
			move = (target.pos - s.pos).normalized()
	elif retreat_t > 0.0 and s.pos.distance_to(target.pos) < 14.0:
		# hız kazanmak için geri çekil, sonra yeniden hücum et
		# hızı korumak için hedefin çevresinde yay çiz
		var away := (s.pos - target.pos).normalized()
		var tangent := away.orthogonal() * (1.0 if (s.id % 2) == 0 else -1.0)
		if tangent.dot(s.forward()) < 0.0:
			tangent = -tangent
		move = (tangent + away * 0.6).normalized()
		power = 1.0
	else:
		var to := target.pos - s.pos
		var dist := to.length()
		var lead_t: float = p.lead * dist / maxf(s.vel.length(), 4.0)
		var aim := (target.pos + target.vel * lead_t) - s.pos
		move = aim.normalized().rotated(deg_to_rad(rng.randf_range(-p.aim_deg, p.aim_deg)))
		var closing := (s.vel - target.vel).dot(to.normalized()) if dist > 0.01 else 0.0
		if dist < 6.5 and closing < 3.0:
			retreat_t = rng.randf_range(1.8, 2.6) if p.think < 0.5 else rng.randf_range(0.6, 1.2)
		var dp := _danger_point(w, target)
		var near_danger := dp != Vector2.INF and target.pos.distance_to(dp) < 12.0
		var bait := target.idle_t > IDLE_BAIT
		if rope == null and s.rope_cd <= 0.0 and dist < s.cls.rope_range * 0.9 and (bait or (((dist > 12.0 and rng.randf() < 0.5) or near_danger) and rng.randf() < p.rope)):
			var pick := w.select_target(s)
			if pick != null and (pick == target or (pick.is_ship() and pick.in_race()) or _mine_near_enemy(w, pick, s)):
				w.fire_or_release(s)
				hold_time = rng.randf_range(3.0, 6.0) if not bait else 12.0
	_maybe_ability(w, s)

	var aw := 1.6
	if target != null and s.pos.distance_to(target.pos) < 12.0:
		aw = 0.8
	var dir := move + avoid * aw
	desired = dir.normalized() * power if dir.length() > 0.01 else Vector2.ZERO

func _pick_target(w: SimWorld, s: SimBody) -> SimBody:
	var options: Array = []
	for o in w.ships:
		if o == s or not o.in_race():
			continue
		if o.idle_t > IDLE_BAIT:
			return o   # duran tekne kolay av: hepsi ona yönelir
		var score := s.pos.distance_to(o.pos) + o.hp * 0.15
		options.append([score, o])
	if options.is_empty():
		return null
	options.sort_custom(func(a, b): return a[0] < b[0])
	var k := mini(options.size(), 3 if p.think > 0.5 else 2)
	return options[rng.randi_range(0, k - 1)][1]

## Hedefi sürüklemeye değer tehlike: etkin/yaklaşan girdap ya da mayın. Yoksa INF.
## (Duvara sürüklemek mümkün değil; duvara karşı hedef ezilir.)
func _danger_point(w: SimWorld, t: SimBody) -> Vector2:
	if w.hazard.state != "idle" and t.pos.distance_to(w.hazard.pos) < 35.0:
		return w.hazard.pos
	var best := Vector2.INF
	var best_d := INF
	for b in w.bodies:
		if b.alive and b.kind == SimBody.Kind.MINE:
			var d := t.pos.distance_to(b.pos)
			if d < best_d and d < 20.0:
				best_d = d
				best = b.pos
	for rk in w.rocks:   # kayalık: değen batar — en iyi hedef
		var d2: float = t.pos.distance_to(rk.pos) - rk.r
		if d2 < best_d + 4.0 and (d2 < 22.0 or t.idle_t > IDLE_BAIT):
			best_d = d2
			best = rk.pos
	return best

func _mine_near_enemy(w: SimWorld, pick: SimBody, s: SimBody) -> bool:
	if pick.kind != SimBody.Kind.MINE:
		return false
	for o in w.ships:
		if o != s and o.in_race() and o.pos.distance_to(pick.pos) < 10.0:
			return true
	return false

func _avoidance(w: SimWorld, s: SimBody) -> Vector2:
	var v := Vector2.ZERO
	if w.hazard.state != "idle" and rng.randf() < p.hazard:
		var d: Vector2 = s.pos - w.hazard.pos
		var lim: float = w.hazard.r * 2.2
		if d.length() < lim:
			v += d.normalized() * (lim - d.length()) / lim * 3.0
	var r := SimWorld.ARENA
	var m := 8.0
	if s.pos.x < r.position.x + m:
		v.x += 1.0
	elif s.pos.x > r.end.x - m:
		v.x -= 1.0
	if s.pos.y < r.position.y + m:
		v.y += 1.0
	elif s.pos.y > r.end.y - m:
		v.y -= 1.0
	if w.zone_on:   # daralan alan: sınıra gelmeden içeri dön
		var e := w.zone_e(s.pos)
		if e > 0.8:
			v += (SimWorld.CENTER - s.pos).normalized() * (e - 0.8) * 12.0
	for b in w.bodies:
		if b.alive and b.kind == SimBody.Kind.MINE:
			var d := s.pos - b.pos
			if d.length() < 8.0:
				v += d.normalized() * (8.0 - d.length()) / 8.0 * 1.5
	for rk in w.rocks:
		var d: Vector2 = s.pos - rk.pos
		var lim: float = rk.r + 8.0
		if d.length() < lim:
			v += d.normalized() * (lim - d.length()) / lim * 3.0
		# ileriye bak: gidiş yönünde kayalık varsa yana kaç
		var ahead := s.pos + s.vel * 1.2
		var da: Vector2 = ahead - rk.pos
		if da.length() < rk.r + 4.0:
			var side := s.vel.orthogonal().normalized()
			v += side * signf(side.dot(-d) if side.dot(-d) != 0.0 else 1.0) * -2.0
	return v

func _maybe_ability(w: SimWorld, s: SimBody) -> void:
	if s.ability_cd > 0.0 or rng.randf() > p.ability * 0.5:
		return
	var roped_by_enemy := false
	for r in w.ropes:
		if r.target == s and r.owner.is_ship():
			roped_by_enemy = true
	var use := false
	# su topu: önündeki rakibi it; halatla tutulduysa halatı atanı uzaklaştır
	for o in w.ships:
		if o == s or not o.in_race():
			continue
		var d := o.pos - s.pos
		if d.length() < 14.0 and s.forward().dot(d.normalized()) > 0.9:
			if o == target or roped_by_enemy:
				use = true
	if use:
		w.use_ability(s)

func _rope_incoming(w: SimWorld, s: SimBody) -> bool:
	for r in w.ropes:
		if r.target == s and r.state == SimRope.State.FLYING:
			return true
	return false
