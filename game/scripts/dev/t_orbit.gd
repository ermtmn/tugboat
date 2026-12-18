extends Node
## Sim: sürükle + kıstır olayları gönder, kamera açısı değişiyor mu?
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var m: Node = get_tree().root.find_children("*", "MenuScreen", true, false)[0]
	var y0: float = m._yaw
	var d0: float = m._dist
	var t := InputEventScreenTouch.new(); t.index = 0; t.pressed = true; t.position = Vector2(960, 500)
	Input.parse_input_event(t)
	for i in 10:
		var dr := InputEventScreenDrag.new(); dr.index = 0; dr.position = Vector2(960 + i * 20, 500); dr.relative = Vector2(20, 0)
		Input.parse_input_event(dr)
	await get_tree().process_frame
	var t2 := InputEventScreenTouch.new(); t2.index = 1; t2.pressed = true; t2.position = Vector2(1100, 600)
	Input.parse_input_event(t2)
	for i in 6:
		var dr2 := InputEventScreenDrag.new(); dr2.index = 1; dr2.position = Vector2(1100 + i * 30, 600 + i * 20); dr2.relative = Vector2(30, 20)
		Input.parse_input_event(dr2)
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	print("ORBIT yaw ", y0, " -> ", m._yaw, "  dist ", d0, " -> ", m._dist)
	# düğme üstünde başlayan sürükleme döndürmemeli
	var y1: float = m._yaw
	for idx in [0, 1]:
		var up := InputEventScreenTouch.new(); up.index = idx; up.pressed = false
		Input.parse_input_event(up)
	var t3 := InputEventScreenTouch.new(); t3.index = 0; t3.pressed = true; t3.position = Vector2(1700, 1000)
	Input.parse_input_event(t3)
	var dr3 := InputEventScreenDrag.new(); dr3.index = 0; dr3.position = Vector2(1600, 1000); dr3.relative = Vector2(-100, 0)
	Input.parse_input_event(dr3)
	await get_tree().process_frame
	print("ON BUTTON yaw unchanged: ", is_equal_approx(y1, m._yaw))
	get_tree().quit()
