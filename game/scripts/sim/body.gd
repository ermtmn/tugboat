class_name SimBody
extends RefCounted
## Denizdeki her nesne: gemi, şamandıra, mavna, mayın.
## Şekil: kapsül (ekseni gemi yönünde, yarı uzunluk half_len, yarıçap radius). half_len = 0 ise çember.

enum Kind { SHIP, BUOY, BARGE, MINE }

var id: int = 0
var kind: int = Kind.SHIP
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var heading := 0.0
var mass := 1.0
var radius := 1.0
var half_len := 0.0
var alive := true
var pullable := false

# --- Gemi alanları ---
var class_id := ""
var cls: Dictionary = {}
var display_name := ""
var is_player := false
var is_bot := true
var color := Color.WHITE
var flag := ""                       ## görsel: bayrak ülke kodu
var hp := 100.0
var max_hp := 100.0
var ghost := false
var input_dir := Vector2.ZERO        ## hedef yön × güç (uzunluk 0..1)
var reel := false
var rope_out: SimRope = null
var rope_cd := 0.0
var ability := ""                    ## su topu (her römorkörde ShipClasses.ABILITY_WATER)
var perk := ""                       ## pasif güçlendirme (ShipClasses.PERKS)
var ability_cd := 0.0
var ability_t := 0.0                 ## etkin yeteneğin kalan süresi
var untargetable_t := 0.0            ## halat kesici sonrası
var spawn_protect := 0.0
var reef_hit_cd := 0.0
var struggle := 0.0                  ## halattan kurtulma göstergesi 0..1 (joystick'i sağa-sola sallayınca dolar)
var _last_in := Vector2.ZERO
var stun_t := 0.0                    ## halattan savrulduktan sonra dümen tutmaz (s)
var elim_rank := 0                   ## 0 = hâlâ yarışta; 8 = ilk elenen
var elim_time := 0.0
var last_hitter: SimBody = null
var last_hit_time := -99.0

# --- İstatistik (puan için) ---
var stat_damage := 0.0
var stat_elims := 0
var stat_hazard_assists := 0
var stat_ropes := 0
var stat_water_hits := 0
var steer_t := 0.0               ## dümen tutulan toplam süre
var out_t := 0.0                 ## daralan alanın dışında geçen süre
var idle_t := 0.0                ## aralıksız dümen tutulmayan süre: duran oyuncu hedef olur (ADR-0042)
var steer_combo := 0             ## çırpınma ritmi: art arda zamanında yapılan kırışlar
var _swing := 0.0
var _swing_t := 0.0
var dmg_by := {}                 ## tür → alınan hasar (denge ölçümü)
var paint := "klasik"
var upgrades := {}               ## geliştirme kademeleri (görünüm için)
var water_hit_ids := {}

func is_ship() -> bool:
	return kind == Kind.SHIP

func forward() -> Vector2:
	return Vector2.from_angle(heading)

func seg_a() -> Vector2:
	return pos - forward() * half_len

func seg_b() -> Vector2:
	return pos + forward() * half_len

func ability_active(id_: String) -> bool:
	return ability == id_ and ability_t > 0.0

func anchored() -> bool:
	return false

func inv_mass() -> float:
	if anchored() or mass <= 0.0:
		return 0.0
	if is_ship() and max_hp > 0.0:
		# hasar aldıkça römorkör hafifler: itmesi kolaylaşır (yalnız kayalık batırır)
		return 1.0 / (mass * (0.55 + 0.45 * clampf(hp / max_hp, 0.0, 1.0)))
	return 1.0 / mass

func vmax() -> float:
	return cls.get("vmax", 0.0)

func accel() -> float:
	return cls.get("accel", 0.0)

func targetable() -> bool:
	if not alive or ghost:
		return false
	if kind == Kind.SHIP:
		if spawn_protect > 0.0 or untargetable_t > 0.0:
			return false
		return true
	return pullable

func in_race() -> bool:
	return kind == Kind.SHIP and alive and not ghost
