class_name WaterJet
extends Node3D
## Su topu görüntüsü: yangın monitöründen çıkan kavisli su hüzmesi (gölgelendiricili tüp),
## hüzme boyunca savrulan sis, vurduğu yerde sıçrama ve suda köpük halkası.
## Parçacıklar elle canlandırılır (CPUParticles3D bazı sürücülerde görünmedi).

const SEG := 28
const SIDES := 10
const PUFFS := 36

var length := 18.0          ## hüzmenin yatay boyu (m)
var end_h := 0.6            ## vurduğu noktanın yüksekliği (yerel, monitöre göre)
var active := false

var _tube: MeshInstance3D
var _tube_mat: ShaderMaterial
var _puffs: Array[MeshInstance3D] = []
var _life: PackedFloat32Array
var _vel: Array[Vector3] = []
var _max_life: PackedFloat32Array
var _grow: PackedFloat32Array
var _foam: MeshInstance3D
var _foam_mat: ShaderMaterial
var _fade := 0.0
var _spawn_acc := 0.0
var _t := 0.0

const TUBE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float len = 18.0;
uniform float h0 = 0.0;
uniform float h1 = -1.8;
uniform float arc = 3.2;
uniform float fade = 1.0;
uniform float t = 0.0;
varying float u;
varying vec3 nrm;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	u = UV.x;
	float r = mix(0.16, 0.95, pow(u, 1.4));
	float y = mix(h0, h1, u) + arc * 4.0 * u * (1.0 - u);
	vec3 c = vec3(u * len, y, 0.0);
	// küçük salınım: su basıncı titrer
	c.z += sin(t * 13.0 + u * 9.0) * 0.08 * u;
	c.y += sin(t * 11.0 + u * 7.0) * 0.06 * u;
	VERTEX = c + vec3(0.0, VERTEX.y, VERTEX.z) * r;
	nrm = normalize(vec3(0.0, NORMAL.y, NORMAL.z));
}
void fragment() {
	float n = noise(vec2(UV.x * 14.0 - t * 9.0, UV.y * 5.0));
	float n2 = noise(vec2(UV.x * 34.0 - t * 17.0, UV.y * 11.0 + 3.0));
	float streak = smoothstep(0.35, 0.9, n * 0.6 + n2 * 0.5);
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 col = mix(vec3(0.62, 0.85, 0.97), vec3(1.0), streak * 0.8 + rim * 0.35);
	float a = (0.38 + streak * 0.45 + rim * 0.25);
	a *= smoothstep(0.0, 0.05, UV.x) * (1.0 - smoothstep(0.78, 1.0, UV.x) * (0.55 + 0.45 * n));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
"""

const PUFF_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float alpha = 1.0;
uniform float seed = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p) * (1.0 + 0.18 * sin(a * 5.0 + seed * 6.28) + 0.1 * sin(a * 9.0 + seed * 11.0));
	float m = 1.0 - smoothstep(0.35, 1.0, r);
	ALBEDO = mix(vec3(0.78, 0.9, 0.98), vec3(1.0), m);
	ALPHA = m * m * alpha;
}
"""

const FOAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float alpha = 0.0;
uniform float t = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.25, 0.7, r) * (1.0 - smoothstep(0.75, 1.0, r));
	float core = 1.0 - smoothstep(0.0, 0.55, r);
	float n = hash(floor(UV * 40.0 + floor(t * 12.0)));
	ALBEDO = vec3(0.95, 0.98, 1.0);
	ALPHA = clamp(ring * (0.55 + 0.45 * n) + core * 0.5, 0.0, 1.0) * alpha;
}
"""

func _ready() -> void:
	var sh := Shader.new()
	sh.code = TUBE_SHADER
	_tube_mat = ShaderMaterial.new()
	_tube_mat.shader = sh
	_tube = MeshInstance3D.new()
	_tube.mesh = _tube_mesh()
	_tube.material_override = _tube_mat
	_tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tube.extra_cull_margin = 40.0
	add_child(_tube)
	var psh := Shader.new()
	psh.code = PUFF_SHADER
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	_life.resize(PUFFS)
	_max_life.resize(PUFFS)
	_grow.resize(PUFFS)
	for i in PUFFS:
		var m := MeshInstance3D.new()
		m.mesh = qm
		var pm := ShaderMaterial.new()
		pm.shader = psh
		pm.set_shader_parameter("seed", randf())
		m.material_override = pm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		m.top_level = true
		add_child(m)
		_puffs.append(m)
		_vel.append(Vector3.ZERO)
	var fsh := Shader.new()
	fsh.code = FOAM_SHADER
	_foam_mat = ShaderMaterial.new()
	_foam_mat.shader = fsh
	_foam = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(4.5, 4.5)
	fq.orientation = PlaneMesh.FACE_Y
	_foam.mesh = fq
	_foam.material_override = _foam_mat
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foam.top_level = true
	add_child(_foam)

## Birim tüp: UV.x = boy boyunca 0..1, köşeler YZ düzleminde birim çember (gölgelendirici büker)
func _tube_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEG + 1:
		var u := float(i) / SEG
		for j in SIDES + 1:
			var a := TAU * float(j) / SIDES
			var d := Vector3(0, cos(a), sin(a))
			st.set_normal(d)
			st.set_uv(Vector2(u, float(j) / SIDES))
			st.add_vertex(d)
	for i in SEG:
		for j in SIDES:
			var a0 := i * (SIDES + 1) + j
			var b0 := a0 + SIDES + 1
			st.add_index(a0)
			st.add_index(b0)
			st.add_index(a0 + 1)
			st.add_index(a0 + 1)
			st.add_index(b0)
			st.add_index(b0 + 1)
	return st.commit()

func _local_point(u: float) -> Vector3:
	var arc := 0.18 * length
	return Vector3(u * length, lerpf(0.0, end_h, u) + arc * 4.0 * u * (1.0 - u), 0.0)

func _process(delta: float) -> void:
	_t += delta
	_fade = move_toward(_fade, 1.0 if active else 0.0, delta * (6.0 if active else 3.0))
	_tube.visible = _fade > 0.01
	var arc := 0.18 * length
	_tube_mat.set_shader_parameter("len", length)
	_tube_mat.set_shader_parameter("h1", end_h)
	_tube_mat.set_shader_parameter("arc", arc)
	_tube_mat.set_shader_parameter("fade", _fade)
	_tube_mat.set_shader_parameter("t", _t)
	var gx := global_transform
	var hit := gx * _local_point(1.0)
	# sis ve sıçrama parçacıkları
	if active:
		_spawn_acc += delta * 60.0
		while _spawn_acc >= 1.0:
			_spawn_acc -= 1.0
			var splash := randf() < 0.55
			var u := randf_range(0.92, 1.0) if splash else randf_range(0.15, 0.9)
			var p := gx * _local_point(u)
			var v: Vector3
			if splash:
				v = Vector3(randf_range(-3, 3), randf_range(2.0, 5.5), randf_range(-3, 3))
			else:
				v = Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.6), randf_range(-0.6, 0.6))
			_spawn(p, v, randf_range(0.5, 0.9) if splash else randf_range(0.35, 0.7), 0.5 if splash else 0.35, 2.4 if splash else 1.6)
	for i in PUFFS:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		var m := _puffs[i]
		if _life[i] <= 0.0:
			m.visible = false
			continue
		_vel[i].y -= 6.0 * delta
		m.global_position += _vel[i] * delta
		var k := 1.0 - _life[i] / _max_life[i]
		m.scale = Vector3.ONE * (_grow[i] * (0.6 + k * 1.4))
		(m.material_override as ShaderMaterial).set_shader_parameter("alpha", (1.0 - k) * 0.8)
	_foam.visible = _fade > 0.01
	if _foam.visible:
		_foam.global_position = Vector3(hit.x, 0.12, hit.z)
		_foam.scale = Vector3.ONE * (0.9 + 0.12 * sin(_t * 9.0))
		_foam_mat.set_shader_parameter("alpha", _fade * 0.85)
		_foam_mat.set_shader_parameter("t", _t)

func _spawn(p: Vector3, v: Vector3, life: float, size: float, grow: float) -> void:
	for i in PUFFS:
		if _life[i] <= 0.0:
			_life[i] = life
			_max_life[i] = life
			_grow[i] = size * grow
			_vel[i] = v
			_puffs[i].global_position = p
			_puffs[i].scale = Vector3.ONE * size
			_puffs[i].visible = true
			return
