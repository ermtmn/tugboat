class_name AppCheck
extends RefCounted
## Firebase App Check — Apple App Attest ile (Firebase SDK'sı olmadan, REST).
## Cihaz gerçek ve uygulama App Store/TestFlight imzalı ise kısa ömürlü bir jeton alır;
## Online bunu her veritabanı/oturum isteğine "X-Firebase-AppCheck" başlığı olarak ekler.
## Firebase'de App Check "Enforce" açılınca bu başlığı taşımayan (ör. elle yazılmış) istekler reddedilir.
## Belge: docs/kararlar/0029-app-attest-keychain.md

const BASE := "https://firebaseappcheck.googleapis.com/v1/projects/%s/apps/%s:%s?key=%s"
const K_KEY := "appattest_key"
const K_ART := "appattest_artifact"

var _http: Callable          # Online._http
var _tree: SceneTree
var _token := ""
var _until := 0.0
var _pause_until := 0.0
var _busy := false
var _retry := false
var last_error := ""

func _init(http: Callable, tree: SceneTree) -> void:
	_http = http
	_tree = tree

func enabled() -> bool:
	return FirebaseConfig.IOS_APP_ID != "" and SecureStore.available() \
		and bool(SecureStore.native().call("attest_supported"))

## Geçerli jeton ya da "" (desteklenmiyorsa veya alınamadıysa; istek yine başlıksız gider).
func token() -> String:
	if not enabled():
		return ""
	if _token != "" and Time.get_unix_time_from_system() < _until:
		return _token
	while _busy:
		await _tree.process_frame
	if _token != "" and Time.get_unix_time_from_system() < _until:
		return _token
	if Time.get_unix_time_from_system() < _pause_until:
		return ""
	_busy = true
	_retry = false
	var t := await _fetch()
	if t == "" and _retry:
		t = await _fetch()
	_busy = false
	if t == "":
		_pause_until = Time.get_unix_time_from_system() + 60.0
	return t

func _fetch() -> String:
	var n := SecureStore.native()
	var ch := await _challenge()
	if ch.is_empty():
		return ""
	var key_id := SecureStore.fetch(K_KEY)
	var artifact := SecureStore.fetch(K_ART)

	# Daha önce onaylanmış anahtar: hızlı yol (assertion)
	if key_id != "" and artifact != "":
		var data := Marshalls.base64_to_raw(artifact)
		data.append_array(ch)
		n.call("generate_assertion", key_id, _sha256(data))
		var a: Array = await Signal(n, "asserted")
		if a[1] == "":
			var r: Dictionary = await _post("exchangeAppAttestAssertion", {
				"artifact": artifact, "assertion": Marshalls.raw_to_base64(a[0]), "challenge": Marshalls.raw_to_base64(ch)})
			if r.code == 200 and r.data is Dictionary:
				return _take(r.data)
			last_error = "assertion %d" % r.code
		else:
			last_error = "assertion: " + String(a[1])
		# anahtar ya da artifact geçersiz: baştan onaylat
		SecureStore.erase(K_ART)
		SecureStore.erase(K_KEY)
		_retry = true
		return ""

	# İlk kez: anahtar üret, Apple'a onaylat, Firebase'e gönder
	if key_id == "":
		n.call("generate_key")
		var k: Array = await Signal(n, "key_generated")
		if k[1] != "":
			last_error = "generate_key: " + String(k[1])
			return ""
		key_id = k[0]
		SecureStore.put(K_KEY, key_id)
	n.call("attest_key", key_id, _sha256(ch))
	var att: Array = await Signal(n, "attested")
	if att[1] != "":
		last_error = "attest: " + String(att[1])
		SecureStore.erase(K_KEY)
		_retry = true
		return ""
	var r2: Dictionary = await _post("exchangeAppAttestAttestation", {
		"attestationStatement": Marshalls.raw_to_base64(att[0]), "challenge": Marshalls.raw_to_base64(ch), "keyId": key_id})
	if r2.code == 200 and r2.data is Dictionary:
		SecureStore.put(K_ART, String(r2.data.get("artifact", "")))
		return _take(r2.data.get("appCheckToken", {}))
	last_error = "attestation %d" % r2.code
	SecureStore.erase(K_KEY)
	return ""

func _challenge() -> PackedByteArray:
	var r: Dictionary = await _post("generateAppAttestChallenge", {})
	if r.code == 200 and r.data is Dictionary and r.data.has("challenge"):
		return Marshalls.base64_to_raw(String(r.data.challenge))
	last_error = "challenge %d" % r.code
	return PackedByteArray()

func _post(method: String, body: Dictionary) -> Dictionary:
	var url := BASE % [FirebaseConfig.PROJECT_ID, FirebaseConfig.IOS_APP_ID, method, FirebaseConfig.API_KEY]
	return await _http.call(HTTPClient.METHOD_POST, url, JSON.stringify(body),
		PackedStringArray(["Content-Type: application/json", "X-Ios-Bundle-Identifier: " + FirebaseConfig.BUNDLE_ID]), false)

func _take(d: Variant) -> String:
	if not d is Dictionary or String(d.get("token", "")) == "":
		return ""
	_token = d.token
	var ttl := float(String(d.get("ttl", "3600s")).trim_suffix("s"))
	_until = Time.get_unix_time_from_system() + maxf(ttl - 300.0, 60.0)
	last_error = ""
	return _token

static func _sha256(data: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()
