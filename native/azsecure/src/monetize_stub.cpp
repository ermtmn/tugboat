// iOS dışı (masaüstü sınama derlemesi): reklam ve mağaza yok, olay üretilmez.
#include "monetize_bridge.h"

extern "C" {
void azmon_ads_start(void) {}
void azmon_load_rewarded(const char *) {}
void azmon_show_rewarded(void) {}
void azmon_load_interstitial(const char *) {}
void azmon_show_interstitial(void) {}
void azmon_show_privacy_options(void) {}
void azmon_store_start(void) {}
void azmon_store_request(const char *) {}
void azmon_store_buy(const char *) {}
void azmon_store_restore(void) {}
void azmon_notify_request(void) {}
void azmon_notify_schedule(const char *, const char *, const char *, int) {}
void azmon_notify_cancel(void) {}
}
