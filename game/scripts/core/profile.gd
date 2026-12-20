extends Node
## Cihazdaki oyuncu kaydı (autoload "Profile"): ayarlar, seçimler, XP/seviye, ipucu durumu.

signal changed

const SAVE := "user://profile.cfg"

var sound := true
var haptics := true
var quality := "high"          # "high" | "low"
var music := true
var lang := ""                 # "" = cihaza göre (Türkiye → tr, diğer → en)
var country := ""              # "" = cihaz bölgesi; bayrak için
var cls := ShipClasses.STANDARD
var perk := ShipClasses.PERK_ARMOR        ## pasif güçlendirme (ADR-0030)
var difficulty := 1             ## zorluk seçimi kaldırıldı: herkes Normal (ADR-0027)
var xp := 0
var matches := 0
var name_asked := false

func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		sound = cf.get_value("s", "sound", true)
		haptics = cf.get_value("s", "haptics", true)
		quality = cf.get_value("s", "quality", _default_quality())
		music = cf.get_value("s", "music", true)
		lang = cf.get_value("s", "lang", "")
		country = cf.get_value("s", "country", "")
		cls = cf.get_value("p", "cls", cls)
		perk = cf.get_value("p", "perk", perk)
		xp = cf.get_value("p", "xp", 0)
		matches = cf.get_value("p", "matches", 0)
		name_asked = cf.get_value("p", "name_asked", false)
	else:
		quality = _default_quality()
	if not ShipClasses.DATA.has(cls):
		cls = ShipClasses.STANDARD
	if not ShipClasses.PERKS.has(perk):
		perk = ShipClasses.PERK_ARMOR
	Loc.apply(lang)
	if "--en" in OS.get_cmdline_user_args():   # geliştirme: İngilizce ekran görüntüsü
		Loc.apply("en")
	if "--tr" in OS.get_cmdline_user_args():
		Loc.apply("tr")
		country = "tr"

## "Verilerimi sil": ilerleme ve seçimler sıfırlanır; ses/müzik/titreşim/dil ayarları kalır.
func reset_progress() -> void:
	cls = ShipClasses.STANDARD
	perk = ShipClasses.PERK_ARMOR
	country = ""
	xp = 0
	matches = 0
	name_asked = false
	save()
	changed.emit()

## Eski/yavaş cihazlarda düşük kalite ile başla (Apple: iyi varsayılanlar)
func _default_quality() -> String:
	if OS.get_name() == "iOS":
		var m := OS.get_model_name()   # ör. "iPhone12,1"
		var n := m.trim_prefix("iPhone").get_slice(",", 0).to_int()
		if m.begins_with("iPhone") and n > 0 and n < 13:
			return "low"
	return "high"

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("s", "sound", sound)
	cf.set_value("s", "haptics", haptics)
	cf.set_value("s", "quality", quality)
	cf.set_value("s", "music", music)
	cf.set_value("s", "lang", lang)
	cf.set_value("s", "country", country)
	cf.set_value("p", "cls", cls)
	cf.set_value("p", "perk", perk)
	cf.set_value("p", "difficulty", difficulty)
	cf.set_value("p", "xp", xp)
	cf.set_value("p", "matches", matches)
	cf.set_value("p", "name_asked", name_asked)
	cf.save(SAVE)
	changed.emit()

## Gemilerdeki bayrak: ayarlardan ya da cihaz bölgesinden
func flag() -> String:
	return country if country != "" else Loc.device_country()

func config() -> Dictionary:
	# ilk maç eğitim; sonraki 3 maç ısınma: botlar Kolay (puan çarpanı da Kolay'ınki) (ADR-0035)
	var d := 0 if matches <= WARMUP_MATCHES else difficulty
	return {"class": cls, "perk": perk, "difficulty": d, "tutorial": matches == 0}

const WARMUP_MATCHES := 3

# ------------------------------------------------------------------ seviye

## Seviye n'den n+1'e geçmek için gereken XP
static func need(level: int) -> int:
	return 100 + (level - 1) * 50

static func level_of(total: int) -> Dictionary:
	var lv := 1
	var rest := total
	while rest >= need(lv):
		rest -= need(lv)
		lv += 1
	return {"level": lv, "into": rest, "need": need(lv), "frac": float(rest) / need(lv)}

func level() -> Dictionary:
	return level_of(xp)

## Maç sonu XP'si: katılım + puanın bir kısmı
static func xp_for(score: int) -> int:
	return 20 + int(score / 30)

func add_match(score: int) -> Dictionary:
	var before := level()
	var gain := xp_for(score)
	xp += gain
	matches += 1
	save()
	return {"gain": gain, "before": before, "after": level()}
