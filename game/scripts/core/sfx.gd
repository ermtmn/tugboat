extends Node
## Ses efektleri ve titreşim (autoload "Sfx"). Dosyalar tools/sfx/make_sfx.py ile üretilir.

const NAMES := ["click", "select", "play", "rope_throw", "rope_hit", "rope_snap", "reel", "crash", "bump", "splash",
	"boom", "ability", "spray", "horn", "elim", "win", "lose", "beep", "go", "levelup", "engine"]

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _engine: AudioStreamPlayer
var _last := {}
var _music: AudioStreamPlayer
var _music_name := ""

func _ready() -> void:
	for n in NAMES:
		var s: AudioStream = load("res://assets/sfx/%s.wav" % n)
		if s != null:
			_streams[n] = s
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	var eng: AudioStreamWAV = _streams.get("engine")
	if eng != null:
		eng = eng.duplicate()
		eng.loop_mode = AudioStreamWAV.LOOP_FORWARD
		eng.loop_begin = 0
		eng.loop_end = eng.data.size() / 2
		_engine = AudioStreamPlayer.new()
		_engine.stream = eng
		_engine.volume_db = -60.0
		add_child(_engine)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12.0
	add_child(_music)
	Profile.changed.connect(_on_settings)

func _on_settings() -> void:
	if not Profile.music:
		_music.stop()
	elif _music_name != "" and not _music.playing:
		var n := _music_name
		_music_name = ""
		music(n)
	if not Profile.sound:
		engine(false)

## Müzik: "menu" | "battle" | "" (sustur). Yumuşak geçiş.
func music(name: String) -> void:
	if name == _music_name and (_music.playing or not Profile.music):
		return
	_music_name = name
	var tw := create_tween()
	if _music.playing:
		tw.tween_property(_music, "volume_db", -40.0, 0.4)
	tw.tween_callback(func():
		_music.stop()
		if name == "" or not Profile.music:
			return
		var st: AudioStream = load("res://assets/music/%s.ogg" % name)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		_music.stream = st
		_music.volume_db = -40.0
		_music.play())
	tw.tween_property(_music, "volume_db", -14.0 if name == "battle" else -15.0, 1.2)

## Aynı sesi çok sık çalma (min_gap saniye)
func play(name: String, volume_db := 0.0, pitch := 1.0, min_gap := 0.05) -> void:
	if not _streams.has(name) or not Profile.sound:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name, -10.0)) < min_gap:
		return
	_last[name] = now
	var p: AudioStreamPlayer = null
	for q in _pool:
		if not q.playing:
			p = q
			break
	if p == null:
		p = _pool[0]
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()

## Motor sesi: 0 = durdu, 1 = tam gaz
func engine(on: bool, throttle := 0.0) -> void:
	if _engine == null:
		return
	on = on and Profile.sound
	if on and not _engine.playing:
		_engine.play()
	elif not on and _engine.playing:
		_engine.stop()
	_engine.volume_db = lerpf(-15.0, -5.0, clampf(throttle, 0.0, 1.0))
	_engine.pitch_scale = lerpf(0.75, 1.45, clampf(throttle, 0.0, 1.0))

## Kısa titreşim (ms). iOS'ta Godot dokunsal motoru kullanır.
func haptic(ms := 20, amplitude := -1.0) -> void:
	if Profile.haptics and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)

## Düğme sesi + hafif titreşim
## Tam ekran reklam sırasında oyunun sesini kıs (AdMob: reklam sesiyle çakışmasın)
func pause_all(on: bool) -> void:
	AudioServer.set_bus_mute(0, on)

func tap() -> void:
	play("click", -10.0)
	haptic(12, 0.4)
