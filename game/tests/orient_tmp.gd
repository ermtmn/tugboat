extends Node3D
func _ready():
	var inst: Node3D = load("res://assets/harbor/harbor.glb").instantiate()
	add_child(inst)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 70, 95); cam.look_at(Vector3(0,0,10)); cam.current = true; cam.fov = 50; cam.far = 2000
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50,-30,0); l.shadow_enabled = true; add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5,0.7,0.9); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5; env.environment = e; add_child(env)
	var sea := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1000,1000); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.1,0.4,0.55); pm.material = m; sea.mesh = pm; add_child(sea)
	for k in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/home/claude/shots/harbor_test.png")
	get_tree().quit()
