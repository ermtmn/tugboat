extends SceneTree
func _init():
	for seed_ in 8:
		var w := SimWorld.new()
		w.setup_match(ShipClasses.STANDARD, ShipClasses.ABILITY_WATER, 1, 100 + seed_, true)
		var dt := 1.0 / 60.0
		for i in int(240.0 / dt):
			w.events.clear()
			w.step(dt)
			for e in w.events:
				if e.type == "reef":
					print("  t=", snappedf(w.time, 0.1), " reef ", e.ship.display_name, " pos ", e.pos.round(), " v=", snappedf(e.ship.vel.length(), 0.1), " bot=", e.ship.is_bot)
			if w.finished:
				break
		print("seed ", seed_, " end ", snappedf(w.time, 0.1))
	quit()
