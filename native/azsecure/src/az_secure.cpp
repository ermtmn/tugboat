#include "az_secure.h"
#include "backend.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/object.hpp>

using namespace godot;

static std::string to_std(const String &s) {
	CharString u = s.utf8();
	return std::string(u.get_data(), u.length());
}

static String from_std(const std::string &s) {
	return String::utf8(s.data(), (int64_t)s.size());
}

static PackedByteArray to_pba(const azsec::Bytes &b) {
	PackedByteArray out;
	out.resize((int64_t)b.size());
	if (!b.empty()) {
		memcpy(out.ptrw(), b.data(), b.size());
	}
	return out;
}

static azsec::Bytes from_pba(const PackedByteArray &p) {
	const uint8_t *d = p.ptr();
	return azsec::Bytes(d, d + p.size());
}

// Geri çağrı başka iş parçacığından gelebilir: nesne hâlâ yaşıyorsa sinyali ana döngüye ertele.
static void emit_later(uint64_t id, const StringName &sig, const Variant &a, const Variant &b) {
	Object *o = ObjectDB::get_instance(id);
	if (o != nullptr) {
		o->call_deferred("emit_signal", sig, a, b);
	}
}

void AzSecure::_bind_methods() {
	ClassDB::bind_method(D_METHOD("keychain_set", "account", "value"), &AzSecure::keychain_set);
	ClassDB::bind_method(D_METHOD("keychain_get", "account"), &AzSecure::keychain_get);
	ClassDB::bind_method(D_METHOD("keychain_has", "account"), &AzSecure::keychain_has);
	ClassDB::bind_method(D_METHOD("keychain_delete", "account"), &AzSecure::keychain_delete);
	ClassDB::bind_method(D_METHOD("attest_supported"), &AzSecure::attest_supported);
	ClassDB::bind_method(D_METHOD("generate_key"), &AzSecure::generate_key);
	ClassDB::bind_method(D_METHOD("attest_key", "key_id", "client_data_hash"), &AzSecure::attest_key);
	ClassDB::bind_method(D_METHOD("generate_assertion", "key_id", "client_data_hash"), &AzSecure::generate_assertion);

	ADD_SIGNAL(MethodInfo("key_generated", PropertyInfo(Variant::STRING, "key_id"), PropertyInfo(Variant::STRING, "error")));
	ADD_SIGNAL(MethodInfo("attested", PropertyInfo(Variant::PACKED_BYTE_ARRAY, "data"), PropertyInfo(Variant::STRING, "error")));
	ADD_SIGNAL(MethodInfo("asserted", PropertyInfo(Variant::PACKED_BYTE_ARRAY, "data"), PropertyInfo(Variant::STRING, "error")));
}

bool AzSecure::keychain_set(const String &account, const String &value) {
	return azsec::keychain_set(to_std(account), to_std(value));
}

String AzSecure::keychain_get(const String &account) {
	std::string v;
	return azsec::keychain_get(to_std(account), v) ? from_std(v) : String();
}

bool AzSecure::keychain_has(const String &account) {
	std::string v;
	return azsec::keychain_get(to_std(account), v);
}

bool AzSecure::keychain_delete(const String &account) {
	return azsec::keychain_delete(to_std(account));
}

bool AzSecure::attest_supported() {
	return azsec::attest_supported();
}

void AzSecure::generate_key() {
	uint64_t id = get_instance_id();
	azsec::generate_key([id](const std::string &key_id, const std::string &err) {
		emit_later(id, "key_generated", from_std(key_id), from_std(err));
	});
}

void AzSecure::attest_key(const String &key_id, const PackedByteArray &client_data_hash) {
	uint64_t id = get_instance_id();
	azsec::attest_key(to_std(key_id), from_pba(client_data_hash), [id](const azsec::Bytes &d, const std::string &err) {
		emit_later(id, "attested", to_pba(d), from_std(err));
	});
}

void AzSecure::generate_assertion(const String &key_id, const PackedByteArray &client_data_hash) {
	uint64_t id = get_instance_id();
	azsec::generate_assertion(to_std(key_id), from_pba(client_data_hash), [id](const azsec::Bytes &d, const std::string &err) {
		emit_later(id, "asserted", to_pba(d), from_std(err));
	});
}
