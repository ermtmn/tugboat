# ADR-0033: Geniş liman, yakın kamera, küçük harita, halattan kurtulma, halat engeli, halat ikonu

**Durum:** Kabul edildi (2026-12-20)

## Karar
- **Geniş liman:** C&C büyük liman kurucusu genişlik HW 56 yerine 70 ile dışa aktarıldı; mendirek dipleri ve ağız 12 m güneye uzadı.
  - Yöntem: `ports3d.js` geçici olarak değiştirildi, sonra geri alındı; C&C deposunda değişiklik yok.
  - Havuz 111×54,5 m'den 139×66,5 m'ye çıktı (`SimWorld.ARENA`, `HARBOR_HW`, `CENTER`).
  - Doğuş halkası, şamandıra, mavna, mayın ve girdap yerleri ölçeklendi; kayalık şerit `REEF_SOUTH_END` 35'e uzadı.
- **Kamera:** Takip kamerası yaklaştırıldı (36/30 → 26/21 m).
- **Küçük harita:** Sağ üstte, duraklatın solunda (`Minimap`). Gösterdikleri:
  - kayalık U şeridi, mayınlar, mavnalar, halatlar, girdap uyarısı
  - tekneler: oyuncu sarı ok, botlar kendi renginde, hayaletler soluk; %30 altındaki botlar yanıp söner
- **Halattan kurtulma:** Halatla yakalanan, joystick'i sağa-sola sallar. Her yön değişimi "kurtulma" göstergesini doldurur, gösterge yavaşça boşalır. Gösterge dolunca halat kopar ve 2,5 s yeniden yakalanamaz.
  - Ölçü: yön değişimi başına radyan × 0,045, saniyede 0,12 boşalma. Hızlı sallamayla ~2–3 s, yavaşla ~4–5 s sürer.
  - Joystick'i sabit tutan kurtulamaz (F-T22).
  - Botlar zorluğa göre tepki gecikmesiyle çırpınır.
  - Ekranda kırmızı "HALATA YAKALANDIN! Joystick'i sağa-sola salla" kutusu ve dolum çubuğu çıkar; joystick nabız gibi atar.
  - Halat oyuncuya bağlanınca güçlü titreşim (220 ms) ve sarsıntı olur; kurtulunca "KURTULDUN!" yazar.
- **Halat engeli:** Bağlı halat, iki gövde arasında başka teknelerin içinden geçemeyeceği bir engeldir. Dayanan tekne geri seker; tepkinin bir kısmı halatın uçlarına gider (F-T23).
- **Halat ikonu:** Eğik telli, bükülü halat ve ucunda ilmik (eski kanca yerine).

## Sonuç
16 bot maçında ilk batma ortalama ~24 s'de oldu, maçlar 1,5–4 dk sürdü. Batmaların tamamı bir rakibe yazıldı.
