# Derleme ve test

## Web test sürümü
- `game/` klasörü her değiştiğinde GitHub Actions Godot ile web sürümünü üretir ve GitHub Pages'e koyar.
- Bir kez yapılacak: GitHub → depo **Settings → Pages → Build and deployment → Source: GitHub Actions**.
- Adres: https://ermtmn.github.io/tugboat/
- Yalnız test içindir; resmi yayında kapatılır ([ADR-0004](kararlar/0004-web-yalniz-test.md)).

## iOS (Codemagic → TestFlight)
Ayarlar: [`codemagic.yaml`](../codemagic.yaml), iş akışı `ios-test`.

Hazır olanlar (Seksek ile ortak): App Store Connect API anahtarı **Azaleasan ASC**, Apple Distribution sertifikası.

İlk derlemeden önce bir kez:
1. developer.apple.com → Certificates, Identifiers & Profiles → **Identifiers** → **+** → App IDs → App → açıklama "Tugboat Arena", **Explicit** Bundle ID `com.azaleasan.tugboatarena` → Register.
2. appstoreconnect.apple.com → **Apps** → **+** → New App → iOS, ad, dil, Bundle ID `com.azaleasan.tugboatarena`, SKU `tugboatarena` → Create. Ardından **App Information → Apple ID** numarası `codemagic.yaml` içindeki `APP_STORE_APPLE_ID` değerine yazılır.
3. Codemagic → **Add application** → GitHub → `ermtmn/tugboat` → yapılandırma olarak `codemagic.yaml` → **Start new build** → `ios-test`.

Derleme sırasında takım kimliği imza sertifikasından, derleme numarası TestFlight'tan otomatik alınır; depoya sır yazılmaz.

## Android
Yükleme anahtarı (keystore) hazırlandıktan sonra eklenecek.
