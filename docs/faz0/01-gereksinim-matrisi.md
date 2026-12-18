# Faz 0 — Gereksinim Takip Matrisi

Tugboat Arena V1.0 · Sürüm 0.3 (tek kişilik kapsam) · 14 Aralık 2026

Bu belge, onaylı V1 kapsamındaki her özelliği bir **kimliğe**, **modüle**, **bağımlılığa**, **riske**, **test durumuna** ve **kabul kapısına** bağlar. Kod içermez.

## Nasıl okunur

- **ID:** `R-<iş paketi>-<sıra>` — örn. `R-A03-02`. Kimlikler değişmez; silinen gereksinim "İptal" olarak işaretlenir, numara yeniden kullanılmaz.
- **Modül:** [02-mimari.md](02-mimari.md) içindeki bileşen kodları — `CL` istemci (Godot), `GS` oyun sunucusu, `API` hesap/sosyal/ekonomi servisi, `DB` PostgreSQL, `RD` Redis, `ADM` yönetici paneli, `EXT` dış servis (mağaza, reklam, ses).
- **Risk:** Y = yüksek, O = orta, D = düşük. Yüksek riskli maddeler erken prototiplenir.
- **Faz:** Kabulün yapılacağı faz (EK B'deki 0–8).
- **Öncelik:** **Ç** = çekirdek (o olmadan oyun yok), **S** = standart V1, Tüm maddeler ilk resmi sürüm kapsamındadır ([ADR-0005](../kararlar/0005-tam-kapsam.md)).

## Matris

### A01 · Temel proje ve kalite altyapısı

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A01-01 | Depo yapısı, modül sınırları ve isimlendirme standardı belgelenir | Tümü | — | D | Belge incelemesi | 0 | Ç |
| R-A01-02 | Her karar `docs/kararlar/` altında numaralı karar kaydı (ADR) olarak tutulur | Tümü | R-A01-01 | D | Her PR'da ADR bağlantısı kontrolü | 0 | Ç |
| R-A01-03 | Hata sınıfları P0–P3 tanımlıdır; P0/P1 yayını durdurur | Tümü | — | D | Sınıflandırma örnek seti | 0 | Ç |
| R-A01-04 | Geliştirme / test / üretim ortamları ve sırlar ayrıdır; sırlar depoya girmez — **Değişti:** sunucu yok; Firebase test ve üretim projeleri ayrı | GS, API, DB | R-A01-01 | O | Depoda sır taraması | 1 | Ç |
| R-A01-05 | Her modülün geri dönüş (rollback) prosedürü yazılıdır | GS, API, DB | R-A01-04 | O | Tatbikat (A13) | 7 | S |
| R-A01-06 | Otomatik derleme: Android, iOS (Codemagic); Web yalnız test sürümü | CL | R-A01-04 | Y | Her ana dal birleşmesinde üç platform derlemesi | 1 | Ç |

### A02 · Oynanış, gemi ve kamera

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A02-01 | Dört gemi sınıfı; her biri hız, ivme, dönüş, kütle, halat menzili değerleriyle tanımlı | CL, GS | — | O | Denge tablosu simülasyonu | 2 | Ç |
| R-A02-02 | Sanal joystick → hedef hız/yön; atalet ve dönüş yarıçapı sınıfa göre | CL | R-A02-01 | O | Girdi kayıt/oynatma testi | 2 | Ç |
| R-A02-03 | Klavye/fare (Web) ve gamepad girdisi | CL | R-A02-02 | D | Platform girdi kontrol listesi | 6 | S |
| R-A02-04 | 16:9 yatay, hafif açılı 2.5D görünüm; farklı en-boy oranlarında güvenli alan | CL | — | O | 19.5:9, 4:3, 16:10 ekran testleri | 2 | Ç |
| R-A02-05 | Hibrit kamera: kendi gemini takip + arena sınırı; tüm oyuncular için eşit görüş alanı | CL | R-A02-04 | O | Görüş alanı ölçümü, 8 oyunculu sahne | 2 | Ç |
| R-A02-06 | Sabit buton yerleşimi; sol/sağ el seçeneği | CL | R-A02-02 | D | Kullanılabilirlik testi | 4 | S |
| R-A02-07 | 60 sn eğitimle hareket ve halat öğretilir | CL | R-A02-02, R-A03-01 | O | 5 yeni oyuncuyla gözlemli test | 4 | Ç |

### A03 · Halat, çarpışma ve çevre fiziği

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A03-01 | Akıllı halat: hedefleme önceliği (yakınlık + bakış açısı), menzil, görüş hattı | GS, CL | R-A02-01 | Y | Hedef seçim senaryo seti | 2 | Ç |
| R-A03-02 | Duvar/engel arkasından hedef seçilemez | GS | R-A03-01 | O | Görüş hattı birim senaryoları | 2 | Ç |
| R-A03-03 | Halat durum makinesi: boşta → atış → bağlı → gergin → kopma/bırakma | GS | R-A03-01 | Y | Durum geçiş tablosu kapsama testi | 2 | Ç |
| R-A03-04 | Çoklu halatta toplam kuvvet üst sınırlıdır (sonsuz kuvvet yok) | GS | R-A03-03 | Y | Zincirleme 8 gemi stres testi | 2 | Ç |
| R-A03-05 | Çarpışma hasarı, itme, kütle ve koruma parametreleri moda göre ayarlanır | GS | R-A02-01, R-A05-01 | O | Parametre tablosu karşılaştırma | 4 | Ç |
| R-A03-06 | Çevre nesnesi çekme, kırılma ve zincirleme halat sınırları | GS | R-A03-03 | O | Arena başına nesne senaryoları | 4 | S |
| R-A03-07 | ~~Hibrit fizik: sunucu otoriter; istemci yalnız kendi gemisini tahmin eder~~ **İptal (ADR-0016)** | GS, CL | R-A07-02 | Y | 150 ms gecikme + %2 kayıpta görsel tutarlılık | 3 | Ç |

### A04 · Yetenekler ve geçici güçlendirmeler

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A04-01 | Beş seçilebilir yetenek; süre, bekleme, etki ve görsel uyarı tanımlı | GS, CL | R-A02-01 | O | Yetenek matrisi testi | 4 | Ç |
| R-A04-02 | Tüm yetenekler ilk gün açık; satın alma güç vermez | API, GS | R-A10-01 | D | Ekonomi denetimi | 5 | Ç |
| R-A04-03 | Arena güçlendirmeleri: doğma noktaları, çakışma kuralı, üst sınır | GS | R-A06-01 | O | Dağıtım simülasyonu (1000 maç) | 4 | S |
| R-A04-04 | Dereceli maçta rastgelelik sınırlı (sabit doğma deseni) | GS | R-A04-03, R-A08-03 | O | Dereceli konfigürasyon denetimi | 4 | S |

### A05 · Dört oyun modu ve hayalet sistem

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A05-01 | Dört mod için skor, eleme, uzatma, yeniden doğma ve bitiş kuralları | GS | R-A03-03 | O | Mod kural kitabı senaryoları | 4 | Ç (ilk mod) / S (diğer 3) |
| R-A05-02 | Beraberlik ve kopma durumunda sonuç deterministik | GS | R-A05-01, R-A07-04 | O | Kazanan belirleme matrisi | 4 | Ç |
| R-A05-03 | Elenen oyuncu hayalet gemi olur; çevreyle sınırlı etkileşir, doğrudan hasar vermez | GS, CL | R-A05-01 | O | Hayalet yetki testi | 4 | S |
| R-A05-04 | Takım kombinasyonu puanları; kötüye kullanım sınırı (tekrar eden ortak çekiş puanı azalır) | GS | R-A05-01 | O | Sömürü senaryoları | 4 | S |

### A06 · Altı arena, hava ve haftalık etkinlikler

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A06-01 | Altı fantastik arena; her birinde tehlike yerleşimi ve güvenli alan | CL, GS | R-A03-06 | O | Arena şartnamesi kontrolü | 4 | Ç (ilk arena) / S |
| R-A06-02 | Tehlike başlamadan görsel + sesli uyarı (asgari süre arena şartnamesinde) | CL, GS | R-A06-01 | D | Uyarı süresi ölçümü | 4 | Ç |
| R-A06-03 | Dinamik olaylar: başlangıç / orta / final fazları | GS | R-A06-01 | O | Faz zaman çizelgesi testi | 4 | S |
| R-A06-04 | Atmosfer/hava efektleri; düşük grafik ayarı rekabet üstünlüğü sağlamaz | CL | R-A12-04 | O | Düşük/yüksek kalite görünürlük karşılaştırması | 6 | S |
| R-A06-05 | Haftalık etkinlik rotasyonu sunucudan yapılandırılır (yeni sürüm gerektirmez) — **Değişti:** Firebase Remote Config ile | API, GS | R-A06-03 | D | Yapılandırma değişikliği testi | 4 | S |

### A07 · Online maç ve sunucu

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A07-01 | ~~Tek Avrupa sunucusu; kapasite hedefi yük testiyle belirlenir~~ **İptal (ADR-0016)** | GS, RD | R-A01-04 | Y | Kapasite test planı | 3 | Ç |
| R-A07-02 | ~~Otoriter simülasyon; sabit tick (öneri 30 Hz); istemci tahmini + uzlaştırma~~ **İptal (ADR-0016)** | GS, CL | R-A07-01 | Y | Ağ koşulu emülasyonu | 3 | Ç |
| R-A07-03 | ~~Taşıma katmanı tarayıcıda çalışır (WebSocket; ileride WebRTC veri kanalı)~~ **İptal (ADR-0016)** | GS, CL | R-A07-02 | Y | Web + mobil karışık maç | 3 | Ç |
| R-A07-04 | ~~60 sn yeniden bağlanma; süre dolarsa BOT devralır~~ **İptal (ADR-0016)** | GS | R-A07-02, R-A08-01 | O | Kopma/kurtarma senaryoları | 3 | Ç |
| R-A07-05 | İstemci maç sonucunu veya para bakiyesini belirleyemez — **Değişti:** skor cihazda hesaplanır; sıralama kuralları ve App Check ile sınırlanır (A14) | GS, API | R-A07-02 | Y | Hile senaryoları (sahte paket) | 5 | Ç |
| R-A07-06 | ~~2/4/8 oyunculu maçlar kararlı~~ **İptal (ADR-0016)** | GS | R-A07-02 | O | 2/4/8 oyuncu testleri | 3 | Ç |

### A08 · BOT, eşleştirme ve dereceli lig

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A08-01 | Üç BOT zorluğu; gözlem ve tepki süresi sınırlı (insan üstü değil) | GS | R-A03-03 | O | BOT davranış matrisi | 2 | Ç |
| R-A08-02 | BOT'lar açık etiketli | CL | R-A08-01 | D | Arayüz kontrolü | 4 | Ç |
| R-A08-03 | ~~Eşleştirme: yeni oyuncu yerleştirme, gizli MMR, takım dengeleme, azami bekleme~~ **İptal (ADR-0016)** | API, RD | R-A09-01 | O | Eşleştirme simülasyonu | 4 | S |
| R-A08-04 | ~~Dereceli maçlarda BOT yok; kasıtlı kopma ve sahte maç cezalandırılır~~ **İptal (ADR-0016)** | API, GS | R-A08-03 | O | Adalet test seti | 5 | S |
| R-A08-05 | ~~Dereceli lig kademeleri ve sezon sıfırlama~~ **İptal (ADR-0016)** | API, DB | R-A08-03 | D | Sezon geçiş testi | 5 | S |

### A09 · Hesap, sosyal ve lobi

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A09-01 | Misafir hesap; Apple / Google ile kalıcı hesaba bağlama, veri taşınır — **Değişti:** Firebase anonim giriş; hesap bağlama sonra | API, DB, EXT | R-A01-04 | O | Hesap yolculuk testleri | 4 | Ç |
| R-A09-02 | ~~Arkadaş ekleme ve davet kodu ile özel oda~~ **İptal (ADR-0016)** | API, GS | R-A09-01 | D | Davet kodu testi | 4 | Ç |
| R-A09-03 | ~~Etkileşimli hazırlık lobisi: gemiler hareket eder, hasar yoktur~~ **İptal (ADR-0016)** | GS, CL | R-A07-02 | D | Lobi kural testi | 4 | S |
| R-A09-04 | ~~Yazılı sohbet: hazır mesajlar + filtreli serbest metin~~ **İptal (ADR-0016)** | API, CL | R-A11-01 | O | Filtre ve engelleme testi | 4 | S |
| R-A09-05 | ~~Sesli sohbet: takım/özel oda içi, bas-konuş, anında susturma/engelleme~~ **İptal (ADR-0016)** | EXT, CL | R-A11-01 | Y | Erken prototip + platform testi (A12) | 3 | S |
| R-A09-06 | ~~Sosyal klanlar~~ **İptal (ADR-0016)** | API, DB | R-A09-01 | O | Klan yetki matrisi | 4 | S |
| R-A09-07 | ~~Basit turnuvalar~~ **İptal (ADR-0016)** | API, GS | R-A09-02, R-A08-03 | O | Turnuva akış testi | 4 | S |
| R-A09-08 | ~~Seyirci modu (gecikmeli yayın)~~ **İptal (ADR-0016)** | GS, CL | R-A07-02 | O | Seyirci yetki testi | 4 | S |
| R-A09-09 | Engellenen kullanıcı iletişim kuramaz (sohbet, davet, ping) — **Değişti:** sohbet yok; yalnız sıralamada uygunsuz ad bildirimi | API | R-A09-04 | D | Engelleme senaryoları | 4 | Ç |
| R-A09-10 | ~~Ping sistemi (hızlı işaret)~~ **İptal (ADR-0016)** | CL, GS | R-A07-02 | D | Arayüz testi | 4 | S |

### A10 · Ekonomi, görev ve profil

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A10-01 | XP, oyun parası ve kozmetik envanter; tüm işlemler sunucuda defterlenir — **Değişti:** cihazda tutulur; satın alınan kozmetikler mağazadan geri yüklenir | API, DB | R-A09-01 | Y | Defter tutarlılık testi | 5 | Ç |
| R-A10-02 | Günlük / haftalık görevler | API | R-A10-01 | D | Görev sıfırlama testi | 5 | S |
| R-A10-03 | Ödüllü reklam (yalnız mobil); maç içinde reklam yok | CL, EXT | R-A10-01, R-A11-02 | O | Reklam yerleşim denetimi | 5 | S |
| R-A10-04 | Uygulama içi satın alma yalnız iOS/Android (web'de yok); sunucu tarafı makbuz doğrulama | API, EXT | R-A10-01 | Y | Sandbox satın alma, iade, yinelenen işlem | 5 | S |
| R-A10-05 | Çevrimdışı antrenman sonucu çevrimiçi para kazandırmaz | API, CL | R-A10-01 | D | Çevrimdışı senaryo | 5 | Ç |
| R-A10-06 | Profil, maç sonu istatistikleri, arkadaş rekabeti — **Değişti:** arkadaş rekabeti yerine online sıralama | API, CL | R-A10-01 | D | Ekran şartnamesi kontrolü | 5 | S |

### A11 · Çocuk güvenliği, moderasyon ve analitik

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A11-01 | 12+ genel kitle; yaş kapısı; 13 yaş altında yabancıyla yazılı/sesli sohbet kapalı — **Değişti:** sohbet olmadığından yalnız reklam/satın alma kuralları | API, CL | R-A09-01 | Y | Çocuk hesabı varsayılan testi | 5 | Ç |
| R-A11-02 | Çocuk hesabında kişiselleştirilmiş reklam yok; satın alma ebeveyn iznine bağlı | API, EXT | R-A11-01 | Y | Mağaza politikası kontrol listesi | 5 | Ç |
| R-A11-03 | Raporlama, moderasyon, itiraz akışı — **Değişti:** yalnız sıralama adı bildirimi | API, ADM | R-A09-04 | O | Moderasyon akış testi | 5 | S |
| R-A11-04 | Hesap ve veri silme (uygulama içinden) — **Değişti:** anonim kimlik ve sıralama kaydının silinmesi | API, DB | R-A09-01 | O | Silme ve saklama süresi testi | 5 | Ç |
| R-A11-05 | Yönetici paneli: KPI, A/B test; yetkisiz erişim reddedilir — **Değişti:** Firebase konsolu | ADM, API | R-A01-04 | O | Yetki testi | 5 | S |
| R-A11-06 | Analitik olayları veri sözlüğüne bağlı; kişisel veri asgari | CL, API | R-A11-05 | O | Veri sözlüğü denetimi | 5 | S |

### A12 · Ses, tekrar, dil ve performans

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A12-01 | Arena sesleri, konumsal ses, ses dengesi ayarları | CL | R-A06-01 | D | Ses kontrol listesi | 6 | S |
| R-A12-02 | ~~Sesli sohbet varsayılan olarak kaydedilmez~~ **İptal (ADR-0016)** | EXT | R-A09-05 | D | Gizlilik denetimi | 6 | S |
| R-A12-03 | Tam maç tekrarı (girdi/durum kaydından) ve klip dışa aktarma | GS, CL | R-A07-02 | Y | Platform bazında dışa aktarma testi | 6 | S |
| R-A12-04 | Düşük / orta / yüksek kalite; 30/60 FPS hedefi | CL | — | O | Cihaz test matrisi | 6 | Ç |
| R-A12-05 | 12 dil; RTL desteği; hiçbir dilde ekran taşması yok | CL | R-A01-01 | O | Yerelleştirme kontrol listesi | 6 | S |
| R-A12-06 | Erişilebilirlik: renk körlüğü modu, yazı boyutu, titreşim/ses ayarı | CL | R-A12-04 | D | Erişilebilirlik kontrol listesi | 6 | S |

### A13 · Kapalı beta ve yayın

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A13-01 | Davetli beta grubu ve geri bildirim kanalı | Tümü | Faz 6 | D | Beta raporu | 7 | Ç |
| R-A13-02 | Mağaza sayfaları, yaş derecelendirmesi, veri bildirimleri (App Store, Google Play) | EXT | R-A11-01..04 | O | Yayın kontrol listesi | 8 | Ç |
| R-A13-03 | Yedekten geri yükleme, yük ve kesinti tatbikatı — **Değişti:** Firebase yedeği/dışa aktarımı | GS, API, DB | R-A01-05 | O | Tatbikat raporu | 7 | Ç |
| R-A13-04 | Gizlilik politikası ve destek sayfası azaleasan.com üzerinde | EXT | — | D | Bağlantı kontrolü | 8 | Ç |

### A14 · Online sıralama (ADR-0016, ADR-0017)

| ID | Gereksinim | Modül | Bağımlılık | Risk | Test | Faz | Öncelik |
|---|---|---|---|---|---|---|---|
| R-A14-01 | Maç sonu puanı (sıra, eleme, hasar, hayatta kalma, zorluk çarpanı) | CL | R-A05-01 | O | Puan tablosu senaryoları | 3 | Ç |
| R-A14-02 | Haftalık ve tüm zamanlar listesi; oyuncunun en iyi tek maç puanı | CL, EXT | R-A14-01 | O | Hafta geçişi testi | 3 | Ç |
| R-A14-03 | Oynayan herkes listede; 100'erli sayfalama ve "benim sıram" | CL, EXT | R-A14-02 | O | 10.000 kayıtla sayfalama | 3 | Ç |
| R-A14-04 | Anonim giriş + benzersiz, filtreli ad | CL, EXT | — | D | Ad çakışması ve filtre testi | 3 | Ç |
| R-A14-05 | Veritabanı kurallarıyla skor doğrulama (azami puan, alanlar, 60 s aralık) | EXT | R-A14-01 | Y | Sahte skor gönderme denemeleri | 3 | Ç |
| R-A14-06 | App Check (App Attest / Play Integrity) | CL, EXT | R-A14-04 | O | REST ile deneme | 3 | S |
| R-A14-07 | Çevrimdışı oynanan maçın skoru internet gelince gönderilir | CL | R-A14-02 | D | Uçak modu testi | 3 | S |
| R-A14-08 | Uygunsuz ad bildirimi ve konsoldan silme | CL, EXT | R-A14-04 | D | Bildirim akışı | 3 | Ç |
| R-A14-09 | Ücretsiz plan sınırlarının izlenmesi (indirme, bağlantı) | EXT | R-A14-02 | O | Kullanım paneli kontrolü | 6 | S |

## Özet

- Toplam: **85** gereksinim (76 + A14'te 9). 18'i iptal edildi, 12'si değişti ([ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)).
- Yüksek riskli maddeler (erken prototiplenecek): R-A01-06, R-A03-01, R-A03-03, R-A03-04, R-A03-07, R-A07-01, R-A07-02, R-A07-03, R-A07-05, R-A09-05, R-A10-01, R-A10-04, R-A11-01, R-A11-02, R-A12-03.
- Kararlar: [docs/kararlar](../kararlar/README.md).
