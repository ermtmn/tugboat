#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

// Reklam (AdMob + UMP + ATT) ve uygulama içi satın alma (StoreKit) köprüsü.
// GDScript: ClassDB.instantiate("AzMonetize"); bütün sonuçlar tek "event"(name, a, b) sinyaliyle gelir.
// Asıl iOS kodu uygulama hedefinde derlenir (ios_app/AzMonetizeIOS.mm): Google SDK'ları orada bağlanır.
class AzMonetize : public RefCounted {
	GDCLASS(AzMonetize, RefCounted)

protected:
	static void _bind_methods();

public:
	AzMonetize();
	~AzMonetize();

	void ads_start();
	void load_rewarded(const String &unit);
	void show_rewarded();
	void load_interstitial(const String &unit);
	void show_interstitial();
	void show_privacy_options();

	void store_start();
	void store_request(const String &product_id);
	void store_buy(const String &product_id);
	void store_restore();

	void notify_request();
	void notify_schedule(const String &id, const String &title, const String &body, int seconds);
	void notify_cancel();
};

} // namespace godot
