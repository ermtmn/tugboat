class_name Riprap
## Rıhtım önü ve mendirek dibinde U şeklinde tek parça taş dolgu (Catch & Capital mendirek kayalığı gibi:
## suyun altında taş set, üstünde iri kaya blokları; C&C "rock" taranmış dokusu ve gri tonları).
## Simülasyondaki SimWorld.reef_band() şeridiyle aynı yeri kaplar; iç kenarında köpük çizgisi tehlikeyi okutur.

const FOAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float t_scale = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// UV.x: şerit boyunca metre, UV.y: 0 kaya tarafı → 1 açık su
	float t = TIME * 0.6;
	float n = noise(vec2(UV.x * 0.9 + t, UV.y * 3.0 - t * 0.7)) * 0.6 + noise(vec2(UV.x * 2.7 - t * 1.3, UV.y * 7.0)) * 0.4;
	float edge = 1.0 - smoothstep(0.0, 0.85, UV.y + (n - 0.5) * 0.35);
	float surge = 0.5 + 0.5 * sin(TIME * 1.7 + UV.x * 0.35);
	ALBEDO = vec3(0.94, 0.98, 1.0);
	ALPHA = clamp(edge * (0.45 + 0.4 * n) * (0.75 + 0.25 * surge), 0.0, 0.85);
}
"""

static func build(rng_seed := 7) -> Node3D:
	var root := Node3D.new()
	root.name = "Riprap"
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var a := SimWorld.ARENA
	var w := SimWorld.REEF_BAND
	var south := SimWorld.REEF_SOUTH_END + 1.5
	# şeritler: [başlangıç, bitiş, suya bakan iç yön] — rıhtım önü (kuzey), batı ve doğu mendirek dibi, güney dalgakıran
	var segs := [
		[Vector2(a.position.x, a.position.y), Vector2(a.end.x, a.position.y), Vector2(0, 1)],
		[Vector2(a.position.x, a.position.y), Vector2(a.position.x, south), Vector2(1, 0)],
		[Vector2(a.end.x, a.position.y), Vector2(a.end.x, south), Vector2(-1, 0)],
		[Vector2(a.position.x, a.end.y), Vector2(a.end.x, a.end.y), Vector2(0, -1)],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fst := SurfaceTool.new()
	fst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sg in segs:
		var p0: Vector2 = sg[0]
		var p1: Vector2 = sg[1]
		var inn: Vector2 = sg[2]
		var along := (p1 - p0).normalized()
		var L := p0.distance_to(p1)
		# su altındaki taş set (şeridi tek parça gösterir)
		_box(st, p0 + inn * w * 0.45 + along * L * 0.5, along, inn, L, w * 0.95, -1.6, 0.05, Color(0.27, 0.28, 0.27))
		# iri kaya blokları: duvardan suya doğru küçülen, üst üste binen
		var s := 0.0
		while s < L:
			var rows := 3
			for r in rows:
				var depth := (float(r) + rng.randf_range(0.1, 0.9)) / rows * w
				var size := lerpf(1.9, 1.0, depth / w) * rng.randf_range(0.75, 1.25)
				var c := p0 + along * (s + rng.randf_range(-0.4, 0.4)) + inn * depth
				var y := rng.randf_range(-0.35, 0.35) + lerpf(0.55, -0.25, depth / w)
				var col := Color(0.36, 0.35, 0.33).lerp(Color(0.22, 0.22, 0.21), rng.randf())
				_rock(st, Vector3(c.x, y, c.y), Vector3(size, size * rng.randf_range(0.55, 0.8), size * rng.randf_range(0.8, 1.15)),
					Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), col, rng)
			s += rng.randf_range(0.9, 1.3)
		# köpük çizgisi: kayaların su tarafı kenarında
		var fw := 2.2
		var e0 := p0 + inn * (w - 0.4)
		var e1 := p1 + inn * (w - 0.4)
		var q := [e0, e1, e1 + inn * fw, e0 + inn * fw]
		var uvs := [Vector2(0, 0), Vector2(L, 0), Vector2(L, 1), Vector2(0, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			fst.set_uv(uvs[i])
			fst.add_vertex(Vector3(q[i].x, 0.16, q[i].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	# C&C kaya dokusu; renk ağırlıklı olarak köşe renginden (koyu, ıslak taş)
	var rm: ShaderMaterial = CCMaterials.material("rock").duplicate()
	rm.set_shader_parameter("tRep", 0.2)
	rm.set_shader_parameter("tS", 0.6)
	mi.material_override = rm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	var fm := MeshInstance3D.new()
	fm.mesh = fst.commit()
	var sh := Shader.new()
	sh.code = FOAM_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	fm.material_override = smat
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fm)
	return root

## Kaya adacıkları (Taş Adalar haritası): her biri {pos, r}; dış kenarında köpük halkası
static func islands(list: Array, rng_seed := 11) -> Node3D:
	var root := Node3D.new()
	root.name = "Islands"
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fst := SurfaceTool.new()
	fst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for isl in list:
		var c: Vector2 = isl.pos
		var R: float = isl.r
		# alt set
		_rock(st, Vector3(c.x, -0.9, c.y), Vector3(R * 2.0, 1.6, R * 2.0), Basis(), Color(0.25, 0.26, 0.25), rng)
		var n := int(R * 3.2)
		for i in n:
			var a := TAU * float(i) / n + rng.randf_range(-0.2, 0.2)
			var d := R * rng.randf_range(0.35, 0.8)
			var p := c + Vector2.from_angle(a) * d
			var size := rng.randf_range(1.3, 2.1)
			var col := Color(0.36, 0.35, 0.33).lerp(Color(0.22, 0.22, 0.21), rng.randf())
			_rock(st, Vector3(p.x, rng.randf_range(-0.2, 0.3), p.y), Vector3(size, size * 0.7, size),
				Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), col, rng)
		for i in 3:   # tepe
			var p := c + Vector2.from_angle(rng.randf() * TAU) * R * 0.25
			var size := rng.randf_range(1.8, 2.6)
			_rock(st, Vector3(p.x, 0.5 + i * 0.25, p.y), Vector3(size, size * 0.8, size), Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)),
				Color(0.33, 0.32, 0.3), rng)
		# köpük halkası
		var seg := 28
		var r0 := R - 0.3
		var r1 := R + 1.8
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			var q := [c + Vector2.from_angle(a0) * r0, c + Vector2.from_angle(a1) * r0, c + Vector2.from_angle(a1) * r1, c + Vector2.from_angle(a0) * r1]
			var L := TAU * R
			var uvs := [Vector2(L * i / seg, 0), Vector2(L * (i + 1) / seg, 0), Vector2(L * (i + 1) / seg, 1), Vector2(L * i / seg, 1)]
			for k in [0, 1, 2, 0, 2, 3]:
				fst.set_uv(uvs[k])
				fst.add_vertex(Vector3(q[k].x, 0.16, q[k].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var rm: ShaderMaterial = CCMaterials.material("rock").duplicate()
	rm.set_shader_parameter("tRep", 0.2)
	rm.set_shader_parameter("tS", 0.6)
	mi.material_override = rm
	root.add_child(mi)
	var fm := MeshInstance3D.new()
	fm.mesh = fst.commit()
	var sh := Shader.new()
	sh.code = FOAM_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	fm.material_override = smat
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fm)
	return root

## Düzensiz kaya: gürültüyle bozulmuş alçak çokgenli küre (köşeli yüzler kaya gibi görünür)
static func _rock(st: SurfaceTool, c: Vector3, size: Vector3, b: Basis, col: Color, rng: RandomNumberGenerator) -> void:
	var lat := 5
	var lon := 8
	var seed_off := rng.randf() * 100.0
	var pts: Array[Vector3] = []
	for i in lat + 1:
		var th := PI * float(i) / lat
		for j in lon:
			var ph := TAU * float(j) / lon + (0.3 if i % 2 == 1 else 0.0)
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var k := 0.78 + 0.3 * fract(sin(float(i * 31 + j * 17) + seed_off) * 43758.5453)
			if i == lat:
				k *= 0.6     # tabanı basık
			pts.append(c + b * (d * size * 0.5 * k))
	st.set_color(col)
	for i in lat:
		for j in lon:
			var a0 := pts[i * lon + j]
			var a1 := pts[i * lon + (j + 1) % lon]
			var b0 := pts[(i + 1) * lon + j]
			var b1 := pts[(i + 1) * lon + (j + 1) % lon]
			_tri(st, a0, b0, a1, c)
			_tri(st, a1, b0, b1, c)

static func _box(st: SurfaceTool, c2: Vector2, along: Vector2, inn: Vector2, L: float, W: float, y0: float, y1: float, col: Color) -> void:
	var ax := Vector3(along.x, 0, along.y) * L * 0.5
	var az := Vector3(inn.x, 0, inn.y) * W * 0.5
	var c := Vector3(c2.x, 0, c2.y)
	var v := []
	for yy in [y0, y1]:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				v.append(c + ax * sx + az * sz + Vector3(0, yy, 0))
	st.set_color(col)
	var faces := [[4, 5, 7, 6], [0, 2, 3, 1], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	var mid := c + Vector3(0, (y0 + y1) * 0.5, 0)
	for f in faces:
		_tri(st, v[f[0]], v[f[1]], v[f[2]], mid)
		_tri(st, v[f[0]], v[f[2]], v[f[3]], mid)

## Üçgeni dışa bakan yüz olacak sırada ekler (Godot: önden bakınca saat yönü) ve düz normal verir
static func _tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, inside: Vector3) -> void:
	var n := (p1 - p0).cross(p2 - p0)
	var out := (p0 + p1 + p2) / 3.0 - inside
	if n.dot(out) > 0.0:
		var tmp := p1
		p1 = p2
		p2 = tmp
		n = -n
	st.set_normal(-n.normalized())
	st.add_vertex(p0)
	st.add_vertex(p1)
	st.add_vertex(p2)

static func fract(x: float) -> float:
	return x - floor(x)
