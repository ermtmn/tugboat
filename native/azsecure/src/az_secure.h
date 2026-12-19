#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

// GDScript: ClassDB.instantiate("AzSecure"). Sinyaller ana iş parçacığında yayılır.
class AzSecure : public RefCounted {
	GDCLASS(AzSecure, RefCounted)

protected:
	static void _bind_methods();

public:
	bool keychain_set(const String &account, const String &value);
	String keychain_get(const String &account);
	bool keychain_has(const String &account);
	bool keychain_delete(const String &account);

	bool attest_supported();
	void generate_key();
	void attest_key(const String &key_id, const PackedByteArray &client_data_hash);
	void generate_assertion(const String &key_id, const PackedByteArray &client_data_hash);
};

} // namespace godot
