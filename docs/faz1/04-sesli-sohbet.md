# Faz 1 — Sesli Sohbet Servis Seçimi

> **İPTAL (18 Aralık 2026, [ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)):** Oyun tek kişilik oldu; bu belge ileride online eklenirse başlangıç noktası olarak saklanıyor. Geçerli tasarım: [06-tek-kisilik-ve-online-siralama](06-tek-kisilik-ve-online-siralama.md).

Tugboat Arena V1.0 · Sürüm 0.1 (taslak) · 18 Aralık 2026
İlgili: [ADR-0008](../kararlar/0008-sesli-sohbet-v1.md), R-A09-05, R-A12-02, R-A11-01

## 1. İhtiyaç
- Takım ve özel oda içinde sesli sohbet; en çok 8 kişilik odalar.
- iOS ve Android'de Godot 4.8 içinden çalışmalı. Web test sürümünde şart değil.
- Varsayılanlar ([ADR-0008](../kararlar/0008-sesli-sohbet-v1.md)): bas-konuş ya da açık mikrofon, kayıt yok, anında susturma/engelleme, 13 yaş altında yalnız arkadaşlarla.
- Odaya giriş izni **bizim API'mizden** alınan kısa süreli anahtarla verilmeli; engelli ve yasaklı oyuncular odaya giremez.

## 2. Seçenekler

| | LiveKit (bulut) | LiveKit (kendi sunucumuz) | Vivox (Unity) | Kendi çözümümüz (Godot WebRTC) |
|---|---|---|---|---|
| Ne | Açık kaynak WebRTC altyapısının yönetilen bulut hizmeti | Aynı yazılım, bizim sunucumuzda | Oyunlar için yönetilen ses ve yazı sohbeti | Godot'nun WebRTC eklentisiyle ses paketlerini kendimiz taşımak |
| Godot desteği | Topluluk eklentisi (aşağıda) | Aynı eklenti | Resmi Godot eklentisi yok; motor bağımsız C/C++ SDK'sına kendimiz eklenti yazmalıyız | Godot'nun WebRTC'sinde ses akışı (media stream) yok; ses kodlama ve iletimi elle yazılır |
| Fiyat | Ücretsiz plan; sonra kullanım başına | Yalnız sunucu maliyeti | Unity fiyat sayfasında; teklif/kademe, doğrulanacak | Yalnız sunucu |
| Moderasyon araçları | Yok (kendimiz: susturma, engelleme, rapor) | Aynı | Var (Safe Voice, ek ücretli) | Yok |
| Risk | Orta | Orta + işletme yükü | Yüksek (eklenti yazımı) | Çok yüksek |

**Godot eklentisi:** `godot-livekit`, LiveKit'in resmi C++ SDK'sını Godot'ya bağlayan, MIT lisanslı bir topluluk eklentisi. Ses, görüntü ve veri kanalı destekliyor. Godot varlık kütüphanesinde **Godot 4.5** için listelenmiş, en son sürüm 0.4.0. **Godot 4.8 ve iOS/Android derlemeleriyle çalıştığı henüz doğrulanmadı.** Projenin en riskli noktası bu.

**LiveKit Cloud fiyatı:** Ücretsiz "Build" planında ayda 5.000 bağlantı dakikası var. "Ship" planı aylık 50 dolar ve 150.000 dakika içeriyor, sonrası dakika başına 0,0005 dolar. Fiyatlar LiveKit'in fiyat sayfasında değişebilir; seçimden önce tekrar bakılacak.

## 3. Maliyet örneği (LiveKit Cloud)

| Senaryo | Ses dakikası / ay | Tahmini maliyet |
|---|---|---|
| Geliştirme + kapalı beta (50 kişi × günde 20 dk × 30 gün) | 30.000 | Build planı yetmez → Ship: 50 $ |
| Yayın, 1.000 günlük oyuncu, %40'ı günde 30 dk seste | 360.000 | 50 $ + 210.000 × 0,0005 $ ≈ **155 $** |
| Yayın, 10.000 günlük oyuncu, aynı oran | 3.600.000 | ≈ **1.775 $** → bu noktada kendi sunucumuza geçmek ucuz |

Kendi sunucumuzda ses, oyuncu başına ~32 kbit/s (Opus) gönderir; 4 kişilik takımda her oyuncu 3 akış alır (~100 kbit/s). Trafik, sunucunun dahil trafiğine sığar; asıl maliyet CPU'dur ve Faz 3 yük testinde ölçülür.

## 4. Öneri

1. **LiveKit seçilsin.** Açık kaynak olduğu için buluttan kendi sunucumuza taşınabilir; satıcıya bağımlılık düşük.
2. **Geliştirme ve betada LiveKit Cloud**, ücretsiz Build planıyla başla; kullanıcı sayısı artınca Ship'e geç.
3. **Yayından sonra** maliyet ~150 $/ay'ı geçince LiveKit'i kendi sunucumuzda çalıştır.
4. **Erken deneme (Faz 2 başı):** `godot-livekit` eklentisi Godot 4.8 ile iOS'ta derlenip iki cihaz arasında ses taşıyabiliyor mu? (Android, Android derlemesi kurulunca denenecek.) Bu deneme başarısız olursa yedek plan: LiveKit'in resmi Swift (iOS) ve Android SDK'larını ince bir Godot platform eklentisiyle sarmak.
5. **Web test sürümünde ses yok**; gerekirse LiveKit'in JavaScript SDK'sı tarayıcı köprüsüyle eklenir.

## 5. Güvenlik kuralları (servisten bağımsız)
- Ses anahtarını yalnız API verir. Anahtar tek odaya geçerlidir, 10 dakika ömürlüdür ve "yalnız dinle / konuş" yetkisi içerir.
- 13 yaş altı hesap yalnız tüm üyeleri arkadaşı olan odada konuşabilir. Diğer odalarda mikrofonu kapalı, başkalarını duymaz.
- Engelleme anında uygulanır: engellenen oyuncunun sesi istemcide kesilir, aynı odaya yeni anahtar verilmez.
- Ses raporu: rapor eden oyuncu, son 60 saniyenin **kaydının olmadığını** bilir; rapor yalnız metin açıklama + maç bağlamıyla değerlendirilir (ses kaydedilmediği için).
- Mikrofon izni ilk sesli kanal girişinde istenir; iOS izin metni: "Takım arkadaşlarınla sesli konuşmak için mikrofon kullanılır."
