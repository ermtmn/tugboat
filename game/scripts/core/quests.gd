class_name Quests
## Günlük görevler ve giriş ödülü (ADR-0036). Her gün (yerel tarih) 3 görev; tarih tohumuyla seçilir.

## stat: maç sonu sayacından hangisi ilerletir
const POOL := [
	{"id": "play", "text": "%d maç oyna", "stat": "matches", "goal": 3, "coins": 60},
	{"id": "win", "text": "%d maç kazan", "stat": "wins", "goal": 1, "coins": 120},
	{"id": "top3", "text": "%d kez ilk 3'e gir", "stat": "top3", "goal": 2, "coins": 90},
	{"id": "elims", "text": "%d tekneyi kayalığa götür", "stat": "elims", "goal": 3, "coins": 100},
	{"id": "water", "text": "Su topuyla %d tekne it", "stat": "water", "goal": 10, "coins": 80},
	{"id": "ropes", "text": "Halatla %d tekne yakala", "stat": "ropes", "goal": 6, "coins": 80},
	{"id": "damage", "text": "%d hasar ver", "stat": "damage", "goal": 300, "coins": 80},
]
const PER_DAY := 3

## 7 günlük giriş serisi
const DAILY := [50, 75, 100, 125, 150, 200, 300]

static func today() -> String:
	return Time.get_date_string_from_system()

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
