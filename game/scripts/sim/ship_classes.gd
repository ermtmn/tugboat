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
		"desc": "Hızlı, çevik, kırılgan",
	},
	STANDARD: {
		"name": "Standart", "mass": 1.5, "vmax": 11.0, "accel": 7.0, "turn": 110.0, "hp": 100.0,
		"rope_range": 20.0, "fmax": 10.0, "reel": 4.0, "rope_cd": 2.5, "length": 7.3, "width": 2.6,
		"model": "res://assets/boats/tug_standart.glb",
		"desc": "Her işi orta düzeyde yapar",
	},
	HEAVY: {
		"name": "Ağır", "mass": 2.5, "vmax": 8.0, "accel": 4.5, "turn": 75.0, "hp": 140.0,
		"rope_range": 16.0, "fmax": 14.0, "reel": 3.0, "rope_cd": 3.0, "length": 9.7, "width": 3.2,
		"model": "res://assets/boats/tug_agir.glb",
		"desc": "Yavaş ama güçlü, dayanıklı",
	},
	SUPPORT: {
		"name": "Destek", "mass": 1.3, "vmax": 10.0, "accel": 6.0, "turn": 120.0, "hp": 90.0,
		"rope_range": 26.0, "fmax": 9.0, "reel": 5.0, "rope_cd": 1.5, "length": 7.3, "width": 2.4,
		"model": "res://assets/boats/tug_destek.glb",
		"desc": "Uzun halat, sık atış",
	},
}

const ABILITY_WATER := "su"          ## yangın söndürme monitörü (FiFi) ile su topu
const ABILITY_SHIELD := "kalkan"
const ABILITY_ANCHOR := "capa"
const ABILITY_CUTTER := "kesici"
const ABILITY_FOG := "sis"

const ABILITY_ORDER := [ABILITY_WATER, ABILITY_SHIELD, ABILITY_ANCHOR, ABILITY_CUTTER, ABILITY_FOG]

## §7: süre (s), bekleme (s)
const ABILITIES := {
	ABILITY_WATER: {"name": "Su topu", "duration": 2.5, "cooldown": 9.0, "desc": "Önündeki tekneleri güçlü su jetiyle iter"},
	ABILITY_SHIELD: {"name": "Usturmaça", "duration": 3.0, "cooldown": 15.0, "desc": "Çarpışma hasarı −%70"},
	ABILITY_ANCHOR: {"name": "Çapa", "duration": 2.0, "cooldown": 14.0, "desc": "Yerinden oynamaz"},
	ABILITY_CUTTER: {"name": "Halat kesici", "duration": 1.0, "cooldown": 10.0, "desc": "Halatları keser"},
	ABILITY_FOG: {"name": "Sis", "duration": 3.0, "cooldown": 16.0, "desc": "Halatla hedeflenemez"},
}

static func get_class_data(id: String) -> Dictionary:
	return DATA[id]
