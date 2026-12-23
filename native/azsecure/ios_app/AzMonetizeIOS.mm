// Tugboat Arena — reklam ve satın alma (iOS uygulama hedefi). ADR-0036.
// Codemagic'te Godot dışa aktarımından sonra integrate.sh bu dosyayı Xcode projesine ekler ve
// GoogleMobileAds + UserMessagingPlatform xcframework'lerini bağlar. Eklentideki AzMonetize sınıfı
// monetize_bridge.h'deki azmon_* işlevlerini çağırır; sonuçlar azmon_emit ile geri döner.
//
// Olaylar (name, a, b):
//   ads_ready (privacy_required|"") · rewarded_loaded (ok|fail, hata) · reward_earned · rewarded_closed (""|fail)
//   interstitial_loaded (ok|fail) · interstitial_closed · product (id, yerel fiyat) · product_failed (id, hata)
//   purchased (id) · restored (id) · purchase_failed (cancelled|id, hata) · restore_done (""|fail)

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <StoreKit/StoreKit.h>
#import <UserNotifications/UserNotifications.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <GoogleMobileAds/GoogleMobileAds.h>
#import <UserMessagingPlatform/UserMessagingPlatform.h>

extern "C" void azmon_emit(const char *name, const char *a, const char *b);

static void emit(NSString *name, NSString *a, NSString *b) {
	azmon_emit(name.UTF8String, (a ?: @"").UTF8String, (b ?: @"").UTF8String);
}

static NSString *ns(const char *s) {
	return s ? [NSString stringWithUTF8String:s] : @"";
}

static void on_main(dispatch_block_t block) {
	if (NSThread.isMainThread) {
		block();
	} else {
		dispatch_async(dispatch_get_main_queue(), block);
	}
}

static UIViewController *top_vc(void) {
	UIWindow *win = nil;
	for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
		if (![sc isKindOfClass:[UIWindowScene class]]) {
			continue;
		}
		for (UIWindow *w in ((UIWindowScene *)sc).windows) {
			if (w.isKeyWindow) {
				win = w;
				break;
			}
		}
		if (win == nil && ((UIWindowScene *)sc).windows.count > 0) {
			win = ((UIWindowScene *)sc).windows.firstObject;
		}
		if (win != nil) {
			break;
		}
	}
	UIViewController *vc = win.rootViewController;
	while (vc.presentedViewController != nil) {
		vc = vc.presentedViewController;
	}
	return vc;
}

// ------------------------------------------------------------------ reklamlar

@interface AzAdDelegate : NSObject <GADFullScreenContentDelegate>
@property(nonatomic, copy) NSString *kind;
@end

static GADRewardedAd *g_rewarded = nil;
static GADInterstitialAd *g_inter = nil;
static id g_showing = nil;           // gösterilen reklam kapanana kadar tutulur
static AzAdDelegate *g_rdel = nil;
static AzAdDelegate *g_idel = nil;
static BOOL g_started = NO;

@implementation AzAdDelegate
- (void)adDidDismissFullScreenContent:(id<GADFullScreenPresentingAd>)ad {
	g_showing = nil;
	emit([self.kind stringByAppendingString:@"_closed"], @"", @"");
}
- (void)ad:(id<GADFullScreenPresentingAd>)ad didFailToPresentFullScreenContentWithError:(NSError *)error {
	g_showing = nil;
	emit([self.kind stringByAppendingString:@"_closed"], @"fail", error.localizedDescription);
}
@end

static void start_gma(void) {
	if (g_started) {
		return;
	}
	if (!UMPConsentInformation.sharedInstance.canRequestAds) {
		return;   // izin yok (ör. AB'de form açılamadı): reklam istenmez
	}
	g_started = YES;
	g_rdel = [AzAdDelegate new];
	g_rdel.kind = @"rewarded";
	g_idel = [AzAdDelegate new];
	g_idel.kind = @"interstitial";
	[GADMobileAds.sharedInstance startWithCompletionHandler:^(GADInitializationStatus *_Nonnull status) {
		BOOL req = UMPConsentInformation.sharedInstance.privacyOptionsRequirementStatus == UMPPrivacyOptionsRequirementStatusRequired;
		emit(@"ads_ready", req ? @"privacy_required" : @"", @"");
	}];
}

// iOS izleme izni (ATT): yalnız henüz sorulmadıysa sorar; cevap ne olursa olsun reklamlar başlar
static void att_then_start(void) {
	if (@available(iOS 14, *)) {
		if (ATTrackingManager.trackingAuthorizationStatus == ATTrackingManagerAuthorizationStatusNotDetermined) {
			[ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus s) {
				on_main(^{
					start_gma();
				});
			}];
			return;
		}
	}
	start_gma();
}

extern "C" void azmon_ads_start(void) {
	// Uygulama tam açılmadan sorulan ATT sessizce reddedilir: kısa bir gecikmeyle başla
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		UMPRequestParameters *params = [[UMPRequestParameters alloc] init];
		[UMPConsentInformation.sharedInstance
				requestConsentInfoUpdateWithParameters:params
									 completionHandler:^(NSError *_Nullable err) {
										 on_main(^{
											 if (err != nil) {
												 att_then_start();   // önceki oturumun izni geçerliyse yine de başlar
												 return;
											 }
											 [UMPConsentForm loadAndPresentIfRequiredFromViewController:top_vc()
																					  completionHandler:^(NSError *_Nullable ferr) {
																						  on_main(^{
																							  att_then_start();
																						  });
																					  }];
										 });
									 }];
	});
}

extern "C" void azmon_load_rewarded(const char *unit) {
	NSString *u = ns(unit);
	on_main(^{
		[GADRewardedAd loadWithAdUnitID:u
								request:[GADRequest request]
					  completionHandler:^(GADRewardedAd *_Nullable ad, NSError *_Nullable error) {
						  if (error != nil || ad == nil) {
							  emit(@"rewarded_loaded", @"fail", error.localizedDescription);
							  return;
						  }
						  g_rewarded = ad;
						  g_rewarded.fullScreenContentDelegate = g_rdel;
						  emit(@"rewarded_loaded", @"ok", @"");
					  }];
	});
}

extern "C" void azmon_show_rewarded(void) {
	on_main(^{
		if (g_rewarded == nil) {
			emit(@"rewarded_closed", @"fail", @"not_loaded");
			return;
		}
		GADRewardedAd *ad = g_rewarded;
		g_rewarded = nil;
		g_showing = ad;
		[ad presentFromRootViewController:top_vc()
				 userDidEarnRewardHandler:^{
					 emit(@"reward_earned", @"", @"");
				 }];
	});
}

extern "C" void azmon_load_interstitial(const char *unit) {
	NSString *u = ns(unit);
	on_main(^{
		[GADInterstitialAd loadWithAdUnitID:u
									request:[GADRequest request]
						  completionHandler:^(GADInterstitialAd *_Nullable ad, NSError *_Nullable error) {
							  if (error != nil || ad == nil) {
								  emit(@"interstitial_loaded", @"fail", error.localizedDescription);
								  return;
							  }
							  g_inter = ad;
							  g_inter.fullScreenContentDelegate = g_idel;
							  emit(@"interstitial_loaded", @"ok", @"");
						  }];
	});
}

extern "C" void azmon_show_interstitial(void) {
	on_main(^{
		if (g_inter == nil) {
			emit(@"interstitial_closed", @"fail", @"not_loaded");
			return;
		}
		GADInterstitialAd *ad = g_inter;
		g_inter = nil;
		g_showing = ad;
		[ad presentFromRootViewController:top_vc()];
	});
}

extern "C" void azmon_show_privacy_options(void) {
	on_main(^{
		[UMPConsentForm presentPrivacyOptionsFormFromViewController:top_vc()
												  completionHandler:^(NSError *_Nullable error) {
												  }];
	});
}

// ------------------------------------------------------------------ mağaza (StoreKit)

@interface AzStore : NSObject <SKProductsRequestDelegate, SKPaymentTransactionObserver>
@property(nonatomic, strong) NSMutableDictionary<NSString *, SKProduct *> *products;
@property(nonatomic, strong) NSMutableArray<SKProductsRequest *> *requests;
@end

static AzStore *g_store = nil;

@implementation AzStore
- (instancetype)init {
	if ((self = [super init])) {
		_products = [NSMutableDictionary dictionary];
		_requests = [NSMutableArray array];
	}
	return self;
}
- (void)productsRequest:(SKProductsRequest *)request didReceiveResponse:(SKProductsResponse *)response {
	for (SKProduct *p in response.products) {
		self.products[p.productIdentifier] = p;
		NSNumberFormatter *f = [[NSNumberFormatter alloc] init];
		f.numberStyle = NSNumberFormatterCurrencyStyle;
		f.locale = p.priceLocale;
		emit(@"product", p.productIdentifier, [f stringFromNumber:p.price]);
	}
	for (NSString *bad in response.invalidProductIdentifiers) {
		emit(@"product_failed", bad, @"invalid");
	}
	[self.requests removeObject:request];
}
- (void)request:(SKRequest *)request didFailWithError:(NSError *)error {
	emit(@"product_failed", @"", error.localizedDescription);
	if ([request isKindOfClass:[SKProductsRequest class]]) {
		[self.requests removeObject:(SKProductsRequest *)request];
	}
}
- (void)paymentQueue:(SKPaymentQueue *)queue updatedTransactions:(NSArray<SKPaymentTransaction *> *)transactions {
	for (SKPaymentTransaction *t in transactions) {
		switch (t.transactionState) {
			case SKPaymentTransactionStatePurchased:
				emit(@"purchased", t.payment.productIdentifier, @"");
				[queue finishTransaction:t];
				break;
			case SKPaymentTransactionStateRestored:
				emit(@"restored", t.payment.productIdentifier, @"");
				[queue finishTransaction:t];
				break;
			case SKPaymentTransactionStateFailed:
				emit(@"purchase_failed", (t.error.code == SKErrorPaymentCancelled) ? @"cancelled" : t.payment.productIdentifier,
						t.error.localizedDescription);
				[queue finishTransaction:t];
				break;
			default:
				break;
		}
	}
}
- (void)paymentQueueRestoreCompletedTransactionsFinished:(SKPaymentQueue *)queue {
	emit(@"restore_done", @"", @"");
}
- (void)paymentQueue:(SKPaymentQueue *)queue restoreCompletedTransactionsFailedWithError:(NSError *)error {
	emit(@"restore_done", @"fail", error.localizedDescription);
}
@end

extern "C" void azmon_store_start(void) {
	on_main(^{
		if (g_store == nil) {
			g_store = [AzStore new];
			[[SKPaymentQueue defaultQueue] addTransactionObserver:g_store];
		}
	});
}

extern "C" void azmon_store_request(const char *product_id) {
	NSString *pid = ns(product_id);
	on_main(^{
		if (g_store == nil) {
			azmon_store_start();
		}
		SKProductsRequest *r = [[SKProductsRequest alloc] initWithProductIdentifiers:[NSSet setWithObject:pid]];
		r.delegate = g_store;
		[g_store.requests addObject:r];
		[r start];
	});
}

extern "C" void azmon_store_buy(const char *product_id) {
	NSString *pid = ns(product_id);
	on_main(^{
		SKProduct *p = g_store.products[pid];
		if (p == nil || ![SKPaymentQueue canMakePayments]) {
			emit(@"purchase_failed", pid, @"unavailable");
			return;
		}
		[[SKPaymentQueue defaultQueue] addPayment:[SKPayment paymentWithProduct:p]];
	});
}

extern "C" void azmon_store_restore(void) {
	on_main(^{
		if (g_store == nil) {
			azmon_store_start();
		}
		[[SKPaymentQueue defaultQueue] restoreCompletedTransactions];
	});
}

// ------------------------------------------------------------------ yerel bildirimler (ADR-0040)

static NSArray<NSString *> *notify_ids(void) {
	return @[ @"daily", @"comeback" ];
}

extern "C" void azmon_notify_request(void) {
	[UNUserNotificationCenter.currentNotificationCenter
			requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound)
						  completionHandler:^(BOOL granted, NSError *_Nullable error) {
						  }];
}

// İzin verilmediyse iOS isteği sessizce yok sayar.
extern "C" void azmon_notify_schedule(const char *id_, const char *title, const char *body, int seconds) {
	if (seconds < 60) {
		return;
	}
	UNMutableNotificationContent *c = [[UNMutableNotificationContent alloc] init];
	c.title = ns(title);
	c.body = ns(body);
	c.sound = UNNotificationSound.defaultSound;
	UNTimeIntervalNotificationTrigger *t = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:seconds repeats:NO];
	UNNotificationRequest *r = [UNNotificationRequest requestWithIdentifier:ns(id_) content:c trigger:t];
	[UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:r withCompletionHandler:nil];
}

extern "C" void azmon_notify_cancel(void) {
	UNUserNotificationCenter *u = UNUserNotificationCenter.currentNotificationCenter;
	[u removePendingNotificationRequestsWithIdentifiers:notify_ids()];
	[u removeDeliveredNotificationsWithIdentifiers:notify_ids()];
}
