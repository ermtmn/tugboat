extends SceneTree
func _init():
	var firsts := []
	var ends := []
	for seed_ in 16:
		var w := SimWorld.new()
		w.setup_match(ShipClasses.STANDARD, ShipClasses.ABILITY_WATER, 1, 100 + seed_, true)
		var first := -1.0
		for i in int(240.0 / (1.0 / 60.0)):
			w.events.clear()
			w.step(1.0 / 60.0)
			for e in w.events:
				if e.type == "reef" and first < 0.0:
					first = w.time
			if w.finished:
				break
		firsts.append(snappedf(first, 0.1))
		ends.append(snappedf(w.time, 0.1))
	print("first sink: ", firsts)
	print("match end : ", ends)
	quit()
