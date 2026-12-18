class_name ShipView
extends Node3D
## Bir römorkörün 2.5D görüntüsü.

var body: SimBody
var hull_mat: StandardMaterial3D
var cabin_mat: StandardMaterial3D
var shield: MeshInstance3D
var wake: MeshInstance3D
var label: Label3D
var hp_back: MeshInstance3D
var hp_fill: MeshInstance3D
var hp_fill_mat: StandardMaterial3D
var tag: Label3D
var sink_t := 0.0

func setup(b: SimBody) -> void:
	body = b
	var L: float = b.cls.length
	var W: float = b.cls.width
	hull_mat = MeshUtil.mat(b.color, 0.5)
	cabin_mat = MeshUtil.mat(Color(0.95, 0.95, 0.92), 0.6)
	var dark := MeshUtil.mat(Color(0.12, 0.12, 0.14), 0.9)
	var hl := L * 0.5
	var hw := W * 0.5
	# gövde: kıç düz, baş sivri
	var poly := PackedVector2Array([
		Vector2(-hl, -hw), Vector2(hl - W * 0.6, -hw), Vector2(hl, 0.0),
		Vector2(hl - W * 0.6, hw), Vector2(-hl, hw),
	])
	var hull := MeshInstance3D.new()
	hull.mesh = MeshUtil.extrude(poly, -0.4, 0.8, hull_mat)
	add_child(hull)
	# usturmaça (lastik) bandı
	var band := MeshInstance3D.new()
	var bpoly := PackedVector2Array()
	for p in poly:
		bpoly.append(p * 1.06)
	band.mesh = MeshUtil.extrude(bpoly, 0.25, 0.55, dark)
	add_child(band)
	# kabin, baca, direk
	add_child(MeshUtil.box(Vector3(L * 0.32, 1.2, W * 0.62), cabin_mat, Vector3(-L * 0.05, 1.4, 0)))
	add_child(MeshUtil.box(Vector3(L * 0.34, 0.12, W * 0.7), dark, Vector3(-L * 0.05, 2.05, 0)))
	add_child(MeshUtil.cylinder(W * 0.16, 1.4, MeshUtil.mat(b.color.darkened(0.2)), Vector3(-L * 0.28, 1.6, 0)))
	add_child(MeshUtil.cylinder(W * 0.17, 0.3, dark, Vector3(-L * 0.28, 2.35, 0)))
	# pencereler
	add_child(MeshUtil.box(Vector3(0.05, 0.35, W * 0.5), MeshUtil.mat(Color(0.2, 0.35, 0.5), 0.2), Vector3(L * 0.11 + 0.02, 1.6, 0)))
	# iz (köpük)
	wake = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(W * 1.2, 1.0)
	qm.orientation = PlaneMesh.FACE_Y
	qm.material = MeshUtil.mat(Color(1, 1, 1, 0.3), 1.0)
	wake.mesh = qm
	wake.position = Vector3(-hl - 0.5, 0.02, 0)
	add_child(wake)
	# kalkan
	shield = MeshUtil.sphere(L * 0.62, MeshUtil.mat(Color(0.4, 0.8, 1.0, 0.25), 0.1, Color(0.2, 0.5, 0.8)))
	shield.scale = Vector3(1.0, 0.45, W / L * 1.6)
	shield.visible = false
	add_child(shield)
	# ad ve can çubuğu
	label = Label3D.new()
	label.text = b.display_name + (" · BOT" if b.is_bot else "")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 72
	label.pixel_size = 0.02
	label.outline_size = 12
	label.modulate = Color(1, 1, 0.6) if b.is_player else Color.WHITE
	label.position = Vector3(0, 5.6, 0)
	add_child(label)
	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 56
	tag.pixel_size = 0.018
	tag.outline_size = 10
	tag.position = Vector3(0, 7.0, 0)
	tag.modulate = Color(0.7, 0.9, 1.0)
	add_child(tag)
	hp_back = _bar(Color(0.1, 0.1, 0.1, 0.8), 3.0)
	hp_fill_mat = MeshUtil.mat(Color(0.3, 0.9, 0.3))
	hp_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hp_fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hp_fill_mat.no_depth_test = true
	hp_fill_mat.render_priority = 2
	hp_fill = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(3.0, 0.32)
	fq.material = hp_fill_mat
	hp_fill.mesh = fq
	hp_fill.position = Vector3(0, 3.7, 0)
	add_child(hp_fill)

func _bar(c: Color, w: float) -> MeshInstance3D:
	var m := MeshUtil.mat(c)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = 1
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w + 0.2, 0.5)
	q.material = m
	mi.mesh = q
	mi.position = Vector3(0, 3.7, 0)
	add_child(mi)
	return mi

func sync(time: float, delta: float) -> void:
	var b := body
	if not b.alive:
		# batma
		sink_t += delta
		position.y = -sink_t * 1.5
		rotation.z = sink_t * 0.4
		label.visible = false
		hp_back.visible = false
		hp_fill.visible = false
		tag.visible = false
		if sink_t > 2.5:
			visible = false
		return
	position = MeshUtil.v3(b.pos, sin(time * 1.7 + b.id) * 0.08)
	rotation = Vector3(sin(time * 1.3 + b.id) * 0.02, -b.heading, sin(time * 1.1 + b.id * 2) * 0.03)
	var speed := b.vel.length()
	wake.scale = Vector3(1, 1, 1)
	wake.mesh.size = Vector2(b.cls.width * 0.8, clampf(speed * 0.45, 0.1, 5.0))
	wake.position.x = -b.cls.length * 0.5 - wake.mesh.size.y * 0.5
	var frac := clampf(b.hp / b.max_hp, 0.0, 1.0)
	hp_fill.scale = Vector3(maxf(frac, 0.001), 1, 1)
	hp_fill_mat.albedo_color = Color(0.9, 0.25, 0.2).lerp(Color(0.3, 0.9, 0.3), frac)
	shield.visible = b.ability_active(ShipClasses.ABILITY_SHIELD)
	var alpha := 1.0
	if b.ghost:
		alpha = 0.35
	elif b.ability_active(ShipClasses.ABILITY_FOG):
		alpha = 0.3 if not b.is_player else 0.55
	elif b.spawn_protect > 0.0:
		alpha = 0.55 + 0.45 * (0.5 + 0.5 * sin(time * 20.0))
	_set_alpha(alpha)
	var t := ""
	if b.ghost:
		t = "HAYALET"
	elif b.anchored():
		t = "ÇAPA"
	elif b.ability_active(ShipClasses.ABILITY_TURBO):
		t = "TURBO"
	elif b.ability_active(ShipClasses.ABILITY_FOG):
		t = "SİS"
	tag.text = t
	hp_back.visible = not b.ghost
	hp_fill.visible = not b.ghost

func _set_alpha(a: float) -> void:
	for m in [hull_mat, cabin_mat]:
		if a < 0.999:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		else:
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		m.albedo_color.a = a
