extends Node3D
## Geliştirme: römorkör sınıfının şeffaf arka planlı görseli (tasarım taslakları için).
## Kullanım: -- --boatshot <sınıf> --shot <png> <kare>

func _ready() -> void:
	get_viewport().transparent_bg = true
	var args := OS.get_cmdline_user_args()
	var cid: String = args[args.find("--boatshot") + 1]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.9)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 130, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -60, 0)
	fill.light_energy = 0.5
	add_child(fill)
	if cid.ends_with(".glb"):     # bina/nesne görseli
		var mdl: Node3D = load(cid).instantiate()
		CCMaterials.apply(mdl)
		mdl.rotation.y = 0.5
		add_child(mdl)
		var cam2 := Camera3D.new()
		cam2.fov = 40
		add_child(cam2)
		cam2.look_at_from_position(Vector3(0, 9, 26), Vector3(0, 4, 0))
		return
	var d: Dictionary = ShipClasses.DATA[cid]
	var b := ModelLib.fit(d.model, d.length * 1.6, d.width * 1.6)
	ModelLib.dress(b, "tr")
	b.rotation.y = 3.05
	add_child(b)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	var s: float = 16.0 * 1.6 / 1.6
	cam.look_at_from_position(Vector3(17, 11, 21) * 1.05, Vector3(0, 1.6, 0))
