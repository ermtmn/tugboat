# Faz 1 — Sunucu ve Barındırma

> **İPTAL (18 Aralık 2026, [ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)):** Oyun tek kişilik oldu; bu belge ileride online eklenirse başlangıç noktası olarak saklanıyor. Geçerli tasarım: [06-tek-kisilik-ve-online-siralama](06-tek-kisilik-ve-online-siralama.md).

Tugboat Arena V1.0 · Sürüm 0.1 (taslak) · 18 Aralık 2026
İlgili: [02-mimari](../faz0/02-mimari.md) §8 açık noktaları, R-A07-01, R-A13-03

## 1. API servisinin dili

| | TypeScript (Node.js) | Go |
|---|---|---|
| Tek geliştirici + Claude ile yazma hızı | Yüksek | Orta |
| Apple mağaza doğrulama | Apple'ın resmi App Store Server kütüphanesi var | Topluluk kütüphaneleri |
| LiveKit ses anahtarı | Resmi sunucu SDK'sı var | Resmi sunucu SDK'sı var |
| Performans | Bu yük için yeterli (oyun fiziği GS'de) | Daha yüksek |
| Tek dosya dağıtımı | Hayır (Docker ile çözülür) | Evet |

**Öneri: TypeScript (Node.js).** API'nin işi hesap, sosyal ve ekonomi; ağır hesap yok. Mağaza ve ses SDK'larının resmi desteği ve yazım hızı belirleyici.

Bileşenler: HTTP çatısı (Fastify), PostgreSQL erişimi için şema/göç aracı, Redis istemcisi, sosyal WebSocket. Ayrıntı Faz 2'de ADR ile kesinleşir.

## 2. Oyun sunucusu süreç modeli

| | Maç başına bir Godot süreci | Bir süreçte çok maç |
|---|---|---|
| Hata yalıtımı | Bir maç çökerse diğerleri etkilenmez | Biri çökerse hepsi düşer |
| Bellek | Süreç başına ~100–150 MB (ölçülecek) | Daha az |
| Karmaşıklık | Düşük | Yüksek |

**Öneri: maç başına bir süreç.** API içindeki küçük bir "maç yöneticisi" boş süreç havuzu tutar, maç gelince birini atar, maç bitince kapatır. Bir sunucuda kaç maç döneceği Faz 3 yük testinde ölçülür (R-A07-01).

## 3. Barındırma sağlayıcısı

> **Karar ([ADR-0012](../kararlar/0012-barindirma-asamali.md)):** Faz 2'de sunucu yok. Faz 3'te önce Oracle Cloud ücretsiz katmanı (2 OCPU / 12 GB ARM) denenir, olmazsa Hetzner CX33. Aşağıdaki Hetzner planı yayın içindir.

Ölçüt: Türkiye'ye yakın Avrupa veri merkezi, düşük maliyet, sabit fiyat, bol trafik.

**Öneri: Hetzner Cloud, Almanya (Nürnberg veya Falkenstein).** İstanbul'dan gecikme tipik olarak 40–60 ms (Faz 3'te ölçülecek).

Hetzner 15 Haziran 2026'da fiyatlarını artırdı; özellikle ayrılmış işlemcili (CCX) ve CPX serilerinde artış büyük oldu. Güncel AB fiyatları (KDV hariç, aylık):

| Plan | İşlemci | Bellek | Fiyat | Kullanım |
|---|---|---|---|---|
| CX33 (paylaşımlı, düşük maliyet) | 4 vCPU | 8 GB | 8,49 € | Geliştirme ve beta: her şey tek makinede |
| CX43 (paylaşımlı, düşük maliyet) | 8 vCPU | 16 GB | 15,99 € | Beta büyürse |
| CCX13 (ayrılmış) | 2 vCPU | 8 GB | 42,99 € | API + PostgreSQL + Redis (yayın) |
| CCX23 (ayrılmış) | 4 vCPU | 16 GB | 85,99 € | Oyun sunucuları (yayın) |

Bu planlarda ayda 20 TB trafik dahil, fazlası TB başına 1 €. Düşük maliyetli CX planları zaman zaman tükeniyor; yerine benzer CAX (ARM) planı alınabilir, ama Godot sunucu derlemesinin ARM'da çalıştığı test edilmeli.

Neden yayında ayrılmış işlemci: Paylaşımlı işlemcide komşu müşteriler yoğunlaşınca oyun sunucusunun tick'i gecikir, oyuncu takılma yaşar. API için paylaşımlı da yeterli olabilir; yük testinden sonra karar verilir.

## 4. Kurulum

```mermaid
flowchart LR
  subgraph VPS["Hetzner sunucusu (Docker Compose)"]
    CAD[Caddy<br/>TLS sertifikası, wss/https]
    API[API<br/>TypeScript]
    MM[Maç yöneticisi]
    GS1[GS süreci 1]
    GS2[GS süreci n]
    PG[(PostgreSQL)]
    RD[(Redis)]
  end
  CAD --> API
  CAD --> GS1 & GS2
  API --> PG & RD
  MM --> GS1 & GS2
  PG -. günlük yedek .-> BK[(Sunucu dışı yedek depo)]
```

- Alan adı: `api.azaleasan.com` ve `play.azaleasan.com` (Cloudflare DNS, mevcut azaleasan.com altında). Oyun trafiği Cloudflare vekilinden **geçmez** (gecikme eklememek için); yalnız DNS.
- Dağıtım: GitHub Actions → sunucuya Docker imajı. Ortamlar: `dev` (her birleşmede), `prod` (elle onayla).
- Sırlar: sunucuda ortam dosyası ve GitHub Actions gizli değişkenleri; depoya girmez (R-A01-04).

## 5. Aylık maliyet tahmini

| Kalem | Geliştirme / beta | Yayın (başlangıç) |
|---|---|---|
| Sunucu | CX33: 8,49 € | CCX13 + CCX23: 128,98 € |
| IPv4 adresi | ~0,50 € | ~1 € |
| Yedek depo | birkaç € | birkaç € |
| Sesli sohbet (LiveKit Cloud) | 0–50 $ | ~50–155 $ (bkz. [04](04-sesli-sohbet.md)) |
| Codemagic (iOS derleme) | Ücretsiz dakika kotası içinde (kota değişmiş olabilir, kontrol edilecek) | Aynı |
| Apple Developer | Yıllık üyelik (mevcut) | Aynı |
| **Toplam (yaklaşık)** | **~10–60 €** | **~180–280 €** |

Fiyatlar 18 Aralık 2026'da kontrol edildi; sağlayıcılar değiştirebilir.
