# Faz 1 — Veri Modeli

> **BÜYÜK ÖLÇÜDE İPTAL (18 Aralık 2026, [ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)):** Oyun tek kişilik oldu; bu belge ileride online eklenirse başlangıç noktası olarak saklanıyor. Geçerli veri modeli (sıralama) §7'de: : [06-tek-kisilik-ve-online-siralama](06-tek-kisilik-ve-online-siralama.md).

Tugboat Arena V1.0 · Sürüm 0.1 (taslak) · 18 Aralık 2026
İlgili gereksinimler: R-A07-05, R-A08-03..05, R-A09-01..09, R-A10-01..06, R-A11-01..06, R-A12-03

Bu belge kod içermez. Kalıcı veriler (PostgreSQL), kısa ömürlü veriler (Redis), kimin yazdığı, ne kadar saklandığı ve nasıl silindiği burada tanımlıdır.

## 1. İlkeler

1. **Asgari kişisel veri.** Doğum tarihi tutulmaz, yalnız yaş grubu (`13 altı` / `13 ve üstü`) tutulur. Gerçek ad, e-posta, telefon tutulmaz; Apple/Google girişinden yalnız değişmez kullanıcı kimliğinin özeti (hash) saklanır.
2. **Para ve envanter yalnız defterle değişir.** Bakiye doğrudan güncellenmez; her artış/azalış bir defter satırıdır. Bakiye, defterin toplamıdır (hız için ayrı tabloda tutulur ama defterle aynı işlemde güncellenir).
3. **Her dış işlem tekrar güvenli.** Maç sonucu, mağaza makbuzu, reklam ödülü eşsiz bir dış kimlikle kaydedilir; aynısı ikinci kez gelirse ikinci kez ödül verilmez.
4. **Silme gerçek silmedir.** Hesap silinince kişisel veriler silinir. Maç kayıtlarında oyuncu "silinmiş oyuncu" olarak anonimleşir, çünkü diğer oyuncuların istatistikleri bozulmamalı.

## 2. Varlık ilişki şeması

```mermaid
erDiagram
  ACCOUNT ||--o{ IDENTITY : "giriş yolları"
  ACCOUNT ||--|| PROFILE : ""
  ACCOUNT ||--o{ FRIENDSHIP : ""
  ACCOUNT ||--o{ BLOCK : ""
  ACCOUNT ||--o| CLAN_MEMBER : ""
  CLAN ||--o{ CLAN_MEMBER : ""
  ACCOUNT ||--o{ WALLET_LEDGER : ""
  ACCOUNT ||--|| WALLET_BALANCE : ""
  ACCOUNT ||--o{ INVENTORY_ITEM : ""
  CATALOG_ITEM ||--o{ INVENTORY_ITEM : ""
  ACCOUNT ||--o{ PURCHASE : ""
  ACCOUNT ||--o{ AD_REWARD : ""
  ACCOUNT ||--o{ MISSION_PROGRESS : ""
  ACCOUNT ||--o{ RATING : "sezon başına"
  SEASON ||--o{ RATING : ""
  MATCH ||--o{ MATCH_PLAYER : ""
  ACCOUNT ||--o{ MATCH_PLAYER : ""
  MATCH ||--o| REPLAY : ""
  ACCOUNT ||--o{ REPORT : "raporlayan / raporlanan"
  ACCOUNT ||--o{ MODERATION_ACTION : ""
  ACCOUNT ||--o{ CHAT_MESSAGE : ""
  TOURNAMENT ||--o{ TOURNAMENT_ENTRY : ""
  ACCOUNT ||--o{ TOURNAMENT_ENTRY : ""
```

## 3. Tablolar (PostgreSQL)

### 3.1 Hesap ve kimlik

| Tablo | Önemli alanlar | Yazan | Not |
|---|---|---|---|
| account | kimlik (uuid), oluşturma zamanı, durum (aktif / askıda / silinmekte), yaş grubu, ülke, dil, son giriş | API | Yaş grubu hiç girilmemişse `13 altı` kuralları uygulanır |
| identity | hesap, sağlayıcı (misafir cihaz / Apple / Google), sağlayıcı kimliği özeti, bağlanma zamanı | API | Aynı Apple/Google kimliği iki hesaba bağlanamaz |
| profile | hesap, görünen ad + 4 haneli etiket (Kaptan#4821), avatar, seviye, XP, seçili kozmetikler | API | Görünen ad filtreden geçer |
| consent | hesap, kişiselleştirilmiş reklam izni, analitik izni, ebeveyn onayı (13 altı satın alma için), sürüm, zaman | API | Her değişiklik yeni satır |

### 3.2 Sosyal

| Tablo | Önemli alanlar | Not |
|---|---|---|
| friendship | iki hesap, durum (istek / kabul), zaman | 13 altı hesaplar yalnız kabul edilmiş arkadaşla konuşur |
| block | engelleyen, engellenen, zaman | Sohbet, davet, ses ve eşleştirmede tek yönlü uygulanır (R-A09-09) |
| clan | ad, etiket, açıklama, kurucu, katılım tipi (açık / davetle) | Ad filtreden geçer |
| clan_member | klan, hesap, rol (lider / yardımcı / üye), katılma zamanı | Bir hesap tek klanda |
| chat_message | kanal (oda / takım / klan / özel), gönderen, metin, filtre sonucu, zaman | **30 gün** saklanır; raporlanmışsa itiraz sonuçlanana kadar |

Özel oda, eşleştirme kuyruğu ve çevrimiçi durumu kalıcı değildir; Redis'tedir (§4).

### 3.3 Maç ve sıralama

| Tablo | Önemli alanlar | Yazan |
|---|---|---|
| match | maç kimliği (GS'den gelen, eşsiz), mod, arena, dereceli mi, başlangıç/bitiş, sunucu sürümü, bitiş sebebi (normal / iptal) | API (GS sonucundan) |
| match_player | maç, hesap (silinince boş), takım, sıra, skor, istatistikler (hasar, halat, eleme…), kazanılan XP/para, MMR önce/sonra, kopma sayısı | API |
| season | kimlik, başlangıç, bitiş, durum | API (yönetici) |
| rating | hesap, sezon, gizli MMR, belirsizlik, lig kademesi, lig puanı, kasıtlı kopma sayacı | API |
| replay | maç, depolama anahtarı, boyut, bitiş tarihi | GS üretir, API kaydeder |

### 3.4 Ekonomi

| Tablo | Önemli alanlar | Not |
|---|---|---|
| wallet_ledger | hesap, para birimi, değişim (+/−), sebep (maç / görev / reklam / satın alma / harcama / iade / düzeltme), dış kimlik (**eşsiz**), zaman | Silinmez, değiştirilmez; yanlış kayıt ters kayıtla düzeltilir |
| wallet_balance | hesap, para birimi, bakiye, sürüm | Defter satırıyla aynı işlemde güncellenir; negatife düşemez |
| catalog_item | kimlik, tür (gövde boyası / bayrak / iz / korna sesi / avatar…), fiyat (oyun parası ve/veya mağaza ürünü), aktif mi | Hiçbir öğe oyun değerlerini değiştirmez (R-A04-02) |
| inventory_item | hesap, öğe, kaynak (satın alma / ödül / etkinlik), alınma zamanı, defter satırı | |
| purchase | hesap, mağaza (Apple / Google), işlem kimliği (**eşsiz**), ürün, durum (beklemede / tamam / iade / reddedildi), makbuz özeti, zaman | İade gelince ilgili öğe geri alınır |
| ad_reward | hesap, reklam ağı doğrulama kimliği (**eşsiz**), ödül, zaman | Yalnız sunucu doğrulamalı ödüller sayılır; günlük üst sınır |
| mission_progress | hesap, görev, dönem (gün / hafta), ilerleme, ödül alındı mı | Sıfırlama zamanı İstanbul saatiyle 03:00 |

### 3.5 Güvenlik ve moderasyon

| Tablo | Önemli alanlar | Not |
|---|---|---|
| report | raporlayan, raporlanan, maç, kategori (küfür / hile / isim / ses / diğer), açıklama, bağlam kaydı, durum | Raporlayan, raporlananın kimliğini görmez |
| moderation_action | hedef hesap, tür (uyarı / sohbet susturma / ses kapatma / maç yasağı / kalıcı yasak / isim sıfırlama), sebep, bitiş, uygulayan (yönetici ya da otomatik) | |
| appeal | işlem, metin, durum, karar | |
| deletion_request | hesap, istek zamanı, planlanan silme zamanı, durum | Silme isteği **14 gün** içinde geri alınabilir; sonra kalıcı |
| admin_user / admin_audit | yönetici, rol; her yönetici işleminin kaydı | Yönetici paneli (R-A11-05) |

### 3.6 Turnuva

| Tablo | Önemli alanlar |
|---|---|
| tournament | ad, mod, başlangıç, kayıt sınırı, durum, ödüller (yalnız kozmetik/oyun parası) |
| tournament_entry | turnuva, hesap veya takım, tohum sırası, durum |
| tournament_match | turnuva, tur, iki taraf, maç kimliği, kazanan |

### 3.7 Analitik (ayrı şema)
- Olaylar hesap kimliğiyle değil, **takma kimlikle** (hesap başına sabit rastgele değer) tutulur.
- Kişisel veri, sohbet metni, konum tutulmaz.
- Olay listesi (veri sözlüğü) Faz 5'te yazılacak (R-A11-06). Analitik izni yoksa yalnız zorunlu teknik olaylar (çökme, bağlantı hatası) toplanır.

## 4. Redis (kısa ömürlü)

| Anahtar | İçerik | Ömür |
|---|---|---|
| Oturum | hesap, cihaz, oturum belirteci | 30 gün kayan |
| Çevrimiçi durumu | hesap → çevrimiçi / maçta / boşta | 90 s (her bağlantı nabzında yenilenir) |
| Eşleştirme kuyruğu | mod başına sıralı küme (MMR, giriş zamanı) | Kuyruktan çıkınca |
| Özel oda | davet kodu → oda bilgisi, üyeler | 2 saat ya da oda boşalınca |
| Maç bileti | bilet → hesap, maç | 2 dakika, tek kullanım |
| Oran sınırlama | hesap/IP başına sayaçlar | 1 dakika |
| GS kaydı | çalışan GS süreçleri, doluluk | 30 s nabız |

Redis kaybolursa yalnız bu veriler yeniden kurulur; kalıcı veri etkilenmez.

## 5. Saklama süreleri

| Veri | Süre | Sonra |
|---|---|---|
| Hesap, profil, envanter, defter | Hesap yaşadıkça | Silmede kişisel kısımlar silinir |
| Defter ve satın alma kayıtları | Yasal muhasebe süresi (Faz 5'te Türkiye ve mağaza kurallarına göre netleşecek) | Kişisel bağ koparılır |
| Sohbet mesajları | 30 gün | Silinir |
| Raporlar ve moderasyon | 1 yıl | Silinir |
| Tekrar kayıtları | 14 gün (kullanıcı klibe dönüştürdüyse klip cihazında kalır) | Silinir |
| Maç geçmişi | Süresiz | Silinmiş hesaplar anonim |
| Sesli sohbet | **Hiç kaydedilmez** (R-A12-02) | — |
| Analitik | 13 ay | Toplulaştırılır |

## 6. Yedekleme
- PostgreSQL: günlük tam yedek + sürekli değişiklik günlüğü (WAL) arşivi, sunucu dışında bir depoda.
- Geri yükleme her ay bir test ortamına denenir (R-A13-03).
- Redis yedeklenmez.
