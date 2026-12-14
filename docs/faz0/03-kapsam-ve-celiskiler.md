# Faz 0 — Kapsam ve Çelişki Listesi

Tugboat Arena V1.0 · Sürüm 0.1 (taslak) · 14 Aralık 2026

Faz 0 kapısı: **"Kapsam ve çelişki listesi onayı."** Aşağıdaki maddeler için senin kararın gerekiyor. Her maddede bir öneri var; onaylarsan karar kaydına (ADR) dönüşür.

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

## B. Kapsam büyüklüğü (tek kişilik geliştirme)

Onaylı V1 kapsamı küçük bir stüdyo işine denk. Tek geliştirici + Claude ile **yayına ulaşmak** için iki aşamalı yol öneriyorum:

**V1.0 (ilk yayın) — çekirdek**
- 4 gemi sınıfı, halat, çarpışma, 5 yetenek, güçlendirmeler
- **2 oyun modu**, **3 arena**
- Online 2–8 oyuncu, BOT'lar, yeniden bağlanma
- Misafir / Apple / Google hesap, arkadaş, özel oda (davet kodu), etkileşimli lobi
- Hazır mesaj + ping + filtreli yazılı sohbet
- XP, oyun parası, görevler, kozmetikler, ödüllü reklam, satın alma (mobil)
- Çocuk güvenliği, raporlama, hesap silme
- 2 dil (Türkçe, İngilizce) — sistem 12 dile hazır
- Çevrimdışı antrenman (BOT'larla)

**V1.x güncellemeleri (yayından sonra, sırayla)**
- Kalan 2 mod ve 3 arena, haftalık etkinlikler
- Dereceli lig (oyuncu sayısı yetince)
- Klanlar, turnuvalar, seyirci
- Sesli sohbet, klip dışa aktarma
- Kalan 10 dil

Bu bölme hiçbir özelliği iptal etmez; yalnızca sıralar. Matristeki **G** işaretli maddeler V1.x adayıdır.

## C. Senin kararını bekleyen sorular

1. Bölüm B'deki **V1.0 / V1.x** ayrımını onaylıyor musun?
2. Ç6: Hedef yaş **12+ genel kitle** olsun mu?
3. Ç7: Sesli sohbet V1.1'e kalsın mı?
4. Ç5: Web'de satın alma olmasın mı?
5. İlk mod ve ilk arena hangisi olsun? (Prototip bununla yapılacak.)
6. Uygulama kimliği **com.azaleasan.tugboatarena** olsun mu?

## D. Faz 1'e geçiş

Bu liste onaylanınca:
1. Kararlar `docs/kararlar/` altına ADR olarak yazılır.
2. Faz 1 (teknik tasarım): fizik kural kitabı, ağ olay sözlüğü, veri modeli.
3. Faz 2'nin ilk adımı: web'de açılan çevrimdışı prototip (tek gemi + halat + BOT).
