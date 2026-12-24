class_name Economy
## İlerleme ekonomisi (ADR-0036): para, kupa/lig, seviye ödülleri, tekne geliştirme, gövde boyaları.
## Saf veri + hesap; durum Profile'da tutulur. Testler doğrudan çağırır.

# ------------------------------------------------------------------ ligler

## [ad, alt sınır kupa, renk, bot zorluğu (0 Kolay,1 Orta,2 Zor), bot geliştirme kademesi]
const LEAGUES := [
	["Bronz", 0, Color("cd7f32"), 0, 0],
	["Gümüş", 100, Color("c9d6df"), 1, 1],
	["Altın", 300, Color("ffd23f"), 1, 2],
	["Platin", 600, Color("6fe3d4"), 2, 3],
	["Elmas", 1000, Color("7fb2ff"), 2, 4],
	["Efsane", 1500, Color("c38cff"), 2, 5],
]

## Rakiplerin gücü kupayla kesintisiz artar (ADR-0042): lig atlamak duvar gibi hissettirmesin.
## [kupa, beceri (0 Kolay, 1 Orta, 2 Zor), geliştirme kademesi]
const BOT_CURVE := [[0, 0.0, 0.0], [100, 0.2, 0.0], [300, 1.0, 1.0], [600, 1.5, 2.5], [1000, 1.8, 4.0], [1500, 2.0, 5.0]]

static func bot_curve(trophies: int, what: int) -> float:
	for i in range(1, BOT_CURVE.size()):
		var a: Array = BOT_CURVE[i - 1]
		var b: Array = BOT_CURVE[i]
		if trophies < int(b[0]):
			return lerpf(a[1 + what], b[1 + what], float(trophies - int(a[0])) / float(int(b[0]) - int(a[0])))
	return BOT_CURVE[-1][1 + what]

static func league_index(trophies: int) -> int:
	var idx := 0
	for i in LEAGUES.size():
		if trophies >= int(LEAGUES[i][1]):
			idx = i
	return idx

static func league(trophies: int) -> Dictionary:
	var i := league_index(trophies)
	var L: Array = LEAGUES[i]
	var nxt: int = int(LEAGUES[i + 1][1]) if i + 1 < LEAGUES.size() else -1
	var frac := 1.0 if nxt < 0 else float(trophies - int(L[1])) / float(nxt - int(L[1]))
	return {"index": i, "name": L[0], "min": L[1], "color": L[2], "bot_diff": L[3], "bot_upg": L[4], "next": nxt, "frac": frac}

## Sıraya göre kupa (8 tekne). Bronz ligde ve ısınma maçlarında kupa kaybedilmez.
const TROPHY_BY_RANK := [12, 9, 6, 3, 0, -2, -4, -6]

static func trophy_delta(rank: int, trophies: int, n_ships := 8) -> int:
	var r := clampi(rank - 1 + (8 - n_ships), 0, 7)
	var d: int = TROPHY_BY_RANK[r]
	if d < 0 and league_index(trophies) == 0:
		d = 0
	return maxi(d, -trophies)

# ------------------------------------------------------------------ para

const COINS_BY_RANK := [60, 45, 35, 28, 22, 18, 14, 10]
const COINS_PER_ELIM := 10

static func coins_for(rank: int, elims: int, n_ships := 8, mult := 1.0) -> int:
	var r := clampi(rank - 1 + (8 - n_ships), 0, 7)
	return int(round((COINS_BY_RANK[r] + elims * COINS_PER_ELIM) * mult))

# ------------------------------------------------------------------ geliştirme

const UPGRADES := {
	"motor": {"name": "Motor", "icon": "lightning", "desc": "Kademe başına +%4 hız ve hızlanma", "mul": {"vmax": 0.04, "accel": 0.04}},
	"zirh": {"name": "Gövde", "icon": "shield", "desc": "Kademe başına +%5 dayanıklılık", "mul": {"hp": 0.05}},
	"vinc": {"name": "Vinç", "icon": "reel", "desc": "Kademe başına +%5 çekiş", "mul": {"fmax": 0.05, "reel": 0.05}},
}
const UPGRADE_ORDER := ["motor", "zirh", "vinc"]
const UPGRADE_MAX := 5
const UPGRADE_COST := [150, 300, 500, 800, 1200]

static func upgrade_cost(level: int) -> int:
	return UPGRADE_COST[level] if level < UPGRADE_MAX else -1

## Kademelere göre çarpanlar: {"vmax": 1.08, ...}
static func upgrade_mul(levels: Dictionary) -> Dictionary:
	var out := {}
	for u in UPGRADE_ORDER:
		var lv := clampi(int(levels.get(u, 0)), 0, UPGRADE_MAX)
		for k in UPGRADES[u].mul:
			out[k] = float(out.get(k, 1.0)) + float(UPGRADES[u].mul[k]) * lv
	return out

static func uniform_upgrades(level: int) -> Dictionary:
	return {"motor": level, "zirh": level, "vinc": level}

# ------------------------------------------------------------------ gövde boyaları

## [id, ad, gövde rengi, fiyat (0 = seviye ödülü)]
const PAINTS := [
	["klasik", "Klasik", Color(0.08, 0.09, 0.11), 0],
	["kirmizi", "Liman Kırmızısı", Color(0.62, 0.1, 0.09), 300],
	["lacivert", "Lacivert", Color(0.08, 0.16, 0.36), 300],
	["yesil", "Yosun Yeşili", Color(0.12, 0.3, 0.18), 400],
	["turuncu", "Turuncu", Color(0.92, 0.42, 0.08), 0],
	["beyaz", "Kar Beyazı", Color(0.86, 0.88, 0.9), 600],
	["altin", "Altın", Color(0.85, 0.66, 0.18), 0],
	["mor", "Gece Moru", Color(0.3, 0.14, 0.42), 0],
]

static func paint(id: String) -> Array:
	for p in PAINTS:
		if p[0] == id:
			return p
	for p in Season.PAINTS:
		if p[0] == id:
			return [p[0], p[1], p[2], 0]
	return PAINTS[0]

# ------------------------------------------------------------------ seviye ödül yolu

## Seviye → ödül. type: class | perk | map | paint | coins
const LEVEL_REWARDS := {
	2: {"type": "class", "id": ShipClasses.LIGHT},
	3: {"type": "map", "id": "mayin"},
	4: {"type": "perk", "id": ShipClasses.PERK_ENGINE},
	5: {"type": "class", "id": ShipClasses.HEAVY},
	6: {"type": "map", "id": "girdap"},
	7: {"type": "paint", "id": "turuncu"},
	8: {"type": "perk", "id": ShipClasses.PERK_WINCH},
	9: {"type": "class", "id": ShipClasses.SUPPORT},
	10: {"type": "map", "id": "adalar"},
	11: {"type": "perk", "id": ShipClasses.PERK_ROPE},
	12: {"type": "map", "id": "gece"},
	14: {"type": "paint", "id": "mor"},
	15: {"type": "map", "id": "firtina"},
	20: {"type": "paint", "id": "altin"},
}
const ROAD_LEN := 25

## Ödülsüz seviyelerde para
static func level_coins(level: int) -> int:
	return 100 + level * 20

static func reward_at(level: int) -> Dictionary:
	if LEVEL_REWARDS.has(level):
		return LEVEL_REWARDS[level]
	return {"type": "coins", "amount": level_coins(level)}

## Bir şeyin açıldığı seviye (yoksa 1)
static func unlock_level(type: String, id: String) -> int:
	for lv in LEVEL_REWARDS:
		var r: Dictionary = LEVEL_REWARDS[lv]
		if r.type == type and r.id == id:
			return lv
	return 1

static func reward_text(r: Dictionary) -> String:
	match r.type:
		"class":
			return TranslationServer.translate("%s römorkör") % TranslationServer.translate(ShipClasses.DATA[r.id].name)
		"perk":
			return TranslationServer.translate(ShipClasses.PERKS[r.id].name)
		"map":
			return TranslationServer.translate(Maps.get_map(r.id).name)
		"paint":
			return TranslationServer.translate("%s boya") % TranslationServer.translate(paint(r.id)[1])
		"coins":
			return TranslationServer.translate("%d para") % int(r.amount)
	return ""

static func reward_icon(r: Dictionary) -> String:
	return {"class": "boat", "perk": "star", "map": "map", "paint": "flag", "coins": "coin"}.get(r.type, "star")

# ------------------------------------------------------------------ ödüllü reklam teklifleri

## Günlük sınırlar herkes için aynı; Reklamsız paketi olan oyuncu bu teklifleri video izlemeden alır (ADR-0036).
const OFFER_LIMITS := {"double": 5, "shield": 3, "free_coins": 3, "daily_double": 1}
const FREE_COINS := 100

## Ara reklam: 6. maçtan sonra, 3 maçta bir, en az 150 s arayla, yalnız maç sonundan çıkarken
const INTERSTITIAL_FROM_MATCH := 6
const INTERSTITIAL_EVERY := 3
const INTERSTITIAL_MIN_GAP := 150.0
