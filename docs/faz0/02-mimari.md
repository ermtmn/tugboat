# Faz 0 — Mimari Tasarım

> **İPTAL (18 Aralık 2026, [ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)):** Oyun tek kişilik oldu; bu belge ileride online eklenirse başlangıç noktası olarak saklanıyor. Geçerli tasarım: [../faz1/06-tek-kisilik-ve-online-siralama](../faz1/06-tek-kisilik-ve-online-siralama.md).

Tugboat Arena V1.0 · Sürüm 0.2 (kararlar işlendi) · 14 Aralık 2026

Bu belge kod içermez. Bileşenleri, güven sınırlarını, veri sahipliğini ve arıza kurtarmayı tanımlar. Faz 1'de onaylanınca "teknik tasarım" kapısı açılır.

## 1. Bileşenler

```mermaid
flowchart LR
  subgraph Istemci["İstemci (CL) — Godot 4, GDScript"]
    W[Web — yalnız test]
    A[Android]
    I[iOS]
  end

  subgraph Sunucu["Tek Avrupa sunucusu"]
    GW[Ağ geçidi / TLS]
    GS["Oyun sunucusu (GS)<br/>Godot 4 headless, otoriter fizik"]
    API["API servisi<br/>hesap, sosyal, ekonomi, eşleştirme"]
    RD[(Redis<br/>oturum, kuyruk, varlık)]
    DB[(PostgreSQL<br/>kalıcı veri, para defteri)]
    ADM[Yönetici paneli]
  end

  subgraph Dis["Dış servisler (EXT)"]
    STORE[App Store / Google Play<br/>giriş + satın alma]
    ADS[Reklam ağı]
    VOICE[Sesli sohbet servisi]
  end

  W & A & I -- "WebSocket (oyun)" --> GW --> GS
  W & A & I -- "HTTPS (REST)" --> GW --> API
  GS <--> RD
  API <--> RD
  API <--> DB
  GS -- "maç sonucu (iç ağ)" --> API
  ADM --> API
  API -- makbuz doğrulama --> STORE
  A & I --> ADS
  W & A & I -.-> VOICE
```

| Kod | Bileşen | Sorumluluk |
|---|---|---|
| CL | İstemci | Girdi, görüntü, ses, kendi gemisinin tahmini, arayüz, çevrimdışı antrenman |
| GS | Oyun sunucusu | Maç simülasyonu (fizik, halat, hasar, skor), BOT'lar, yeniden bağlanma, maç sonucunu üretme |
| API | API servisi | Hesap, arkadaş/klan, eşleştirme kuyruğu, ekonomi defteri, görevler, moderasyon |
| RD | Redis | Kısa ömürlü veri: oturumlar, eşleştirme kuyruğu, çevrimiçi durumu, oran sınırlama |
| DB | PostgreSQL | Kalıcı veri: hesaplar, envanter, para defteri, maç geçmişi, raporlar |
| ADM | Yönetici paneli | KPI, moderasyon, etkinlik yapılandırması |

## 2. Teknoloji kararları (öneri — ADR olarak onaylanacak)

| Konu | Öneri | Gerekçe |
|---|---|---|
| İstemci dili | **GDScript** ([ADR-0002](../kararlar/0002-dil-gdscript.md)) | Godot 4'te C# projeleri hâlâ web'e dışa aktarılamıyor; web testi ve web sürümü şart |
| Oyun sunucusu | **Godot 4 headless** (aynı proje) | Fizik ve kural kodu istemciyle ortak; iki ayrı fizik motoru tutarsızlığı yok |
| Ağ taşıma | **WebSocket** (Godot `WebSocketMultiplayerPeer`, [ADR-0003](../kararlar/0003-ag-websocket.md)) | Tarayıcı UDP açamaz; tek taşıma ile web + mobil aynı maçta. 8 oyuncu ve 30 Hz için yeterli |
| Tick hızı | Sunucu 30 Hz, istemciye 15–20 Hz durum anlık görüntüsü | Mobil veri ve tek sunucu kapasitesi için dengeli |
| API servisi | Hafif bir HTTP servisi (dil Faz 1'de: Node.js/TypeScript veya Go) | EK E'de açık karar; tek geliştirici için bakım kolaylığı belirleyici |
| iOS derleme | **Codemagic** ([ADR-0001](../kararlar/0001-ios-derleme-codemagic.md)) | Godot iOS dışa aktarımı Xcode ister; geliştirici Windows kullanıyor |
| Barındırma | Avrupa'da tek VPS (örn. Frankfurt / İstanbul'a yakın) + Docker Compose | Tek sunucu varsayımı; ileride GS ayrı makineye taşınabilir |

## 3. Ağ modeli

1. **Sunucu otoriter.** Tüm gemi konumları, halat durumları, hasar ve skor GS'de hesaplanır.
2. **İstemci tahmini:** Yalnız oyuncunun kendi gemisi girdiden hemen hareket eder. Sunucu durumu gelince fark küçükse yumuşatılır, büyükse düzeltilir (uzlaştırma).
3. **Diğer gemiler:** ~100 ms geriden ara değerleme (interpolation) ile gösterilir.
4. **Halat atışı:** İstemci niyeti gönderir ("halat at"); hedef seçimini GS yapar (R-A03-01/02). İstemci yalnız atış animasyonunu önceden başlatabilir.
5. **Girdi paketleri** sıra numaralıdır; sunucu son işlenen numarayı geri bildirir.
6. **Fizik tutarlılığı:** Godot fiziği platformlar arası bit düzeyinde deterministik değildir. Bu yüzden "herkes aynı simülasyonu çalıştırır" modeli değil, "sunucu çalıştırır, istemci gösterir" modeli seçildi. Tekrar kaydı da girdiden değil, **sunucu durum anlık görüntülerinden** üretilir.

## 4. Güven sınırları

```mermaid
flowchart TB
  subgraph G0["Güvenilmez"]
    C[İstemci + ağ]
  end
  subgraph G1["Sınır: ağ geçidi"]
    T[TLS, oran sınırlama, oturum belirteci doğrulama]
  end
  subgraph G2["Güvenilir iç ağ"]
    GS2[GS] --- API2[API] --- DB2[(DB)]
  end
  subgraph G3["Dış güven"]
    S[Mağaza makbuzları]
  end
  C --> T --> GS2
  T --> API2
  API2 --> S
```

- İstemciden gelen her şey **niyet**tir (girdi, istek); **sonuç** değildir.
- Maç sonucu, XP ve para yalnız GS → API iç kanalından gelir (R-A07-05).
- Satın alma yalnız API'nin mağazadan doğruladığı makbuzla tamamlanır (R-A10-04).
- Yönetici paneli ayrı kimlik doğrulama ve rol yetkisiyle çalışır (R-A11-05).
- Sohbet metni API'de filtrelenir; çocuk hesabı kısıtları sunucuda uygulanır, istemcide değil (R-A11-01).

## 5. Veri sahipliği

| Veri | Sahibi (yazan) | Okuyan | Saklandığı yer | Silme |
|---|---|---|---|---|
| Hesap, kimlik bağlantıları | API | GS (oturum doğrulama) | DB | Hesap silmede tamamen |
| Para defteri, envanter | API | CL (gösterim) | DB (yalnız ekleme yapılan defter) | Yasal saklama süresi sonrası |
| Maç durumu (canlı) | GS | CL | Bellek | Maç bitince |
| Maç sonucu, istatistik | GS üretir → API kaydeder | CL | DB | Hesap silmede anonimleştirme |
| Eşleştirme kuyruğu, çevrimiçi durumu | API | GS | Redis | Otomatik süre aşımı |
| Tekrar kayıtları | GS | CL | Disk / nesne deposu, süreli | Süre sonunda otomatik |
| Sohbet kayıtları | API | ADM (moderasyon) | DB, kısa süreli | Süre sonunda otomatik |
| Analitik olayları | CL/API | ADM | Ayrı tablo/servis, kişisel veri yok | Toplulaştırılarak |

## 6. Ölçek sınırları (tek sunucu)

- Darboğaz büyük olasılıkla **GS CPU**'su (her maç ayrı fizik simülasyonu). Bir GS süreci birden çok maçı ya da her maç ayrı süreci çalıştırabilir; Faz 3 yük testiyle karar verilecek.
- Kesin eşzamanlı oyuncu sayısı ölçülmeden verilmez (EK E).
- Büyüme yolu: GS'yi ayrı makinelere çoğaltmak; API ve DB aynı kalır.

## 7. Arıza ve kurtarma

| Arıza | Davranış | İlgili gereksinim |
|---|---|---|
| Oyuncu bağlantısı koptu | Gemi 60 sn yerinde/BOT kontrolünde tutulur; geri dönerse devralır | R-A07-04 |
| GS süreci çöktü | Maç geçersiz sayılır; dereceli puan değişmez; oyunculara telafi ödülü | R-A05-02 |
| API kısa süre erişilemez | Maç devam eder; GS sonucu kuyruğa yazar, API dönünce işlenir | R-A07-05 |
| Redis kaybı | Kuyruk ve oturumlar yeniden kurulur; kalıcı veri etkilenmez | — |
| DB kaybı | Günlük tam yedek + sürekli WAL arşivi ile geri yükleme | R-A13-03 |
| Mağaza doğrulaması geç | Satın alma "bekliyor" durumunda kalır; tekrar denenir; çift kayıt engellenir | R-A10-04 |

## 8. Faz 1'e bırakılan açık noktalar

- API servis dili (Node.js/TypeScript veya Go).
- Barındırma sağlayıcısı ve konum.
- Sesli sohbet servisi: yönetilen servis mi, WebRTC tabanlı kendi sunucumuz mu ([ADR-0008](../kararlar/0008-sesli-sohbet-v1.md)).
- GS süreç modeli: çok maçlı süreç mi, maç başına süreç mi.
