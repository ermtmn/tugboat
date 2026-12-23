extends Node
## Online sıralama (autoload "Online"). Firebase REST: anonim giriş + Realtime Database.
## Sunucu yok; kurallar firebase/database.rules.json. Belge: docs/faz1/06-tek-kisilik-ve-online-siralama.md

signal name_changed

const SAVE := "user://online.cfg"
const AUTH_URL := "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key="
const TOKEN_URL := "https://securetoken.googleapis.com/v1/token?key="
const PAGE := 100
## Google Cloud'da API anahtarı "iOS uygulamaları: com.azaleasan.tugboatarena" ile kısıtlanınca gerekli
const BUNDLE_HEADER := "X-Ios-Bundle-Identifier: " + FirebaseConfig.BUNDLE_ID
const KC_REFRESH := "firebase_refresh"

var uid := ""
var player_name := ""
var best_all := 0
var best_week := {}          # hafta → puan
var pending := {}            # gönderilemeyen en iyi skor
var _refresh := ""
var _token := ""
var _token_until := 0.0
var _busy_auth := false
var app_check: AppCheck

func _ready() -> void:
	app_check = AppCheck.new(_http, get_tree())
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		uid = cf.get_value("auth", "uid", "")
		_refresh = cf.get_value("auth", "refresh", "")
		player_name = cf.get_value("player", "name", "")
		best_all = cf.get_value("player", "best_all", 0)
		best_week = cf.get_value("player", "best_week", {})
		hidden = cf.get_value("player", "hidden", {})
		pending = cf.get_value("player", "pending", {})
	# Yenileme jetonu iOS'ta Keychain'de durur (dosyada değil). Eski sürümden kalan dosyadakini taşı.
	if SecureStore.available():
		var kc := SecureStore.fetch(KC_REFRESH)
		if kc != "":
			_refresh = kc
		elif _refresh != "" and SecureStore.put(KC_REFRESH, _refresh):
			_save()

func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("auth", "uid", uid)
	var in_keychain := _refresh != "" and SecureStore.put(KC_REFRESH, _refresh)
	cf.set_value("auth", "refresh", "" if in_keychain else _refresh)
	cf.set_value("player", "name", player_name)
	cf.set_value("player", "best_all", best_all)
	# yalnız son 2 haftayı tut
	var keep := {}
	for w in best_week:
		if w >= week_id(Time.get_unix_time_from_system() - 7 * 86400):
			keep[w] = best_week[w]
	best_week = keep
	cf.set_value("player", "best_week", best_week)
	cf.set_value("player", "pending", pending)
	cf.set_value("player", "hidden", hidden)
	cf.save(SAVE)

# ------------------------------------------------------------------ hafta

## ISO hafta kimliği ("2026-W51"). Hafta pazartesi 00:00 UTC = 03:00 İstanbul'da başlar.
static func week_id(unix: float = -1.0) -> String:
	if unix < 0.0:
		unix = Time.get_unix_time_from_system()
	var day := int(floor(unix / 86400.0))
	var wd := posmod(day + 3, 7)          # pazartesi = 0 (1970-01-01 perşembe)
	var thu := day - wd + 3
	var y: int = Time.get_datetime_dict_from_unix_time(thu * 86400).year
	var jan1 := int(Time.get_unix_time_from_datetime_dict({"year": y, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}) / 86400)
	var wk := int((thu - jan1) / 7) + 1
	return "%d-W%02d" % [y, wk]

# ------------------------------------------------------------------ HTTP

func _http(method: int, url: String, body := "", headers := PackedStringArray(), with_app_check := true) -> Dictionary:
	if with_app_check and app_check != null:
		var ac := await app_check.token()
		if ac != "":
			headers = headers.duplicate()
			headers.append("X-Firebase-AppCheck: " + ac)
	var r := HTTPRequest.new()
	r.timeout = 12.0
	add_child(r)
	var err := r.request(url, headers, method, body)
	if err != OK:
		r.queue_free()
		return {"code": 0, "data": null}
	var res: Array = await r.request_completed
	r.queue_free()
	for h in (res[2] as PackedStringArray):
		if h.to_lower().begins_with("date:"):
			Quests.set_server_time(Quests.parse_http_date(h.substr(5)))
	var txt: String = (res[3] as PackedByteArray).get_string_from_utf8()
	var data: Variant = JSON.parse_string(txt) if txt != "" else null
	return {"code": int(res[1]), "data": data}

## Geçerli kimlik jetonu; yoksa anonim hesap açar ya da yeniler. Başarısızsa "".
func ensure_auth() -> String:
	var now := Time.get_unix_time_from_system()
	if _token != "" and now < _token_until:
		return _token
	_token = ""
	while _busy_auth:
		await get_tree().process_frame
		if _token != "" and Time.get_unix_time_from_system() < _token_until:
			return _token
	_busy_auth = true
	var r: Dictionary
	if _refresh != "":
		r = await _http(HTTPClient.METHOD_POST, TOKEN_URL + FirebaseConfig.API_KEY,
			"grant_type=refresh_token&refresh_token=" + _refresh.uri_encode(),
			PackedStringArray(["Content-Type: application/x-www-form-urlencoded", BUNDLE_HEADER]))
		if r.code == 200 and r.data is Dictionary:
			_token = r.data.get("id_token", "")
			_refresh = r.data.get("refresh_token", _refresh)
			uid = r.data.get("user_id", uid)
			_token_until = now + float(r.data.get("expires_in", "3600")) - 120.0
	if _token == "" or now >= _token_until:
		if r.is_empty() or r.code == 400:   # yenileme jetonu yoksa ya da geçersizse yeni anonim hesap
			r = await _http(HTTPClient.METHOD_POST, AUTH_URL + FirebaseConfig.API_KEY,
				JSON.stringify({"returnSecureToken": true}), PackedStringArray(["Content-Type: application/json", BUNDLE_HEADER]))
			if r.code == 200 and r.data is Dictionary:
				_token = r.data.get("idToken", "")
				_refresh = r.data.get("refreshToken", "")
				uid = r.data.get("localId", "")
				_token_until = now + float(r.data.get("expiresIn", "3600")) - 120.0
	_busy_auth = false
	if _token != "":
		_save()
	return _token

func _db(path: String, query := "", token := "") -> String:
	var q := query
	if token != "":
		q = ("auth=" + token) if q == "" else (q + "&auth=" + token)
	return FirebaseConfig.DB_URL + "/" + path + ".json" + ("?" + q if q != "" else "")

# ------------------------------------------------------------------ ad

## Adı alır (aynı ad başkasındaysa hata). Boş dize = başarılı.
func claim_name(raw: String) -> String:
	var name := NameFilter.clean(raw)
	var bad := NameFilter.check(name)
	if bad != "":
		return bad
	var tok := await ensure_auth()
	if tok == "":
		return "İnternet bağlantısı yok"
	var key := NameFilter.key(name)
	var r := await _http(HTTPClient.METHOD_GET, _db("names/" + key.uri_encode(), "", tok))
	if r.code != 200:
		return tr("Bağlantı hatası (%d)") % r.code
	if r.data != null and r.data != uid:
		return "Bu ad alınmış, başka bir ad dene"
	r = await _http(HTTPClient.METHOD_PUT, _db("names/" + key.uri_encode(), "", tok), JSON.stringify(uid))
	if r.code != 200:
		return tr("Ad kaydedilemedi (%d)") % r.code
	var old := player_name
	player_name = name
	_save()
	if old != "" and NameFilter.key(old) != key:
		# eski kayıtlardaki adı güncelle, eski adı bırak
		for path in ["lb/all/" + uid, "lb/wk/" + week_id() + "/" + uid]:
			await _http(HTTPClient.METHOD_PATCH, _db(path, "", tok), JSON.stringify({"n": name}))
		await _http(HTTPClient.METHOD_DELETE, _db("names/" + NameFilter.key(old).uri_encode(), "", tok))
	name_changed.emit()
	return ""

# ------------------------------------------------------------------ skor

## Maç sonu. Sonuç: {ok, offline, week_rank, all_rank, week_best, all_best, new_week, new_all}
func submit(score: int, cls_index: int, difficulty: int, elims: int, secs: int) -> Dictionary:
	var w := week_id()
	var entry := {"s": score, "c": cls_index, "d": difficulty, "m": {"e": elims, "sec": secs}, "w": w}
	if score > best_all or score > int(best_week.get(w, 0)):
		if pending.is_empty() or score > int(pending.get("s", 0)) or String(pending.get("w", "")) != w:
			pending = entry
			_save()
	return await flush()

## Bekleyen skoru gönderir (çevrimdışı oynanan maçlar için de).
func flush() -> Dictionary:
	var out := {"ok": false, "offline": false, "new_all": false, "new_week": false}
	var w := week_id()
	if player_name == "":
		out["need_name"] = true
		return out
	var tok := await ensure_auth()
	if tok == "":
		out.offline = true
		return out
	if not pending.is_empty():
		var p := pending
		var body := {"n": player_name, "s": int(p.s), "c": int(p.c), "d": int(p.d), "t": {".sv": "timestamp"},
			"m": {"e": int(p.m.e), "sec": int(p.m.sec)}}
		var failed := false
		if int(p.s) > best_all:
			var r := await _http(HTTPClient.METHOD_PUT, _db("lb/all/" + uid, "", tok), JSON.stringify(body))
			if r.code == 200:
				best_all = int(p.s)
				out.new_all = true
			elif r.code == 0:
				out.offline = true
				failed = true
			else:
				failed = await _resync_best("lb/all/" + uid, tok, int(p.s), "all")
		if String(p.get("w", w)) == w and int(p.s) > int(best_week.get(w, 0)):
			var r2 := await _http(HTTPClient.METHOD_PUT, _db("lb/wk/" + w + "/" + uid, "", tok), JSON.stringify(body))
			if r2.code == 200:
				best_week[w] = int(p.s)
				out.new_week = true
			elif r2.code == 0:
				out.offline = true
				failed = true
			else:
				failed = (await _resync_best("lb/wk/" + w + "/" + uid, tok, int(p.s), w)) or failed
		if not failed:
			pending = {}
		_save()
	out["all_best"] = best_all
	out["week_best"] = int(best_week.get(w, 0))
	if best_all > 0:
		out["all_rank"] = await rank_of("lb/all", best_all)
	if int(out.week_best) > 0:
		out["week_rank"] = await rank_of("lb/wk/" + w, int(out.week_best))
	out.ok = not out.offline
	return out

## Yazma reddedildiyse (ör. 60 s kuralı ya da başka cihazdaki daha iyi skor) sunucudaki puanı alır.
## true = daha sonra yeniden denenmeli.
func _resync_best(path: String, tok: String, want: int, slot: String) -> bool:
	var r := await _http(HTTPClient.METHOD_GET, _db(path + "/s", "", tok))
	var have := int(r.data) if r.code == 200 and r.data != null else 0
	if slot == "all":
		best_all = maxi(best_all, have)
	else:
		best_week[slot] = maxi(int(best_week.get(slot, 0)), have)
	return have < want

# ------------------------------------------------------------------ liste

## Puana göre azalan sırada en çok PAGE kayıt. below >= 0 ise o puan ve altı (sonraki sayfa).
func fetch(list_path: String, below := -1) -> Array:
	var q := "orderBy=%22s%22&limitToLast=" + str(PAGE + (1 if below >= 0 else 0))
	if below >= 0:
		q += "&endAt=" + str(below)
	var r := await _http(HTTPClient.METHOD_GET, _db(list_path, q))
	if r.code != 200 or not (r.data is Dictionary):
		return [] if r.code == 200 else [null]
	var rows: Array = []
	for k in r.data:
		var e: Dictionary = r.data[k]
		rows.append({"uid": k, "n": e.get("n", "?"), "s": int(e.get("s", 0)), "c": int(e.get("c", 0)), "d": int(e.get("d", 0))})
	rows.sort_custom(func(a, b): return a.s > b.s or (a.s == b.s and a.uid < b.uid))
	return rows

const RANK_CAP := 200

## Verilen puanın listedeki sırası (kendinden yüksek puan sayısı + 1). 0 = bilinmiyor.
## Kota için en çok RANK_CAP kayıt indirilir; daha aşağıdaysa RANK_CAP + 1 döner ("200+").
func rank_of(list_path: String, score: int) -> int:
	var r := await _http(HTTPClient.METHOD_GET, _db(list_path, "orderBy=%22s%22&startAt=" + str(score + 1) + "&limitToFirst=" + str(RANK_CAP)))
	if r.code != 200:
		return 0
	return (r.data.size() if r.data is Dictionary else 0) + 1

## "Verilerimi sil": sunucudaki sıralama kayıtlarını, adı ve anonim hesabı, sonra cihazdaki kaydı siler.
## Başarısızsa (bağlantı yok vb.) false döner ve hiçbir şeyi yerelde silmez.
func delete_all() -> bool:
	var tok := await ensure_auth()
	if tok == "" or uid == "":
		return false
	var now := Time.get_unix_time_from_system()
	var paths := ["lb/all/" + uid]
	for w in [week_id(now), week_id(now - 7 * 86400)]:
		paths.append("lb/wk/%s/%s" % [w, uid])
	for w in best_week:
		if not ("lb/wk/%s/%s" % [w, uid]) in paths:
			paths.append("lb/wk/%s/%s" % [w, uid])
	if player_name != "":
		paths.append("names/" + NameFilter.key(player_name).uri_encode())
	for path in paths:
		var r := await _http(HTTPClient.METHOD_DELETE, _db(path, "", tok))
		if r.code != 200:
			return false
	await _http(HTTPClient.METHOD_POST, "https://identitytoolkit.googleapis.com/v1/accounts:delete?key=" + FirebaseConfig.API_KEY,
		JSON.stringify({"idToken": tok}), PackedStringArray(["Content-Type: application/json", BUNDLE_HEADER]))
	uid = ""
	player_name = ""
	best_all = 0
	best_week = {}
	pending = {}
	hidden = {}
	_refresh = ""
	_token = ""
	_token_until = 0.0
	SecureStore.erase(KC_REFRESH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	name_changed.emit()
	return true

## Uygunsuz adı bildirir (her oyuncu bir kişiyi bir kez) ve bu cihazda gizler.
func report(target_uid: String, name: String) -> bool:
	hide(target_uid)
	var tok := await ensure_auth()
	if tok == "" or target_uid == uid:
		return false
	var r := await _http(HTTPClient.METHOD_PUT, _db("reports/%s/%s" % [target_uid, uid], "", tok),
		JSON.stringify({"n": name.left(16), "t": {".sv": "timestamp"}}))
	return r.code == 200

var hidden := {}

func hide(target_uid: String) -> void:
	hidden[target_uid] = true
	_save()
