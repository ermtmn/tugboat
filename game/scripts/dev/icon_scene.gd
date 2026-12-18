extends Node3D
## Geliştirme: uygulama simgesi ve açılış görseli için sahne (main.gd --iconshot).

func _ready() -> void:
	Ocean.setup(2.0, 0.6, true)
	Ocean.time = 3.0
	var env := WorldEnvironment.new()
	env.environment = GameScene.make_environment()
	env.environment.fog_enabled = false
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 120, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var sea := GameScene.make_ocean(Vector2(120, 120), Vector2i(120, 120))
	(sea.mesh.material as ShaderMaterial).set_shader_parameter("uT", 3.0)
	add_child(sea)
	var d: Dictionary = ShipClasses.DATA[ShipClasses.STANDARD]
	var b := ModelLib.fit(d.model, 16.0, 5.7)
	ModelLib.dress(b, "tr")
	b.rotation.y = 2.5
	add_child(b)
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	cam.look_at_from_position(Vector3(17, 13, 21), Vector3(0.5, 1.0, 0))
