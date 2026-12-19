# ADR-0029: App Attest ile Firebase App Check ve Keychain

**Durum:** Kabul edildi (2026-12-19)

## Bağlam
Sıralama Firebase REST ile çalışıyor. Kurallar (ADR-0028) sahte veri biçimini engelliyor, ama biri API anahtarını ve anonim girişi kullanıp elle "geçerli görünen" yüksek puan yazabilir. Yenileme jetonu da düz dosyada duruyordu.

## Karar
- **AzSecure** adında küçük bir GDExtension (native/azsecure, C++ + Obj-C++). Firebase iOS SDK'sı yok; yalnız Apple'ın `DCAppAttestService` ve `SecItem` (Keychain) çağrıları.
  Codemagic'te `build_ios.sh` ile godot-cpp (sabit commit) üzerinden derlenir. Depoda game/addons/azsecure yoktur, derleme sırasında oluşturulur.
  Masaüstünde ve testlerde eklenti yoktur; `SecureStore.available()` false döner, oyun eskisi gibi çalışır.
- **App Check (REST):** `AppCheck` (scripts/online/app_check.gd) şu sırayla çalışır:
  1. `generateAppAttestChallenge`
  2. İlk kez: anahtar üretilir, Apple'a onaylatılır (`attestKey`), `exchangeAppAttestAttestation` yapılır. Dönen artifact Keychain'e yazılır.
  3. Sonraki seferler: `generateAssertion` (SHA256(artifact+challenge)) ile `exchangeAppAttestAssertion`.
  Jeton (~1 saat) her veritabanı ve oturum isteğine `X-Firebase-AppCheck` başlığı olarak eklenir.
- **Keychain:** Firebase yenileme jetonu `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` ile Keychain'de tutulur. Eski dosyadaki jeton ilk açılışta taşınır.
  Keychain uygulama silinse de kalır, bu yüzden yeniden kurulumda aynı hesap (uid) geri gelir.
- Yetki: `com.apple.developer.devicecheck.appattest-environment = production` (export_presets.cfg). App ID'de "App Attest" yeteneği açık olmalı.
- `FirebaseConfig.IOS_APP_ID` boşsa App Check kapalıdır.

## Devreye alma
1. Apple Developer → Identifiers → com.azaleasan.tugboatarena → App Attest açılır.
2. Firebase'e iOS uygulaması eklenir. App ID `IOS_APP_ID`'ye yazılır.
3. App Check'te App Attest sağlayıcısı (Team ID ile) kaydedilir.
4. Google Cloud API anahtarı kısıtına "Firebase App Check API" eklenir.
5. Yeni sürüm TestFlight'ta denenir. App Check ekranında "doğrulanmış istek" görülünce Realtime Database için **Enforce** açılır.
   Eski sürümler bundan sonra sıralamaya yazamaz.

## Sınırlar
App Attest yalnız cihazın ve uygulamanın gerçek olduğunu kanıtlar. Değiştirilmemiş uygulamanın içinden hileli puan (bellek düzenleme vb.) hâlâ mümkündür; kurallar puan üst sınırını ve hızını sınırlar.
