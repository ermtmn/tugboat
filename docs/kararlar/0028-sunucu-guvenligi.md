# ADR-0028: Sıralama güvenliği sıkılaştırıldı

**Durum:** Kabul edildi (2026-12-19)

## Karar
- **Ad doğrulaması sunucuda:** `names/$name` ve `lb/*/n` alanları kural içinde düzenli ifadeyle denetlenir (3–16 karakter, harf/rakam/boşluk/`_-`). Bariz küfür kökleri ve `admin`, `azaleasan` gibi taklit adları `names` kuralında reddedilir. İstemci filtresi (name_filter.gd) kalır, ama artık tek savunma değil.
- **Sıra sorgusu sınırlı:** `rank_of` en çok 200 kayıt indirir; daha aşağıdaysa "200+" gösterilir. Böylece kötü niyetli ya da çok oyunculu durumda indirme kotası patlamaz.
- **Bildir/gizle (App Store 1.2):** Sıralamada başkasının satırında ⚑ düğmesi var. "Bildir", `reports/$hedef/$bildiren` altına tek kayıt yazar ve adı yerelde gizler; "Sadece gizle" yalnızca yerelde gizler. Ayarlarda destek e-postası (support@azaleasan.com) gösterilir.
- **API anahtarı kısıtlaması:** İstekler `X-Ios-Bundle-Identifier: com.azaleasan.tugboatarena` başlığını taşır. Google Cloud Console'da anahtar "iOS uygulamaları" ile bu kimliğe ve yalnızca Identity Toolkit, Token Service ve Realtime Database API'lerine kısıtlanabilir.

## Sonraya kalan
- App Check / App Attest (puan hilesine karşı asıl çözüm) Firebase iOS SDK gerektirir; Godot eklentisi ile ileride.
- Kayıt anahtarının Keychain'de saklanması.
