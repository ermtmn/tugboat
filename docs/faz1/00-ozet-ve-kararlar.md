# Faz 1 — Teknik Tasarım: Özet ve Karar Listesi

Tugboat Arena V1.0 · 18 Aralık 2026

Faz 1 kapısı (EK B): **"Ağ, fizik ve veri sahipliği onayı."**

## Belgeler

| # | Belge | İçerik |
|---|---|---|
| 01 | [Fizik kural kitabı](01-fizik-kural-kitabi.md) | 4 gemi sınıfı, hareket, akıllı halat, çarpışma/hasar, çevre nesneleri, 14 kabul testi |
| 02 | [Ağ mesajları sözlüğü](02-ag-mesajlari.md) | 3 bağlantı, tüm mesajlar, sıklıklar, bant genişliği, yeniden bağlanma, güvenlik sınırları |
| 03 | [Veri modeli](03-veri-modeli.md) | Tablolar, para defteri, Redis anahtarları, saklama süreleri, silme |
| 04 | [Sesli sohbet](04-sesli-sohbet.md) | LiveKit / Vivox / kendi çözüm karşılaştırması, maliyet, öneri |
| 05 | [Sunucu ve barındırma](05-sunucu-ve-barindirma.md) | API dili, GS süreç modeli, Hetzner, kurulum, aylık maliyet |

## Kararlar (18 Aralık 2026) — Faz 1 kapısı onaylandı

Tümü onaylandı; K3 değiştirildi: ilk etap ücretsiz ([ADR-0012](../kararlar/0012-barindirma-asamali.md)). Kayıtlar: ADR-0010 … ADR-0015.

### Önerilen ve onaylanan maddeler

| # | Soru | Öneri |
|---|---|---|
| K1 | Sesli sohbet servisi | **LiveKit**: betada LiveKit Cloud, büyüyünce kendi sunucumuz. Faz 2'nin ilk işi Godot 4.8 + iOS ses denemesi |
| K2 | API dili | **TypeScript (Node.js)** |
| K3 | Barındırma | **Hetzner Cloud, Almanya**; beta CX33 (~8,5 €/ay), yayında ayrılmış işlemcili sunucular |
| K4 | Para modeli | **Tek oyun parası** (maçla, görevle, reklamla kazanılır) + kozmetiklerin gerçek parayla **doğrudan** satışı. Ayrı "elmas" gibi ikinci para birimi yok, sürpriz kutu/ganimet sandığı yok |
| K5 | Yaş verisi | Doğum tarihi değil, yalnız **yaş grubu** (13 altı / 13 ve üstü) tutulsun |
| K6 | Fizik başlangıç değerleri | 01 belgesindeki gemi değerleri prototipte başlangıç olarak kullanılsın, oynayarak ayarlansın |
| K7 | Gemi sınıfı adları | Şimdilik Hafif / Standart / Ağır / Destek; kalıcı adlar sonra |

K4 gerekçesi: İkinci para birimi ve sürpriz kutular 12+ kitlede mağaza ve ülke kuralları açısından riskli; tek geliştirici için ekonomi dengesini de zorlaştırır.

Onaylanan maddeler `docs/kararlar/` altına ADR olarak yazılır ve Faz 2'ye (çekirdek oyun prototipi) geçilir.

## Faz 2'nin ilk adımları (onaydan sonra)
1. Ses denemesi: `godot-livekit` + Godot 4.8 + iOS (Codemagic). Android, Android derlemesi kurulunca.
2. Web'de açılan çevrimdışı prototip: tek arena, 4 gemi sınıfı, hareket + halat + çarpışma, BOT'lar.
3. Fizik kabul testlerinin (F-T01…F-T14) otomatik test olarak yazılması.
