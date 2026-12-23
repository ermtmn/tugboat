#include "az_monetize.h"
#include "monetize_bridge.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/object.hpp>

#include <atomic>

using namespace godot;

// Tek örnek: olaylar bu nesnenin "event" sinyaliyle ana döngüde yayılır.
static std::atomic<uint64_t> g_instance_id{ 0 };

extern "C" void azmon_emit(const char *name, const char *a, const char *b) {
	uint64_t id = g_instance_id.load();
	if (id == 0) {
		return;
	}
	Object *o = ObjectDB::get_instance(id);
	if (o != nullptr) {
		o->call_deferred("emit_signal", "event", String::utf8(name ? name : ""), String::utf8(a ? a : ""), String::utf8(b ? b : ""));
	}
}

AzMonetize::AzMonetize() {
	g_instance_id.store(get_instance_id());
}

AzMonetize::~AzMonetize() {
	uint64_t me = get_instance_id();
	g_instance_id.compare_exchange_strong(me, 0);
}

void AzMonetize::_bind_methods() {
	ClassDB::bind_method(D_METHOD("ads_start"), &AzMonetize::ads_start);
	ClassDB::bind_method(D_METHOD("load_rewarded", "unit"), &AzMonetize::load_rewarded);
	ClassDB::bind_method(D_METHOD("show_rewarded"), &AzMonetize::show_rewarded);
	ClassDB::bind_method(D_METHOD("load_interstitial", "unit"), &AzMonetize::load_interstitial);
	ClassDB::bind_method(D_METHOD("show_interstitial"), &AzMonetize::show_interstitial);
	ClassDB::bind_method(D_METHOD("show_privacy_options"), &AzMonetize::show_privacy_options);
	ClassDB::bind_method(D_METHOD("store_start"), &AzMonetize::store_start);
	ClassDB::bind_method(D_METHOD("store_request", "product_id"), &AzMonetize::store_request);
	ClassDB::bind_method(D_METHOD("store_buy", "product_id"), &AzMonetize::store_buy);
	ClassDB::bind_method(D_METHOD("store_restore"), &AzMonetize::store_restore);
	ClassDB::bind_method(D_METHOD("notify_request"), &AzMonetize::notify_request);
	ClassDB::bind_method(D_METHOD("notify_schedule", "id", "title", "body", "seconds"), &AzMonetize::notify_schedule);
	ClassDB::bind_method(D_METHOD("notify_cancel"), &AzMonetize::notify_cancel);
	ADD_SIGNAL(MethodInfo("event", PropertyInfo(Variant::STRING, "name"), PropertyInfo(Variant::STRING, "a"), PropertyInfo(Variant::STRING, "b")));
}

void AzMonetize::ads_start() {
	g_instance_id.store(get_instance_id());
	azmon_ads_start();
}

void AzMonetize::load_rewarded(const String &unit) {
	azmon_load_rewarded(unit.utf8().get_data());
}

void AzMonetize::show_rewarded() {
	azmon_show_rewarded();
}

void AzMonetize::load_interstitial(const String &unit) {
	azmon_load_interstitial(unit.utf8().get_data());
}

void AzMonetize::show_interstitial() {
	azmon_show_interstitial();
}

void AzMonetize::show_privacy_options() {
	azmon_show_privacy_options();
}

void AzMonetize::store_start() {
	g_instance_id.store(get_instance_id());
	azmon_store_start();
}

void AzMonetize::store_request(const String &product_id) {
	azmon_store_request(product_id.utf8().get_data());
}

void AzMonetize::store_buy(const String &product_id) {
	azmon_store_buy(product_id.utf8().get_data());
}

void AzMonetize::store_restore() {
	azmon_store_restore();
}

void AzMonetize::notify_request() {
	azmon_notify_request();
}

void AzMonetize::notify_schedule(const String &id, const String &title, const String &body, int seconds) {
	CharString i = id.utf8();
	CharString t = title.utf8();
	CharString b = body.utf8();
	azmon_notify_schedule(i.get_data(), t.get_data(), b.get_data(), seconds);
}

void AzMonetize::notify_cancel() {
	azmon_notify_cancel();
}
