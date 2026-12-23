class_name Quests
## Günlük görevler ve giriş ödülü (ADR-0036). Her gün (yerel tarih) 3 görev; tarih tohumuyla seçilir.

## stat: maç sonu sayacından hangisi ilerletir
const POOL := [
	{"id": "play", "text": "%d maç oyna", "stat": "matches", "goal": 3, "coins": 60},
	{"id": "win", "text": "%d maç kazan", "stat": "wins", "goal": 1, "coins": 120},
	{"id": "top3", "text": "%d kez ilk 3'e gir", "stat": "top3", "goal": 2, "coins": 90},
	{"id": "elims", "text": "%d tekneyi batır", "stat": "elims", "goal": 3, "coins": 100},
	{"id": "water", "text": "Su topuyla %d tekne it", "stat": "water", "goal": 10, "coins": 80},
	{"id": "ropes", "text": "Halatla %d tekne yakala", "stat": "ropes", "goal": 6, "coins": 80},
	{"id": "damage", "text": "%d hasar ver", "stat": "damage", "goal": 300, "coins": 80},
]
const PER_DAY := 3

## 7 günlük giriş serisi
const DAILY := [50, 75, 100, 125, 150, 200, 300]

## Sunucu saati − cihaz saati (sn). Online her yanıtta günceller; cihaz saatiyle oynayarak ödül toplanmasın.
static var clock_offset := 0.0
static var clock_trusted := false

static func now() -> float:
	return Time.get_unix_time_from_system() + clock_offset

static func today() -> String:
	return Time.get_date_string_from_unix_time(int(now()) + int(Time.get_time_zone_from_system().bias) * 60)

## Kayıtlı günden sonra yeni gün başladı mı? Geriye alınan tarih yeni gün sayılmaz
## (sunucu saati biliniyorsa ileri tarihte takılı kalmış kayıt düzeltilir).
static func is_new_day(stored: String) -> bool:
	if stored == "":
		return true
	var gap := days_between(stored, today())
	return gap >= 1 or (clock_trusted and gap < -1)

## HTTP "Date" başlığı ("Wed, 23 Dec 2026 13:02:11 GMT") → unix; okunamazsa 0
static func parse_http_date(v: String) -> float:
	var p := v.strip_edges().split(" ", false)
	if p.size() < 5:
		return 0.0
	var mon := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(p[2])
	if mon < 0:
		return 0.0
	return float(Time.get_unix_time_from_datetime_string("%s-%02d-%02dT%s" % [p[3], mon + 1, int(p[1]), p[4]]))

static func set_server_time(unix: float) -> void:
	if unix <= 0.0:
		return
	clock_trusted = true
	var off := unix - Time.get_unix_time_from_system()
	clock_offset = off if absf(off) > 300.0 else 0.0

## Gün farkı (yyyy-mm-dd)
static func days_between(a: String, b: String) -> int:
	if a == "" or b == "":
		return 999
	var ua := Time.get_unix_time_from_datetime_string(a + "T12:00:00")
	var ub := Time.get_unix_time_from_datetime_string(b + "T12:00:00")
	return int(round((ub - ua) / 86400.0))

static func generate(date: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date + "tugboat")
	var ids: Array = range(POOL.size())
	var out := []
	while out.size() < PER_DAY and not ids.is_empty():
		var k: int = ids.pop_at(rng.randi_range(0, ids.size() - 1))
		var q: Dictionary = POOL[k]
		out.append({"id": q.id, "prog": 0, "claimed": false})
	return out

static func def(id: String) -> Dictionary:
	for q in POOL:
		if q.id == id:
			return q
	return POOL[0]

static func text(id: String) -> String:
	var d := def(id)
	return TranslationServer.translate(d.text) % int(d.goal)

## "days" gün sonraki "hour" saatine kalan saniye (yerel saat)
static func seconds_until(hour: int, days: int, t: Dictionary) -> int:
	return days * 86400 + hour * 3600 - (int(t.hour) * 3600 + int(t.minute) * 60 + int(t.second))
