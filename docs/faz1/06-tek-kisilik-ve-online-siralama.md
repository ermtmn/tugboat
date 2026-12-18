# Faz 1 — Tek Kişilik Oyun ve Online Sıralama

Tugboat Arena V1.0 · Sürüm 0.1 (taslak) · 18 Aralık 2026
Karar: [ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md), [ADR-0017](../kararlar/0017-siralama-firebase.md)

Bu belge, 18 Aralık 2026 kapsam değişikliğinden sonra oyunun nasıl çalışacağını tanımlar. Kod içermez.

## 1. Yeni kapsam

| Kalıyor | Çıkıyor |
|---|---|
| 4 gemi sınıfı, halat, çarpışma, 5 yetenek, güçlendirmeler | Online maç (oyuncu–oyuncu) |
| 4 oyun modu ve 6 arena — **botlara karşı** | Sesli ve yazılı sohbet |
| 3 BOT zorluğu (artık oyunun kalbi) | Arkadaş, klan, özel oda, davet, lobi |
| Hayalet gemiler, takım modlarında BOT takım arkadaşları | Seyirci, turnuva, dereceli lig, eşleştirme |
| **Online sıralama listesi** (herkes görünür) | Oyun sunucusu, API sunucusu, PostgreSQL, Redis |
| XP, oyun parası, görevler, kozmetikler, reklam, satın alma (iOS/Android) | Yeniden bağlanma, ağ tahmini/uzlaştırma |
| Maç tekrarı (cihazda), 12 dil, erişilebilirlik, 30/60 FPS | |
| iOS + Android; web yalnız test | |

Fizik kural kitabı ([01](01-fizik-kural-kitabi.md)) aynen geçerlidir; tek fark, fiziğin sunucu yerine **cihazda** çalışmasıdır. Ağ mesajları ([02](02-ag-mesajlari.md)), sesli sohbet ([04](04-sesli-sohbet.md)) ve sunucu ([05](05-sunucu-ve-barindirma.md)) belgeleri iptal edilmiştir; ileride online eklenirse başlangıç noktası olarak saklanır.

## 2. Mimari

```mermaid
flowchart LR
  subgraph Cihaz["Telefon (Godot)"]
    G[Oyun: fizik, BOT'lar, modlar]
    L[(Yerel kayıt:<br/>XP, para, envanter, ayarlar)]
    G --- L
  end
  subgraph FB["Firebase (ücretsiz Spark planı)"]
    AUTH[Anonim giriş]
    RTDB[(Realtime Database:<br/>sıralama listesi)]
    FS[(Firestore:<br/>isim bildirimleri)]
    RC[Remote Config:<br/>haftalık etkinlik]
  end
  STORE[App Store / Google Play<br/>satın alma]
  ADS[AdMob]
  G -- REST --> AUTH
  G -- skor gönder / listeyi oku --> RTDB
  G --> FS
  G --> RC
  G --> STORE
  G --> ADS
```

- Sunucu yok; maliyet **0 €** (Firebase ücretsiz planı, AdMob, mağazalar).
- Godot için resmi Firebase SDK'sı yok. Firebase'in **REST arayüzü** Godot'nun HTTP istekleriyle kullanılır; web, iOS ve Android'de aynı kod çalışır. Hazır bir topluluk eklentisi de değerlendirilebilir.
- XP, oyun parası ve kozmetikler **cihazda** tutulur. Gerçek parayla alınan kozmetikler mağazanın "satın alımları geri yükle" özelliğiyle başka cihaza taşınır.

## 3. Puan sistemi (maç başına)

| Kalem | Puan |
|---|---|
| Sıralama (8 gemide) | 1.: 1.000 · 2.: 700 · 3.: 500 · 4.: 350 · 5.–8.: 200 → 50 |
| Eleme (rakibi sen elediysen) | 150 |
| Verilen hasar | HP başına 2 |
| Halatla rakibi tehlikeye/duvara çarptırma | 100 |
| Hayatta kalma | saniye başına 1 (en çok 300) |
| **Zorluk çarpanı** | Kolay ×0,5 · Orta ×1 · Zor ×1,6 |

Bir maçtan alınabilecek **en yüksek puan** (moda göre hesaplanır, kabaca 5.000) sunucu kurallarına yazılır; bunun üstündeki skor reddedilir (§5).

## 4. Sıralama listesi

| Özellik | Karar |
|---|---|
| Listeler | **Haftalık** (pazartesi 03:00 İstanbul saati sıfırlanır) ve **Tüm zamanlar** |
| Değer | Oyuncunun o dönemdeki **en iyi tek maç puanı** (toplam değil; çok oynayan değil iyi oynayan üstte) |
| Görünen bilgi | Sıra, ad, puan, gemi sınıfı, kozmetik bayrak |
| "Herkesi görme" | İlk 100 açılışta gelir; aşağı kaydırdıkça 100'erli sayfalar yüklenir; listenin sonuna kadar inilebilir |
| Kendi yerim | "Benim sıram" düğmesi listeyi oyuncunun puanına götürür |
| Ad | İlk sıralama gönderiminde sorulur, 3–16 karakter, kelime filtresinden geçer, değiştirilebilir |
| Kayıt gerektirmez | Firebase anonim girişi; cihaz değişirse yeni kimlik (Apple/Google bağlama sonra eklenebilir) |
| Çevrimdışı | Maç çevrimdışı oynanır; skor internet gelince gönderilir |
| Bildirim | Uygunsuz ad ⚑ ile bildirilir; Firebase konsolundan silinir (Uzun Eşek'teki gibi) |

## 5. Hile önleme (sunucusuz)

Skor cihazda hesaplandığı için tam güvenlik **mümkün değil**; amaç kolay hileyi engellemek:

1. **Veritabanı kuralları:** Her oyuncu yalnız kendi kaydını yazar; puan 0 ile maç azamisi arasında olmalı; alanlar sabit; iki gönderim arasında en az 60 s (bir maç zaten daha uzun).
2. **Firebase App Check:** Yalnız mağazadan indirilmiş gerçek uygulamanın istek atabilmesi (iOS App Attest, Android Play Integrity). Ücretsiz. Godot'dan REST ile kullanımı Faz 2'de denenecek; olmazsa yalnız kurallarla devam.
3. **Maç özeti:** Skorla birlikte maç süresi, mod, zorluk, eleme sayısı gönderilir; kurallar tutarlılığı denetler (örn. 8 eleme 7 rakipte olamaz).
4. **Elle temizlik:** Şüpheli kayıtlar konsoldan silinir.

## 6. Neden Realtime Database (Firestore değil)

Firebase ücretsiz planında:
- **Firestore** okuma başına sayar (günde 50.000). İlk 100'ü bir kez açmak 100 okuma; günde ~500 açılış sınırı doldurur.
- **Realtime Database** indirilen veri miktarına göre sayar (ayda ~10 GB) ve eşzamanlı 100 bağlantı sınırı var. Sıralama REST ile okunur, kalıcı bağlantı açılmaz; 100 kişilik sayfa ~8 KB → ayda ~1,2 milyon sayfa açılışı.

Bu yüzden sıralama Realtime Database'de, isim bildirimleri (az ve seyrek) Firestore'da tutulur. Oyun büyüyüp sınırlar dolarsa Blaze planına (kullandıkça öde) geçilir; o noktada reklam geliri bu maliyeti karşılar.

## 7. Veri (Realtime Database)

```
leaderboard/
  alltime/{uid}:  ad, puan, sınıf, bayrak, zaman, maç özeti
  weekly/{hafta-no}/{uid}: aynı alanlar
names/{ad-küçük-harf}: uid        (aynı adı iki kişi alamaz)
```

- Haftalık listeler 8 hafta sonra konsoldan silinir.
- Kişisel veri yok: yalnız oyuncunun seçtiği ad ve anonim kimlik.
- Gizlilik politikası (azaleasan.com) sıralama adının herkese açık olduğunu belirtir.

### 7.1 Uygulanan yapı (Faz 3, 18 Aralık 2026)

Firebase projesi `tugboat-61151`, veritabanı europe-west1. Kurallar: [`firebase/database.rules.json`](../../firebase/database.rules.json) (konsolda Realtime Database → Rules'a yapıştırılır).

```
lb/all/{uid}            n: ad, s: puan, c: sınıf (0–3), d: zorluk (0–2), t: sunucu zamanı, m: {e: eleme, sec: süre}
lb/wk/{2026-W51}/{uid}  aynı alanlar (hafta pazartesi 00:00 UTC = 03:00 İstanbul başlar)
names/{ad küçük harf}   uid
```

- Yazma yalnız kendi kaydına; puan yalnız artabilir ve iki artış arasında en az 60 s olmalı; puan 0–10.000; alanlar sabit.
- Kayıttaki ad, `names` altında o oyuncuya ait olmak zorunda (aynı adı iki kişi kullanamaz).
- İstemci: `game/scripts/online/online.gd` (autoload `Online`), ad filtresi `name_filter.gd`, ekranlar `leaderboard_screen.gd`, `name_dialog.gd`.
- Gönderilemeyen skor cihazda bekletilir, menü açılınca yeniden denenir.
- İsim bildirme (⚑) ve App Check sonraki adımda.

## 8. Yaş ve güvenlik
- Sohbet olmadığı için çocuk güvenliği büyük ölçüde sadeleşir: oyuncular yalnız birbirinin **adını** ve puanını görür.
- 12+ hedefi ve yaş grubu kuralı ([ADR-0007](../kararlar/0007-hedef-yas-12.md), [ADR-0014](../kararlar/0014-yas-grubu.md)) reklam kişiselleştirmesi ve satın alma onayı için geçerli kalır.

## 9. Faz planına etkisi

| Faz | Yeni içerik |
|---|---|
| 2 | Çekirdek oyun + BOT'lar (web'de test) — değişmedi; ses denemesi kaldırıldı |
| 3 | ~~Online testler~~ → **BOT yapay zekâsı ve sıralama**: 3 zorluk, Firebase sıralama, App Check denemesi |
| 4 | 4 mod, 6 arena, hayaletler, etkinlikler |
| 5 | Ekonomi (yerel), reklam, satın alma, yaş kapısı |
| 6–8 | Değişmedi (kalite, beta, yayın) |
