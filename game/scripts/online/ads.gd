extends Node
## Reklamlar (autoload "Ads", ADR-0036): AdMob ödüllü + ara reklam, iOS'ta AzMonetize eklentisiyle.
## - Ödüllü: oyuncu seçer (2 kat para, kupa koruma, bedava para, günlük ödül ×2). Günlük sınırlar Economy.OFFER_LIMITS.
## - Ara reklam: yalnız maç sonundan çıkarken, Economy.INTERSTITIAL_* kurallarıyla.
## - Reklamsız paket (Store): ara reklam yok; ödüllü teklifler video izlemeden verilir (sınırlar aynı).
## Masaüstü/testlerde eklenti yoktur: ödüllü "izlendi" sayılır (geliştirme), ara reklam atlanır.

signal finished(kind: String, ok: bool)

## AdMob kimlikleri. Gerçekleri gelene kadar Google'ın resmî TEST birimleri kullanılır (TestFlight'ta "Test Ad" görünür).
## Gerçek kimlikler: AdMob → Apps → Tugboat Arena → Ad units. Uygulama kimliği codemagic.yaml'da (GAD_APP_ID).
const TEST_REWARDED := "ca-app-pub-3940256099942544/1712485313"
const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/4411468910"
const REWARDED_ID := ""        # ör. "ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN"
const INTERSTITIAL_ID := ""

var native: Object = null
var started := false
var _rewarded_loaded := false
var _inter_loaded := false
var _busy := false
var _earned := false
var _privacy_required := false

func _ready() -> void:
	if ClassDB.class_exists("AzMonetize"):
		native = ClassDB.instantiate("AzMonetize")
		native.connect("event", _on_event)
		# önce izin (AB: UMP), sonra iOS izleme izni (ATT), sonra AdMob başlatılır
		native.call("ads_start")

func _unit(real: String, test: String) -> String:
	return real if real != "" else test

func _on_event(name: String, a: String, _b: String) -> void:
	match name:
		"ads_ready":
			started = true
			_privacy_required = a == "privacy_required"
			_load_all()
		"rewarded_loaded":
			_rewarded_loaded = a == "ok"
			if not _rewarded_loaded:
				get_tree().create_timer(30.0).timeout.connect(_load_rewarded)
		"interstitial_loaded":
			_inter_loaded = a == "ok"
			if not _inter_loaded:
				get_tree().create_timer(60.0).timeout.connect(_load_interstitial)
		"reward_earned":
			_earned = true
		"rewarded_closed":
			_rewarded_loaded = false
			finished.emit("rewarded", _earned)
			_load_rewarded()
		"interstitial_closed":
			_inter_loaded = false
			finished.emit("interstitial", true)
			_load_interstitial()

func _load_all() -> void:
	_load_rewarded()
	if not Profile.remove_ads:
		_load_interstitial()

func _load_rewarded() -> void:
	if native != null and started:
		native.call("load_rewarded", _unit(REWARDED_ID, TEST_REWARDED))

func _load_interstitial() -> void:
	if native != null and started and not Profile.remove_ads:
		native.call("load_interstitial", _unit(INTERSTITIAL_ID, TEST_INTERSTITIAL))

func can_offer(kind: String) -> bool:
	return Profile.offer_left(kind) > 0

## Ödüllü teklif: ödül verilecekse true. Hakkı düşer.
func rewarded(kind: String) -> bool:
	if _busy or not can_offer(kind):
		return false
	if Profile.remove_ads:
		Profile.use_offer(kind)
		return true
	if native == null:
		if OS.has_feature("editor") or OS.has_feature("pc") or OS.get_name() in ["Linux", "Windows", "macOS"]:
			Profile.use_offer(kind)   # geliştirme: reklam yok, izlenmiş say
			return true
		return false
	if not _rewarded_loaded:
		_toast_unavailable()
		_load_rewarded()
		return false
	_busy = true
	_earned = false
	Sfx.pause_all(true)
	native.call("show_rewarded")
	var r: Array = await _wait("rewarded")
	Sfx.pause_all(false)
	_busy = false
	if r[1]:
		Profile.use_offer(kind)
	return r[1]

func _wait(kind: String) -> Array:
	while true:
		var r = await finished      # iki argümanlı sinyal: [kind, ok]
		if r is Array and r[0] == kind:
			return r
	return [kind, false]

## Maç sonu: sırası geldiyse ara reklam gösterir ve kapanmasını bekler
func maybe_interstitial() -> void:
	if Profile.remove_ads or native == null or not _inter_loaded or _busy:
		return
	if Profile.matches < Economy.INTERSTITIAL_FROM_MATCH or Profile.since_interstitial < Economy.INTERSTITIAL_EVERY:
		return
	var now := Time.get_unix_time_from_system()
	if now - Profile.last_interstitial < Economy.INTERSTITIAL_MIN_GAP:
		return
	_busy = true
	Sfx.pause_all(true)
	native.call("show_interstitial")
	await _wait("interstitial")
	Sfx.pause_all(false)
	_busy = false
	Profile.since_interstitial = 0
	Profile.last_interstitial = Time.get_unix_time_from_system()
	Profile.save()

## AB kullanıcıları için "Reklam gizlilik seçenekleri" (Ayarlar'da gösterilir)
func privacy_options_required() -> bool:
	return _privacy_required

func show_privacy_options() -> void:
	if native != null:
		native.call("show_privacy_options")

func _toast_unavailable() -> void:
	notice(tr("Reklam şu an hazır değil, birazdan tekrar dene"))

## Ekranın altında kısa bilgi (menü ya da maç fark etmez)
func notice(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	cc.offset_top = -220
	cc.offset_bottom = -120
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.theme = UiTheme.theme()
	layer.add_child(cc)
	var p := UiTheme.panel(Color(0.04, 0.14, 0.24, 0.92), 28)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p)
	p.add_child(UiTheme.label(text, 30, UiTheme.WHITE, true))
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(layer.queue_free)
