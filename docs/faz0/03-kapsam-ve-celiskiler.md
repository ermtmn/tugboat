# Faz 0 — Kapsam ve Çelişki Listesi

Tugboat Arena V1.0 · Sürüm 0.2 (onaylandı) · 14 Aralık 2026

Faz 0 kapısı: **"Kapsam ve çelişki listesi onayı."** Kararlar Bölüm B'de ve `docs/kararlar/` altındadır.

## A. Çelişkiler ve teknik engeller

| # | Konu | Sorun | Öneri |
|---|---|---|---|
| Ç1 | **iOS derlemesi, Mac yok** | Godot'un iOS dışa aktarımı Xcode ister; Xcode yalnız macOS'ta çalışır. | Bulut macOS ile otomatik derleme (GitHub Actions macOS koşucusu veya Codemagic). Faz 1'de deneme derlemesi yapılır. |
| Ç2 | **Web + C#** | Godot 4'te C# projeleri web'e dışa aktarılamıyor. | Tüm proje GDScript ile yazılır. |
| Ç3 | **Web + UDP** | Tarayıcı UDP kullanamaz; mobil-web karışık maç için ortak taşıma gerekir. | WebSocket. 8 oyuncu / 30 Hz için yeterli; ileride WebRTC veri kanalı değerlendirilir. |
| Ç4 | **Deterministik fizik** | Godot fiziği cihazlar arasında aynı sonucu vermez; "girdiden tekrar oynatma" kayar. | Sunucu otoriter; tekrar kaydı sunucu durumundan üretilir. |
| Ç5 | **Web'de satın alma** | App Store / Google Play ödemesi tarayıcıda yok. | V1'de web sürümünde satın alma yok; kozmetikler oyun parasıyla alınabilir, web hesabı mobil hesapla bağlanabilir. |
| Ç6 | **Çocuk güvenliği + reklam** | Çocuk hesabına kişiselleştirilmiş reklam gösterilemez; Google Play "Families" ve Apple çocuk kategorisi kuralları ağır. | Oyun "Herkes" değil **genel kitle (12+ hedef)** olarak yayınlanır; yaş kapısı ile 13 yaş altına reklam kişiselleştirme kapalı, sohbet kapalı. |
| Ç7 | **Sesli sohbet + çocuk güvenliği** | Sesli sohbet moderasyonu pahalı ve zor; çocuk hesabı varsayılanlarıyla çatışır. | V1'den çıkar → V1.1. V1'de hazır mesaj + ping + filtreli yazılı sohbet. |
| Ç8 | **Dereceli + BOT yasağı + tek sunucu** | Yayın başında oyuncu sayısı az olunca dereceli kuyruk uzun beklenir. | Dereceli mod, günlük aktif oyuncu belirli eşiği geçince açılır (sunucu ayarı). |
| Ç9 | **Apple ile giriş** | iOS'ta Google ile giriş sunulursa Apple'ın gizlilik odaklı giriş seçeneği de gerekir. | Misafir + Apple + Google girişi birlikte (zaten kapsamda). |
| Ç10 | **Klip dışa aktarma** | Web ve iOS'ta video dışa aktarma platforma göre farklı ve zor. | V1'de maç içi tekrar izleme; video dışa aktarma V1.1. |

## B. Kararlar (14 Aralık 2026) — Faz 0 kapısı onaylandı

| Konu | Karar | ADR |
|---|---|---|
| Ç1 iOS derleme | Codemagic | [0001](../kararlar/0001-ios-derleme-codemagic.md) |
| Ç2 Dil | GDScript | [0002](../kararlar/0002-dil-gdscript.md) |
| Ç3 Ağ | WebSocket, sunucu otoriter | [0003](../kararlar/0003-ag-websocket.md) |
| Ç5 Web | Web yalnız test; yayında kapanır; web'de satın alma yok | [0004](../kararlar/0004-web-yalniz-test.md) |
| Kapsam | Sınırlama yok; tüm V1 kapsamı ilk sürümde | [0005](../kararlar/0005-tam-kapsam.md) |
| Kimlik | com.azaleasan.tugboatarena | [0006](../kararlar/0006-uygulama-kimligi.md) |
| Ç6 Yaş | 12+ genel kitle | [0007](../kararlar/0007-hedef-yas-12.md) |
| Ç7 Sesli sohbet | V1'de var | [0008](../kararlar/0008-sesli-sohbet-v1.md) |
| İlk mod/arena | Prototip için geçici; kalıcı seçim Faz 4 öncesi | [0009](../kararlar/0009-ilk-mod-arena.md) |

Ç4 (deterministik fizik), Ç8 (dereceli kuyruk eşiği), Ç9 (Apple ile giriş) ve Ç10 (klip dışa aktarma) önerileri teknik tasarıma girdi olarak alınır; Ç10'da klip dışa aktarma da V1 kapsamındadır ve Faz 1'de platform bazında çözüm aranır.

## C. Faz 1'e geçiş

1. Fizik kural kitabı (gemi sınıfları, halat durum makinesi, çarpışma).
2. Ağ olay sözlüğü (istemci ↔ sunucu mesajları).
3. Veri modeli (hesap, envanter, para defteri, maç kaydı).
4. Sesli sohbet servis seçimi.
5. Codemagic deneme derlemesi (boş proje, iOS + Android).
