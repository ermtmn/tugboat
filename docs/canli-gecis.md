# Canlıya geçiş öncesi yapılacaklar (Tugboat Arena)

Yayına göndermeden ("Add for Review") önce sırayla bitirilir. App Store Connect menü adları İngilizcedir.

## Reklam (AdMob)
- [x] AdMob'da iOS uygulaması ve reklam birimleri (ödüllü, ara reklam) — kimlikler oyunda (ADR-0036)
- [x] AdMob → Privacy & messaging: AB için GDPR izin mesajı
- [x] azaleasan.com/app-ads.txt (pub-7404929487301539)
- [ ] AdMob → Settings → Test devices: geliştirici telefonu eklendi (kendi reklamına tıklama!)
- [ ] Uygulama App Store'da yayınlanınca AdMob → Apps → Tugboat Arena → App settings → "Add app store details" ile mağaza kaydını bağla

## Reklamsız satın alma (hatırlatma: 23 Aralık Çarşamba akşamı)
- [ ] App Store Connect → Business → **Paid Apps Agreement**: banka ve vergi bilgileri, durum "Active"
- [ ] Apps → Tugboat Arena → Monetization → **In-App Purchases** → (+) → Type: **Non-Consumable**
  - Reference Name: `Remove Ads` · Product ID: `com.azaleasan.tugboatarena.removeads` (tam olarak böyle)
  - Availability: tüm ülkeler · Price Schedule: fiyat seç (öneri: 2,99 $ kademesi)
  - App Store Localization: EN "No Ads" / "Removes ads between matches; rewarded bonuses without videos."
    TR "Reklamsız" / "Maç arası reklamları kaldırır; ödüllü bonuslar video izlemeden."
  - Review Information: mağaza ekranının görüntüsü (Mağaza penceresi) + not: "Shop button → BUY"
- [ ] Sürüm sayfasında (iOS App → 1.0) "In-App Purchases and Subscriptions" bölümüne ürünü ekle (ilk satın alma ürünü sürümle birlikte incelenir)
- [ ] TestFlight'ta Sandbox hesabıyla dene: satın al, uygulamayı sil-kur, "Satın almaları geri yükle"

## App Store sayfası
- [x] App Privacy: AdMob verileri eklendi (aşağıdaki liste) ve "Used for Tracking"
- [ ] Age Rating: reklam sorusu güncel
- [x] Ekran görüntüleri 23 Aralık sürümüyle çekildi (7 adet, EN ve TR) — App Store Connect'e yüklenecek
- [ ] Açıklama metni: ilerleme, limanlar, etkinlik, reklamsız paketi
- [ ] Gizlilik ve koşullar sayfaları güncel (20 Aralık 2026'da güncellendi)

## App Privacy için AdMob verileri (Google'ın resmî listesi: developers.google.com/admob/ios/privacy/data-disclosure)
| Apple veri türü | Amaç | Kimliğe bağlı | İzleme |
|---|---|---|---|
| Identifiers → Device ID (IDFA) | Third-Party Advertising, Analytics | No | Yes |
| Usage Data → Advertising Data | Third-Party Advertising, Analytics | No | Yes |
| Usage Data → Product Interaction | Third-Party Advertising, Analytics | No | No |
| Location → Coarse Location (IP'den) | Third-Party Advertising, Analytics | No | No |
| Diagnostics → Crash Data, Performance Data | Analytics | No | No |
Sıralama için daha önce girilenler (kullanıcı kimliği, oyun içeriği vb.) aynen kalır.

## Son kontrol
- [ ] Birkaç gün telefonda test (reklam, ödüller, görevler, haritalar)
- [ ] Add for Review
