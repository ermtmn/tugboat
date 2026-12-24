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
# ilerleme ekonomisi (ADR-0036)
var coins := 0
var trophies := 0
var best_trophies := 0
var upgrades := {"motor": 0, "zirh": 0, "vinc": 0}
var paint := "klasik"
var owned_paints: Array = ["klasik"]
var map := Maps.DEFAULT
var road_claimed := 1            ## ödülü verilmiş en yüksek seviye
var quest_date := ""
var quest_list: Array = []
var daily_last := ""
var daily_streak := 0            ## art arda alınan gün sayısı (0..7, 7'den sonra başa döner)
var offer_date := ""
var offer_counts := {}
var remove_ads := false
var good_streak := 0             ## üst üste ilk 2'de biten maç
var bad_streak := 0              ## üst üste ilk 4 dışında biten maç
var notify := true                ## yerel bildirimler açık mı (ayar)
var notify_asked := false
# aylık sezon ve haftalık lig ödülü (ADR-0040)
var season_id := ""
var season_pts := 0
var season_step := 0             ## ödülü verilmiş basamak
var week_id := -1
var week_matches := 0
var week_reward := 0             ## alınmayı bekleyen ödül
var event_mode := false          ## lobide haftalık etkinlik seçili
var since_interstitial := 0
var last_interstitial := 0.0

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
		coins = cf.get_value("e", "coins", 0)
		trophies = cf.get_value("e", "trophies", 0)
		best_trophies = cf.get_value("e", "best_trophies", trophies)
		upgrades = cf.get_value("e", "upgrades", upgrades)
		paint = cf.get_value("e", "paint", paint)
		owned_paints = cf.get_value("e", "owned_paints", owned_paints)
		map = cf.get_value("e", "map", map)
		road_claimed = cf.get_value("e", "road_claimed", level().level)
		quest_date = cf.get_value("e", "quest_date", "")
		quest_list = cf.get_value("e", "quest_list", [])
		daily_last = cf.get_value("e", "daily_last", "")
		daily_streak = cf.get_value("e", "daily_streak", 0)
		offer_date = cf.get_value("e", "offer_date", "")
		offer_counts = cf.get_value("e", "offer_counts", {})
		remove_ads = cf.get_value("e", "remove_ads", false)
		since_interstitial = cf.get_value("e", "since_interstitial", 0)
		last_interstitial = cf.get_value("e", "last_interstitial", 0.0)
		event_mode = cf.get_value("e", "event_mode", false)
		for k in EXTRA_KEYS:
			set(k, cf.get_value("e", k, get(k)))
	else:
		quality = _default_quality()
	if not ShipClasses.DATA.has(cls):
		cls = ShipClasses.STANDARD
	if not ShipClasses.PERKS.has(perk):
		perk = ShipClasses.PERK_ARMOR
	if not Maps.DATA.has(map):
		map = Maps.DEFAULT
	var dargs := OS.get_cmdline_user_args()
	if "--store" in dargs or "--rich" in dargs:
		_dev_rich()
		if "--season_paint" in dargs:
			owned_paints.append("s_aralik")
			paint = "s_aralik"
	if "--lvl" in dargs:   # geliştirme: belirli seviyede profil (kaydedilmez)
		var want := int(dargs[dargs.find("--lvl") + 1])
		xp = 0
		for L in range(1, want):
			xp += need(L)
		matches = 10
		road_claimed = want
	_fix_locks()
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
	coins = 0
	trophies = 0
	best_trophies = 0
	upgrades = {"motor": 0, "zirh": 0, "vinc": 0}
	paint = "klasik"
	owned_paints = ["klasik"]
	map = Maps.DEFAULT
	road_claimed = 1
	quest_date = ""
	quest_list = []
	daily_last = ""
	daily_streak = 0
	offer_date = ""
	offer_counts = {}
	since_interstitial = 0
	season_id = ""
	season_pts = 0
	season_step = 0
	week_id = -1
	week_matches = 0
	week_reward = 0
	# remove_ads bir satın almadır: silinmez (Apple "geri yükle" ile de döner)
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
	for k in ["coins", "trophies", "best_trophies", "upgrades", "paint", "owned_paints", "map", "road_claimed",
			"quest_date", "quest_list", "daily_last", "daily_streak", "offer_date", "offer_counts", "remove_ads",
			"since_interstitial", "last_interstitial", "event_mode"] + EXTRA_KEYS:
		cf.set_value("e", k, get(k))
	cf.save(SAVE)
	changed.emit()

## Gemilerdeki bayrak: ayarlardan ya da cihaz bölgesinden
func flag() -> String:
	return country if country != "" else Loc.device_country()

func config(event := false) -> Dictionary:
	# ilk maç eğitim; sonraki 3 maç ısınma: botlar Kolay (ADR-0035). Sonra zorluk ligden gelir (ADR-0036).
	var lg := Economy.league(trophies)
	var d: int = 0 if matches <= WARMUP_MATCHES else int(lg.bot_diff)
	var c := {"class": cls, "perk": perk, "difficulty": d, "tutorial": matches == 0,
		"map": Maps.DEFAULT if matches == 0 else map, "upgrades": upgrades.duplicate(), "paint": paint,
		"ease": ease_now(),
		"bot_skill": 0.0 if matches <= WARMUP_MATCHES else minf(Economy.bot_curve(trophies, 0) + 0.15 * good_streak, 2.0),
		"bot_upgrades": 0.0 if matches <= WARMUP_MATCHES else Economy.bot_curve(trophies, 1)}
	if event and matches > 0:
		var ev := Maps.current_event()
		c["event"] = ev.id
		c["map"] = ev.map
		c["mods"] = ev.mods
	return c

const WARMUP_MATCHES := 3

# ------------------------------------------------------------------ seviye

## Seviye n'den n+1'e geçmek için gereken XP
## İlk seviyeler hızlı: yeni oyuncu ilk 10 maçta 3–4 yeni şey açsın (ADR-0041)
const EARLY_NEED := [40, 70, 110, 160, 220]

static func need(level: int) -> int:
	if level <= EARLY_NEED.size():
		return EARLY_NEED[level - 1]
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

## Maç sonucu: XP, para, kupa, görev ilerlemesi ve seviye ödülleri.
## r: {score, rank, n, elims, water, ropes, damage, event, tutorial}
func add_match(r: Dictionary) -> Dictionary:
	var before := level()
	var gain := xp_for(int(r.score))
	xp += gain
	var warm := matches <= WARMUP_MATCHES
	matches += 1
	var mult := Maps.EVENT_COIN_MULT if r.get("event", false) else 1.0
	var earned := 50 if r.get("tutorial", false) else Economy.coins_for(int(r.rank), int(r.elims), int(r.get("n", 8)), mult)
	coins += earned
	var td := 0
	if not r.get("event", false) and not r.get("tutorial", false):
		td = Economy.trophy_delta(int(r.rank), trophies, int(r.get("n", 8)))
		if warm:
			td = maxi(td, 0)
	var league_before := Economy.league_index(trophies)
	trophies += td
	best_trophies = maxi(best_trophies, trophies)
	# görevler
	ensure_quests()
	var done := []
	var add := {"matches": 1, "wins": 1 if int(r.rank) == 1 else 0, "top3": 1 if int(r.rank) <= 3 else 0,
		"elims": int(r.elims), "water": int(r.get("water", 0)), "ropes": int(r.get("ropes", 0)), "damage": int(r.get("damage", 0))}
	for q in quest_list:
		var d := Quests.def(q.id)
		if q.claimed or int(q.prog) >= int(d.goal):
			continue
		q.prog = mini(int(q.prog) + int(add.get(d.stat, 0)), int(d.goal))
		if int(q.prog) >= int(d.goal):
			done.append(q.id)
	since_interstitial += 1
	if not r.get("tutorial", false):
		good_streak = mini(good_streak + 1, 4) if int(r.rank) <= 2 else 0
	bad_streak = 0 if int(r.rank) <= 4 else mini(bad_streak + 1, 4)
	# seviye ödülleri (para ödülleri hemen eklenir; diğerleri seviyeyle açılır)
	var after := level()
	var rewards := []
	while road_claimed < after.level:
		road_claimed += 1
		var rw := Economy.reward_at(road_claimed)
		if rw.type == "coins":
			coins += int(rw.amount)
		elif rw.type == "paint" and not owned_paints.has(rw.id):
			owned_paints.append(rw.id)
		rewards.append({"level": road_claimed, "reward": rw})
	# sezon ve hafta
	var season_new := []
	if not r.get("tutorial", false):
		ensure_season()
		ensure_week()
		week_matches += 1
		season_pts += Season.points(int(r.rank), int(r.elims))
		while season_step < Season.step_of(season_pts):
			season_step += 1
			if season_step == Season.STEPS:
				var sp: Array = Season.paint_of(season_id)
				if not owned_paints.has(sp[0]):
					owned_paints.append(sp[0])
				season_new.append({"step": season_step, "paint": sp[1]})
			else:
				coins += int(Season.COINS[season_step - 1])
				season_new.append({"step": season_step, "coins": int(Season.COINS[season_step - 1])})
	save()
	return {"season": season_new, "gain": gain, "before": before, "after": after, "coins": earned, "trophies": td,
		"trophies_total": trophies, "league_up": Economy.league_index(trophies) > league_before,
		"league_down": Economy.league_index(trophies) < league_before, "quests_done": done, "rewards": rewards}

# ------------------------------------------------------------------ açılanlar

## Yeni oyuncuya destek (0..1): ısınmada tam, 250 kupaya kadar (Gümüş'ün ortası) yavaşça biter.
## Üst üste kötü biten maçlarda biraz geri gelir (ADR-0041).
func ease_now() -> float:
	if "--noease" in OS.get_cmdline_user_args():   # geliştirme: sanal oyuncuyla desteksiz ölçüm
		return 0.0
	var e := 1.0 if matches <= WARMUP_MATCHES else clampf(1.0 - float(trophies) / 250.0, 0.0, 1.0) * 0.5
	return clampf(e + 0.2 * maxi(bad_streak - 1, 0) - 0.25 * good_streak, 0.0, 1.0)   # üst üste ilk 2'ye giren destek almaz (ADR-0042)

const EXTRA_KEYS := ["good_streak", "bad_streak", "notify", "notify_asked", "season_id", "season_pts", "season_step", "week_id", "week_matches", "week_reward"]

## Yeni ay → sezon sıfırlanır (kazanılan boyalar kalır). Geri alınan saat sezonu değiştirmez.
func ensure_season() -> void:
	var cur := Season.current()
	if cur == season_id or (season_id != "" and cur < season_id and not Quests.clock_trusted):
		return
	season_id = cur
	season_pts = 0
	season_step = 0

## Yeni hafta → geçen hafta yeterince oynandıysa lig ödülü birikir
func ensure_week() -> void:
	var w := Maps.week_index()
	if w == week_id or (w < week_id and not Quests.clock_trusted):
		return
	if week_id >= 0 and week_id < w and week_matches >= Season.WEEK_MATCHES:
		week_reward += int(Season.WEEK_COINS[Economy.league_index(trophies)])
	week_id = w
	week_matches = 0
	save()

func claim_week() -> int:
	var n := week_reward
	week_reward = 0
	coins += n
	save()
	return n

## Yarıştayken maçtan çıkmanın kupa bedeli (≤ 0): sonuncu sayılır; etkinlik ve ısınmada bedel yok
func forfeit_loss(event: bool) -> int:
	if event or matches <= WARMUP_MATCHES:
		return 0
	return mini(Economy.trophy_delta(8, trophies), 0)

func forfeit(event: bool) -> void:
	trophies += forfeit_loss(event)
	save()

func unlocked(type: String, id: String) -> bool:
	if type == "paint":
		return owned_paints.has(id)
	return level().level >= Economy.unlock_level(type, id)

## Seviyesi yetmeyen seçimleri ilk açık olana çevirir
func _fix_locks() -> void:
	if not unlocked("class", cls):
		cls = ShipClasses.STANDARD
	if not unlocked("perk", perk):
		perk = ShipClasses.PERK_ARMOR
	if not unlocked("map", map):
		map = Maps.DEFAULT
	if not owned_paints.has(paint):
		paint = "klasik"

## Mağaza görüntüleri / geliştirme: zengin, ilerlemiş bir profil (kaydedilmez)
func _dev_rich() -> void:
	xp = 3200
	matches = 40
	coins = 1840
	trophies = 420
	best_trophies = 460
	road_claimed = level().level
	upgrades = {"motor": 2, "zirh": 1, "vinc": 1}
	owned_paints = ["klasik", "kirmizi", "turuncu"]
	season_id = Season.current()
	season_pts = 310
	season_step = 5
	week_id = Maps.week_index()
	week_matches = 3

func spend(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	save()
	return true

func buy_upgrade(u: String) -> bool:
	var lv := int(upgrades.get(u, 0))
	var cost := Economy.upgrade_cost(lv)
	if cost < 0 or not spend(cost):
		return false
	upgrades[u] = lv + 1
	save()
	return true

func buy_paint(id: String) -> bool:
	if owned_paints.has(id):
		return true
	var p := Economy.paint(id)
	if int(p[3]) <= 0 or not spend(int(p[3])):
		return false
	owned_paints.append(id)
	paint = id
	save()
	return true

# ------------------------------------------------------------------ görevler ve giriş ödülü

func ensure_quests() -> void:
	var t := Quests.today()
	if Quests.is_new_day(quest_date):
		quest_date = t
		quest_list = Quests.generate(t)

## Görev ödülünü alır; para miktarını döndürür (0 = alınamaz)
func claim_quest(i: int) -> int:
	ensure_quests()
	if i < 0 or i >= quest_list.size():
		return 0
	var q: Dictionary = quest_list[i]
	var d := Quests.def(q.id)
	if q.claimed or int(q.prog) < int(d.goal):
		return 0
	q.claimed = true
	coins += int(d.coins)
	save()
	return int(d.coins)

func quests_ready() -> int:
	ensure_quests()
	var n := 0
	for q in quest_list:
		if not q.claimed and int(q.prog) >= int(Quests.def(q.id).goal):
			n += 1
	return n

## {"can": bool, "day": 0..6 (bugün alınacak gün), "amount": int}
func daily_status() -> Dictionary:
	var t := Quests.today()
	var gap := Quests.days_between(daily_last, t)
	var streak := daily_streak if gap <= 1 else 0
	var day := streak % Quests.DAILY.size()
	if gap == 0:
		day = (daily_streak - 1) % Quests.DAILY.size()
	var can := Quests.is_new_day(daily_last)
	if can and gap < 0:
		streak = 0
		day = 0
	return {"can": can, "day": day, "amount": Quests.DAILY[day], "streak": streak}

func claim_daily(double := false) -> int:
	var st := daily_status()
	if not st.can:
		return 0
	var amt: int = int(st.amount) * (2 if double else 1)
	daily_streak = int(st.streak) + 1
	daily_last = Quests.today()
	coins += amt
	save()
	return amt

## Ödüllü teklifler: günlük kalan hak
func offer_left(kind: String) -> int:
	if Quests.is_new_day(offer_date):
		offer_date = Quests.today()
		offer_counts = {}
	return maxi(int(Economy.OFFER_LIMITS.get(kind, 0)) - int(offer_counts.get(kind, 0)), 0)

func use_offer(kind: String) -> void:
	offer_left(kind)
	offer_counts[kind] = int(offer_counts.get(kind, 0)) + 1
	save()
