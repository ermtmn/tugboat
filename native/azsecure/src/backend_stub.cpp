// iOS dışı: Keychain ve App Attest yok. Oyun dosya depolamaya ve App Check'siz isteğe düşer.
#include "backend.h"

namespace azsec {

bool keychain_set(const std::string &, const std::string &) { return false; }
bool keychain_get(const std::string &, std::string &) { return false; }
bool keychain_delete(const std::string &) { return false; }
bool attest_supported() { return false; }
void generate_key(KeyCallback cb) { cb("", "unsupported"); }
void attest_key(const std::string &, const Bytes &, DataCallback cb) { cb({}, "unsupported"); }
void generate_assertion(const std::string &, const Bytes &, DataCallback cb) { cb({}, "unsupported"); }

} // namespace azsec
