class_name ShipView
extends Node3D
## Bir römorkörün 2.5D görüntüsü.

var body: SimBody
var model: Node3D
var ring: MeshInstance3D
var jet: WaterJet
var smoke: DamageSmoke
var world: SimWorld                 ## su topunun vurduğu yeri bulmak için
var _spray_t := 0.0
var wake: MeshInstance3D
var label: Label3D
var hp_back: MeshInstance3D
var hp_fill: MeshInstance3D
var hp_fill_mat: ShaderMaterial

## Kameraya dönük can çubuğu dolgusu: "frac" kadarı soldan doldurulur (billboard ölçeği yok saydığı için)
const HP_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
uniform float frac = 1.0;
uniform vec4 col : source_color = vec4(0.3, 0.9, 0.35, 1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	if (UV.x > frac) { discard; }
	ALBEDO = col.rgb * (0.85 + 0.3 * (1.0 - UV.y));
}
"""
var tag: Label3D
var sink_t := 0.0
var _sink_from := Vector3.ZERO
var _sink_rot := Vector3.ZERO
var _sink_side := 1.0

func setup(b: SimBody) -> void:
	body = b
	var L: float = b.cls.length
	var W: float = b.cls.width
	var hl := L * 0.5
	model = TugKit.build(b.class_id, L * 1.05, W * 1.05, b.upgrades)
	# bordada teknenin adı: botlarda kendi adı, oyuncuda kaptan adı (yoksa sınıf adı)
	var hull := b.display_name
	if b.is_player:
		hull = Online.player_name
	ModelLib.dress(model, b.flag, Loc.up(hull))
	ModelLib.set_paint(model, b.paint)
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
	# su topu: köprü üstündeki yangın monitöründen ileri doğru kavisli su jeti
	smoke = DamageSmoke.new()
	smoke.position = Vector3(-L * 0.08, 3.3, 0)
	add_child(smoke)
	jet = WaterJet.new()
	jet.position = Vector3(L * 0.12, 2.4, 0)
	add_child(jet)
	# ad ve can çubuğu
	label = Label3D.new()
	label.text = b.display_name   # "BOT" etiketi yok: rakipler adıyla görünür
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
	var hsh := MeshUtil.shader(HP_SHADER)
	hp_fill_mat = ShaderMaterial.new()
	hp_fill_mat.shader = hsh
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
		# batma (ADR-0040): önce yana yatar, sonra kıçtan dibe iner
		if sink_t == 0.0:
			_sink_from = MeshUtil.v3(b.pos, position.y)
			_sink_rot = Vector3(rotation.x, -b.heading, rotation.z)
			rotation.y = -b.heading
			_sink_side = 1.0 if (b.id % 2) == 0 else -1.0
			jet.active = false
			smoke.level = 0.0
			ModelLib.set_fade(model, 1.0)
			ring.visible = false
		sink_t += delta
		var roll := smoothstep(0.0, 1.6, sink_t)
		var down := maxf(sink_t - 0.7, 0.0)
		position = _sink_from + Vector3(0, sin(minf(sink_t * 3.0, PI)) * 0.25 - down * down * 0.42, 0)
		rotation.x = _sink_rot.x + _sink_side * roll * 1.25
		rotation.z = _sink_rot.z + smoothstep(0.6, 3.0, sink_t) * 0.6
		label.visible = false
		hp_back.visible = false
		hp_fill.visible = false
		tag.visible = false
		if sink_t > 4.2:
			visible = false
		return
	var L: float = b.cls.length
	var W: float = b.cls.width
	var frac := clampf(b.hp / b.max_hp, 0.0, 1.0)
	var dmg := 1.0 - frac
	# hasar: suya gömülür ve yana yatar; %50 altında duman (ADR-0031)
	position = MeshUtil.v3(b.pos, Ocean.height(b.pos.x, b.pos.y) * 0.8 - dmg * dmg * 0.55)
	smoke.level = clampf((0.5 - frac) / 0.45, 0.0, 1.0) if b.in_race() else 0.0
	var tl := Ocean.tilt(b.pos.x, b.pos.y, b.heading, L, W)
	# hızlanınca baş kalkar, dönüşte dışa yatar
	var fwd := b.vel.dot(b.forward())
	var lat := b.vel.dot(b.forward().orthogonal())
	rotation_order = EULER_ORDER_YXZ
	rotation = Vector3(0, -b.heading, 0)
	rotation.z = tl.x * 0.8 + clampf(fwd, 0.0, 14.0) * 0.006 - dmg * dmg * 0.05
	rotation.x = -tl.y * 0.8 + clampf(lat, -4.0, 4.0) * 0.025 + dmg * dmg * 0.16
	hp_fill_mat.set_shader_parameter("frac", frac)
	hp_fill_mat.set_shader_parameter("col", Color(0.92, 0.22, 0.18) if frac < 0.3 else (Color(1.0, 0.78, 0.15) if frac < 0.6 else Color(0.3, 0.9, 0.35)))
	var spraying := b.ability_active(ShipClasses.ABILITY_WATER) and b.in_race()
	jet.active = spraying
	if spraying:
		_aim_jet(b)
		_spray_t -= delta
		if _spray_t <= 0.0:
			_spray_t = 0.45
			Sfx.play("spray", -4.0 if b.is_player else -12.0, randf_range(0.95, 1.05), 0.0)
	var alpha := 1.0
	if b.ghost:
		alpha = 0.35
	elif b.spawn_protect > 0.0:
		alpha = 0.55 + 0.45 * (0.5 + 0.5 * sin(time * 20.0))
	ModelLib.set_fade(model, alpha)
	ring.visible = b.is_player and not b.ghost
	var t := ""
	if b.ghost:
		t = tr("HAYALET")
	elif b.ability_active(ShipClasses.ABILITY_WATER):
		t = tr("SU TOPU")
	tag.text = t
	hp_back.visible = not b.ghost
	hp_fill.visible = not b.ghost


## Hüzmenin boyu: koni içindeki en yakın gövdeye kadar (yoksa menzil sonunda suya düşer)
func _aim_jet(b: SimBody) -> void:
	var best := SimWorld.WATER_RANGE
	var hit_ship := false
	if world != null:
		var fwd := b.forward()
		var cos_lim := cos(deg_to_rad(SimWorld.WATER_HALF_ANGLE))
		for o in world.bodies:
			if o == b or not o.alive or o.ghost or o.kind == SimBody.Kind.MINE:
				continue
			var d := o.pos - b.pos
			var dist := d.length()
			if dist < 0.5 or dist > SimWorld.WATER_RANGE or fwd.dot(d / dist) < cos_lim:
				continue
			var surf := dist - o.radius * 0.6
			if surf < best:
				best = surf
				hit_ship = o.is_ship()
	var start: float = b.cls.length * 0.12
	jet.length = maxf(2.0, best - start)
	jet.end_h = (1.3 if hit_ship else 0.1) - 2.4
