extends Node
## Uygulama içi satın alma (autoload "Store", ADR-0036): tek ürün "Reklamsız" (non-consumable).
## iOS'ta AzMonetize (StoreKit) üzerinden. Apple'da Paid Apps Agreement tamamlanıp ürün
## App Store Connect'te oluşturulana kadar ürün yüklenmez: düğme "Şu an kullanılamıyor" der.

signal changed

const REMOVE_ADS := "com.azaleasan.tugboatarena.removeads"

var native: Object = null
var price := ""                ## yerel fiyat (ör. "₺99,99"); boşsa ürün yüklenemedi
var loading := false
var _waiting := false

func _ready() -> void:
	if ClassDB.class_exists("AzMonetize"):
		native = Ads.native if Ads.native != null else ClassDB.instantiate("AzMonetize")
		native.connect("event", _on_event)
		native.call("store_start")
		refresh()

func refresh() -> void:
	if native != null and price == "":
		loading = true
		native.call("store_request", REMOVE_ADS)

func available() -> bool:
	return native != null and price != ""

func buy() -> void:
	if not available() or _waiting:
		Ads.notice(tr("Mağaza şu an kullanılamıyor"))
		refresh()
		return
	_waiting = true
	native.call("store_buy", REMOVE_ADS)

func restore() -> void:
	if native == null:
		Ads.notice(tr("Mağaza şu an kullanılamıyor"))
		return
	native.call("store_restore")

func _on_event(name: String, a: String, b: String) -> void:
	match name:
		"product":
			loading = false
			if a == REMOVE_ADS:
				price = b
				changed.emit()
		"product_failed":
			loading = false
			changed.emit()
		"purchased", "restored":
			_waiting = false
			if a == REMOVE_ADS:
				_grant(name == "purchased")
		"purchase_failed":
			_waiting = false
			if a != "cancelled":
				Ads.notice(tr("Satın alma tamamlanamadı"))
		"restore_done":
			if not Profile.remove_ads:
				Ads.notice(tr("Geri yüklenecek satın alma bulunamadı"))

func _grant(fresh: bool) -> void:
	var had := Profile.remove_ads
	Profile.remove_ads = true
	Profile.save()
	changed.emit()
	if not had:
		Ads.notice(tr("Teşekkürler! Reklamlar kaldırıldı") if fresh else tr("Reklamsız paket geri yüklendi"))
