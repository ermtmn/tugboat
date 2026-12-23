extends Node
## Menü ile maç arasında geçiş.

var current: Node = null
var last_config := {}

var _lang := ""

func _ready() -> void:
	if "--robot" in OS.get_cmdline_user_args():   # sanal oyuncu denemesi (scripts/dev/robot.gd)
		add_child(load("res://scripts/dev/robot.gd").new())
	get_tree().root.theme = UiTheme.theme()
	_lang = Profile.lang
	Profile.changed.connect(func():
		if Profile.lang != _lang:
			_lang = Profile.lang
			if current is MenuScreen:
				show_menu())
	if OS.has_feature("movie") or "--demo" in OS.get_cmdline_user_args():
		_start({"class": ShipClasses.STANDARD, "perk": ShipClasses.PERK_ARMOR, "difficulty": 1, "autopilot": true})
	elif "--orbittest" in OS.get_cmdline_user_args():
		show_menu()
		add_child(load("res://scripts/dev/t_orbit.gd").new())
	elif "--boatshot" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/dev/boat_shot.gd").new())
	elif "--kitshot" in OS.get_cmdline_user_args():
		_swap(load("res://scripts/dev/kit_shot.gd").new())
	elif "--iconshot" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/dev/icon_scene.gd").new())
	elif "--play" in OS.get_cmdline_user_args():
		var a := OS.get_cmdline_user_args()
		var c := Profile.config("--event" in a)
		if "--map" in a:
			c["map"] = a[a.find("--map") + 1]
		if "--night" in a:
			c["mods"] = {"night": true}
		_start(c)
	elif "--leaderboard" in OS.get_cmdline_user_args():
		show_leaderboard()
	else:
		show_menu()
	# Geliştirme: --shot <dosya> <kare> ekran görüntüsü alır ve çıkar
	var args := OS.get_cmdline_user_args()
	var i := args.find("--shot")
	if i >= 0 and i + 2 < args.size():
		_shoot(args[i + 1], int(args[i + 2]))

func _shoot(path: String, frames: int) -> void:
	for k in frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	get_tree().quit()

func _swap(n: Node) -> void:
	if current != null:
		current.queue_free()
	current = n
	add_child(n)

func show_menu() -> void:
	var m := MenuScreen.new()
	m.start_requested.connect(_start)
	m.leaderboard_requested.connect(show_leaderboard)
	_swap(m)

func show_leaderboard() -> void:
	var l := LeaderboardScreen.new()
	l.back.connect(show_menu)
	_swap(l)

func _start(cfg: Dictionary) -> void:
	last_config = cfg
	var g := GameScene.new()
	g.config = cfg
	g.exit_to_menu.connect(show_menu)
	g.open_leaderboard.connect(show_leaderboard)
	g.restart.connect(func():
		# yeniden oyna: lig/geliştirme değişmiş olabilir, ayarlar profilden tazelenir
		_start(last_config if last_config.get("autopilot", false) else Profile.config(last_config.has("event"))))
	if "--ff" in OS.get_cmdline_user_args():
		g.fast_forward = true
	_swap(g)
