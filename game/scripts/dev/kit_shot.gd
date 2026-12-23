extends Node3D
## Geliştirme: dört römorkör yan yana (--kitshot top|side <kademe>)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--kitshot")
	var lv := int(a[i + 2])
	var env := WorldEnvironment.new()
	env.environment = GameScene.make_environment()
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	add_child(MeshUtil.box(Vector3(200, 0.1, 200), MeshUtil.mat(Color("1d5f7a")), Vector3(0, -0.1, 0)))
	var x := -13.5
	for id in ShipClasses.ORDER:
		var d: Dictionary = ShipClasses.DATA[id]
		var b := TugKit.build(id, d.length * 1.05, d.width * 1.05, Economy.uniform_upgrades(lv))
		ModelLib.dress(b, "tr", "REİS")
		b.position.x = x
		b.rotation.y = PI * 0.5 if a[i + 1] == "top" else -0.7
		add_child(b)
		x += 9.0
	var c := Camera3D.new()
	c.fov = 38
	add_child(c)
	c.look_at_from_position(Vector3(0, 20, 16) if a[i + 1] == "top" else Vector3(0, 7, 24), Vector3(0, 1.0, 0))
