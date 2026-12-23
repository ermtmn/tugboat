class_name SinkFx
extends Node3D
## Batan römorkörün ardından: genişleyen köpük halkası, kabarcıklar ve yüzen parçalar (ADR-0040).

const LIFE := 9.0
const FOAM := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float k = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = n(p * 7.0 + TIME * 0.4) * 0.6 + n(p * 15.0 - TIME * 0.7) * 0.4;
	float ring = smoothstep(k - 0.35, k - 0.05, r) * (1.0 - smoothstep(k, k + 0.12, r));
	float core = (1.0 - smoothstep(0.0, 0.6, r)) * smoothstep(0.4, 0.55, k) * (1.0 - smoothstep(0.6, 0.95, k)) * 0.7;
	ALBEDO = vec3(0.93, 0.97, 1.0);
	ALPHA = clamp((ring + core) * smoothstep(0.3, 0.6, t + 0.15), 0.0, 1.0) * (1.0 - smoothstep(0.6, 1.0, k)) * (1.0 - smoothstep(0.85, 1.0, r));
}
"""
static var _debris := []

var _t := 0.0
var _mat: ShaderMaterial
var _bits: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _spin: Array[Vector3] = []
var _bub: Array[MeshInstance3D] = []

static func _debris_meshes() -> Array:
	if _debris.is_empty():
		var a := PartBuilder.new()
		a.box(Vector3.ZERO, Vector3(1.5, 0.12, 0.28), Color("9a6b3c"))
		var b := PartBuilder.new()
		b.box(Vector3.ZERO, Vector3(0.7, 0.6, 0.7), Color("b98343"))
		b.box(Vector3.ZERO, Vector3(0.74, 0.12, 0.74), Color("6f4a25"))
		var c := PartBuilder.new()
		c.ring(Vector3.ZERO, 0.24, 0.46, Color("ef5a2a"))
		for q in 4:
			c.box(Vector3(cos(q * PI * 0.5), 0, sin(q * PI * 0.5)) * 0.35, Vector3(0.26, 0.24, 0.26), Color.WHITE)
		var d := PartBuilder.new()
		d.ring(Vector3.ZERO, 0.26, 0.56, Color("23272b"))
		var e := PartBuilder.new()
		e.cyl(Vector3.ZERO, 0.3, 0.3, 0.85, Color("2f6fb0"), Vector3(0, 0, PI * 0.5))
		_debris = [a.commit(), b.commit(), c.commit(), d.commit(), e.commit()]
	return _debris

func _ready() -> void:
	var fm := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(17, 17)
	q.orientation = PlaneMesh.FACE_Y
	fm.mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = MeshUtil.shader(FOAM)
	fm.material_override = _mat
	fm.position.y = 0.35
	add_child(fm)
	var ms := _debris_meshes()
	var n := 9 if Profile.quality == "high" else 5
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = ms[i % ms.size()]
		var a := randf() * TAU
		m.position = Vector3(cos(a), 0, sin(a)) * randf_range(0.4, 1.6)
		m.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_bits.append(m)
		_vel.append(Vector3(cos(a) * randf_range(1.2, 3.4), randf_range(4.0, 8.0), sin(a) * randf_range(1.2, 3.4)))
		_spin.append(Vector3(randf_range(-4, 4), randf_range(-3, 3), 0))
	var bm := SphereMesh.new()
	bm.radius = 0.2
	bm.height = 0.4
	bm.radial_segments = 8
	bm.rings = 4
	var bmat := MeshUtil.mat(Color(0.9, 0.97, 1.0, 0.75), 0.1)
	bm.material = bmat
	for i in 10:
		var m := MeshInstance3D.new()
		m.mesh = bm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_bub.append(m)

func _process(delta: float) -> void:
	_t += delta
	if _t > LIFE:
		queue_free()
		return
	_mat.set_shader_parameter("k", clampf(_t / 4.5, 0.0, 1.0))
	var fade := clampf((LIFE - _t) / 2.0, 0.0, 1.0)
	for i in _bits.size():
		var b := _bits[i]
		var sea := Ocean.height(global_position.x + b.position.x, global_position.z + b.position.z) - global_position.y
		_vel[i].y -= 14.0 * delta
		b.position += _vel[i] * delta
		if b.position.y < sea:   # suya düştü: yavaşla, yüzeyde salın
			_vel[i] = Vector3(_vel[i].x * (1.0 - 1.6 * delta), 0.0, _vel[i].z * (1.0 - 1.6 * delta))
			_spin[i] = _spin[i] * (1.0 - 2.0 * delta)
			b.position.y = sea - (1.0 - fade) * 0.9
			b.rotation.x = lerp_angle(b.rotation.x, sin(_t * 1.7 + i) * 0.18, minf(delta * 3.0, 1.0))
		b.rotation += _spin[i] * delta
	for i in _bub.size():
		var ph := fmod(_t * 1.3 + i * 0.37, 1.0)
		var on := _t < 4.0
		_bub[i].visible = on
		if on:
			var a := i * 2.4 + floorf(_t * 1.3 + i * 0.37) * 1.7
			_bub[i].position = Vector3(cos(a), 0, sin(a)) * (0.3 + 1.5 * fmod(i * 0.61, 1.0)) + Vector3(0, 0.2 + ph * 0.5, 0)
			_bub[i].scale = Vector3.ONE * (0.5 + ph * 1.6) * (1.0 - smoothstep(0.75, 1.0, ph))
