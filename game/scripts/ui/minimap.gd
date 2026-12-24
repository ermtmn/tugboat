class_name Minimap
extends Control
## Sol üst köşede küçük liman haritası (ADR-0033): kayalık şerit, mayınlar, mavnalar, halatlar,
## girdap ve tüm tekneler (oyuncu sarı, botlar renkli, hayaletler soluk). Her karede yeniden çizilir.

var world: SimWorld
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _map(p: Vector2) -> Vector2:
	var a := SimWorld.ARENA
	var inner := Rect2(Vector2(8, 8), size - Vector2(16, 16))
	return inner.position + (p - a.position) / a.size * inner.size

func _draw() -> void:
	if world == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.03, 0.09, 0.16, 0.72))
	var a := SimWorld.ARENA
	var tl := _map(a.position)
	var br := _map(a.end)
	draw_rect(Rect2(tl, br - tl), Color(0.12, 0.42, 0.55, 0.85))
	# rıhtım (kuzey kara) ve mendirekler
	draw_rect(Rect2(Vector2(tl.x - 6, 0), Vector2(br.x - tl.x + 12, tl.y)), Color(0.55, 0.53, 0.48, 0.9))
	# kayalık şerit (U)
	var k := (br.x - tl.x) / a.size.x
	var bw := maxf(5.0, SimWorld.REEF_BAND * k)
	var south := _map(Vector2(0, SimWorld.REEF_SOUTH_END)).y
	var rock := Color(0.66, 0.58, 0.46)
	draw_rect(Rect2(tl, Vector2(br.x - tl.x, bw)), rock)
	draw_rect(Rect2(tl, Vector2(bw, south - tl.y)), rock)
	draw_rect(Rect2(Vector2(br.x - bw, tl.y), Vector2(bw, south - tl.y)), rock)
	draw_rect(Rect2(Vector2(tl.x, br.y - bw), Vector2(br.x - tl.x, bw)), rock)
	for rk in world.rocks:   # kaya adacıkları
		if rk.get("island", false):
			draw_circle(_map(rk.pos), float(rk.r) * k, rock)
	# girdap
	if world.hazard_enabled and world.hazard.get("state", "") in ["warn", "active"]:
		var hc := _map(world.hazard.pos)
		var pulse := 0.5 + 0.5 * sin(_t * 8.0)
		draw_circle(hc, float(world.hazard.r) * k, Color(0.9, 0.2, 0.2, 0.25 + 0.2 * pulse))
	if world.zone_on:   # daralan alanın sınırı
		var zp := PackedVector2Array()
		for i in 41:
			var q := SimWorld.CENTER + Vector2.from_angle(TAU * i / 40.0) * world.zone_half
			zp.append(_map(q.clamp(a.position, a.end)))
		draw_polyline(zp, Color(1.0, 0.45, 0.15), 4.0, true)
	# nesneler
	for b in world.bodies:
		if not b.alive:
			continue
		match b.kind:
			SimBody.Kind.MINE:
				draw_circle(_map(b.pos), 4.0, Color(0.95, 0.25, 0.2))
			SimBody.Kind.BARGE:
				draw_circle(_map(b.pos), 5.0, Color(0.75, 0.7, 0.6))
	# halatlar
	for rp in world.ropes:
		if rp.state == SimRope.State.ATTACHED:
			draw_line(_map(rp.owner.pos), _map(rp.target.pos), Color(1.0, 0.6, 0.2, 0.95), 3.0, true)
	# tekneler (oyuncu en üstte)
	var me: SimBody = world.player
	for s in world.ships:
		if s != me:
			_ship(s, false)
	if me != null:
		_ship(me, true)

func _ship(s: SimBody, mine: bool) -> void:
	if not s.alive:
		return
	var c := _map(s.pos)
	var f := Vector2.from_angle(s.heading)
	var n := f.orthogonal()
	var L := 15.0 if mine else 11.0
	var col := UiTheme.YELLOW if mine else (s.color if s.color.a > 0.0 else Color.WHITE)
	if s.ghost:
		col.a = 0.35
	var hp := clampf(s.hp / s.max_hp, 0.0, 1.0)
	if not mine and hp < 0.3 and not s.ghost:
		col = col.lerp(Color(1, 0.2, 0.2), 0.5 + 0.5 * sin(_t * 10.0))
	var pts := PackedVector2Array([c + f * L, c - f * L * 0.6 + n * L * 0.55, c - f * L * 0.6 - n * L * 0.55])
	draw_colored_polygon(pts, col)
	if mine:
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, 0.7), 1.5, true)
