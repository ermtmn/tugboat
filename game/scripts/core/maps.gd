class_name Maps
## Limanlar (bölümler) ve haftalık etkinlikler (ADR-0036). Hepsi aynı C&C limanında oynanır;
## havuzdaki nesneler, kaya adacıkları, girdap sıklığı, rüzgâr ve gece ışığıyla ayrışır.

const DEFAULT := "liman"
const ORDER := ["liman", "mayin", "girdap", "adalar", "gece", "firtina"]

const _BUOYS := [Vector2(-15, -1), Vector2(15, 13), Vector2(-50, -16), Vector2(45, 28), Vector2(-8, 32), Vector2(8, -20)]
const _MINES := [Vector2(-40, 13), Vector2(40, -1), Vector2(-15, -12), Vector2(15, 34), Vector2(-55, -11), Vector2(55, 28)]
const _BARGES := [[Vector2(-28, -18), 0.3], [Vector2(30, 30), -0.4]]

const DATA := {
	"liman": {"name": "Liman", "desc": "Klasik liman havuzu. Rakibi kayalığa götür!", "color": Color("1fb5c4"),
		"buoys": _BUOYS, "mines": _MINES, "barges": _BARGES, "islands": [], "hazard": 1.0, "wind": 0.0, "night": false},
	"mayin": {"name": "Mayınlı Körfez", "desc": "Havuz mayın dolu: rakibi mayınların üstüne sür", "color": Color("ff4d4d"),
		"buoys": [Vector2(-50, -16), Vector2(45, 28)],
		"mines": [Vector2(-40, 13), Vector2(40, -1), Vector2(-15, -12), Vector2(15, 34), Vector2(-55, -11), Vector2(55, 28),
			Vector2(-28, 2), Vector2(28, 10), Vector2(0, -2), Vector2(0, 30), Vector2(-48, 26), Vector2(50, -14),
			Vector2(-20, 22), Vector2(20, -12)],
		"barges": [], "islands": [], "hazard": 0.6, "wind": 0.0, "night": false},
	"girdap": {"name": "Girdap Koyu", "desc": "Girdaplar sık ve büyük açılır, içine düşen döner", "color": Color("8c5cff"),
		"buoys": _BUOYS, "mines": [Vector2(-55, -11), Vector2(55, 28)], "barges": _BARGES, "islands": [],
		"hazard": 2.4, "hazard_r": 11.5, "wind": 0.0, "night": false},
	"adalar": {"name": "Taş Adalar", "desc": "Havuzun ortasında kaya adacıkları: dar geçitlerde dikkat", "color": Color("9aa5ad"),
		"buoys": [Vector2(-50, -16), Vector2(45, 28)], "mines": [Vector2(-40, 13), Vector2(40, -1)], "barges": [],
		"islands": [[Vector2(0, 6), 4.5], [Vector2(-24, -12), 3.4], [Vector2(24, -12), 3.4], [Vector2(-22, 26), 3.4], [Vector2(22, 26), 3.4]],
		"hazard": 0.5, "wind": 0.0, "night": false},
	"gece": {"name": "Gece Limanı", "desc": "Karanlıkta yalnız fenerler ve mayın ışıkları yol gösterir", "color": Color("2b3d7a"),
		"buoys": _BUOYS, "mines": _MINES + [Vector2(-28, 2), Vector2(28, 10)], "barges": _BARGES, "islands": [],
		"hazard": 1.0, "wind": 0.0, "night": true},
	"firtina": {"name": "Fırtına", "desc": "Rüzgâr tekneleri sürükler, yönü arada değişir", "color": Color("5f7d95"),
		"buoys": _BUOYS, "mines": _MINES, "barges": _BARGES, "islands": [], "hazard": 0.8, "wind": 2.6, "night": false, "storm": true},
}

static func get_map(id: String) -> Dictionary:
	return DATA.get(id, DATA[DEFAULT])

static func unlock_level(id: String) -> int:
	return Economy.unlock_level("map", id) if id != DEFAULT else 1

# ------------------------------------------------------------------ haftalık etkinlik

const EVENT_LEVEL := 4
const EVENT_COIN_MULT := 1.5
## mods: water_cd (çarpan), water_force (çarpan), all_class (herkes bu sınıf), night
const EVENTS := [
	{"id": "su_savasi", "name": "Su Savaşı", "desc": "Su topu 3 kat sık ve daha güçlü", "map": "liman", "color": Color("1fb5c4"),
		"mods": {"water_cd": 0.33, "water_force": 1.4}},
	{"id": "agir_siklet", "name": "Ağır Siklet", "desc": "Herkes Ağır römorkörle yarışır", "map": "adalar", "color": Color("7b8794"),
		"mods": {"all_class": ShipClasses.HEAVY}},
	{"id": "mayin_gecesi", "name": "Mayın Gecesi", "desc": "Mayınlı körfez, zifiri karanlıkta", "map": "mayin", "color": Color("ff4d4d"),
		"mods": {"night": true}},
	{"id": "firtina_gecesi", "name": "Fırtına Gecesi", "desc": "Rüzgâr ve karanlık bir arada", "map": "firtina", "color": Color("5f7d95"),
		"mods": {"night": true}},
]

## Unix günü → hafta numarası (pazartesi başlar); etkinlik her hafta değişir
static func week_index(unix: float = -1.0) -> int:
	var t := Time.get_unix_time_from_system() if unix < 0.0 else unix
	return int(floor((t / 86400.0 + 3.0) / 7.0))

static func current_event(unix: float = -1.0) -> Dictionary:
	return EVENTS[week_index(unix) % EVENTS.size()]

## Etkinliğin bitmesine kalan süre (saniye)
static func event_seconds_left(unix: float = -1.0) -> int:
	var t := Time.get_unix_time_from_system() if unix < 0.0 else unix
	var w := week_index(t)
	var end_ := ((w + 1) * 7.0 - 3.0) * 86400.0
	return int(end_ - t)
