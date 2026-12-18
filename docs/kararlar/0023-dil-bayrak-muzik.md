# ADR-0023: İki dil (TR/EN), ülke bayrağı, müzik

- Durum: Kabul
- Tarih: 2026-12-18

## Karar
- **Dil:** Türkçe ve İngilizce. Çeviriler `game/locale/strings.csv` (anahtar = Türkçe metin, sütunlar en/tr). Varsayılan: cihaz bölgesi Türkiye ise Türkçe, başka her ülkede İngilizce. Ayarlar → Dil ile değiştirilir. Bot adları da çevrilir (Poyraz → Mistral …).
- **Bayrak:** Oyuncunun römorkörü cihaz bölgesinin bayrağını taşır (iOS dil-bölge ayarından); botlar farklı ülke bayrakları taşır. Bayraklar `game/assets/flags/` (flag-icons, MIT lisansı, 96×72 PNG).
- **Borda yazısı:** Modele gömülü değil; Godot'da Label3D ile dile göre yazılır ("RÖMORKÖR" / "TUGBOAT"), Türkçe harfler doğru görünür.
- **Yazı boyutları:** Arayüz yazıları tasarım boyutunun %80'i (UiTheme.TEXT_SCALE), en az ~10–11 pt.
- **Müzik:** Lobi için sakin denizci havası (6/8), maç için hareketli tema (4/4, 132 BPM); sentezle üretildi (`tools/sfx/make_music.py`), döngülü OGG. Ayarlar → Müzik ile kapatılır. Motor sesi daha tok bir dizel tıkırtısına çevrildi.
