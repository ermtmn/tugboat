# Faz 1 — Fizik Kural Kitabı

Tugboat Arena V1.0 · Sürüm 0.2 · 18 Aralık 2026 (prototip uygulandı: `game/scripts/sim/`, testler: `game/tests/run_tests.gd`)
İlgili gereksinimler: R-A02-01..05, R-A03-01..07, R-A04-01, R-A05-03

Bu belge kod içermez. Tüm sayılar **başlangıç değeridir**; Faz 2 prototipinde oynanarak ayarlanır, değişiklikler bu belgede sürüm numarasıyla kaydedilir.

## 1. Temel varsayımlar

| Konu | Karar |
|---|---|
| Birim | 1 birim = 1 metre, süre saniye, kütle ton (t) |
| Simülasyon düzlemi | Fizik **2D düzlemde** (deniz yüzeyi) hesaplanır; görüntü 2.5D çizilir. Dalga, yükseklik, batma görseldir, fiziğe girmez |
| Otorite | Tüm fizik **cihazda** çalışır ([ADR-0016](../kararlar/0016-tek-kisilik-online-siralama.md)); önceki karar sunucudaydı |
| Zaman adımı | Fizik 60 Hz, oyun mantığı (tick) 30 Hz: her tick'te 2 fizik adımı |
| Motor | Godot 2D fizik (çarpışma ve temas); tekne itişi, sürtünme ve halat kuvveti kendi kurallarımızla uygulanır |
| Arena boyutu | 8 oyunculu arena yaklaşık 120 × 68 m (16:9); 2–4 oyunculu modlarda alan daralır |

## 2. Gemi sınıfları

| Değer | Hafif | Standart | Ağır | Destek |
|---|---|---|---|---|
| Rol | Hızlı, kaçar, rahatsız eder | Her işi orta düzeyde yapar | İter, çeker, dayanır | Uzun halat, takımı kurtarır |
| Kütle (t) | 1,0 | 1,5 | 2,5 | 1,3 |
| Azami hız (m/s) | 14 | 11 | 8 | 10 |
| İvme (m/s²) | 10 | 7 | 4,5 | 6 |
| Dönüş hızı (°/s, tam hızda) | 140 | 110 | 75 | 120 |
| Can (HP) | 80 | 100 | 140 | 90 |
| Halat menzili (m) | 18 | 20 | 16 | 26 |
| Halat çekiş gücü (Fmax, kN) | 8 | 10 | 14 | 9 |
| Sarma hızı (m/s) | 5 | 4 | 3 | 5 |
| Halat bekleme süresi (s) | 2,0 | 2,5 | 3,0 | 1,5 |
| Çarpışma gövdesi *(v0.3: tekne modellerine göre)* | 6,8 × 2,2 m | 7,3 × 2,6 m | 9,7 × 3,2 m | 7,3 × 2,4 m |

Denge hedefi: Dört sınıfın her biri, eşit beceride rakiplere karşı 1.000 BOT maçında **%22–28** kazanma oranı göstermeli. Bu aralığın dışına çıkan sınıf ayarlanır.

Kozmetikler (görünüm, renk, iz efekti) bu değerlerin hiçbirini değiştirmez (R-A04-02).

## 3. Hareket

1. **Girdi:** Sanal joystick bir yön ve bir güç (0–1) verir. Klavye/gamepad aynı iki değere çevrilir.
2. **Hedef yön:** Gemi burnunu joystick yönüne, sınıfın dönüş hızıyla çevirir. Durgun haldeyken dönüş hızı %35'e düşer; teknenin yerinde dönmesi yavaş ama mümkündür.
3. **İtiş:** Burun yönüne `güç × ivme × kütle` kadar itiş uygulanır. Burun ile hedef yön arasındaki açı 90°'yi aşarsa itiş yarıya iner (önce dön, sonra git).
4. **Sürtünme:**
   - İleri yönde hafif: hız azami hıza dayanınca durur.
   - Yana doğru güçlü (salma etkisi): yan kayma hızı her saniye %85 azalır. Bu, teknenin araba gibi kaymasını önler ama çarpışmada yana itilmesine izin verir.
5. **Geri vites yok.** Joystick bırakılınca gemi yaklaşık 2 saniyede durur.
6. **Hız üst sınırı:** Halat çekişi veya çarpışma geminin hızını azami hızın 2 katına kadar çıkarabilir, daha fazla değil.

Kabul: Yeni oyuncu 60 saniyelik eğitimde "dön – git – dur" akışını tamamlar (R-A02-07).

## 4. Akıllı halat

### 4.1 Hedef seçimi
Halat düğmesine basıldığında sunucu hedefi şöyle seçer:

1. Aday: menzil içindeki rakip gemiler, takım arkadaşları (Destek sınıfı ve kurtarma için) ve çekilebilir çevre nesneleri.
2. **Görüş hattı:** Gemiden hedefe çizilen çizgi duvar, kaya gibi sabit bir engele değiyorsa aday elenir (R-A03-02).
3. **Ön koni:** Burnun ±60° önündeki adaylar tercih edilir. Koni içinde aday yoksa ±120°'ye genişlenir; arka 120° hiçbir zaman hedeflenmez.
4. **Puan:** `0,6 × (mesafe / menzil) + 0,4 × (açı / 60°)`. En düşük puanlı aday seçilir.
5. Eşitlik olursa önce rakip, sonra en düşük canlı hedef, sonra en küçük oyuncu numarası seçilir (deterministik).
6. Uygun aday yoksa halat boşa atılır (görsel atış) ve **1 saniyelik** kısa bekleme başlar.
7. Sis yeteneğindeki gemiler hedeflenemez (bkz. §7).

### 4.2 Durum makinesi

```mermaid
stateDiagram-v2
  [*] --> Hazir
  Hazir --> Atis: düğme + hedef var
  Hazir --> KisaBekleme: düğme + hedef yok
  Atis --> Bagli: kanca hedefe ulaştı (≤ 0,4 s)
  Atis --> Bekleme: hedef görüşten çıktı / sise girdi
  Bagli --> Gergin: mesafe > halat boyu
  Gergin --> Bagli: mesafe ≤ halat boyu
  Bagli --> Birakildi: oyuncu bıraktı / 10 s doldu
  Gergin --> Koptu: kopma koşulu
  Bagli --> Koptu: hedef elendi / halat kesici
  Birakildi --> Bekleme
  Koptu --> Bekleme
  KisaBekleme --> Hazir: 1 s
  Bekleme --> Hazir: sınıfın bekleme süresi
```

- **Atış:** Kanca 60 m/s hızla gider, en uzun 0,4 s sürer. Yoldaki engel kancayı durdurur.
- **Bağlı:** Halat boyu (L) bağlanma anındaki mesafedir (en az 4 m). Halat gevşekken kuvvet yoktur.
- **Gergin:** Mesafe L'yi aşınca iki uca kuvvet uygulanır (§4.3).
- **Sarma:** Sarma düğmesi basılı tutulurken L, sınıfın sarma hızıyla kısalır (en az 4 m). Oyunun temel "çekme" hareketi budur. *(v0.2)* Halat zaten 0,3 m'den fazla gerginse vinç durur; böylece sarma tek başına halatı koparmaz.
- **Bırakma:** Oyuncu istediği an bırakır. Halat en çok 10 s bağlı kalır, sonra kendiliğinden bırakılır.

### 4.3 Halat kuvveti
- Yay + sönüm: `F = 40 kN/m × (mesafe − L) + 6 kN·s/m × (uzaklaşma hızı)`.
- F, halatı atan geminin **Fmax** değeriyle sınırlanır.
- Kuvvet iki uca eşit ve zıt uygulanır; hafif olan daha çok hareket eder.

### 4.4 Kopma koşulları
Halat şu durumlarda kopar:
1. *(v0.2)* Yay kuvveti talebi 0,75 saniye boyunca kesintisiz **Fmax'ın 1,5 katını** aştıysa (aşırı yük: hedef, çekenden güçlü kaçıyor ya da gemi sıkışmış).
2. Mesafe, menzilin 1,6 katını aştıysa.
3. Halat çizgisi 1 saniyeden uzun süre sabit bir engelden geçtiyse.
4. Bağlı olunan gemi elendiyse ya da halat kesici kullandıysa.
5. Atan gemi elendiyse.

### 4.5 Çoklu halat sınırları (R-A03-04)
- Her geminin aynı anda **bir** giden halatı olabilir. Gelen halat sayısı sınırsızdır.
- Bir gemiye gelen halatların **toplam** kuvveti **20 kN** ile sınırlanır (en güçlü sınıfın Fmax'ının ~1,4 katı). Aşılırsa tüm gelen kuvvetler orantılı olarak küçültülür. Böylece 7 gemi bir gemiye halat atsa bile sonsuz kuvvet oluşmaz.
- Zincir (A → B → C) serbesttir. Çevre nesnesi zincirlerinde en çok 3 halka hesaba katılır.
- Bir gemi kendine ya da kendi taşıdığı nesneye halat atamaz.

## 5. Çarpışma ve hasar

| Olay | Kural |
|---|---|
| Gemi–gemi | Çarpışma yönündeki bağıl hız `v` (m/s). Hasar = `4 × max(0, v − 3) × 2 × m_karşı / (m_kendi + m_karşı)` HP |
| Burun avantajı | Teması burnunun ön 60°'lik bölümüyle yapan gemi aldığı hasarı yarıya indirir (mahmuzlama ödüllendirilir) |
| Gemi–duvar | Hasar = `2 × max(0, v − 4)` HP |
| Hasar sonrası koruma | Aynı iki gemi arasında 0,5 s içinde tekrar hasar hesaplanmaz (titreşimden çift hasar olmaz) |
| İtme | Fizik motorunun çarpışma tepkisi; esneklik 0,3 (tekneler hafif seker) |
| Doğma koruması | Yeniden doğan gemi 2 s hasar almaz, halatla hedeflenemez |
| Moda göre çarpan | Her mod hasar çarpanını (0,5–1,5) kendi kural kitabında belirler (R-A03-05) |
| Eleme | HP 0 olunca gemi elenir; kendisine ve kendisinden giden tüm halatlar kopar |

Örnek: 11 m/s ile giden Standart gemi, durgun bir Hafif gemiye yandan çarparsa (v = 11):
- Hafif gemi: `4 × 8 × 2 × 1,5 / 2,5` = **38,4 HP** hasar alır.
- Standart gemi teması burnuyla yaptığı için `4 × 8 × 2 × 1,0 / 2,5 × 0,5` = **12,8 HP** hasar alır.

## 6. Çevre nesneleri

| Nesne | Kütle | Çekilir mi | Kırılır mı | Etki |
|---|---|---|---|---|
| Şamandıra | 0,3 t | Evet | Hayır | Engel; halatla savrulup rakibe çarptırılabilir |
| Mavna / konteyner | 3,0 t | Evet | Hayır | Ağır engel; çekilerek geçit kapatılabilir |
| Ahşap iskele parçası | Sabit | Hayır | Evet (60 HP) | Kırılınca yeni geçit açılır |
| Mayın | Sabit | Evet (0,5 t) | Temas edince patlar | 6 m yarıçapta 30 HP hasar + dışarı itme |
| Arena tehlikeleri | — | — | — | Her arenanın şartnamesinde; başlamadan uyarı zorunlu (R-A06-02) |

Çevre nesnesine çarpma hasarı gemi–gemi formülüyle hesaplanır; sabit nesneler sonsuz kütleli sayılır.

## 7. Yeteneklerin fiziksel etkileri (başlangıç değerleri)

Ayrıntılı yetenek matrisi Faz 4'te (A04) yazılacak. Burada yalnız fiziğe dokunan kısımlar var. Oyuncu maç öncesi 5 yetenekten birini seçer.

| Yetenek | Etki | Süre | Bekleme |
|---|---|---|---|
| Turbo | Azami hız ve ivme +%60 | 2,5 s | 12 s |
| Usturmaça kalkanı | Alınan çarpışma hasarı −%70 | 3 s | 15 s |
| Çapa | Kütle ×4, hareket edemez; gelen halatlar onu taşıyamaz | 2 s | 14 s |
| Halat kesici | Kendisine bağlı tüm halatları koparır; 1 s boyunca hedeflenemez | anlık | 10 s |
| Sis | Halatla hedeflenemez; rakip ekranında yarı saydam görünür | 3 s | 16 s |

## 8. Hayalet gemiler (R-A05-03)
- Elenen oyuncu, mod izin veriyorsa hayalet olur.
- Hayalet gemiler gemilerden ve mermilerden geçer. Yalnız çevre nesnelerine halat atabilir, Fmax'ın %50'siyle.
- Hayaletler doğrudan hasar veremez. Çektikleri nesnenin çarpması hasar verir, ama bu hasar %50 azaltılır.
- Hayaletler güçlendirme alamaz, yetenek kullanamaz.

## 9. Ağ ile ilişkisi — **İPTAL** (ADR-0016, oyun tek kişilik)
- İstemci yalnız **kendi gemisinin hareketini** tahmin eder (§3 kuralları istemcide de çalışır).
- Halat hedef seçimi, kuvvetler, hasar ve kopma yalnız sunucuda hesaplanır. İstemci atış animasyonunu önceden başlatabilir ama bağlanma sunucunun onayıyla olur.
- Sunucu ile istemci tahmini arasında 0,5 m'den küçük fark 100 ms içinde yumuşatılır; büyük fark anında düzeltilir.

## 10. Sınır durumları ve kabul testleri

Otomatik testler her `game/` değişikliğinde GitHub Actions'ta çalışır; biri kalırsa web sürümü güncellenmez. F-T14 (denge) uzun sürdüğü için elle çalıştırılır: `--balance`.

| Test | Senaryo | Beklenen |
|---|---|---|
| F-T01 | Hedef duvarın tam arkasında, menzil içinde | Hedef seçilmez (R-A03-02) |
| F-T02 | 7 gemi aynı Hafif gemiye halat atıp sarıyor | Hafif gemiye gelen toplam kuvvet ≤ 20 kN; hızı ≤ 28 m/s |
| F-T03 | A→B→C→D zinciri, hepsi sarıyor | Simülasyon kararlı; hiçbir gemi duvarın içinden geçmez |
| F-T04 | İki gemi birbirine aynı tick'te halat atıyor | İki halat da bağlanır; kuvvetler toplanır, sınır aşılmaz |
| F-T05 | Halatlı gemi tam o tick'te eleniyor | Halat aynı tick'te kopar; hayalete halat kalmaz |
| F-T06 | Gemi köşeye sıkışmış, iki taraftan çekiliyor | Duvar içine girmez; 0,75 s aşırı yükte halat kopar |
| F-T07 | İki gemi 0,5 s içinde 5 kez temas ediyor | Tek hasar uygulanır |
| F-T08 | Tam hızda kafa kafaya iki Ağır gemi | Her biri `4 × 13 × 2 × 0,5 × 0,5 = 26` HP alır (çift burun; ölçülen 25,6) |
| F-T09 | Sis açıkken halat atılıyor | Sisli gemi aday listesinde yok |
| F-T10 | Halat atılırken hedef sise giriyor | Atış iptal, bekleme başlar |
| F-T11 | Çapa açıkken 3 rakip çekiyor | Gemi 2 s boyunca 0,5 m'den fazla yer değiştirmez |
| F-T12 | ~~150 ms gecikme + %2 paket kaybı~~ | İptal (ADR-0016) |
| F-T13 | Aynı girdi kaydı aynı cihazda iki kez oynatılıyor | Aynı sonuç (tekrar ve hata ayıklama için) |
| F-T14 | 1.000 BOT maçı, sınıf başına | Kazanma oranı %22–28 |
