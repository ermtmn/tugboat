extends Node3D
## Geliştirme: uygulama simgesi ve açılış görseli için sahne (main.gd --iconshot [hero|tow]).
## Oyunun kendi römorkör modeli, oyunun denizi ve ışığıyla; bayrak ve gövde yazısı yok (küçük boyutta okunmaz).

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[args.find("--iconshot") + 1] if args.find("--iconshot") + 1 < args.size() else "hero"
	Ocean.setup(2.0, 0.6, true)
	Ocean.time = 3.0
	var env := WorldEnvironment.new()
	env.environment = GameScene.make_environment()
	env.environment.fog_enabled = false
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, -40, 0)
	fill.light_energy = 0.45
	add_child(fill)
	var sea := GameScene.make_ocean(Vector2(160, 160), Vector2i(160, 160))
	(sea.mesh.material as ShaderMaterial).set_shader_parameter("uT", 3.0)
	add_child(sea)
	var hero := _tug(ShipClasses.STANDARD, "klasik")
	add_child(hero)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(_arg(args, "--fov", "34"))
	hero.rotation.y = float(_arg(args, "--rot", "0"))
	var aabb := _aabb(hero)
	if mode == "tow":
		# halatla rakibi çeken römorkör: oyunun özü (baş +z, kıç -z)
		var rival := _tug(ShipClasses.LIGHT, "kirmizi")
		var back := Vector3(0, 0, -1).rotated(Vector3.UP, hero.rotation.y)
		rival.rotation.y = hero.rotation.y + 0.35
		rival.position = back * (aabb.size.z + 9.0) + back.cross(Vector3.UP) * 2.5
		add_child(rival)
		var raabb := _aabb(rival)
		var a := back * (aabb.size.z * 0.5 - 1.2) + Vector3(0, 2.0, 0)
		var fwd_r := Vector3(0, 0, 1).rotated(Vector3.UP, rival.rotation.y)
		var b := rival.position + fwd_r * (raabb.size.z * 0.5 - 0.6) + Vector3(0, 1.8, 0)
		add_child(_rope(a, b))
	var cp := _arg(args, "--cam", "0,22,18").split_floats(",")
	var lk := _arg(args, "--look", "0,1,0").split_floats(",")
	cam.look_at_from_position(Vector3(cp[0], cp[1], cp[2]), Vector3(lk[0], lk[1], lk[2]))

func _arg(args: PackedStringArray, key: String, def: String) -> String:
	var i := args.find(key)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else def

func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		var bb: AABB = mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out

func _tug(cid: String, paint: String) -> Node3D:
	var d: Dictionary = ShipClasses.DATA[cid]
	var b := ModelLib.fit(d.model, d.length * 2.2, d.width * 2.2)
	ModelLib.dress(b, "tr", "")
	ModelLib.set_paint(b, paint)
	for n in b.find_children("FlagCloth*", "", true, false) + b.find_children("Flag*", "", true, false) + b.find_children("NamePlate_*", "", true, false):
		(n as Node3D).visible = false
	return b

## Hafif sarkan, örgü renkli halat
func _rope(a: Vector3, b: Vector3) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.78, 0.35)
	mat.roughness = 0.8
	var n := 16
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3(0, -1.4 * sin(PI * t), 0)
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 0.16
		cm.height = prev.distance_to(p)
		cm.radial_segments = 8
		seg.mesh = cm
		seg.material_override = mat
		root.add_child(seg)
		var mid := (prev + p) * 0.5
		var dir := (p - prev).normalized()
		var side := dir.cross(Vector3.FORWARD)
		if side.length() < 0.01:
			side = dir.cross(Vector3.RIGHT)
		seg.transform = Transform3D(Basis(side.normalized(), dir, side.normalized().cross(dir)), mid)
		prev = p
	return root
