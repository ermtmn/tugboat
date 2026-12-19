# ADR-0030: U şeklinde kayalık, çekip savurma, su topu ve 4 güçlendirme

**Durum:** Kabul edildi (2026-12-19)

## Bağlam
Oyuncu geri bildirimi:
- Liman içine dağılmış kayalar dağınık duruyordu.
- Halat çok kolay kopuyordu; rakibi halatla kayalığa götürmek mümkün değildi.
- SAR düğmesi gereksizdi.
- Yeteneklerin (kalkan, çapa, kesici, sis) ne işe yaradığı anlaşılmıyordu.

## Karar
- **Kayalık:** Rıhtım önü ile batı ve doğu mendirek dipleri boyunca U şeklinde tek parça taş dolgu var. Liman ağzı (güney) açık.
  - Simülasyon: `SimWorld.reef_band()`, 3,2 m genişliğinde, sık dizilmiş çemberlerle. Değen tekne batar (ADR-0026).
  - Görüntü: `Riprap`. Su altında taş set, üstünde iri bloklar, C&C "rock" dokusu ve iç kenarda köpük çizgisi.
- **Halat:**
  - Bağlanınca vinç kendiliğinden çeki boyuna sarar; SAR düğmesi kaldırıldı.
  - Aşırı yükten ve kaya arkasında kalmaktan kopma yok. Halat 14 s sonra ya da menzilin 2,6 katında çözülür.
  - Yakalanan teknenin motoru %15 güçte kalır, su direnci %40'a iner. Çeken römorkör halat kuvvetinin %35'ini hisseder.
  - Böylece rakip çekilip götürülebilir: kayalığa doğru hızlanıp ~15 m kala dümeni yana kırınca çekilen tekne savrulup kayalığa çarpar (F-T18).
  - Halatı bırakınca bağlı tekne 1,4 s dümen tutmaz, hızıyla kayar (savurma).
- **Su topu:** Her römorkörde sabit ikinci düğme (1,8 s etkin, 7 s bekleme). Görüntü `WaterJet`: gölgelendiricili kavisli hüzme, sis, sıçrama ve köpük. Hüzme önündeki ilk gövdede biter.
- **Güçlendirmeler:** Tekne seçiminde biri seçilir. Etki doğrudan sınıf değerlerine uygulanır (`ShipClasses.stats`). Seçim ekranında çubuklar ve "+%" artış gösterilir.
  - Zırhlı gövde: +%35 dayanıklılık, kütle ×1,2
  - Güçlü motor: +%15 azami hız, +%25 hızlanma
  - Güçlü vinç: +%35 çekme gücü, ×1,4 sarma
  - Uzun halat: +%30 menzil, ×0,7 halat bekleme
- **Eski yetenekler:** Kalkan, çapa, kesici ve sis kaldırıldı.
- **Botlar:** Çekerken aynı manevrayı yapar. Hedef kayalığa doğru savrulurken halatı bırakır.
- **Eğitim maçı:** Oyuncu kayalıktan seker, batmaz.

## Sonuç
16 bot maçında batmaların ~%95'i bir rakibe yazıldı (kazayla batma az). Maç süresi çoğunlukla 50–180 s.
