// AzMonetize ↔ uygulama hedefindeki iOS kodu (ios_app/AzMonetizeIOS.mm) arasındaki C arayüzü.
#pragma once

#ifdef __cplusplus
extern "C" {
#endif

// iOS tarafı uygular (ana iş parçacığına kendisi geçer)
void azmon_ads_start(void);
void azmon_load_rewarded(const char *unit);
void azmon_show_rewarded(void);
void azmon_load_interstitial(const char *unit);
void azmon_show_interstitial(void);
void azmon_show_privacy_options(void);
void azmon_store_start(void);
void azmon_store_request(const char *product_id);
void azmon_store_buy(const char *product_id);
void azmon_store_restore(void);
void azmon_notify_request(void);
void azmon_notify_schedule(const char *id, const char *title, const char *body, int seconds);
void azmon_notify_cancel(void);

// Eklenti uygular: iOS tarafı olayları buraya bildirir (herhangi bir iş parçacığından)
void azmon_emit(const char *name, const char *a, const char *b);

#ifdef __cplusplus
}
#endif
