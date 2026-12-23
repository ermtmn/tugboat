extends Node
## Yerel bildirimler (autoload "Notify", ADR-0040): sunucu yok, telefonun kendisi zamanlar.
## İzin, ilk günlük ödül alındıktan sonra bir kez istenir. En çok iki bildirim kurulur:
## ödülün hazır olduğu gün 18:00 ve hiç girilmezse iki gün sonra. Oyuna girince yeniden hesaplanır.

const HOUR := 18
var native: Object = null

func _ready() -> void:
	native = Ads.native
	if native != null and not native.has_method("notify_schedule"):
		native = null
	schedule.call_deferred()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		schedule()

## Ödül alınınca: ilk seferinde izin ister, sonra zamanlar
func after_claim() -> void:
	if native != null and Profile.notify and not Profile.notify_asked:
		Profile.notify_asked = true
		Profile.save()
		native.call("notify_request")
	schedule()

func schedule() -> void:
	if native == null:
		return
	native.call("notify_cancel")
	if not Profile.notify or not Profile.notify_asked:
		return
	var now := Time.get_datetime_dict_from_system()
	var st := Profile.daily_status()
	var first := 0 if st.can and int(now.hour) < HOUR - 1 else 1
	native.call("notify_schedule", "daily", tr("Ödülün hazır!"), tr("Günlük ödülün seni bekliyor, seriyi bozma."), Quests.seconds_until(HOUR, first, now))
	native.call("notify_schedule", "comeback", tr("Liman seni özledi"), tr("Yeni görevler ve ödüller hazır. Bir maça ne dersin?"), Quests.seconds_until(HOUR, first + 2, now))
