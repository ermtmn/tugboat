class_name SecureStore
## iOS Keychain'e küçük gizli değerler (yenileme jetonu, App Attest anahtarı) yazar.
## AzSecure eklentisi yoksa (masaüstü, testler) available() false döner; çağıran dosyaya düşer.

static var _native: Object = null
static var _tried := false

static func native() -> Object:
	if not _tried:
		_tried = true
		if ClassDB.class_exists("AzSecure"):
			_native = ClassDB.instantiate("AzSecure")
	return _native

static func available() -> bool:
	return native() != null

static func put(key: String, value: String) -> bool:
	return available() and bool(native().call("keychain_set", key, value))

static func fetch(key: String) -> String:
	return String(native().call("keychain_get", key)) if available() else ""

static func erase(key: String) -> void:
	if available():
		native().call("keychain_delete", key)
