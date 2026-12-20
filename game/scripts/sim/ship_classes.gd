class_name ShipClasses
## Gemi sınıfı değerleri — docs/faz1/01-fizik-kural-kitabi.md §2 (başlangıç değerleri).

const LIGHT := "hafif"
const STANDARD := "standart"
const HEAVY := "agir"
const SUPPORT := "destek"

const ORDER := [LIGHT, STANDARD, HEAVY, SUPPORT]

const DATA := {
	LIGHT: {
		"name": "Hafif", "mass": 1.0, "vmax": 14.0, "accel": 10.0, "turn": 140.0, "hp": 80.0,
		"rope_range": 18.0, "fmax": 8.0, "reel": 5.0, "rope_cd": 2.0, "length": 6.8, "width": 2.2,
		"model": "res://assets/boats/tug_hafif.glb",
		"desc": "Hızlı, çevik, kırılgan", "role": "HIZLI", "role_color": Color("e53935"),
	},
	STANDARD: {
		"name": "Standart", "mass": 1.5, "vmax": 11.0, "accel": 7.0, "turn": 110.0, "hp": 100.0,
		"rope_range": 20.0, "fmax": 10.0, "reel": 4.0, "rope_cd": 2.5, "length": 7.3, "width": 2.6,
		"model": "res://assets/boats/tug_standart.glb",
		"desc": "Her işi orta düzeyde yapar", "role": "DENGELİ", "role_color": Color("ffd23f"),
	},
	HEAVY: {
		"name": "Ağır", "mass": 2.5, "vmax": 8.0, "accel": 4.5, "turn": 75.0, "hp": 140.0,
		"rope_range": 16.0, "fmax": 14.0, "reel": 3.0, "rope_cd": 3.0, "length": 9.7, "width": 3.2,
		"model": "res://assets/boats/tug_agir.glb",
		"desc": "Yavaş ama güçlü, dayanıklı", "role": "TANK", "role_color": Color("7b8794"),
	},
	SUPPORT: {
		"name": "Destek", "mass": 1.3, "vmax": 10.0, "accel": 6.0, "turn": 120.0, "hp": 90.0,
		"rope_range": 26.0, "fmax": 9.0, "reel": 5.0, "rope_cd": 1.5, "length": 7.3, "width": 2.4,
		"model": "res://assets/boats/tug_destek.glb",
		"desc": "Uzun halat, sık atış", "role": "HALATÇI", "role_color": Color("ff8a1f"),
	},
}

const ABILITY_WATER := "su"          ## yangın söndürme monitörü (FiFi): her römorkörde, ikinci düğme
const ABILITY_ORDER := [ABILITY_WATER]
const ABILITIES := {
	ABILITY_WATER: {"name": "Su topu", "duration": 1.8, "cooldown": 7.0, "desc": "Önündeki tekneleri güçlü su jetiyle iter"},
}

## Pasif güçlendirmeler (ADR-0030): tekne seçiminde biri seçilir, maç boyunca etkilidir.
const PERK_ARMOR := "zirh"
const PERK_ENGINE := "motor"
const PERK_WINCH := "vinc"
const PERK_ROPE := "halat"
const PERK_ORDER := [PERK_ARMOR, PERK_ENGINE, PERK_WINCH, PERK_ROPE]
const PERKS := {
	PERK_ARMOR: {"name": "Zırhlı gövde", "icon": "shield", "short": "+%35 dayanıklılık", "desc": "+%35 dayanıklılık, %20 daha ağır: seni itmek ve çekmek zorlaşır",
		"mul": {"hp": 1.35, "mass": 1.2}},
	PERK_ENGINE: {"name": "Güçlü motor", "icon": "lightning", "short": "+%15 hız", "desc": "+%15 azami hız, +%25 hızlanma",
		"mul": {"vmax": 1.15, "accel": 1.25}},
	PERK_WINCH: {"name": "Güçlü vinç", "icon": "reel", "short": "+%35 çekiş", "desc": "+%35 çekme gücü, halat daha hızlı sarılır",
		"mul": {"fmax": 1.35, "reel": 1.4}},
	PERK_ROPE: {"name": "Uzun halat", "icon": "rope", "short": "+%30 menzil", "desc": "+%30 halat menzili, halat daha sık atılır",
		"mul": {"rope_range": 1.3, "rope_cd": 0.7}},
}

static func get_class_data(id: String) -> Dictionary:
	return DATA[id]

## Sınıf değerlerine güçlendirmeyi uygular (simülasyon ve seçim ekranı aynı sayıları kullanır)
static func stats(id: String, perk: String, upgrades := {}) -> Dictionary:
	var d: Dictionary = DATA[id].duplicate()
	if PERKS.has(perk):
		var mul: Dictionary = PERKS[perk].mul
		for k in mul:
			d[k] = float(d[k]) * float(mul[k])
	if not upgrades.is_empty():   # tekne geliştirme kademeleri (ADR-0036)
		var um := Economy.upgrade_mul(upgrades)
		for k in um:
			d[k] = float(d[k]) * float(um[k])
	return d
