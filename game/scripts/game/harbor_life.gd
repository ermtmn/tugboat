class_name HarborLife
extends Node3D
## Canlı liman: süzülen martılar ve rıhtımda konteyner taşıyan vinçler (ADR-0040). Tek ağlı, ucuz parçalar.

const GULL := """
shader_type spatial;
render_mode cull_disabled;
uniform float phase = 0.0;
void vertex() {
	float w = abs(VERTEX.x);
	float glide = smoothstep(-0.2, 0.5, sin(TIME * 0.45 + phase));
	VERTEX.y += w * mix(0.12, sin(TIME * 9.0 + phase) * 0.55, glide) + w * w * 0.05;
}
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.9; }
"""
static var _gull_mesh: ArrayMesh

var center := Vector3.ZERO
var radius := 26.0
var _gulls := []
var _cranes := []
var _t := 0.0

func setup(c: Vector3, r: float, gulls: int, cranes: Array) -> void:
	center = c
	radius = r
	if _gull_mesh == null:
		var p := PartBuilder.new()
		p.ball(Vector3.ZERO, 0.17, Color("f4f6f7"), Vector3(0.8, 0.75, 2.4))
		p.box(Vector3(0, 0.04, 0.45), Vector3(0.07, 0.06, 0.2), Color("f0a020"))
		for sx in [-1.0, 1.0]:
			p.box(Vector3(sx * 0.42, 0.05, 0.03), Vector3(0.62, 0.035, 0.34), Color("dfe5e8"))
			p.box(Vector3(sx * 0.98, 0.05, -0.05), Vector3(0.52, 0.03, 0.22), Color("aab4ba"))
			p.box(Vector3(sx * 1.28, 0.05, -0.1), Vector3(0.14, 0.03, 0.15), Color("22282c"))
		_gull_mesh = p.commit()
	for i in gulls:
		var g := MeshInstance3D.new()
		g.mesh = _gull_mesh
		var m := ShaderMaterial.new()
		m.shader = MeshUtil.shader(GULL)
		m.set_shader_parameter("phase", i * 1.9)
		g.material_override = m
		g.scale = Vector3.ONE * 0.95
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		_gulls.append([g, i * TAU / gulls, 0.10 + 0.035 * (i % 3), radius * (0.45 + 0.55 * fmod(i * 0.62, 1.0)), 6.0 + 1.4 * (i % 4)])
	for at in cranes:
		_cranes.append(_crane(at))

func _crane(at: Vector3) -> Dictionary:
	var y := Color("e9a81c")
	var dark := Color("30373d")
	var base := PartBuilder.new()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			base.rod(Vector3(sx * 2.2, 0, sz * 1.9), Vector3(sx * 1.1, 5.4, sz * 1.0), 0.22, y)
			base.box(Vector3(sx * 2.2, 0.2, sz * 1.9), Vector3(0.8, 0.4, 0.8), dark)
		base.rod(Vector3(sx * 1.75, 2.2, -1.5), Vector3(sx * 1.75, 2.2, 1.5), 0.12, y)
	base.box(Vector3(0, 5.5, 0), Vector3(3.0, 0.4, 2.8), dark)
	var root := base.node("Crane")
	root.position = at
	add_child(root)
	var top := PartBuilder.new()
	top.cyl(Vector3(0, 0.25, 0), 1.0, 1.0, 0.5, dark)
	top.box(Vector3(0, 1.4, -0.4), Vector3(2.0, 1.9, 2.6), y)
	top.box(Vector3(0.62, 1.5, 1.0), Vector3(0.8, 1.1, 0.4), Color("7fb7cf"))
	top.box(Vector3(0, 1.3, -2.2), Vector3(1.9, 1.4, 1.0), dark)
	for sx in [-0.55, 0.55]:
		top.rod(Vector3(sx, 1.2, 0.8), Vector3(sx * 0.4, 6.6, 9.4), 0.14, y)
	for i in range(1, 9):
		var q := Vector3(0, 1.2, 0.8).lerp(Vector3(0, 6.6, 9.4), i / 9.0)
		var w := lerpf(0.55, 0.22, i / 9.0)
		top.rod(q - Vector3(w, 0, 0), q + Vector3(w, 0.25, 0.4), 0.07, y, 4)
	top.rod(Vector3(0, 4.0, -1.4), Vector3(0, 6.6, 9.4), 0.05, dark, 4)
	top.rod(Vector3(0, 2.2, -1.4), Vector3(0, 4.0, -1.4), 0.12, y)
	var jib := top.node("Jib")
	jib.position.y = 5.7
	root.add_child(jib)
	var lo := PartBuilder.new()
	lo.box(Vector3(0, -0.8, 0), Vector3(1.5, 1.4, 3.2), Color("b2402e"))
	for k in 6:
		lo.box(Vector3(0.77, -0.8, -1.3 + k * 0.52), Vector3(0.05, 1.3, 0.12), Color("8c2f22"))
		lo.box(Vector3(-0.77, -0.8, -1.3 + k * 0.52), Vector3(0.05, 1.3, 0.12), Color("8c2f22"))
	var load_ := lo.node("Load")
	jib.add_child(load_)
	var cb := PartBuilder.new()
	cb.rod(Vector3.ZERO, Vector3(0, -1, 0), 0.05, dark, 4)
	var cable := cb.node("Cable")
	cable.position = Vector3(0, 6.6, 9.4)
	jib.add_child(cable)
	return {"jib": jib, "load": load_, "cable": cable, "ph": at.x * 0.37}

func _process(delta: float) -> void:
	_t += delta
	for g in _gulls:
		var a: float = g[1] + _t * g[2]
		var r: float = g[3] + 3.0 * sin(_t * 0.21 + g[1] * 3.0)
		var n: MeshInstance3D = g[0]
		n.position = center + Vector3(cos(a) * r * 1.5, g[4] + sin(_t * 0.6 + g[1] * 5.0) * 0.8, sin(a) * r)
		n.rotation = Vector3(0, atan2(-sin(a) * 1.5, cos(a)), 0.28)
	for c in _cranes:
		var s := sin(_t * 0.16 + c.ph)
		c.jib.rotation.y = PI + s * 1.15   # bom rıhtımın gerisinde döner, havuzun üstüne taşmaz
		var len_ := 6.6 + 2.6 * sin(_t * 0.27 + c.ph * 2.0)
		c.cable.scale.y = len_
		c.load.position = Vector3(sin(_t * 0.9) * 0.12, 6.6 - len_, 9.4)
