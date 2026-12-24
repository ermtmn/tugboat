class_name GameScene
extends Node3D
## Bir maç: simülasyonu çalıştırır, 2.5D sahneyi ve arayüzü çizer.

signal exit_to_menu
signal restart
signal open_leaderboard

const DT := 1.0 / 60.0

var config := {"class": ShipClasses.STANDARD, "perk": ShipClasses.PERK_ARMOR, "difficulty": 1}
var world: SimWorld
var ship_views := {}
var object_views := {}
var pier_views: Array[Node3D] = []
var rope_views: Array = []
var rope_mat: StandardMaterial3D
var camera: Camera3D
var cam_focus := Vector2.ZERO
var hazard_ring: MeshInstance3D
var hazard_disc: MeshInstance3D
var hazard_mat: ShaderMaterial
var edge_warn: EdgeWarn
var zone_plane: MeshInstance3D
var zone_mat: ShaderMaterial
var effects: Array[Dictionary] = []
var sea_mat: ShaderMaterial

# arayüz
var hud: CanvasLayer
var escape_box: PanelContainer
var escape_bar: ProgressBar
var _esc_hl := false
var controls: TouchControls
var hp_bar: ProgressBar
var hp_label: Label
var info_label: Label
var toast_box: VBoxContainer
var end_panel: PanelContainer
var end_layer: Control
var pause_layer: Control
var hp_fill: StyleBoxFlat
var paused := false
var ghost_panel: PanelContainer
var fast_forward := false
var _shake := 0.0
var _reel_snd := 0.0
var _tips: Array = []
var _tip_label: Label
var _tip_panel: PanelContainer
var _tip_t := 0.0
var _tip_step_lbl: Label
var _moved := 0.0
var _end_shown := false
var _key_rope := false
var _key_ability := false

func _ready() -> void:
	world = SimWorld.new()
	world.tutorial = config.get("tutorial", false)
	world.setup_match(config["class"], config.get("perk", ""), config["difficulty"], randi(), false, config)
	if config.get("autopilot", false):
		world.bots[world.player.id] = BotAI.new(2, 99)
	var pool := ["tr", "de", "gb", "us", "it", "fr", "es", "nl", "gr", "no", "jp", "br", "pt", "se", "dk", "pl", "ua", "ca", "au", "kr"]
	pool.shuffle()
	for s in world.ships:
		s.display_name = tr(s.display_name)
		s.flag = Profile.flag() if s.is_player else pool.pop_back()
		if s.is_player:
			s.paint = String(config.get("paint", "klasik"))
		elif randf() < 0.45:
			s.paint = Economy.PAINTS[randi_range(1, Economy.PAINTS.size() - 1)][0]
	_build_environment()
	_build_arena()
	for s in world.ships:
		var v := ShipView.new()
		v.world = world
		add_child(v)
		v.setup(s)
		ship_views[s.id] = v
	rope_mat = MeshUtil.mat(Color(0.85, 0.75, 0.5), 0.9)
	_mood_lights()
	_build_hud()
	_start_countdown()
	if "--endtest" in OS.get_cmdline_user_args():   # geliştirme: maç sonu ekranı (gerçek ödüllerle)
		world.bots[world.player.id] = BotAI.new(2, 5)
		world.player.max_hp *= 6.0
		world.player.hp = world.player.max_hp
		for k in world.bots:   # mağaza görüntüsü: rakipler kolay, oyuncu güçlü
			if k != world.player.id:
				world.bots[k] = BotAI.new(0, k)
		for i in 60 * 300:
			world.step(DT)
			if world.finished:
				break
		world.events.clear()
		_countdown = 0.0
		_show_end.call_deferred()
	cam_focus = world.player.pos
	Sfx.music("battle")
	if not config.get("autopilot", false) and not fast_forward:
		Sfx.play("horn", -4.0)
		if world.tutorial:
			_start_tips()

func _exit_tree() -> void:
	Sfx.engine(false)

## Sesin uzaklığa göre kısılması (oyuncu kameraya yakın)
func _sfx(name: String, pos: Vector2, db := 0.0, pitch := 1.0) -> void:
	if fast_forward:
		return
	var d := pos.distance_to(cam_focus)
	var att := clampf(1.0 - (d - 12.0) / 45.0, 0.0, 1.0)
	if att <= 0.02:
		return
	Sfx.play(name, db + linear_to_db(att), pitch * randf_range(0.94, 1.06))

# ------------------------------------------------------------------ ilk maç ipuçları (oynarken öğret)

var _tip_marker: MeshInstance3D
var _tip_target: SimBody = null
var _elims_at_step := 0

## Eğitim maçı (ilk maç): adım adım yönlendirir; her adım yapılınca sonrakine geçer.
const TIP_STEPS := ["move", "approach", "rope", "hazard", "ability", "finish"]

func _start_tips() -> void:
	_tips = [
		{"text": "Sol tarafa dokun ve sürükle: römorkörünü yönet", "key": "joy", "step": "move"},
		{"text": "İşaretli rakibe yaklaş", "key": "joy", "step": "approach"},
		{"text": "HALAT düğmesine bas: kanca rakibe takılır", "key": "rope", "step": "rope"},
		{"text": "Halat kendiliğinden sarılır. Rakibi kayalığa doğru çek, yaklaşınca dümeni yana kır: savrulup çarpar!", "key": "joy", "step": "hazard"},
		{"text": "SU TOPU düğmesine bas: önündeki tekneyi su jetiyle it!", "key": "ability", "step": "ability"},
		{"text": "Harika! Kalan rakipleri de aynı şekilde ele", "key": "", "step": "finish"},
	]
	_tip_panel = PanelContainer.new()
	_tip_panel.add_theme_stylebox_override("panel", UiTheme.glass(30, 0.8))
	_tip_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_tip_panel.offset_top = 150
	_tip_panel.offset_left = -560
	_tip_panel.offset_right = 560
	_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	_tip_panel.add_child(hv)
	_tip_step_lbl = UiTheme.label("", 24, Color(1, 1, 1, 0.55), true)
	_tip_step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(_tip_step_lbl)
	_tip_label = UiTheme.label("", 40, UiTheme.YELLOW, true, 8)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(_tip_label)
	controls.get_parent().add_child(_tip_panel)
	# 3D işaret: hedef rakip / tehlike üstünde nabız gibi atan sarı halka
	_tip_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.2
	tm.outer_radius = 3.8
	tm.rings = 48
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1, 0.85, 0.2, 0.9)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = mm
	_tip_marker.mesh = tm
	_tip_marker.visible = false
	add_child(_tip_marker)
	_show_tip()

func _show_tip() -> void:
	if _tips.is_empty():
		_tip_panel.visible = false
		_tip_marker.visible = false
		controls.highlight = ""
		return
	_tip_t = 0.0
	_elims_at_step = world.player.stat_elims
	_tip_label.text = tr(_tips[0].text)
	_tip_step_lbl.text = tr("EĞİTİM %d / %d") % [TIP_STEPS.find(_tips[0].step) + 1, TIP_STEPS.size()]
	controls.highlight = _tips[0].key
	_tip_panel.visible = true
	_tip_panel.modulate.a = 0.0
	create_tween().tween_property(_tip_panel, "modulate:a", 1.0, 0.25)

func _update_tips(delta: float) -> void:
	if _tips.is_empty() or _tip_panel == null:
		return
	_tip_t += delta
	var p := world.player
	var step: String = _tips[0].step
	var done := false
	_tip_marker.visible = false
	# en yakın canlı rakip = hedef
	if _tip_target == null or not _tip_target.in_race():
		_tip_target = null
		var best := INF
		for o in world.ships:
			if o != p and o.in_race() and p.pos.distance_to(o.pos) < best:
				best = p.pos.distance_to(o.pos)
				_tip_target = o
	match step:
		"move":
			if controls.joy.length() > 0.4:
				_moved += delta
			done = _moved > 1.0
		"approach":
			if _tip_target != null:
				_mark(_tip_target.pos)
				done = p.pos.distance_to(_tip_target.pos) < p.cls.rope_range * 0.8
		"rope":
			if _tip_target != null:
				_mark(_tip_target.pos)
			done = p.rope_out != null and p.rope_out.state == SimRope.State.ATTACHED and p.rope_out.target.is_ship()
			if p.rope_out != null and p.rope_out.state == SimRope.State.ATTACHED and not p.rope_out.target.is_ship() and _tip_t > 1.5:
				world.fire_or_release(p)   # yanlışlıkla şamandıraya takıldıysa bırak, tekrar denesin
		"hazard":
			var hz := _nearest_hazard(p.rope_out.target.pos if p.rope_out != null else p.pos)
			_mark(hz, 3.0)
			done = p.stat_elims > _elims_at_step
			if p.rope_out == null and _tip_t > 2.0 and not done:
				_tips.push_front({"text": "HALAT düğmesine bas: kanca rakibe takılır", "key": "rope", "step": "rope"})
				done = true
		"ability":
			done = p.ability_cd > 0.0 or _tip_t > 8.0
		_:
			done = world.finished
	if done or world.finished:
		_tips.pop_front()
		if world.finished:
			_tips.clear()
		Sfx.play("select", -6.0)
		Sfx.haptic(15, 0.5)
		_show_tip()

func _mark(pos: Vector2, r := 4.0) -> void:
	_tip_marker.visible = true
	var k := 1.0 + 0.12 * sin(_tip_t * 6.0)
	_tip_marker.position = MeshUtil.v3(pos, 0.4)
	_tip_marker.scale = Vector3.ONE * (r / 3.5) * k

func _nearest_hazard(from: Vector2) -> Vector2:
	var best := INF
	var out := from
	for rk in world.rocks:
		var d: float = from.distance_to(rk.pos)
		if d < best:
			best = d
			out = rk.pos
	return out

var night := false
var storm := false
var _rain: GPUParticles3D
var wind_box: PanelContainer
var wind_arrow: Control

func _build_environment() -> void:
	night = bool(world.map_def.get("night", false)) or bool(world.mods.get("night", false))
	storm = bool(world.map_def.get("storm", false))
	Ocean.setup(6.0 if storm else 2.0, 0.6, true)
	var env := WorldEnvironment.new()
	env.environment = make_environment()
	if night or storm:
		_mood(env.environment)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 155, 0)
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_energy = 1.25
	if night:
		sun.light_color = Color(0.55, 0.65, 0.95)
		sun.light_energy = 0.55
	elif storm:
		sun.light_color = Color(0.8, 0.85, 0.9)
		sun.light_energy = 0.7
	sun.shadow_enabled = Profile.quality == "high"
	# tek parça gölge: varsayılan 4 bölmeli gölge bütün limanı 4 kez daha çiziyordu (ADR-0039)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.far = 1500.0
	add_child(camera)
	camera.current = true

## Gece / fırtına havası (ADR-0036)
func _mood(e: Environment) -> void:
	var sm: ProceduralSkyMaterial = e.sky.sky_material
	if night:
		sm.sky_top_color = Color(0.02, 0.03, 0.08)
		sm.sky_horizon_color = Color(0.07, 0.09, 0.16)
		sm.ground_horizon_color = Color(0.07, 0.09, 0.16)
		sm.ground_bottom_color = Color(0.02, 0.03, 0.05)
		e.ambient_light_energy = 0.5
		e.fog_light_color = Color(0.06, 0.08, 0.14)
		e.fog_density = 0.004
		e.glow_enabled = Profile.quality == "high"
		e.glow_intensity = 0.9
		e.glow_bloom = 0.15
	if storm:
		sm.sky_top_color = Color(0.25, 0.28, 0.32) if not night else sm.sky_top_color
		sm.sky_horizon_color = Color(0.45, 0.5, 0.55) if not night else sm.sky_horizon_color
		sm.ground_horizon_color = sm.sky_horizon_color
		e.ambient_light_energy = 0.6 if not night else 0.3
		e.fog_light_color = Color(0.45, 0.5, 0.55) if not night else e.fog_light_color
		e.fog_density = 0.006

## Gece: rıhtım fenerleri ve teknelerin direk ışığı; fırtına: kameraya bağlı yağmur
func _mood_lights() -> void:
	if night:
		var x := -60.0
		while x <= 60.0:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.78, 0.45)
			l.light_energy = 2.2
			l.omni_range = 16.0
			l.position = Vector3(x, 5.0, SimWorld.ARENA.position.y - 3.0)
			add_child(l)
			x += 20.0 if Profile.quality == "high" else 40.0
		for id in ship_views:
			var v: Node3D = ship_views[id]
			var b: SimBody = v.body
			var ml := OmniLight3D.new()
			ml.light_color = Color(1, 0.95, 0.8) if b.is_player else Color(1, 0.85, 0.6)
			ml.light_energy = 2.6 if b.is_player else 1.4
			ml.omni_range = 11.0 if b.is_player else 7.0
			ml.position = Vector3(0, 4.0, 0)
			v.add_child(ml)
	if storm:
		_rain = GPUParticles3D.new()
		_rain.amount = 1400 if Profile.quality == "high" else 600
		_rain.lifetime = 0.9
		_rain.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(38, 1, 30)
		pm.direction = Vector3(0.25, -1, 0.1)
		pm.spread = 3.0
		pm.initial_velocity_min = 32.0
		pm.initial_velocity_max = 40.0
		pm.gravity = Vector3.ZERO
		_rain.process_material = pm
		var qm := QuadMesh.new()
		qm.size = Vector2(0.04, 1.1)
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.albedo_color = Color(0.8, 0.85, 0.95, 0.35)
		rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		qm.material = rm
		_rain.draw_pass_1 = qm
		add_child(_rain)

## Gökyüzü, sis ve ton eşleme (C&C: ACES, öğle ışığı, hafif pus)
static func make_environment() -> Environment:
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.52, 0.78)
	sm.sky_horizon_color = Color(0.72, 0.82, 0.9)
	sm.ground_horizon_color = Color(0.72, 0.82, 0.9)
	sm.ground_bottom_color = Color(0.2, 0.3, 0.35)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.fog_enabled = true
	e.fog_light_color = Color(0.72, 0.8, 0.88)
	e.fog_density = 0.0016
	e.fog_sky_affect = 0.0
	return e

## Deniz yüzeyi (C&C okyanus shader'ı)
static func make_ocean(size: Vector2, subdiv: Vector2i) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = subdiv.x
	pm.subdivide_depth = subdiv.y
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/game/cc_ocean.gdshader")
	Ocean.apply(mat)
	pm.material = mat
	mi.mesh = pm
	mi.extra_cull_margin = 4.0
	return mi

func _build_arena() -> void:
	var r := SimWorld.ARENA
	# deniz: yakında sık ızgara, uzakta seyrek düz su
	var sea := make_ocean(Vector2(r.size.x + 90.0, r.size.y + 90.0), Vector2i(150, 90) if Profile.quality == "high" else Vector2i(80, 48))
	sea.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
	sea_mat = sea.mesh.material
	add_child(sea)
	if night:
		sea_mat.set_shader_parameter("uSunCol", Vector3(0.8, 0.9, 1.25))
		sea_mat.set_shader_parameter("uDeep", Color(0.02, 0.08, 0.15))
		sea_mat.set_shader_parameter("uShal", Color(0.05, 0.2, 0.3))
		sea_mat.set_shader_parameter("uSkyTop", Color(0.06, 0.09, 0.2))
		sea_mat.set_shader_parameter("uSkyHor", Color(0.18, 0.24, 0.38))
	elif storm:
		sea_mat.set_shader_parameter("uSunCol", Vector3(1.2, 1.2, 1.25))
		sea_mat.set_shader_parameter("uDeep", Color(0.04, 0.12, 0.16))
		sea_mat.set_shader_parameter("uShal", Color(0.12, 0.3, 0.34))
		sea_mat.set_shader_parameter("uSkyTop", Color(0.3, 0.33, 0.37))
		sea_mat.set_shader_parameter("uSkyHor", Color(0.5, 0.54, 0.58))
	var far := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(3000, 3000)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.05, 0.25, 0.34)
	fmat.roughness = 0.2
	fm.material = fmat
	far.mesh = fm
	far.position.y = -0.6 if not storm else -2.5
	if night:
		fmat.albedo_color = Color(0.0, 0.03, 0.06)
	add_child(far)
	# Catch & Capital büyük limanı: rıhtım, mendirekler, fenerler, iskele, liman yapıları
	var harbor: Node3D = load("res://assets/harbor/harbor.glb").instantiate()
	harbor.position = Vector3(0, 0, SimWorld.HARBOR_Z_OFFSET)
	var life := HarborLife.new()
	add_child(life)
	var hq := Profile.quality == "high"
	life.setup(Vector3(0, 0, -12), 30.0, 0 if world.map_def.get("storm", false) else (8 if hq else 4), [Vector3(-34, 1.8, -36), Vector3(30, 1.8, -36)] if hq else [Vector3(-34, 1.8, -36)])
	ModelLib.strip_signs(harbor)
	ModelLib.strip_pier(harbor)
	ModelLib.strip_fuel_kiosk(harbor)
	CCMaterials.apply(harbor)
	add_child(harbor)
	# liman ağzında yüzer bariyer (arena sınırı)
	var rope_mat := MeshUtil.mat(Color(0.95, 0.75, 0.15), 0.6)
	var x0 := r.position.x
	var x1 := 12.3
	var y := r.end.y + 0.3
	var rope := MeshUtil.box(Vector3(x1 - x0, 0.12, 0.12), rope_mat, Vector3((x0 + x1) * 0.5, 0.15, y))
	add_child(rope)
	var float_mat := MeshUtil.mat(Color(0.95, 0.35, 0.1), 0.5)
	var fx := x0 + 1.5
	while fx < x1:
		var fl := MeshUtil.sphere(0.35, float_mat, Vector3(fx, 0.12, y))
		fl.scale = Vector3(1.0, 0.7, 1.0)
		add_child(fl)
		fx += 3.0
	# U şeklinde taş dolgu kayalık (ADR-0030) + haritanın kaya adacıkları
	add_child(Riprap.build())
	var isl := []
	for rk in world.rocks:
		if rk.get("island", false):
			isl.append(rk)
	if not isl.is_empty():
		add_child(Riprap.islands(isl))
	# nesneler
	for b in world.bodies:
		if b.is_ship():
			continue
		var n := Node3D.new()
		match b.kind:
			SimBody.Kind.BUOY:
				var bm := ModelLib.fit("res://assets/props/lateral_sea_marker.glb", b.radius * 1.7, b.radius * 1.7)
				bm.position.y = -0.3
				n.add_child(bm)
			SimBody.Kind.BARGE:
				var rb := ModelLib.fit("res://assets/props/p_rowboat.glb", b.half_len * 2.0 + b.radius * 2.0, b.radius * 2.0, -1.0, false)
				n.add_child(rb)
			SimBody.Kind.MINE:
				n.add_child(MeshUtil.sphere(b.radius, MeshUtil.mat(Color(0.12, 0.12, 0.13), 0.35), Vector3(0, 0.15, 0)))
				var lamp := MeshUtil.sphere(0.18, MeshUtil.mat(Color(1, 0.1, 0.1), 0.3, Color(1, 0, 0)), Vector3(0, 0.95, 0))
				lamp.name = "Lamp"
				n.add_child(lamp)
				for k in 6:
					var spike := MeshUtil.cylinder(0.07, 0.45, MeshUtil.mat(Color(0.25, 0.25, 0.27), 0.4))
					var ang := TAU * k / 6.0
					spike.position = Vector3(cos(ang) * b.radius, 0.15, sin(ang) * b.radius)
					spike.rotation = Vector3(0, -ang, PI * 0.5)
					n.add_child(spike)
		add_child(n)
		object_views[b.id] = n
	# girdap
	hazard_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = SimWorld.HAZARD_RADIUS - 0.4
	tm.outer_radius = SimWorld.HAZARD_RADIUS + 0.4
	tm.rings = 48
	var ring_mat := MeshUtil.mat(Color(1, 0.2, 0.15, 0.8), 0.5, Color(1, 0.1, 0.05))
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = ring_mat
	hazard_ring.mesh = tm
	hazard_ring.visible = false
	add_child(hazard_ring)
	hazard_disc = MeshInstance3D.new()
	var dm := PlaneMesh.new()
	dm.size = Vector2.ONE * SimWorld.HAZARD_RADIUS * 2.0
	hazard_mat = ShaderMaterial.new()
	hazard_mat.shader = _whirl_shader()
	dm.material = hazard_mat
	hazard_disc.mesh = dm
	hazard_disc.visible = false
	add_child(hazard_disc)
	# daralan alan: dışı koyu fırtına, sınırı turuncu şerit
	zone_plane = MeshInstance3D.new()
	var zm := PlaneMesh.new()
	zm.size = Vector2(210, 140)
	zone_mat = ShaderMaterial.new()
	zone_mat.shader = _zone_shader()
	zm.material = zone_mat
	zone_plane.mesh = zm
	zone_plane.position = MeshUtil.v3(SimWorld.CENTER, 0.45)
	zone_plane.visible = false
	add_child(zone_plane)

func _zone_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec2 half_size = vec2(99.0, 48.0);
uniform float time_s = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(210.0, 140.0);
	float e = length(p / half_size);
	float edge = (e - 1.0) * min(half_size.x, half_size.y);
	float dash = step(0.35, fract((atan(p.y / half_size.y, p.x / half_size.x) / 6.2831853) * 48.0 + time_s * 0.4));
	float line = smoothstep(0.7, 0.35, abs(edge));
	float swirl = 0.5 + 0.5 * sin(p.x * 0.35 + p.y * 0.5 + time_s * 2.0) * sin(p.x * 0.2 - p.y * 0.4 - time_s * 1.3);
	float outside = smoothstep(0.0, 6.0, edge);
	ALBEDO = mix(mix(vec3(0.30, 0.03, 0.05), vec3(0.55, 0.10, 0.06), swirl), mix(vec3(1.0), vec3(1.0, 0.42, 0.08), dash), line);
	ALPHA = max(outside * 0.62, line * 0.95);
}
"""
	return sh

func _whirl_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float time_s = 0.0;
uniform float strength = 1.0;
void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float a = atan(c.y, c.x);
	float spiral = sin(a * 4.0 + r * 14.0 - time_s * 6.0);
	float mask = smoothstep(1.0, 0.7, r);
	vec3 col = mix(vec3(0.05, 0.15, 0.25), vec3(0.75, 0.9, 1.0), 0.5 + 0.5 * spiral);
	col = mix(col, vec3(0.02, 0.05, 0.1), smoothstep(0.35, 0.0, r));
	ALBEDO = col;
	ALPHA = mask * 0.85 * strength;
}
"""
	return sh

# ------------------------------------------------------------------ arayüz

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.theme()
	hud.add_child(root)
	edge_warn = EdgeWarn.new()
	root.add_child(edge_warn)
	var m := UiTheme.safe_margins(get_viewport())

	# sağ üst: küçük harita (duraklatın solunda); sol üst: can kartı (ADR-0033)
	var mm := Minimap.new()
	mm.world = world
	var mw := 420.0
	var mh := mw * SimWorld.ARENA.size.y / SimWorld.ARENA.size.x + 30.0
	mm.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mm.offset_right = -m.right - 110 - 16      # duraklat düğmesinin solunda
	mm.offset_left = mm.offset_right - mw
	mm.offset_top = m.top
	mm.offset_bottom = m.top + mh
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mm)
	if float(world.map_def.wind) > 0.0:   # fırtına: rüzgâr yönü göstergesi (haritanın altında)
		wind_box = UiTheme.panel(Color(0.04, 0.14, 0.24, 0.82), 22)
		wind_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		wind_box.offset_right = mm.offset_right
		wind_box.offset_left = mm.offset_right - 200
		wind_box.offset_top = mm.offset_bottom + 10
		wind_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(wind_box)
		var wh := HBoxContainer.new()
		wh.add_theme_constant_override("separation", 10)
		wind_box.add_child(wh)
		var wi := IconSprite.new()
		wi.icon_id = "wind"
		wi.color = Color("9fd3ff")
		wi.custom_minimum_size = Vector2(40, 40)
		wh.add_child(wi)
		wind_arrow = IconSprite.new()
		(wind_arrow as IconSprite).icon_id = "arrow"
		(wind_arrow as IconSprite).color = UiTheme.WHITE
		wind_arrow.custom_minimum_size = Vector2(44, 44)
		wind_arrow.pivot_offset = Vector2(22, 22)
		wh.add_child(wind_arrow)
	var card := UiTheme.panel(Color(0.04, 0.14, 0.24, 0.82), 26)
	card.position = Vector2(m.left, m.top)
	card.custom_minimum_size = Vector2(360, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	card.add_child(pv)
	hp_label = UiTheme.label("", 32, UiTheme.WHITE, true)
	pv.add_child(hp_label)
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(300, 30)
	hp_bar.show_percentage = false
	var bg := UiTheme.box(Color(0, 0, 0, 0.35), 15)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	hp_fill = UiTheme.box(UiTheme.GREEN, 15)
	hp_fill.content_margin_top = 0
	hp_fill.content_margin_bottom = 0
	hp_bar.add_theme_stylebox_override("background", bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	pv.add_child(hp_bar)

	# üst orta: kalan gemi ve süre
	var pill_wrap := CenterContainer.new()
	pill_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	pill_wrap.offset_top = m.top
	pill_wrap.offset_bottom = m.top + 100
	pill_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pill_wrap)
	var pill := UiTheme.panel(Color(0.04, 0.14, 0.24, 0.82), 40)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_wrap.add_child(pill)
	info_label = UiTheme.label("", 40, UiTheme.WHITE, true)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(info_label)

	# sağ üst: duraklat
	var pause_btn := IconButton.make("pause", UiTheme.NAVY_LIGHT, Vector2(110, 110))
	pause_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -m.right - 110
	pause_btn.offset_right = -m.right
	pause_btn.offset_top = m.top
	pause_btn.offset_bottom = m.top + 110
	pause_btn.pressed.connect(func(): _set_paused(true))
	root.add_child(pause_btn)

	# halattan kurtulma göstergesi (oyuncu yakalanınca alt ortada)
	escape_box = PanelContainer.new()
	var esb := UiTheme.box(Color(0.55, 0.08, 0.08, 0.88), 30, 4)
	esb.content_margin_left = 30
	esb.content_margin_right = 30
	esb.content_margin_top = 14
	esb.content_margin_bottom = 18
	escape_box.add_theme_stylebox_override("panel", esb)
	escape_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	escape_box.offset_top = -m.bottom - 260
	escape_box.offset_bottom = -m.bottom - 150
	escape_box.offset_left = -330
	escape_box.offset_right = 330
	escape_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	escape_box.visible = false
	root.add_child(escape_box)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	escape_box.add_child(ev)
	var et := UiTheme.label("HALATA YAKALANDIN!  Joystick'i sağa-sola salla", 32, UiTheme.WHITE, true)
	et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(et)
	escape_bar = UiTheme.bar(UiTheme.YELLOW, Vector2(600, 30))
	ev.add_child(escape_bar)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_box.offset_top = m.top + 130
	toast_box.offset_bottom = m.top + 460
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.add_theme_constant_override("separation", 10)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)

	controls = TouchControls.new()
	controls.margins = m
	root.add_child(controls)
	controls.ability_name = ShipClasses.ABILITIES[ShipClasses.ABILITY_WATER].name
	controls.ability_id = ShipClasses.ABILITY_WATER
	controls.rope_pressed.connect(func(): world.fire_or_release(world.player))
	controls.ability_pressed.connect(func(): world.use_ability(world.player))

	# hayalet bilgisi
	var gwrap := CenterContainer.new()
	gwrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	gwrap.offset_top = -m.bottom - 240
	gwrap.offset_bottom = -m.bottom
	gwrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gwrap)
	ghost_panel = UiTheme.panel(Color(0.04, 0.14, 0.24, 0.9), 34)
	gwrap.add_child(ghost_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 12)
	ghost_panel.add_child(gv)
	var gl := UiTheme.label("ELENDİN! Hayalet olarak şamandıra ve mayınlara halat atabilirsin.", 30, UiTheme.WHITE, true)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(gl)
	var gh := HBoxContainer.new()
	gh.alignment = BoxContainer.ALIGNMENT_CENTER
	gh.add_theme_constant_override("separation", 20)
	gv.add_child(gh)
	var ff := UiTheme.button("SONUCU GÖR", UiTheme.TEAL, 34, Vector2(340, 116))
	ff.pressed.connect(func():
		ghost_panel.visible = false
		world.finish_now()
		_consume_events())
	gh.add_child(ff)
	var rs := UiTheme.button("TEKRAR", UiTheme.ORANGE, 34, Vector2(280, 116))
	rs.pressed.connect(func(): _abandon(restart))
	gh.add_child(rs)
	ghost_panel.visible = false

	# duraklatma
	pause_layer = _overlay(root)
	var pp := UiTheme.panel()
	pause_layer.get_child(1).add_child(pp)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 20)
	pp.add_child(pvb)
	var pt := UiTheme.label("DURAKLATILDI", 72, UiTheme.YELLOW, true, 16)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pvb.add_child(pt)
	pause_note = UiTheme.label("", 28, UiTheme.ORANGE, true)
	pause_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pvb.add_child(pause_note)
	for spec in [["DEVAM", UiTheme.GREEN, func(): _set_paused(false)], ["YENİDEN BAŞLA", UiTheme.ORANGE, func(): _abandon(restart)], ["AYARLAR", UiTheme.NAVY_LIGHT, func(): root.add_child(SettingsDialog.new())], ["ANA MENÜ", UiTheme.NAVY_LIGHT, func(): _abandon(exit_to_menu)]]:
		var b := UiTheme.button(spec[0], spec[1], 44, Vector2(560, 110))
		b.pressed.connect(spec[2])
		pvb.add_child(b)
	pause_layer.visible = false

	# maç sonu
	end_layer = _overlay(root)
	end_panel = UiTheme.panel()
	end_panel.custom_minimum_size = Vector2(1320, 0)
	end_layer.get_child(1).add_child(end_panel)
	end_layer.visible = false

## Karartılmış tam ekran katman + ortalayıcı
func _overlay(root: Control) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.05, 0.1, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cc)
	return layer

func _set_paused(on: bool) -> void:
	if world.finished:
		return
	paused = on
	var loss := Profile.forfeit_loss(config.has("event")) if _counts() and not world.player.ghost else 0
	pause_note.text = tr("Maçtan çıkarsan sonuncu sayılırsın: %d kupa") % loss
	pause_note.visible = loss < 0
	pause_layer.visible = on
	controls.release_all()
	controls.enabled = not on

func _toast(text: String, col := UiTheme.WHITE, dur := 2.2) -> void:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := UiTheme.panel(Color(0.04, 0.14, 0.24, 0.85), 30)
	var sb: StyleBoxFlat = p.get_theme_stylebox("panel")
	sb.content_margin_top = 8
	sb.content_margin_bottom = 12
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(p)
	var l := UiTheme.label(text, 34, col, true)
	p.add_child(l)
	toast_box.add_child(wrap)
	if toast_box.get_child_count() > 3:
		toast_box.get_child(0).queue_free()
	wrap.scale = Vector2(0.8, 0.8)
	var tw := create_tween()
	tw.tween_property(wrap, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(dur)
	tw.tween_property(wrap, "modulate:a", 0.0, 0.4)
	tw.tween_callback(wrap.queue_free)

func _show_end() -> void:
	for c in toast_box.get_children():   # maç içi uyarılar (ör. "gövde ağır hasarlı") ekranda kalmasın
		c.queue_free()
	for r in world.ropes.duplicate():
		world._break_rope(r, "bitis")
	_end_shown = true
	ghost_panel.visible = false
	pause_layer.visible = false
	controls.enabled = false
	var sc := world.compute_score(world.player)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	end_panel.add_child(v)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 30)
	v.add_child(top)
	var medal := PanelContainer.new()
	var mc: Color = [UiTheme.YELLOW, Color("c9d6df"), Color("e0955a")][sc.rank - 1] if sc.rank <= 3 else UiTheme.NAVY_LIGHT
	var msb := UiTheme.box(mc, 80, 10, mc.darkened(0.4))
	medal.add_theme_stylebox_override("panel", msb)
	medal.custom_minimum_size = Vector2(160, 160)
	var ml := UiTheme.label(str(sc.rank), 90, UiTheme.NAVY if sc.rank <= 3 else UiTheme.WHITE, true)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal.add_child(ml)
	top.add_child(medal)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -10)
	top.add_child(tv)
	tv.add_child(UiTheme.label(tr("EĞİTİM TAMAM!") if world.tutorial and sc.rank == 1 else tr("KAZANDIN!") if sc.rank == 1 else tr("%d. SIRA") % sc.rank, 84, UiTheme.YELLOW, true, 16))
	tv.add_child(UiTheme.label(Loc.up(tr(world.player.cls.name)), 34, Color(1, 1, 1, 0.8)))
	var real_match: bool = not config.get("autopilot", false) and not fast_forward
	Sfx.engine(false)
	Sfx.play("win" if sc.rank == 1 else ("win" if sc.rank <= 3 else "lose"), -2.0, 1.0 if sc.rank == 1 else 0.85)
	var res := {}
	if real_match:
		res = Profile.add_match(_match_result(sc))
	# iki sütun: solda puan dökümü, sağda kazanılanlar (XP, para, kupa) ve ödüllü teklifler
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	v.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.add_theme_constant_override("separation", 0)
	cols.add_child(left)
	var rows := [
		["Sıralama", sc.placement], ["Elemeler", sc.elims], ["Verilen hasar", sc.damage],
		["Tehlikeye çarptırma", sc.hazard], ["Hayatta kalma", sc.survival],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 0)
	left.add_child(grid)
	for r in rows:
		var la := UiTheme.label(r[0], 28)
		la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(la)
		var lb := UiTheme.label("+%d" % r[1], 28, UiTheme.WHITE, true)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(lb)
	grid.add_child(UiTheme.label("Zorluk çarpanı", 30))
	var mm := UiTheme.label("×" + str(sc.multiplier).replace(".", ","), 30, UiTheme.YELLOW, true)
	mm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(mm)
	var tot := UiTheme.label(tr("%d PUAN") % sc.total, 70, UiTheme.TEAL.lightened(0.3), true, 16)
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(tot)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(620, 0)
	right.add_theme_constant_override("separation", 14)
	cols.add_child(right)
	if real_match:
		_add_xp_row(right, res)
		_add_gains(right, res)
	var note := UiTheme.label("", 30, Color(1, 1, 1, 0.8), true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.custom_minimum_size = Vector2(0, 46)
	v.add_child(note)
	var h2 := HBoxContainer.new()
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	h2.add_theme_constant_override("separation", 24)
	v.add_child(h2)
	var again := UiTheme.button("TEKRAR OYNA", UiTheme.ORANGE, 44, Vector2(420, 120))
	again.pressed.connect(func(): _leave_end(restart))
	h2.add_child(again)
	var home := UiTheme.button("ANA MENÜ", UiTheme.NAVY_LIGHT, 44, Vector2(360, 120))
	home.pressed.connect(func(): _leave_end(exit_to_menu))
	h2.add_child(home)
	var lbb := UiTheme.button("SIRALAMA", UiTheme.TEAL, 40, Vector2(300, 120))
	lbb.pressed.connect(func(): _leave_end(open_leaderboard))
	h2.add_child(lbb)
	end_layer.visible = true
	end_panel.scale = Vector2(0.85, 0.85)
	end_panel.pivot_offset = end_panel.size * 0.5
	create_tween().tween_property(end_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	if "--endtest" in OS.get_cmdline_user_args():
		note.text = ""
	elif world.tutorial:
		note.text = "Eğitim tamam! Artık gerçek maçlara hazırsın."
	elif config.get("autopilot", false) or fast_forward:
		note.text = "Deneme maçı · sıralamaya gönderilmez"
	else:
		_submit_online(sc, note, lbb)

var _rewarded_used := false
var _leaving := false
var pause_note: Label

## Bu maç kupa/ödül sayımına giriyor mu (eğitim, deneme ve geri sayım hariç)
func _counts() -> bool:
	return not world.finished and not world.tutorial and not config.get("autopilot", false) and not fast_forward and _countdown <= 0.0

func _match_result(sc: Dictionary) -> Dictionary:
	var p := world.player
	return {"score": int(sc.total), "rank": world.reward_rank(p), "n": world.ships.size(), "elims": p.stat_elims,
		"water": p.stat_water_hits, "ropes": p.stat_ropes, "damage": int(p.stat_damage),
		"event": config.has("event"), "tutorial": world.tutorial}

## Maç bitmeden çıkış (ADR-0039). Elenmiş oyuncunun sırası bellidir: sonucu işlenir, ödülünü kaybetmez.
## Yarıştayken çıkan sonuncu sayılır; yoksa kaybedeceğini anlayan çıkıp kupa kaybından kaçardı.
func _abandon(sig: Signal) -> void:
	if _leaving:
		return
	_leaving = true
	if _counts():
		if world.player.ghost:
			var sc := world.compute_score(world.player)
			Profile.add_match(_match_result(sc))
			if Online.player_name != "":
				Online.submit(int(sc.total), ShipClasses.ORDER.find(config["class"]), config["difficulty"], world.player.stat_elims, int(world.player.elim_time))
		else:
			Profile.forfeit(config.has("event"))
	sig.emit()

## Maç sonundan çıkış: sırası geldiyse önce ara reklam (ödüllü izlendiyse gösterilmez)
func _leave_end(sig: Signal) -> void:
	if _leaving:
		return
	_leaving = true
	if not _rewarded_used and not config.get("autopilot", false) and not fast_forward:
		await Ads.maybe_interstitial()
	sig.emit()

## Para, kupa ve ödüllü teklif düğmeleri
func _add_gains(v: VBoxContainer, res: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 28)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var coin_lbl := _gain_chip(h, "coin", UiTheme.YELLOW, "+%d" % int(res.coins))
	var lg := Economy.league(int(res.trophies_total))
	var tstr := ("+%d" if int(res.trophies) >= 0 else "%d") % int(res.trophies)
	var tro_lbl: Label = null
	if not world.tutorial and not config.has("event"):
		tro_lbl = _gain_chip(h, "trophy", lg.color, tstr)
		var lgl := UiTheme.label(tr(lg.name), 30, lg.color, true)
		h.add_child(lgl)
	elif config.has("event"):
		h.add_child(UiTheme.label("Etkinlik ×1,5", 30, UiTheme.TEAL, true))
	if world.is_passive(world.player) and world.player.elim_rank < SimWorld.PASSIVE_RANK:
		var pl := UiTheme.label("Savaşmadın: ödül 5. sıraya göre verildi", 28, UiTheme.ORANGE, true)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(pl)
	# ödüllü teklifler
	var offers := HBoxContainer.new()
	offers.alignment = BoxContainer.ALIGNMENT_CENTER
	offers.add_theme_constant_override("separation", 16)
	v.add_child(offers)
	if int(res.coins) > 0 and Profile.offer_left("double") > 0:
		var b := _offer_button("2 KAT PARA", UiTheme.GREEN)
		b.pressed.connect(func():
			b.disabled = true
			if await Ads.rewarded("double"):
				_rewarded_used = true
				Profile.coins += int(res.coins)
				Profile.save()
				coin_lbl.text = "+%d" % (int(res.coins) * 2)
				Sfx.play("levelup", -6.0)
				b.queue_free()
			else:
				b.disabled = false)
		offers.add_child(b)
	if int(res.trophies) < 0 and Profile.offer_left("shield") > 0 and tro_lbl != null:
		var b2 := _offer_button("KUPANI KORU", UiTheme.PURPLE)
		b2.pressed.connect(func():
			b2.disabled = true
			if await Ads.rewarded("shield"):
				_rewarded_used = true
				Profile.trophies -= int(res.trophies)
				Profile.save()
				tro_lbl.text = "+0"
				Sfx.play("levelup", -6.0)
				b2.queue_free()
			else:
				b2.disabled = false)
		offers.add_child(b2)
	# açılanlar, görevler, lig
	var msgs := []
	if res.league_up:
		msgs.append([tr("%s LİGE YÜKSELDİN!") % Loc.up(tr(lg.name)), lg.color])
	for rw in res.rewards:
		msgs.append([tr("SEVİYE %d ÖDÜLÜ: %s") % [rw.level, Economy.reward_text(rw.reward)], UiTheme.YELLOW])
	for sn in res.get("season", []):
		msgs.append([tr("SEZON BOYASI: %s") % tr(sn.paint) if sn.has("paint") else tr("Sezon basamağı %d: +%d para") % [sn.step, sn.coins], UiTheme.PURPLE.lightened(0.35)])
	for q in res.quests_done:
		msgs.append([tr("Görev tamam: %s") % Quests.text(q), UiTheme.GREEN])
	var tw := create_tween()
	tw.tween_interval(1.4)
	for m in msgs:
		tw.tween_callback(func(): _toast(m[0], m[1], 2.0))
		tw.tween_interval(1.9)

func _gain_chip(parent: Control, icon: String, col: Color, text: String) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	parent.add_child(h)
	var ic := IconSprite.new()
	ic.icon_id = icon
	ic.color = col
	ic.custom_minimum_size = Vector2(44, 44)
	h.add_child(ic)
	var l := UiTheme.label(text, 44, UiTheme.WHITE, true)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	h.add_child(l)
	return l

## Ödüllü teklif: Reklamsız pakette video simgesi yerine doğrudan "AL"
func _offer_button(text: String, col: Color) -> Button:
	var b := UiTheme.button(text, col, 30, Vector2(320, 112))
	if not Profile.remove_ads:
		var ic := IconSprite.new()
		ic.icon_id = "video"
		ic.color = UiTheme.WHITE
		ic.position = Vector2(16, 36)
		ic.size = Vector2(40, 40)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		b.add_theme_constant_override("h_separation", 0)
		b.text = "    " + tr(text)
	return b

## XP çubuğu: önceki seviyeden dolarak ilerler; seviye atlarsa kutlar.
func _add_xp_row(v: VBoxContainer, xr: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var lv := UiTheme.label(tr("SEVİYE %d") % xr.before.level, 32, UiTheme.WHITE, true)
	h.add_child(lv)
	var bar := UiTheme.bar(UiTheme.YELLOW, Vector2(330, 30))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value = xr.before.frac * 100.0
	h.add_child(bar)
	h.add_child(UiTheme.label(tr("+%d XP") % xr.gain, 32, UiTheme.YELLOW, true))
	var tw := create_tween()
	tw.tween_interval(0.5)
	var ups: int = xr.after.level - xr.before.level
	for i in ups:
		tw.tween_property(bar, "value", 100.0, 0.6)
		tw.tween_callback(func():
			bar.value = 0.0
			lv.text = tr("SEVİYE %d") % (xr.before.level + i + 1)
			Sfx.play("levelup")
			Sfx.haptic(40, 0.8)
			_toast("SEVİYE ATLADIN!", UiTheme.YELLOW, 1.8))
	tw.tween_property(bar, "value", xr.after.frac * 100.0, 0.7)

## Skoru online sıralamaya gönderir; ad yoksa önce ad sorar.
func _submit_online(sc: Dictionary, note: Label, lb_button: Button) -> void:
	note.text = "Sıralamaya gönderiliyor…"
	var cls_i := ShipClasses.ORDER.find(config.get("class", ShipClasses.STANDARD))
	var r: Dictionary = await Online.submit(int(sc.total), maxi(cls_i, 0), world.difficulty,
		world.player.stat_elims, int(minf(world.time, 300.0)))
	if not is_instance_valid(note):
		return
	if r.get("need_name", false):
		note.text = "Sıralamaya girmek için bir ad seç"
		lb_button.text = "AD SEÇ"
		for c in lb_button.pressed.get_connections():
			lb_button.pressed.disconnect(c.callable)
		lb_button.pressed.connect(func():
			var d := NameDialog.new()
			end_layer.add_child(d)
			var ok: bool = await d.done
			if ok and is_instance_valid(note):
				lb_button.text = "SIRALAMA"
				for c2 in lb_button.pressed.get_connections():
					lb_button.pressed.disconnect(c2.callable)
				lb_button.pressed.connect(func(): open_leaderboard.emit())
				note.text = "Sıralamaya gönderiliyor…"
				_show_online_result(await Online.flush(), int(sc.total), note))
		return
	_show_online_result(r, int(sc.total), note)

func _show_online_result(r: Dictionary, total: int, note: Label) -> void:
	if not is_instance_valid(note):
		return
	if r.get("offline", false):
		note.text = "İnternet yok · skorun bağlantı gelince gönderilecek"
		return
	var parts: Array[String] = []
	if r.get("new_week", false):
		parts.append(tr("Haftalık rekor!"))
	elif int(r.get("week_best", 0)) > total:
		parts.append(tr("Bu haftaki en iyin %s") % LeaderboardScreen.fmt(int(r.week_best)))
	var wr := int(r.get("week_rank", 0))
	var ar := int(r.get("all_rank", 0))
	if wr > 0:
		parts.append(tr("Bu hafta %d.") % wr if wr <= Online.RANK_CAP else tr("Bu hafta %d+") % Online.RANK_CAP)
	if ar > 0:
		parts.append(tr("Tüm zamanlar %d.") % ar if ar <= Online.RANK_CAP else tr("Tüm zamanlar %d+") % Online.RANK_CAP)
	note.text = " · ".join(parts) if not parts.is_empty() else tr("Gönderildi")

# ------------------------------------------------------------------ döngü

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE, KEY_J:
				world.fire_or_release(world.player)
			KEY_E, KEY_K:
				world.use_ability(world.player)
			KEY_ESCAPE:
				_set_paused(not paused)

var _dbg_f := 0
var _last_rope_len := 999.0

## Maç başı geri sayımı: 3-2-1-BAŞLA! (simülasyon bekler, kamera ve deniz canlı)
var _countdown := 3.0
var _cd_label: Label
var _cd_last := -1

func _start_countdown() -> void:
	var args := OS.get_cmdline_user_args()
	if config.get("autopilot", false) or "--store" in args or "--ropeshot" in args or "--watershot" in args:
		_countdown = 0.0
		return
	_cd_label = UiTheme.label("", 260, UiTheme.YELLOW, true)
	_cd_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cd_label.add_theme_constant_override("outline_size", 36)
	_cd_label.add_theme_color_override("font_outline_color", Color(0.04, 0.1, 0.18, 0.9))
	_cd_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cd_label.pivot_offset = get_viewport().get_visible_rect().size * 0.5
	_cd_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hud.add_child(_cd_label)
	# liman / etkinlik adı (geri sayım boyunca)
	if not world.tutorial:
		var ev_name := ""
		for ev in Maps.EVENTS:
			if ev.id == config.get("event", ""):
				ev_name = tr(ev.name)
		var title := ev_name if ev_name != "" else tr(world.map_def.name)
		var ml := UiTheme.label(Loc.up(title), 54, UiTheme.WHITE, true, 14)
		ml.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		ml.offset_top = 150
		ml.offset_left = -600
		ml.offset_right = 600
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(ml)
		var sub := UiTheme.label(tr(world.map_def.desc) if ev_name == "" else tr("Haftalık etkinlik · ×1,5 para"), 30, Color(1, 1, 1, 0.85), true, 10)
		sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		sub.offset_top = 222
		sub.offset_left = -700
		sub.offset_right = 700
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(sub)
		var tw := create_tween()
		tw.tween_interval(3.6)
		tw.tween_property(ml, "modulate:a", 0.0, 0.5)
		tw.parallel().tween_property(sub, "modulate:a", 0.0, 0.5)
		tw.tween_callback(ml.queue_free)
		tw.tween_callback(sub.queue_free)

func _tick_countdown(delta: float) -> void:
	_countdown -= delta
	var n := ceili(_countdown)
	if n != _cd_last:
		_cd_last = n
		_cd_label.text = str(n) if n > 0 else tr("BAŞLA!")
		_cd_label.add_theme_color_override("font_color", UiTheme.YELLOW if n > 0 else UiTheme.GREEN)
		_cd_label.scale = Vector2.ONE * 1.6
		_cd_label.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_property(_cd_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("beep", -2.0, 1.0 if n > 0 else 1.6)
		Sfx.haptic(40 if n > 0 else 90, 0.8)
		if n <= 0:
			tw.tween_property(_cd_label, "modulate:a", 0.0, 0.5).set_delay(0.25)
			tw.tween_callback(_cd_label.queue_free)

func _physics_process(_delta: float) -> void:
	if paused:
		return
	if _countdown > 0.0:
		_tick_countdown(_delta)
		if _countdown > 0.0:
			return
	var p := world.player
	_dbg_f += 1
	if "--watershot" in OS.get_cmdline_user_args() and _dbg_f > 20:
		p.ability_t = 1.0
	if _dbg_f == 20 and "--ropeshot" in OS.get_cmdline_user_args():   # geliştirme: halat görüntüsü
		var t: SimBody = world.ships[1]
		p.pos = t.pos + Vector2(-11, 3)
		p.spawn_protect = 0.0
		t.spawn_protect = 0.0
		if "--watershot" in OS.get_cmdline_user_args():
			p.heading = (t.pos - p.pos).angle()
			world.use_ability(p)
		else:
			world.fire_or_release(p)
	if "--zoneshot" in OS.get_cmdline_user_args() and _dbg_f == 5:   # geliştirme: daralan alan + kayalık uyarısı
		world.time = 95.0
		world.zone_on = true
		world.zone_t = 20.0
		p.pos = Vector2(-56, 4)
		p.heading = PI
		p.vel = Vector2(-10, 0)
	if _dbg_f == 10:
		_store_scene()
	if _store_frozen:
		return
	if config.get("autopilot", false):
		for i in (8 if fast_forward and not world.finished else 1):
			world.step(DT)
		_consume_events()
		if world.finished and not _end_shown:
			_show_end()
		return
	var kb := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	p.input_dir = kb.normalized() if kb != Vector2.ZERO and not world.finished else (controls.joy if not world.finished else Vector2.ZERO)
	var steps := 8 if fast_forward and not world.finished else 1
	for i in steps:
		world.step(DT)
	_consume_events()
	if world.finished and not _end_shown:
		_show_end()

var _store_frozen := false

## Geliştirme: App Store ekran görüntüleri için kurgulanmış sahneler (--store tow|water|sink)
func _store_scene() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--store")
	if i < 0 or i + 1 >= args.size():
		return
	var kind: String = args[i + 1]
	var p := world.player
	var others: Array[SimBody] = []
	for sh in world.ships:
		sh.spawn_protect = 0.0
		sh.vel = Vector2.ZERO
		if sh != p:
			others.append(sh)
	var spots := [Vector2(-16, -6), Vector2(20, 6), Vector2(-4, 12), Vector2(26, -14), Vector2(-24, 10), Vector2(14, 18)]
	for k in range(1, others.size()):
		others[k].pos = spots[(k - 1) % spots.size()]
		others[k].heading = randf() * TAU
	var t := others[0]
	if "--dmg" in args:      # geliştirme: hasar görüntüsü
		for k in others.size():
			others[k].hp = others[k].max_hp * [0.15, 0.4, 0.7, 1.0][k % 4]
	match kind:
		"kiosk":
			p.pos = Vector2(29, -18)
			p.heading = -PI * 0.5
		"tow":
			t.pos = Vector2(2, -18)
			t.heading = 0.3
			p.pos = Vector2(7, -6)
			p.heading = (t.pos - p.pos).angle()
			world.fire_or_release(p)
		"water", "sink":
			t.pos = Vector2(-55.5, 1.0) if kind == "water" else Vector2(-60.5, 2.5)
			t.heading = PI * 0.5
			if kind == "sink":
				t.vel = Vector2(-9, 0)
			p.pos = Vector2(-45.5, 2.5)
			p.heading = PI
			p.ability_cd = 0.0
			world.use_ability(p)
	var steps: int = {"tow": 40, "water": 22, "sink": 34}.get(kind, 30)
	for k in steps:
		for sh in others:
			if sh != t:
				sh.vel *= 0.9
		world.step(DT)
	if "--wreck" in args:   # geliştirme: batma sahnesi
		t.spawn_protect = 0.0
		t.last_hitter = p
		t.last_hit_time = world.time
		world.apply_damage(t, 9999.0, p, "kaya")
	_consume_events()
	_store_frozen = true
	for k in 20:
		_sync_camera(1.0)

## Teknenin üstünde yükselip kaybolan hasar sayısı
func _float_text(at: Vector2, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = 0.012
	l.outline_size = 18
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.position = MeshUtil.v3(at, 5.5) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.5, 0.5))
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 3.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.35)
	tw.tween_property(l, "outline_modulate:a", 0.0, 1.1).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)

var _low_hp_warn := -100.0

func _consume_events() -> void:
	if _end_shown:   # sonuç ekranında maç içi uyarı ("GİRDAP GELİYOR!") çıkmasın
		world.events.clear()
		return
	for e in world.events:
		match e.type:
			"hit":
				if e.amount >= 4.0 and e.ship.in_race():
					_float_text(e.ship.pos, "-%d" % roundi(e.amount), Color(1.0, 0.35, 0.25) if e.kind == "kaya" else Color(1.0, 0.85, 0.3))
				if e.ship == world.player and e.amount >= 3.0:
					Sfx.haptic(clampi(int(e.amount * 4.0), 30, 120), 1.0)
					_shake = maxf(_shake, clampf(e.amount * 0.05, 0.2, 1.0))
					# artık darbe de batırıyor (ADR-0037): uyarı her hasarda, ama en sık 6 sn'de bir
					if e.ship.in_race() and e.ship.hp < e.ship.max_hp * 0.35 and world.time - _low_hp_warn > 6.0:
						_low_hp_warn = world.time
						_toast(tr("GÖVDE AĞIR HASARLI! Kayalıktan ve darbelerden kaç"), UiTheme.RED, 1.6)
			"rope_fired":
				_sfx("rope_throw", e.ship.pos, -2.0)
			"rope_miss":
				if e.ship == world.player:
					Sfx.play("beep", -10.0, 0.7)
			"rope_attached":
				_sfx("rope_hit", e.target.pos if e.target is SimBody else e.ship.pos, 0.0)
				if e.target == world.player:
					# sana halat bağlandı: güçlü titreşim ve sarsıntı
					Sfx.haptic(220, 1.0)
					_shake = maxf(_shake, 0.45)
				elif e.ship == world.player:
					Sfx.haptic(40, 0.8)
			"escaped":
				_sfx("rope_snap", e.ship.pos, -2.0)
				if e.ship == world.player:
					_toast(tr("KURTULDUN!"), UiTheme.GREEN, 1.4)
					Sfx.haptic(120, 1.0)
			"rope_bump":
				_sfx("bump", e.pos, -8.0)
			"ability":
				_sfx("ability", e.ship.pos, -2.0 if e.ship == world.player else -8.0)
			"eliminated":
				var s: SimBody = e.ship
				var by: SimBody = e.by
				var txt := tr("%s elendi") % s.display_name
				if s.is_player:
					txt = tr("%s seni eledi") % by.display_name if by != null else tr("Elendin")
				elif by != null and by.is_player:
					txt = tr("Sen eledin: %s") % s.display_name
				elif by != null:
					txt = tr("%s, %s teknesini batırdı") % [by.display_name, s.display_name]
				_toast(txt, UiTheme.WHITE if not s.is_player else UiTheme.RED)
				_spawn_effect(s.pos, Color(1, 0.5, 0.1), 5.0)
				if not fast_forward:
					var fx := SinkFx.new()
					fx.position = MeshUtil.v3(s.pos, 0.0)
					add_child(fx)
				_sfx("elim", s.pos, 0.0)
				_sfx("splash", s.pos, -4.0)
				if s.is_player:
					ghost_panel.visible = not world.finished
					Sfx.haptic(250, 1.0)
					_shake = 1.0
			"wind_shift":
				_toast("RÜZGÂR DÖNDÜ!", Color("9fd3ff"), 1.6)
				Sfx.play("beep", -8.0, 0.7)
			"zone_warning":
				_toast("ALAN DARALIYOR! Ortaya gel", UiTheme.ORANGE, 2.6)
				Sfx.play("horn", -6.0)
				Sfx.haptic(120, 0.8)
			"fling":
				if e.ship == world.player:
					_toast("SAVURMA! ×2 hasar", UiTheme.GREEN, 1.4)
					Sfx.haptic(120, 1.0)
			"hazard_warning":
				_toast("GİRDAP GELİYOR!", UiTheme.YELLOW, 2.0)
				Sfx.play("beep", -4.0)
			"reef":
				_spawn_effect(e.pos, Color(0.9, 0.95, 1.0), clampf(1.5 + e.impact * 0.3, 1.5, 4.0))
				_sfx("crash", e.pos, -6.0 + clampf(e.impact, 0.0, 6.0))
				_sfx("splash", e.pos, -4.0)
				if e.ship == world.player:
					Sfx.haptic(clampi(int(60 + e.impact * 25.0), 60, 260), 1.0)
					_shake = maxf(_shake, clampf(0.3 + e.impact * 0.08, 0.3, 1.0))
			"mine":
				_spawn_effect(e.pos, Color(1, 0.6, 0.1), SimWorld.MINE_RADIUS)
				_sfx("boom", e.pos, 0.0)
				_shake = maxf(_shake, clampf(1.2 - e.pos.distance_to(world.player.pos) / 30.0, 0.0, 1.0))
			"collision":
				if e.speed > 5.0:
					_spawn_effect(e.pos, Color(1, 1, 0.8), 1.5)
					_sfx("crash", e.pos, -2.0)
				elif e.speed > 1.5:
					_sfx("bump", e.pos, -6.0)
				if (e.a == world.player or e.b == world.player) and e.speed > 3.0:
					_shake = maxf(_shake, clampf(e.speed * 0.06, 0.15, 0.8))
			"pier_broken":
				_toast("İskele kırıldı!")
			"rope_broken":
				if e.reason == "asiri_yuk" or e.reason == "kesici":
					_sfx("rope_snap", e.ship.pos, -2.0)
				if e.ship == world.player and e.reason == "asiri_yuk":
					_toast("Halat koptu!", UiTheme.ORANGE, 1.2)
					Sfx.haptic(60, 0.9)
	world.events.clear()

func _spawn_effect(p: Vector2, col: Color, radius: float) -> void:
	var m := MeshUtil.mat(Color(col, 0.7), 0.5, col)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var s := MeshUtil.sphere(1.0, m, MeshUtil.v3(p, 0.5))
	add_child(s)
	effects.append({"node": s, "t": 0.0, "dur": 0.5, "r": radius, "mat": m})

func _process(delta: float) -> void:
	var t := world.time
	Ocean.time = t
	sea_mat.set_shader_parameter("uT", t)
	var boats: Array[Vector4] = []
	for s in world.ships:
		if s.alive and not s.ghost and boats.size() < 8:
			boats.append(Vector4(s.pos.x, s.pos.y, s.heading, s.vel.length()))
	while boats.size() < 8:
		boats.append(Vector4.ZERO)
	sea_mat.set_shader_parameter("uBoats", boats)
	sea_mat.set_shader_parameter("uBN", 8)
	hazard_mat.set_shader_parameter("time_s", t)
	for id in ship_views:
		ship_views[id].sync(t, delta)
	for b in world.bodies:
		if b.is_ship() or not object_views.has(b.id):
			continue
		var n: Node3D = object_views[b.id]
		n.visible = b.alive
		n.position = MeshUtil.v3(b.pos, Ocean.height(b.pos.x, b.pos.y))
		n.rotation.y = -b.heading
		if b.kind == SimBody.Kind.MINE:
			n.get_node("Lamp").visible = fmod(t, 1.0) < 0.5
	_sync_ropes()
	_sync_hazard(t)
	_sync_warnings(t)
	_sync_effects(delta)
	_sync_camera(delta)
	_sync_hud()
	_sync_audio(delta)
	_update_tips(delta)

func _sync_audio(delta: float) -> void:
	var p := world.player
	var on := not world.finished and not paused and p.alive and not p.ghost and not fast_forward
	Sfx.engine(on, p.vel.length() / maxf(p.cls.vmax, 1.0) * 0.7 + p.input_dir.length() * 0.3)
	_reel_snd -= delta
	var reeling := false
	if p.rope_out != null and p.rope_out.state == SimRope.State.ATTACHED:
		reeling = p.rope_out.length < _last_rope_len - 0.001
		_last_rope_len = p.rope_out.length
	else:
		_last_rope_len = 999.0
	if on and reeling and _reel_snd <= 0.0:
		_reel_snd = 0.22
		Sfx.play("reel", -10.0, randf_range(0.95, 1.05), 0.1)

func _sync_ropes() -> void:
	var delta := get_process_delta_time()
	while rope_views.size() < world.ropes.size():
		var rv := RopeView.new()
		add_child(rv)
		rope_views.append(rv)
	for i in rope_views.size():
		var rv: RopeView = rope_views[i]
		if i >= world.ropes.size():
			rv.visible = false
			continue
		var r := world.ropes[i]
		rv.visible = true
		var o := r.owner
		# halat çekenin kıçındaki vinçten çıkar, hedefin teknesine (çekene bakan bordaya) takılır
		var stern := o.pos - o.forward() * o.half_len * 0.75 if o.is_ship() else o.pos
		var a := MeshUtil.v3(stern, 1.3)
		var hp := r.hook_pos()
		var fly := 1.0
		if r.state == SimRope.State.ATTACHED:
			var to_o := (stern - r.target.pos)
			if to_o.length() > 0.01:
				hp = r.target.pos + to_o.normalized() * r.target.radius * 0.9
		else:
			fly = clampf(r.fly_t / maxf(r.fly_total, 0.001), 0.0, 1.0)
		var b := MeshUtil.v3(hp, 1.1)
		var dist := stern.distance_to(hp)
		var slack := maxf(0.0, r.length - dist) if r.state == SimRope.State.ATTACHED else 0.0
		var k := clampf(r.tension / maxf(r.fmax, 0.01), 0.0, 1.0)
		var thick := 1.35 if (o == world.player or r.target == world.player) else 1.0
		rv.update(a, b, slack, k, fly, r.overload_t > 0.0, thick, delta)

func _sync_hazard(t: float) -> void:
	var h := world.hazard
	var pos := MeshUtil.v3(h.pos, 0.08)
	hazard_ring.visible = h.state == "warn" or h.state == "active"
	hazard_disc.visible = h.state == "active"
	hazard_ring.position = pos + Vector3(0, 0.1, 0)
	if h.state == "warn":
		hazard_ring.visible = fmod(t, 0.4) < 0.25
	hazard_disc.position = pos
	hazard_mat.set_shader_parameter("strength", clampf(h.t, 0.0, 1.0) if h.state == "active" else 0.0)

## Daralan alan görüntüsü ve kenar uyarısı (kayalık ya da alan dışı)
var _warn_buzz := 0.0
func _sync_warnings(t: float) -> void:
	zone_plane.visible = world.zone_on
	if world.zone_on:
		zone_mat.set_shader_parameter("half_size", world.zone_half)
		zone_mat.set_shader_parameter("time_s", t)
	var p := world.player
	var s := 0.0
	var d := Vector2.ZERO
	if p.in_race() and not world.finished and not config.get("autopilot", false):
		if world.zone_e(p.pos) > 1.0:
			s = 0.8
			d = (p.pos - SimWorld.CENTER).normalized()
		for rk in world.rocks:
			var to: Vector2 = rk.pos - p.pos
			var gap: float = to.length() - rk.r - p.half_len - p.radius
			if gap > 16.0:
				continue
			var vn := p.vel.dot(to.normalized())
			var k := clampf(1.35 - maxf(gap, 0.0) / maxf(vn, 0.1) / 1.6, 0.0, 1.0) if vn > 1.5 else 0.0
			if gap < 1.5:
				k = maxf(k, 0.45)
			if k > s:
				s = k
				d = to.normalized()
	if s > 0.5 and edge_warn.strength <= 0.5 and t - _warn_buzz > 1.5:
		_warn_buzz = t
		Sfx.haptic(45, 0.7)
		Sfx.play("beep", -14.0, 0.8)
	edge_warn.strength = s
	if d != Vector2.ZERO:
		edge_warn.dir = d

func _sync_effects(delta: float) -> void:
	for e in effects.duplicate():
		e.t += delta
		var k: float = e.t / e.dur
		var n: Node3D = e.node
		n.scale = Vector3.ONE * lerpf(0.3, e.r, k)
		e.mat.albedo_color.a = 0.7 * (1.0 - k)
		if k >= 1.0:
			n.queue_free()
			effects.erase(e)

## Takip kamerası: tekneleri yakından gösterir (ADR-0033: 36/30 → 26/21)
const CAM_OFFSET := Vector3(0, 26, 21)

func _sync_camera(delta: float) -> void:
	var p := world.player
	var target := p.pos + p.vel * 0.4
	target.x = clampf(target.x, -50.0, 50.0)
	target.y = clampf(target.y, -14.0, 26.0)
	cam_focus = cam_focus.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	var f := MeshUtil.v3(cam_focus)
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	var sh := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * _shake * 0.6
	camera.position = f + CAM_OFFSET + sh
	if _rain != null:
		_rain.position = f + Vector3(0, 22, 4)
	camera.look_at(f + Vector3(0, 0, -2) + sh * 0.5, Vector3.UP)

func _sync_hud() -> void:
	if wind_arrow != null:
		wind_arrow.rotation = world.wind.angle()
	var p := world.player
	var hooked := false
	for r in world.ropes:
		if r.target == p and r.state == SimRope.State.ATTACHED and r.owner.is_ship():
			hooked = true
	escape_box.visible = hooked and p.in_race()
	if hooked:
		escape_bar.value = p.struggle * 100.0
		escape_box.modulate.a = 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.012)
	if hooked:
		controls.highlight = "joy"
		_esc_hl = true
	elif _esc_hl:
		controls.highlight = ""
		_esc_hl = false
	hp_bar.max_value = p.max_hp
	hp_bar.value = p.hp
	hp_fill.bg_color = UiTheme.RED.lerp(UiTheme.GREEN, clampf(p.hp / p.max_hp, 0.0, 1.0))
	hp_label.text = "%s  ·  %d" % [Loc.up(tr(p.cls.name)), int(ceil(p.hp))] if not p.ghost else tr("HAYALET")
	var left := int(maxf(0.0, SimWorld.TIME_LIMIT - (world.end_time if world.finished else world.time)))
	info_label.text = tr("KALAN %d   %d:%02d") % [world.race_count(), left / 60, left % 60] if not world.tutorial else tr("EĞİTİM · KALAN %d") % world.race_count()
	if p.rope_out != null:
		controls.rope_label = "BIRAK"
		controls.rope_attached = true
		controls.rope_ready = 1.0
	else:
		controls.rope_label = "HALAT"
		controls.rope_attached = false
		controls.rope_ready = 1.0 - p.rope_cd / maxf(p.cls.rope_cd, 0.01)
	var ab: Dictionary = ShipClasses.ABILITIES[ShipClasses.ABILITY_WATER]
	controls.ability_ready = 1.0 - p.ability_cd / ab.cooldown if not p.ghost else 0.0

## Uygulama arka plana geçince (arama, bildirim, ana ekran) maçı duraklat
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if world != null and not world.finished and not paused and not config.get("autopilot", false):
			_set_paused(true)
		Sfx.engine(false)
