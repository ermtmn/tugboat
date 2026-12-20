# ADR-0036: İlerleme ekonomisi, limanlar ve reklam

**Durum:** Kabul edildi (2026-12-20)

Oyuncu hep aynı limanda oynuyordu ve seviye atlamak hiçbir şey açmıyordu. Oyunun sarması ve gelir getirmesi için
ilerleme sistemi, yeni haritalar ve reklam eklendi.

## İlerleme
- **Para:** maç sonunda sıraya göre 10–60, eleme başına +10 (`Economy.coins_for`). Eğitim maçı 50.
- **Kupa ve lig:** sıraya göre +12…−6 kupa (`TROPHY_BY_RANK`). Bronz ligde ve ısınma maçlarında kayıp yok.
  Ligler: Bronz 0 · Gümüş 100 · Altın 300 · Platin 600 · Elmas 1000 · Efsane 1500.
  Rakip zorluğu ve botların geliştirme kademesi ligden gelir (ayardaki zorluk kalktı). İlk 3 maç (ısınma) Kolay kalır (ADR-0035).
- **Ödül yolu (seviye ödülleri):** römorkörler (Hafif 2, Ağır 5, Destek 9), güçlendirmeler (Motor 4, Vinç 8, Halat 11),
  limanlar (3, 6, 10, 12, 15), boyalar (7, 14, 20). Diğer seviyelerde para. Kilitli seçimler seçim ekranında "SEVİYE N" kilidiyle görünür.
- **Tekne geliştirme:** Motor (+%4 hız/hızlanma), Gövde (+%5 dayanıklılık), Vinç (+%5 çekiş); 5 kademe, 150–1200 para. Bütün römorkörlere işler.
- **Gövde boyası:** 8 renk; bazıları parayla, bazıları ödül yolunda. Bordanın lacivert rengini değiştirir (`ModelLib.set_paint`).
- **Günlük görevler:** her gün tarihle seçilen 3 görev (`Quests.generate`). **Giriş ödülü:** 7 günlük seri, gün kaçarsa başa döner.

## Limanlar ve haftalık etkinlik
Hepsi aynı C&C limanında: Liman, Mayınlı Körfez (14 mayın), Girdap Koyu (sık, büyük girdap), Taş Adalar (5 kaya adacığı,
kayalık gibi batırır), Gece Limanı (karanlık, fenerler, tekne ışıkları), Fırtına (rüzgâr ivmesi 2,6 m/s², 16–22 s'de bir döner; yağmur).
Haftalık etkinlik (seviye 4'ten): Su Savaşı, Ağır Siklet, Mayın Gecesi, Fırtına Gecesi; ×1,5 para, kupa değişmez.

## Reklam ve Reklamsız paketi
- **Ödüllü reklam** (oyuncu seçer): maç sonu 2 kat para (günde 5), kupa koruma (3), mağazada bedava 100 para (3), günlük ödül ×2 (1).
- **Ara reklam:** yalnız maç sonundan çıkarken; 6. maçtan sonra, 3 maçta bir, en az 150 s arayla; o ekranda ödüllü izlendiyse gösterilmez.
- **Reklamsız** (`com.azaleasan.tugboatarena.removeads`, non-consumable): ara reklamlar kalkar. Ödüllü tekliflerle çakışmasın diye
  paket sahibine bu teklifler video izlemeden verilir, günlük sınırlar herkes için aynıdır: satın alan oyuncu ekonomiyi bozmaz,
  reklamsız oyuncu da geride kalmaz. "Satın almaları geri yükle" mağazada.
- iOS: AdMob + UMP (AB izni) + ATT (izleme izni). Kod uygulama hedefinde (`native/azsecure/ios_app/AzMonetizeIOS.mm`);
  Codemagic'te `integrate.sh` Google SDK'larını (SPM zip'leri, sabit sürüm ve SHA-256) indirip Xcode projesine bağlar, Info.plist'e
  GADApplicationIdentifier, izleme izni metni ve SKAdNetwork listesini yazar. Eklentideki `AzMonetize` sınıfı C köprüsüyle çağırır.
- AdMob kimlikleri `Ads.REWARDED_ID`, `Ads.INTERSTITIAL_ID` ve codemagic `GAD_APP_ID` içinde (boşsa Google test birimleri). Geliştirici cihazı AdMob → Settings → Test devices ile eklenir.
  Masaüstünde reklam yoktur; ödüllü teklif izlenmiş sayılır (geliştirme).
