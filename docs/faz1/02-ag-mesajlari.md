# Faz 1 — Ağ Mesajları Sözlüğü

> **İPTAL (18 Aralık 2026, [ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)):** Oyun tek kişilik oldu; bu belge ileride online eklenirse başlangıç noktası olarak saklanıyor. Geçerli tasarım: [06-tek-kisilik-ve-online-siralama](06-tek-kisilik-ve-online-siralama.md).

Tugboat Arena V1.0 · Sürüm 0.1 (taslak) · 18 Aralık 2026
İlgili gereksinimler: R-A07-01..06, R-A08-03, R-A09-02..10, R-A11-01

Bu belge kod içermez. İstemci, oyun sunucusu (GS), API ve ses servisi arasındaki tüm mesajları, sıklıklarını ve kurallarını tanımlar.

## 1. Bağlantılar

Bir oyuncunun maç sırasında üç bağlantısı olur:

| Bağlantı | Karşı taraf | Taşıma | Ne taşır | Ne zaman açık |
|---|---|---|---|---|
| **Sosyal** | API | HTTPS (REST) + bir WebSocket | Giriş, profil, arkadaş, davet, eşleştirme, yazılı sohbet, envanter, mağaza | Uygulama açık olduğu sürece |
| **Oyun** | GS | WebSocket (TLS, ikili veri) | Lobi, girdi, durum, maç olayları, hazır mesajlar | Bir odada ya da maçta iken |
| **Ses** | Ses servisi (bkz. [04](04-sesli-sohbet.md)) | WebRTC | Sesli sohbet | Sesli kanala girildiğinde |

Kurallar:
- Oyun bağlantısı API'nin verdiği **tek kullanımlık maç bileti** ile açılır; GS bileti API'ye sorarak doğrular.
- Yazılı serbest metin sohbet her zaman API'den geçer (filtre, engelleme, raporlama tek yerde). GS yalnız hazır mesajları ve işaretleri (ping) taşır.
- Protokol sürümü her bağlantıda gönderilir. Eşleşmezse istemciden güncelleme istenir.

## 2. Akış: eşleştirmeden maç sonuna

```mermaid
sequenceDiagram
  participant C as İstemci
  participant A as API
  participant G as Oyun sunucusu
  participant V as Ses servisi
  C->>A: Kuyruğa gir (mod, takım)
  A-->>C: Kuyrukta (tahmini süre)
  A->>G: Maç aç (oyuncular, mod, arena)
  A-->>C: Maç bulundu (GS adresi, maç bileti)
  C->>G: HELLO (bilet, protokol)
  G->>A: Bileti doğrula
  G-->>C: WELCOME (oyuncu yuvası, saat, ayarlar)
  C->>A: Ses anahtarı iste (maç, takım)
  A-->>C: Ses anahtarı (yalnız kendi takım odası)
  C->>V: Ses odasına bağlan
  loop Lobi ve maç
    C->>G: INPUT (30/s)
    G-->>C: SNAPSHOT (20/s)
  end
  G-->>C: MATCH_END (sonuçlar)
  G->>A: MATCH_RESULT (imzalı, tekrarlansa da bir kez işlenir)
  A-->>C: Ödüller (XP, para, görevler)
```

## 3. Oyun bağlantısı mesajları (İstemci ↔ GS)

Sıklık sütunu: **T** = her tick (30/s), **S** = anlık görüntü (20/s), **O** = olay olunca.

### 3.1 Bağlantı ve saat

| Mesaj | Yön | Sıklık | Alanlar | Not |
|---|---|---|---|---|
| HELLO | C→G | O | protokol sürümü, maç bileti, istemci sürümü, platform | İlk mesaj; 5 s içinde gelmezse bağlantı kapanır |
| WELCOME | G→C | O | oyuncu yuvası (0–7), sunucu tick'i, sunucu zamanı, maç ayarları (mod, arena, takım listesi, kural değerleri) | |
| REJECT | G→C | O | sebep: bilet geçersiz / maç dolu / sürüm eski / yasaklı | Bağlantı kapanır |
| PING / PONG | C↔G | 1/s | istemci zamanı, sunucu zamanı | Gecikme ölçümü ve saat eşitleme |
| BYE | C↔G | O | sebep | Düzgün çıkış |

### 3.2 Lobi

| Mesaj | Yön | Alanlar | Not |
|---|---|---|---|
| LOBBY_STATE | G→C | oyuncular (ad, sınıf, yetenek, kozmetik, hazır mı, BOT mu), geri sayım | Değişince gönderilir |
| SELECT_LOADOUT | C→G | gemi sınıfı, yetenek, kozmetik kimlikleri | GS, kozmetiğin oyuncuda olup olmadığını API'den gelen envanter listesiyle denetler |
| READY | C→G | hazır / değil | |
| COUNTDOWN | G→C | başlangıç tick'i | Herkes hazır olunca ya da süre dolunca |

Etkileşimli lobide gemiler hareket eder; aynı INPUT/SNAPSHOT mesajları kullanılır, hasar kapalıdır (R-A09-03).

### 3.3 Maç içi

| Mesaj | Yön | Sıklık | Alanlar |
|---|---|---|---|
| INPUT | C→G | T | girdi sıra no, istemci tick'i, joystick x/y (−127…127), düğmeler (halat, sar, bırak, yetenek, ping) + **son 2 girdinin kopyası** |
| SNAPSHOT | G→C | S | sunucu tick'i, oyuncunun son işlenen girdi no'su, gemiler, halatlar, değişen nesneler, olaylar |
| QUICK_CHAT | C→G→C | O | hazır mesaj kimliği; takıma ya da herkese. Engellenen oyuncudan gelen gösterilmez |
| PING_MARK | C→G→C | O | konum, tür (saldır / yardım / dikkat); takım içi, 3 s'de en çok 2 |
| MATCH_END | G→C | O | sıralama, skorlar, istatistikler, kazanan belirleme sebebi |

**SNAPSHOT içeriği (gemi başına):** oyuncu yuvası, konum (cm hassasiyet), yön, hız, can, durum bayrakları (hayalet, sis, kalkan, çapa, doğma koruması, BOT kontrolünde), yetenek bekleme süresi.

**Halat başına:** iki uç kimliği, durum (atış / bağlı / gergin), halat boyu, gerilim düzeyi (görsel için 0–3).

**Olaylar** (SNAPSHOT içinde, her olayın kimliği vardır; istemci aynı olayı iki kez işlemez):

| Olay | Alanlar |
|---|---|
| ROPE_FIRED | atan, hedef ya da "boş" |
| ROPE_ATTACHED | atan, hedef, halat boyu |
| ROPE_BROKEN | halat, sebep (aşırı yük / mesafe / engel / eleme / kesici / bırakıldı / süre) |
| HIT | vuran, vurulan, hasar, tür (çarpışma / duvar / mayın / tehlike) |
| ELIMINATED | elenen, eleyen, hayalet mi |
| ABILITY_USED | oyuncu, yetenek |
| POWERUP_SPAWN / POWERUP_TAKEN | konum, tür / alan |
| HAZARD_WARNING | başlangıç tick'i, alan, tür (R-A06-02) |
| SCORE | takım/oyuncu, yeni skor |
| PLAYER_DISCONNECTED / RECONNECTED | oyuncu, BOT devraldı mı |

### 3.4 Boyut ve bant genişliği tahmini

| Kalem | Boyut | Sıklık | Oyuncu başına |
|---|---|---|---|
| INPUT (3 girdi + başlık) | ~24 bayt | 30/s | ~0,7 KB/s yukarı |
| SNAPSHOT, 8 gemi + 6 halat + 10 nesne | ~260 bayt | 20/s | ~5,2 KB/s aşağı |
| WebSocket/TLS başlıkları | ~30 bayt/mesaj | | ~1,5 KB/s |

Maç başına sunucu çıkışı ~8 × 6,5 KB/s ≈ **52 KB/s**. 100 eşzamanlı maç 7/24 sürse ayda ~13,5 TB eder; bu, sunucunun dahil trafiği (20 TB, bkz. [05](05-sunucu-ve-barindirma.md)) içinde kalır. Gerekirse fark (delta) sıkıştırmasıyla yarıya indirilir.

### 3.5 Kopma ve yeniden bağlanma (R-A07-04)

| Mesaj | Yön | Alanlar |
|---|---|---|
| RESUME | C→G | maç bileti, son alınan tick |
| RESUME_OK | G→C | tam durum (tüm gemiler, halatlar, nesneler, skor) |

- Bağlantı koptuğu an gemi **BOT kontrolüne** geçer (BOT etiketi görünür, R-A08-02).
- Oyuncu 60 s içinde dönerse kontrolü geri alır.
- 60 s dolarsa oyuncu maçtan çıkmış sayılır, gemi sonuna kadar BOT'ta kalır. Dereceli maçta bu kasıtlı kopma sayacına işlenir (R-A08-04).

### 3.6 Seyirci (R-A09-08)
- Seyirciler yalnız SNAPSHOT alır, INPUT gönderemez.
- Yayın **3 s gecikmeli** gelir (seyircinin oyunculara bilgi taşımasını zorlaştırır).
- Seyirci, oyuncuların hazır mesajlarını görür; ses kanalına giremez.

### 3.7 Güvenlik ve sınırlar

| Kural | Değer |
|---|---|
| INPUT sıklığı | En çok 40/s; aşılırsa fazlası atılır, 10 s sürerse bağlantı kesilir |
| Joystick değeri | −127…127 dışı değerler kırpılır |
| Zamanı ileri girdiler | Sunucu tick'inden 15 tick'ten ileride olan girdi atılır |
| İstemcinin bildirdiği konum/hasar/skor | **Yok.** İstemci yalnız niyet gönderir (R-A07-05) |
| Mesaj boyutu | 1 KB üstü istemci mesajı bağlantıyı kapatır |
| Hazır mesaj | 5 s'de en çok 3 |

## 4. Sosyal bağlantı (İstemci ↔ API)

İşlem listesi (REST uçları Faz 2'de kesinleşecek):

| Alan | İşlemler |
|---|---|
| Hesap | Misafir giriş, Apple ile bağla, Google ile bağla, oturum yenile, yaş grubu bildir, hesap silme isteği |
| Profil | Profilim, başka oyuncunun profili, görünen ad değiştir |
| Arkadaş | Liste, istek gönder/kabul/ret, sil, engelle, engeli kaldır |
| Klan | Kur, katıl, ayrıl, rol ver, at |
| Oda | Özel oda kur (6 haneli davet kodu), koda katıl, odadan çık |
| Eşleştirme | Kuyruğa gir, kuyruktan çık |
| Sohbet | Mesaj gönder (oda, takım, klan, özel), geçmiş (son 50) |
| Ses | Ses anahtarı iste (yalnız izinli odaya, kısa süreli) |
| Ekonomi | Envanter, katalog, oyun parasıyla satın al, mağaza makbuzu doğrula, ödüllü reklam doğrula |
| Görevler | Liste, ödül al |
| Turnuva | Liste, kayıt ol, eşleşme ağacı |
| Güvenlik | Oyuncuyu raporla, itiraz et |

Sosyal WebSocket üzerinden gelen bildirimler: arkadaş çevrimiçi oldu, davet geldi, maç bulundu, sohbet mesajı, oda değişti, moderasyon uyarısı.

## 5. GS ↔ API (iç ağ)

| Mesaj | Yön | Not |
|---|---|---|
| MATCH_CREATE | API→GS | maç kimliği, oyuncular ve biletleri, mod, arena, dereceli mi, oyuncu envanter özetleri |
| TICKET_VERIFY | GS→API | bilet geçerli mi |
| MATCH_STARTED | GS→API | |
| MATCH_RESULT | GS→API | sonuçlar ve istatistikler; **maç kimliği eşsiz**, API aynı sonucu ikinci kez işlemez. API ulaşılamazsa GS sonucu diske yazar ve tekrar dener |
| MATCH_ABORTED | GS→API | GS hatası; dereceli puan değişmez |
| REPORT_CONTEXT | GS→API | raporlanan oyuncu için son 60 s olay kaydı |

## 6. Protokol sürümleme
- Her mesaj grubunun bir protokol sürümü vardır (örn. `game/1`).
- Geriye uyumlu eklemeler sürümü değiştirmez; uyumsuz değişiklikte sunucu bir önceki sürümü bir yayın döngüsü boyunca destekler.
- Mağaza onayı beklenirken eski istemcilerin oynayabilmesi için bu kural zorunludur.
