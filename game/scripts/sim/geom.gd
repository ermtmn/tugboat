class_name Geom
## Basit 2D geometri yardımcıları (deniz düzlemi).

## İki doğru parçası arasındaki en yakın noktalar: [p_on_ab, p_on_cd]
static func closest_points_segments(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> Array:
	var d1 := b - a
	var d2 := d - c
	var r := a - c
	var aa := d1.dot(d1)
	var ee := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if aa <= 1e-9 and ee <= 1e-9:
		return [a, c]
	if aa <= 1e-9:
		t = clampf(f / ee, 0.0, 1.0)
	else:
		var cc := d1.dot(r)
		if ee <= 1e-9:
			s = clampf(-cc / aa, 0.0, 1.0)
		else:
			var bb := d1.dot(d2)
			var denom := aa * ee - bb * bb
			if denom > 1e-9:
				s = clampf((bb * f - cc * ee) / denom, 0.0, 1.0)
			t = (bb * s + f) / ee
			if t < 0.0:
				t = 0.0
				s = clampf(-cc / aa, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((bb - cc) / aa, 0.0, 1.0)
	return [a + d1 * s, c + d2 * t]

static func closest_point_on_segment(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-9:
		return a
	return a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)

## Doğru parçası bir çemberi kesiyor mu
static func segment_hits_circle(a: Vector2, b: Vector2, center: Vector2, radius: float) -> bool:
	return closest_point_on_segment(center, a, b).distance_to(center) < radius

## Doğru parçası eksen hizalı dikdörtgeni kesiyor mu (Liang–Barsky)
static func segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var dx := b.x - a.x
	var dy := b.y - a.y
	var p := [-dx, dx, -dy, dy]
	var q := [a.x - rect.position.x, rect.end.x - a.x, a.y - rect.position.y, rect.end.y - a.y]
	for i in 4:
		if absf(p[i]) < 1e-9:
			if q[i] < 0.0:
				return false
		else:
			var r: float = q[i] / p[i]
			if p[i] < 0.0:
				t0 = maxf(t0, r)
			else:
				t1 = minf(t1, r)
			if t0 > t1:
				return false
	return true

static func closest_point_on_rect(p: Vector2, rect: Rect2) -> Vector2:
	return Vector2(clampf(p.x, rect.position.x, rect.end.x), clampf(p.y, rect.position.y, rect.end.y))

## a'dan b'ye en kısa açı farkı (−PI..PI)
static func angle_diff(a: float, b: float) -> float:
	return wrapf(b - a, -PI, PI)
