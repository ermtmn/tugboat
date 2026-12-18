# ADR-0023: İki dil (TR/EN), ülke bayrağı, müzik

- Durum: Kabul
- Tarih: 2026-12-18

## Karar
- **Dil:** Türkçe ve İngilizce. Çeviriler `game/locale/strings.csv` (anahtar = Türkçe metin, sütunlar en/tr). Varsayılan: cihaz bölgesi Türkiye ise Türkçe, başka her ülkede İngilizce. Ayarlar → Dil ile değiştirilir. Bot adları da çevrilir (Poyraz → Mistral …).
- **Bayrak:** Oyuncunun römorkörü cihaz bölgesinin bayrağını taşır (iOS dil-bölge ayarından); botlar farklı ülke bayrakları taşır. Bayraklar `game/assets/flags/` (flag-icons, MIT lisansı, 96×72 PNG).
- **Borda yazısı:** Modele gömülü değil; Godot'da Label3D ile dile göre yazılır ("RÖMORKÖR" / "TUGBOAT"), Türkçe harfler doğru görünür.
- **Yazı boyutları:** Arayüz yazıları tasarım boyutunun %80'i (UiTheme.TEXT_SCALE), en az ~10–11 pt.
- **Müzik:** Lobi için sakin denizci havası (6/8), maç için hareketli tema (4/4, 132 BPM); sentezle üretildi (`tools/sfx/make_music.py`), döngülü OGG. Ayarlar → Müzik ile kapatılır. Motor sesi daha tok bir dizel tıkırtısına çevrildi.

## Ek (18 Aralık 2026 akşam)
- Lobi sade "cam" görünüme geçti: küçük profil hapı, tek satır başlık, simgeli yuvarlak düğmeler, ince zorluk seçici, TR | EN seçici lobide.
- Lobide römorkör parmakla döndürülür (tek parmak), iki parmakla yakınlaştırılır.
- İlk açılışta "Kaptan adın" penceresi çıkar; KAYDET yazı kutusunun yanında (iOS klavyesi örtmesin).
- Ayarlar'dan Grafik kaldırıldı (cihaza göre otomatik).
- Menü müziği yeniden yazıldı: yavaş, yormayan denizci havası (gitar arpeji, yumuşak pad, flüt, uzaktan dalga).
- Halat: kalın örgülü tüp, havada kavis çizen kanca, gevşekken sarkar, gerilince titrer/kızarır.
- **İlk maç eğitim maçıdır:** 3 yavaş ve halat atmayan bot, oyuncu az hasar alır ve batmaz, süre sınırı yok; 7 adımlı yönlendirme (hareket → yaklaş → halat → sar → tehlikeye sürükle → yetenek → bitir), hedef ve tehlike sarı halkayla işaretlenir. Sıralamaya gönderilmez.
