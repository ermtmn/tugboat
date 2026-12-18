class_name RopeView
extends Node3D
## Halatın görünümü: kalın, örgülü (çizgili), sarı-turuncu bir tüp.
## Atılırken kanca havada kavis çizerek uçar; gevşekken suya doğru sarkar, gerildiğinde
## düzleşir, titrer ve kırmızılaşır; aşırı yükte yanıp söner. Ucunda çelik kanca vardır.

const SEG := 22
const SIDES := 7

static var _shader: Shader

var mesh_i: MeshInstance3D
var hook: Node3D
var mat: ShaderMaterial
var _t := 0.0

func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 col_a : source_color = vec4(1.0, 0.78, 0.18, 1.0);
uniform vec4 col_b : source_color = vec4(0.85, 0.42, 0.08, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.18, 0.12, 1.0);
uniform float tension = 0.0;
uniform float flash = 0.0;
void fragment() {
	// örgü: boyuna ve çevresel koordinattan çapraz çizgiler
	float s = fract(UV.y * 2.2 + UV.x * 1.0);
	float braid = smoothstep(0.42, 0.5, s) - smoothstep(0.92, 1.0, s);
	vec3 c = mix(col_a.rgb, col_b.rgb, braid);
	c = mix(c, hot.rgb, clamp(tension * tension, 0.0, 1.0) * 0.85);
	c = mix(c, vec3(1.0), flash * 0.6);
	ALBEDO = c;
	ROUGHNESS = 0.75;
	// üstten bakan kamerada denizden ayrışsın
	EMISSION = c * (0.28 + flash * 0.6);
}
"""
	mat = ShaderMaterial.new()
	mat.shader = _shader
	mesh_i = MeshInstance3D.new()
	mesh_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_i)
	hook = _make_hook()
	add_child(hook)

func _make_hook() -> Node3D:
	var n := Node3D.new()
	var steel := MeshUtil.mat(Color(0.75, 0.78, 0.82), 0.35)
	steel.metallic = 0.8
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.18
	tm.outer_radius = 0.32
	tm.material = steel
	ring.mesh = tm
	ring.rotation.x = PI * 0.5
	n.add_child(ring)
	var shank := MeshUtil.cylinder(0.07, 0.7, steel, Vector3(0, -0.45, 0), 8)
	n.add_child(shank)
	var bend := MeshInstance3D.new()
	var tb := TorusMesh.new()
	tb.inner_radius = 0.2
	tb.outer_radius = 0.32
	tb.material = steel
	bend.mesh = tb
	bend.position = Vector3(0.22, -0.8, 0)
	bend.rotation.x = PI * 0.5
	n.add_child(bend)
	n.scale = Vector3.ONE * 1.3
	return n

## a = çeken teknenin kıçı, b = kanca ucu (3D). k: 0..1 gerginlik, fly: 0..1 uçuş (1 = takıldı)
func update(a: Vector3, b: Vector3, slack: float, k: float, fly: float, overload: bool, thick: float, delta: float) -> void:
	_t += delta
	var pts := PackedVector3Array()
	var d := b - a
	var flat := Vector2(d.x, d.z).length()
	var arc := clampf(flat * 0.18, 1.2, 4.0) * (1.0 - fly) if fly < 1.0 else 0.0
	var sag := clampf(slack * 0.45, 0.0, 1.6)
	for i in SEG + 1:
		var t := float(i) / SEG
		var p := a.lerp(b, t)
		var bell := 4.0 * t * (1.0 - t)
		p.y += arc * bell
		p.y -= sag * bell
		p.y = maxf(p.y, 0.12)
		if k > 0.6:   # gerildikçe titreşir
			p.y += sin(_t * 38.0 + t * 9.0) * 0.05 * (k - 0.6) * bell
		pts.append(p)
	_build_tube(pts, 0.16 * thick)
	mat.set_shader_parameter("tension", k)
	mat.set_shader_parameter("flash", (0.5 + 0.5 * sin(_t * 22.0)) if overload else 0.0)
	# kanca ucu; uçarken dönerek gider
	hook.position = b
	var dir := (b - pts[SEG - 2]).normalized()
	if dir.length() > 0.01:
		hook.look_at(b + dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
	hook.rotate_object_local(Vector3.FORWARD, _t * 14.0 if fly < 1.0 else 0.0)

func _build_tube(pts: PackedVector3Array, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var dist := 0.0
	var rings: Array = []
	for i in n:
		var tan := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := tan.cross(Vector3.UP)
		if side.length() < 0.01:
			side = tan.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(tan).normalized()
		if i > 0:
			dist += pts[i].distance_to(pts[i - 1])
		var ring: Array = []
		for j in SIDES + 1:
			var ang := TAU * j / SIDES
			var nrm := side * cos(ang) + up * sin(ang)
			ring.append([pts[i] + nrm * r, nrm, Vector2(float(j) / SIDES, dist)])
		rings.append(ring)
	for i in n - 1:
		for j in SIDES:
			var q := [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[idx][1])
				st.set_uv(q[idx][2])
				st.add_vertex(q[idx][0])
	var m := st.commit()
	m.surface_set_material(0, mat)
	mesh_i.mesh = m
