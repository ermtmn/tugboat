// Platforma özgü güvenli depo (Keychain) ve App Attest arayüzü.
// iOS: backend_ios.mm · diğerleri: backend_stub.cpp (desteklenmez)
#pragma once
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace azsec {

using Bytes = std::vector<uint8_t>;
using KeyCallback = std::function<void(const std::string &key_id, const std::string &error)>;
using DataCallback = std::function<void(const Bytes &data, const std::string &error)>;

bool keychain_set(const std::string &account, const std::string &value);
bool keychain_get(const std::string &account, std::string &out);
bool keychain_delete(const std::string &account);

bool attest_supported();
// Geri çağrılar herhangi bir iş parçacığında gelebilir.
void generate_key(KeyCallback cb);
void attest_key(const std::string &key_id, const Bytes &client_data_hash, DataCallback cb);
void generate_assertion(const std::string &key_id, const Bytes &client_data_hash, DataCallback cb);

} // namespace azsec
