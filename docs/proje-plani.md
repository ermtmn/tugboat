Kod içermeyen ayrıntılı proje planı ve Claude planlama paketi \| 10
Aralık 2026

# Onaylanan kapsam

İlk resmi sürüm: iOS, Android, Web; 16:9 yatay, hafif açılı 2.5D; Godot
4 + özel backend, PostgreSQL/Redis ve tek sunucu; 2–8 oyuncu; 4 mod; 6
fantastik arena; hibrit fizik, akıllı halat, geçici güçlendirmeler, özel
yetenekler, hayalet gemiler ve takım kombinasyonları.

Sosyal kapsam: arkadaş odaları, etkileşimli lobi, sesli/yazılı sohbet,
sosyal klanlar, basit turnuvalar, seyirci, tekrar/klip, bildirim,
dereceli ligler, gelişmiş BOT ve yeniden bağlanma. Ekonomi: ücretsiz,
reklam + kozmetik; pay-to-win yok. Erişilebilirlik, çocuk güvenliği, 12
dil, analitik ve çevrimdışı antrenman dahil.

Bireysel AI destekli geliştirme; modüler sürekli test; Türkçe yönetim
planı ve İngilizce Claude planlama istemleri. Bu dokümanda kod yoktur.

# EK A \| Ayrıntılı iş kırılımı ve Claude görev planı

Bu ek yalnızca proje yönetimi, gereksinimler, teslimatlar ve test
planıdır. Çalıştırılabilir kod, komut dosyası veya uygulama üretilmez.
Tüm iş paketleri ilk resmi sürüm kapsamındadır; sıralama geliştirme
içindir.

## A01 \| Temel proje ve kalite altyapısı

Planlama görevleri:

- Depo, modül sınırları ve isimlendirme standardını tanımla.

- Sürümleme, karar kayıtları, hata sınıfları, değişiklik onayı ve geri
  dönüş prosedürünü tasarla.

- Test ortamı, üretim ortamı ve sır yönetimi ayrımını belgeye dök.

Beklenen belgeler: Onaylı mimari şeması; Modül sahiplik matrisi; Kalite
kapısı kontrol listesi.

Kabul kapısı: Tüm onaylı modüller izlenebilir kimlik alır. Yeni
değişikliklerin bağımlılığı ve geri dönüşü yazılıdır.

## A02 \| Oynanış, gemi ve kamera

Planlama görevleri:

- Dört gemi sınıfının özellik aralıklarını ve denge hedeflerini yaz.

- Joystick girdisinden hız/atalet/dönüşe kadar davranış tablolarını
  tanımla.

- 16:9 yatay, hafif açılı 2.5D, hibrit kamera ve sabit buton
  yerleşimlerini tarif et.

Beklenen belgeler: Kontrol akışları; Gemi denge tablosu; Kamera ve HUD
ekran şartnamesi.

Kabul kapısı: Yeni oyuncu 60 sn eğitimle hareket/halatı öğrenir. Görüş
alanı tüm oyuncularda adil kalır.

## A03 \| Halat, çarpışma ve çevre fiziği

Planlama görevleri:

- Hedefleme önceliği, menzil, görüş hattı, halat kopma ve serbest
  bırakma kurallarını tanımla.

- Hasar, itme, kütle ve koruma parametrelerini oyun modu bazında
  belirle.

- Çevre nesnesi çekme, kırılma ve zincirleme halat sınırlarını yaz.

Beklenen belgeler: Fizik kural kitabı; Halat durum geçişleri; Sınır
durum test listesi.

Kabul kapısı: Duvar arkasından hedef seçilmez. Çoklu halat sonsuz kuvvet
üretmez.

## A04 \| Yetenekler ve geçici güçlendirmeler

Planlama görevleri:

- Beş seçilebilir yeteneğin süre, bekleme, etki ve görsel uyarılarını
  tanımla.

- Arena güçlendirmelerinin dağıtım, çakışma ve üst sınırlarını tasarla.

- Dereceli maçlarda rastgeleliğin sınırlarını belirle.

Beklenen belgeler: Yetenek matrisi; Güçlendirme dağıtım politikası;
Denge test senaryoları.

Kabul kapısı: Tüm yetenekler ilk gün açıktır. Satın alma güç avantajı
vermez.

## A05 \| Dört oyun modu ve hayalet sistem

Planlama görevleri:

- Her mod için skor, eleme, uzatma, yeniden doğma ve maç bitiş
  koşullarını tanımla.

- Hayaletlerin çevre etkileşim haklarını ve yasaklarını belirle.

- Takım kombinasyonu puanlarının kötüye kullanım sınırlarını yaz.

Beklenen belgeler: Mod bazlı kural kitapları; Maç durum akışları;
Kazanan belirleme matrisi.

Kabul kapısı: Beraberlik ve kopma durumunda sonuç deterministiktir.
Hayaletler doğrudan hasar vermez.

## A06 \| Altı arena, hava ve haftalık etkinlikler

Planlama görevleri:

- Her arena için tehlike yerleşimi, güvenli alan ve uyarı sürelerini
  yaz.

- Dinamik olayların başlangıç/orta/final fazlarını tanımla.

- Atmosfer efektlerinin görüş ve cihaz performans sınırlarını belirle.

Beklenen belgeler: 6 arena şartnamesi; Olay takvimi; Haftalık etkinlik
rotasyonu.

Kabul kapısı: Tehlike başlamadan uyarı gelir. Düşük grafik ayarı rekabet
üstünlüğü yaratmaz.

## A07 \| Online maç ve sunucu

Planlama görevleri:

- Tek Avrupa sunucusu varsayımıyla kapasite, eşzamanlı maç ve kuyruk
  hedeflerini belirle.

- Otoriter simülasyon, istemci tahmini ve uzlaştırma akışını belgeye
  dök.

- 60 sn yeniden bağlanma, BOT devri ve maç kurtarma durumlarını tanımla.

Beklenen belgeler: Ağ olay sözlüğü; Kapasite test planı; Kopma/kurtarma
senaryoları.

Kabul kapısı: 2/4/8 oyuncu testleri geçer. İstemci sonucu veya para
bakiyesi belirleyemez.

## A08 \| BOT, eşleştirme ve dereceli lig

Planlama görevleri:

- Üç BOT zorluğunun gözlem ve tepki sınırlarını belirle.

- Yeni oyuncu yerleştirme, gizli MMR, takım dengeleme ve bekleme
  sınırlarını tanımla.

- Dereceli BOT yasağı, sahte maç ve kasıtlı kopma politikalarını yaz.

Beklenen belgeler: BOT davranış matrisi; MMR/eşleştirme şartnamesi;
Adalet test seti.

Kabul kapısı: BOT etiketi açıktır. Dereceli maçlarda BOT yoktur.

## A09 \| Hesap, sosyal ve lobi

Planlama görevleri:

- Misafirden kalıcı hesaba geçişte veri sahipliğini tanımla.

- Arkadaş, klan, özel oda, ses/yazı sohbet, ping ve seyirci izinlerini
  tasarla.

- Etkileşimli hazırlık lobisinin hasarsız çalışma kurallarını belirle.

Beklenen belgeler: Kullanıcı yolculukları; Yetki matrisi; Sosyal ekran
akışları.

Kabul kapısı: Davet kodu ile oda katılımı çalışır. Engellenen kullanıcı
iletişim kuramaz.

## A10 \| Ekonomi, görev ve profil

Planlama görevleri:

- XP, oyun parası, günlük/haftalık görev ve kozmetik envanter
  kurallarını yaz.

- Reklam ödülü, satın alma, iade ve yinelenen işlem senaryolarını
  tanımla.

- Lig, arkadaş rekabeti, profil ve maç sonu istatistiklerini bağla.

Beklenen belgeler: Ekonomi defteri tasarımı; Ödül matrisi; Profil/mağaza
ekran şartnamesi.

Kabul kapısı: Maç içinde reklam yoktur. Çevrimdışı sonuç çevrimiçi para
kazandırmaz.

## A11 \| Çocuk güvenliği, moderasyon ve analitik

Planlama görevleri:

- Ebeveyn izinleri, çocuk hesabı varsayılanları, süre ve satın alma
  sınırlarını yaz.

- Raporlama, moderasyon, itiraz, veri silme ve kayıt saklama akışlarını
  tanımla.

- Yönetici paneli KPI, A/B test ve gizlilik sınırlarını belirle.

Beklenen belgeler: Gizlilik kontrol matrisi; Moderasyon akışı; KPI veri
sözlüğü.

Kabul kapısı: Çocuk hesaplarında yabancı sohbet varsayılan kapalıdır.
Yetkisiz yönetici erişimi reddedilir.

## A12 \| Ses, tekrar, dil ve performans

Planlama görevleri:

- 6 arena sesleri, konumsal ses, sohbet ses dengesi ve erişilebilirlik
  seçeneklerini tanımla.

- Tam maç tekrar, klip dışa aktarma, paylaşım ve oyuncu gizliliği
  akışlarını yaz.

- 12 dil, RTL, düşük/orta/yüksek kalite ve 30/60 FPS testlerini planla.

Beklenen belgeler: Ses/tekrar gereksinimleri; Yerelleştirme kontrol
listesi; Cihaz test matrisi.

Kabul kapısı: Sesli sohbet varsayılan kaydedilmez. 12 dilde ekran
taşması yoktur.

## A13 \| Kapalı beta ve yayın

Planlama görevleri:

- Davetli test grubu, geri bildirim, P0/P1 hata kapısı ve sürüm adayını
  tanımla.

- Mağaza sayfaları, yaş derecelendirmesi, ödeme ve veri bildirimlerini
  kontrol et.

- Yedek geri yükleme, yük ve kesinti tatbikatı planla.

Beklenen belgeler: Beta raporu; Yayın kontrol listesi; İşletim ve destek
prosedürü.

Kabul kapısı: Tüm onaylı özellikler kabul testini geçer. Kritik açık
hata yoktur.

# EK B \| Ayrıntılı bağımlılık ve kontrol takvimi

| Faz                            | Ön koşul                             | Karar kapısı                              |
|--------------------------------|--------------------------------------|-------------------------------------------|
| 0\. Gereksinim dondurma        | Tüm seçimlerin kayıt altına alınması | Kapsam ve çelişki listesi onayı           |
| 1\. Teknik tasarım             | Faz 0                                | Ağ, fizik ve veri sahipliği onayı         |
| 2\. Çekirdek oyun testleri     | Faz 1                                | Hareket, halat ve hasar kabulü            |
| 3\. Online oyun testleri       | Faz 2                                | 2–8 oyuncu ve yeniden bağlanma kabulü     |
| 4\. İçerik ve sosyal sistemler | Faz 3                                | 4 mod, 6 arena ve sosyal akış kabulü      |
| 5\. Ekonomi ve güvenlik        | Faz 4                                | İşlem bütünlüğü ve çocuk güvenliği kabulü |
| 6\. Platform kalite testleri   | Faz 5                                | 12 dil, cihaz ve performans kabulü        |
| 7\. Kapalı beta                | Faz 6                                | P0/P1 hata kalmaması                      |
| 8\. Resmi yayın                | Faz 7                                | Mağaza ve operasyon onayı                 |

# EK C \| Claude ile kod yazmadan önce planlama istemleri (English)

## Requirements audit

Review the approved Tugboat Arena V1.0 scope. Produce a numbered
requirements traceability matrix mapping each feature to a module,
dependency, risk, test case, and release gate. Do not write any code.

## Architecture review

Propose a deployment and component architecture for a Godot 4 client,
one authoritative game server, API services, PostgreSQL, and Redis.
Identify trust boundaries, scaling constraints, data ownership, and
failure recovery. Do not write code.

## Physics specification

Write a testable design specification for hybrid tugboat physics, smart
towing ropes, collisions, environmental interactions, and multiplayer
reconciliation. Include edge cases and measurable acceptance criteria.
Do not write code.

## Social and safety specification

Create a detailed permission matrix and user journeys for guest
accounts, Apple/Google linking, friends, clans, chat, spectators, child
accounts, parental controls, moderation, and data deletion. Do not write
code.

## Release readiness

Create a feature-by-feature acceptance test matrix for iOS, Android, and
Web, including performance, localization, security, purchases, ads,
replay exports, network failure, and store submission. Do not write
code.

# EK D \| Proje yöneticisi için haftalık kontrol rutini

- Pazartesi: önceki haftanın test sonuçlarını, açık hataları ve
  bağımlılıkları gözden geçir.

- Salı–Perşembe: tek iş paketi odağını koru; kapsam dışı önerileri
  değişiklik kaydına al.

- Cuma: kabul kriterlerini doğrula; başarısız maddeler için sorumlu ve
  tekrar test tarihi belirle.

- Her kilometre taşında: bütçe, risk, teknik borç, performans ve çocuk
  güvenliği kontrolünü yenile.

- Resmi yayından önce: bağımsız gerçek cihaz, ağ ve güvenlik testlerini
  tamamla.

# EK E \| Açık kararlar ve varsayımlar

- Tek sunucu fiziksel kapasitesi ölçülmedi; eşzamanlı oyuncu sayısı için
  kesin sayı verilmez.

- Ağ protokolü, sunucu dili ve barındırma sağlayıcısı teknik tasarımda
  seçilecek.

- iOS/Android/Web video dışa aktarma ve sesli sohbet çözümü platform
  testine bağlı.

- Yayın ülkelerine göre çocuk güvenliği ve gizlilik şartları güncel
  resmi gerekliliklerle kontrol edilecek.

- Takvim ve maliyet, haftalık çalışma kapasitesi ve gerçek hizmet
  teklifleri olmadan kesinleştirilemez.
