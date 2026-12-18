class_name ShipView
extends Node3D
## Bir römorkörün 2.5D görüntüsü.

var body: SimBody
var model: Node3D
var ring: MeshInstance3D
var shield: MeshInstance3D
var jet: Node3D
const JET_N := 46
var _jet_t := 0.0
var _spray_t := 0.0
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
	var hl := L * 0.5
	model = ModelLib.fit(b.cls.model, L * 1.05, W * 1.05)
	ModelLib.dress(model, b.flag)
	add_child(model)
	# takım rengi halkası (oyuncu: sarı ve kalın)
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = L * 0.55
	tm.outer_radius = L * 0.55 + (0.45 if b.is_player else 0.25)
	tm.rings = 32
	tm.ring_segments = 6
	var rm := MeshUtil.mat(UiTheme.YELLOW if b.is_player else b.color, 0.5, (UiTheme.YELLOW if b.is_player else b.color) * 0.6)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = rm
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.3, W / L * 1.7)
	ring.position.y = 0.25
	ring.visible = b.is_player
	add_child(ring)
	# iz (köpük)
	wake = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(W * 1.2, 1.0)
	qm.orientation = PlaneMesh.FACE_Y
	qm.material = MeshUtil.mat(Color(1, 1, 1, 0.3), 1.0)
	wake.mesh = qm
	wake.position = Vector3(-hl - 0.5, 0.02, 0)
	wake.visible = false
	add_child(wake)
	# kalkan
	shield = MeshUtil.sphere(L * 0.62, MeshUtil.mat(Color(0.4, 0.8, 1.0, 0.25), 0.1, Color(0.2, 0.5, 0.8)))
	shield.scale = Vector3(1.0, 0.45, W / L * 1.6)
	shield.visible = false
	add_child(shield)
	# su topu: köprü üstündeki yangın monitöründen ileri doğru kavisli su jeti
	jet = Node3D.new()
	jet.position = Vector3(L * 0.12, 2.4, 0)
	jet.visible = false
	add_child(jet)
	var jm := StandardMaterial3D.new()
	jm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jm.albedo_color = Color(0.92, 0.97, 1.0, 0.55)
	for i in JET_N:
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = jm
		sp.mesh = sm
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.add_child(sp)
	# ad ve can çubuğu
	label = Label3D.new()
	label.text = b.display_name + (" · " + tr("BOT") if b.is_bot else "")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font = UiTheme.bold()
	label.font_size = 64
	label.pixel_size = 0.0135
	label.outline_size = 12
	label.modulate = Color(1, 1, 0.6) if b.is_player else Color.WHITE
	label.position = Vector3(0, 5.6, 0)
	add_child(label)
	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font = UiTheme.bold()
	tag.font_size = 56
	tag.pixel_size = 0.014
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
	var L: float = b.cls.length
	var W: float = b.cls.width
	position = MeshUtil.v3(b.pos, Ocean.height(b.pos.x, b.pos.y) * 0.8)
	var tl := Ocean.tilt(b.pos.x, b.pos.y, b.heading, L, W)
	# hızlanınca baş kalkar, dönüşte dışa yatar
	var fwd := b.vel.dot(b.forward())
	var lat := b.vel.dot(b.forward().orthogonal())
	rotation_order = EULER_ORDER_YXZ
	rotation = Vector3(0, -b.heading, 0)
	rotation.z = tl.x * 0.8 + clampf(fwd, 0.0, 14.0) * 0.006
	rotation.x = -tl.y * 0.8 + clampf(lat, -4.0, 4.0) * 0.025
	var frac := clampf(b.hp / b.max_hp, 0.0, 1.0)
	hp_fill.scale = Vector3(maxf(frac, 0.001), 1, 1)
	hp_fill_mat.albedo_color = Color(0.9, 0.25, 0.2).lerp(Color(0.3, 0.9, 0.3), frac)
	shield.visible = b.ability_active(ShipClasses.ABILITY_SHIELD)
	var spraying := b.ability_active(ShipClasses.ABILITY_WATER) and b.in_race()
	jet.visible = spraying
	if spraying:
		_jet_t += delta
		# damlalar balistik yolda akar: x = v·t, y = 0,3·v·t − g·t²/2
		for i in JET_N:
			var k := fmod(float(i) / JET_N + _jet_t * 1.6, 1.0)
			var tt := k * 0.85
			var sp: MeshInstance3D = jet.get_child(i)
			sp.position = Vector3(21.0 * tt, 6.0 * tt - 4.9 * tt * tt, sin(i * 7.1 + _jet_t * 9.0) * 0.2 * k * k)
			sp.scale = Vector3.ONE * lerpf(0.42, 1.5, k * k) / scale.x
		_spray_t -= delta
		if _spray_t <= 0.0:
			_spray_t = 0.45
			Sfx.play("spray", -4.0 if b.is_player else -12.0, randf_range(0.95, 1.05), 0.0)
	var alpha := 1.0
	if b.ghost:
		alpha = 0.35
	elif b.ability_active(ShipClasses.ABILITY_FOG):
		alpha = 0.3 if not b.is_player else 0.55
	elif b.spawn_protect > 0.0:
		alpha = 0.55 + 0.45 * (0.5 + 0.5 * sin(time * 20.0))
	ModelLib.set_fade(model, alpha)
	ring.visible = b.is_player and not b.ghost
	var t := ""
	if b.ghost:
		t = tr("HAYALET")
	elif b.anchored():
		t = tr("ÇAPA")
	elif b.ability_active(ShipClasses.ABILITY_WATER):
		t = tr("SU TOPU")
	elif b.ability_active(ShipClasses.ABILITY_FOG):
		t = tr("SİS")
	tag.text = t
	hp_back.visible = not b.ghost
	hp_fill.visible = not b.ghost

