// iOS: Keychain (Security.framework) ve App Attest (DeviceCheck.framework).
// @import ile derlenince bağlayıcıya çerçeveler kendiliğinden eklenir (statik kitaplık autolink).
@import Foundation;
@import Security;
@import DeviceCheck;

#include "backend.h"

namespace azsec {

static NSString *const kService = @"com.azaleasan.tugboatarena.secure";

static NSString *ns(const std::string &s) {
	return [[NSString alloc] initWithBytes:s.data() length:s.size() encoding:NSUTF8StringEncoding] ?: @"";
}

static NSData *nsdata(const Bytes &b) {
	return [NSData dataWithBytes:b.data() length:b.size()];
}

static Bytes bytes(NSData *d) {
	if (d == nil) {
		return Bytes();
	}
	const uint8_t *p = (const uint8_t *)d.bytes;
	return Bytes(p, p + d.length);
}

static std::string err_str(NSError *e) {
	if (e == nil) {
		return "unknown";
	}
	NSString *s = [NSString stringWithFormat:@"%@#%ld %@", e.domain, (long)e.code, e.localizedDescription];
	return std::string(s.UTF8String ?: "error");
}

static NSMutableDictionary *base_query(const std::string &account) {
	return [@{
		(__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
		(__bridge id)kSecAttrService : kService,
		(__bridge id)kSecAttrAccount : ns(account),
	} mutableCopy];
}

bool keychain_set(const std::string &account, const std::string &value) {
	NSMutableDictionary *q = base_query(account);
	SecItemDelete((__bridge CFDictionaryRef)q);
	NSData *data = [ns(value) dataUsingEncoding:NSUTF8StringEncoding];
	q[(__bridge id)kSecValueData] = data;
	q[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
	return SecItemAdd((__bridge CFDictionaryRef)q, NULL) == errSecSuccess;
}

bool keychain_get(const std::string &account, std::string &out) {
	NSMutableDictionary *q = base_query(account);
	q[(__bridge id)kSecReturnData] = @YES;
	q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
	CFTypeRef result = NULL;
	OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &result);
	if (st != errSecSuccess || result == NULL) {
		return false;
	}
	NSData *data = (__bridge_transfer NSData *)result;
	out.assign((const char *)data.bytes, data.length);
	return true;
}

bool keychain_delete(const std::string &account) {
	OSStatus st = SecItemDelete((__bridge CFDictionaryRef)base_query(account));
	return st == errSecSuccess || st == errSecItemNotFound;
}

bool attest_supported() {
	if (@available(iOS 14.0, *)) {
		return DCAppAttestService.sharedService.isSupported;
	}
	return false;
}

void generate_key(KeyCallback cb) {
	if (@available(iOS 14.0, *)) {
		KeyCallback c = cb;
		[DCAppAttestService.sharedService generateKeyWithCompletionHandler:^(NSString *key_id, NSError *error) {
			if (key_id != nil) {
				c(std::string(key_id.UTF8String), "");
			} else {
				c("", err_str(error));
			}
		}];
		return;
	}
	cb("", "unsupported");
}

void attest_key(const std::string &key_id, const Bytes &client_data_hash, DataCallback cb) {
	if (@available(iOS 14.0, *)) {
		DataCallback c = cb;
		[DCAppAttestService.sharedService attestKey:ns(key_id)
									 clientDataHash:nsdata(client_data_hash)
								  completionHandler:^(NSData *att, NSError *error) {
									  c(bytes(att), att != nil ? "" : err_str(error));
								  }];
		return;
	}
	cb(Bytes(), "unsupported");
}

void generate_assertion(const std::string &key_id, const Bytes &client_data_hash, DataCallback cb) {
	if (@available(iOS 14.0, *)) {
		DataCallback c = cb;
		[DCAppAttestService.sharedService generateAssertion:ns(key_id)
											 clientDataHash:nsdata(client_data_hash)
										  completionHandler:^(NSData *asr, NSError *error) {
											  c(bytes(asr), asr != nil ? "" : err_str(error));
										  }];
		return;
	}
	cb(Bytes(), "unsupported");
}

} // namespace azsec
