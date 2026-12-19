extends SceneTree
## Geliştirme: bot maçlarında batma istatistiği (kendi kendine batma / savrulma / itilme)
func _init():
	var ends := []
	var self_s := 0
	var credited := 0
	var firsts := []
	for seed_ in 16:
		var w := SimWorld.new()
		w.setup_match(ShipClasses.STANDARD, ShipClasses.PERK_ARMOR, 1, 100 + seed_, true)
		var first := -1.0
		for i in int(240.0 / (1.0 / 60.0)):
			w.events.clear()
			w.step(1.0 / 60.0)
			for e in w.events:
				if e.type == "eliminated":
					if first < 0.0:
						first = w.time
					if e.by == null:
						self_s += 1
					else:
						credited += 1
			if w.finished:
				break
		firsts.append(snappedf(first, 0.1))
		ends.append(snappedf(w.time, 0.1))
	print("first elim: ", firsts)
	print("match end : ", ends)
	print("eliminations credited %d, self %d" % [credited, self_s])
	quit()
