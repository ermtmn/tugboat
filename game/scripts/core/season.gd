class_name Season
## Aylık sezon ve haftalık lig ödülü (ADR-0040). Durum Profile'da; burada saf veri ve hesap.

const STEPS := 12
const STEP_POINTS := 60
## Basamak ödülleri (para); son basamak ayın özel boyası
const COINS := [50, 60, 70, 80, 90, 150, 100, 110, 120, 130, 200]

## Ay (1–12) → [id, ad, renk]. Yalnız o ay kazanılır, sonra kalıcıdır.
const PAINTS := [
	["s_ocak", "Buz Mavisi", Color(0.55, 0.78, 0.92)],
	["s_subat", "Mercan", Color(0.92, 0.36, 0.34)],
	["s_mart", "Bahar Yeşili", Color(0.42, 0.72, 0.26)],
	["s_nisan", "Erguvan", Color(0.76, 0.24, 0.54)],
	["s_mayis", "Turkuaz", Color(0.05, 0.62, 0.64)],
	["s_haziran", "Güneş Sarısı", Color(0.98, 0.77, 0.08)],
	["s_temmuz", "Derin Mavi", Color(0.04, 0.3, 0.72)],
	["s_agustos", "Karpuz", Color(0.88, 0.16, 0.36)],
	["s_eylul", "Bakır", Color(0.66, 0.34, 0.15)],
	["s_ekim", "Poyraz Grisi", Color(0.36, 0.43, 0.5)],
	["s_kasim", "Lüfer Gümüşü", Color(0.68, 0.73, 0.78)],
	["s_aralik", "Yılbaşı Kırmızısı", Color(0.78, 0.03, 0.1)],
]

## "2026-12"
static func current() -> String:
	return Quests.today().left(7)

static func month_of(id: String) -> int:
	return clampi(int(id.substr(5, 2)), 1, 12)

static func paint_of(id: String) -> Array:
	return PAINTS[month_of(id) - 1]

static func days_left() -> int:
	var d := Quests.today()
	var y := int(d.left(4))
	var m := int(d.substr(5, 2)) + 1
	if m > 12:
		m = 1
		y += 1
	return Quests.days_between(d, "%04d-%02d-01" % [y, m])

## Maçtan kazanılan sezon puanı
static func points(rank: int, elims: int) -> int:
	return 10 + mini(elims, 7) * 4 + (10 if rank == 1 else (5 if rank <= 3 else 0))

static func step_of(pts: int) -> int:
	return clampi(int(pts / STEP_POINTS), 0, STEPS)

# ------------------------------------------------------------------ haftalık lig ödülü

const WEEK_MATCHES := 5
## Lige göre (Bronz … Efsane)
const WEEK_COINS := [100, 150, 250, 400, 600, 800]
