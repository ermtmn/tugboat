class_name DamageSmoke
extends Node3D
## Hasarlı römorkörün bacasından/güvertesinden çıkan duman: dayanıklılık %50 altında gri,
## %25 altında kalın ve koyu (arada kıvılcım). Parçacıklar elle canlandırılır.

const N := 26

var level := 0.0                 ## 0 = sağlam, 1 = batmak üzere
var _puffs: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _life := PackedFloat32Array()
var _max := PackedFloat32Array()
var _vel: Array[Vector3] = []
var _acc := 0.0

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float alpha = 1.0;
uniform vec3 tint = vec3(0.4);
uniform float seed = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p) * (1.0 + 0.2 * sin(a * 4.0 + seed * 6.28) + 0.12 * sin(a * 7.0 + seed * 9.0));
	float m = 1.0 - smoothstep(0.3, 1.0, r);
	ALBEDO = tint * (0.85 + 0.3 * (1.0 - length(p)));
	ALPHA = m * alpha;
}
"""

func _ready() -> void:
	var sh := Shader.new()
	sh.code = SHADER
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_life.resize(N)
	_max.resize(N)
	for i in N:
		var m := MeshInstance3D.new()
		m.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("seed", randf())
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.top_level = true
		m.visible = false
		add_child(m)
		_puffs.append(m)
		_mats.append(mat)
		_vel.append(Vector3.ZERO)

func _process(delta: float) -> void:
	if level > 0.0:
		_acc += delta * lerpf(4.0, 16.0, level)
		while _acc >= 1.0:
			_acc -= 1.0
			_emit()
	for i in N:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		var m := _puffs[i]
		if _life[i] <= 0.0:
			m.visible = false
			continue
		m.global_position += _vel[i] * delta
		_vel[i] *= 0.985
		var k := 1.0 - _life[i] / _max[i]
		m.scale = Vector3.ONE * lerpf(0.9, 3.4, k) * lerpf(1.0, 1.6, level)
		_mats[i].set_shader_parameter("alpha", (1.0 - k) * lerpf(0.55, 0.9, level))

func _emit() -> void:
	for i in N:
		if _life[i] <= 0.0:
			var spark := level > 0.7 and randf() < 0.15
			_life[i] = randf_range(0.25, 0.4) if spark else randf_range(1.1, 1.8)
			_max[i] = _life[i]
			_vel[i] = Vector3(randf_range(-0.4, 0.4), randf_range(1.6, 2.6), randf_range(-0.4, 0.4)) + Vector3(-0.8, 0, 0.3)
			var tint := Color(1.0, 0.55, 0.15) if spark else Color(0.55, 0.55, 0.55).lerp(Color(0.12, 0.12, 0.12), level)
			_mats[i].set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
			_puffs[i].global_position = global_position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
			_puffs[i].scale = Vector3.ONE * 0.6
			_puffs[i].visible = true
			return
