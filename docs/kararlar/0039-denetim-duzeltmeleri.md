# ADR-0039: Yayın öncesi denetim düzeltmeleri

**Durum:** Kabul edildi (2026-12-23)

- **Maçtan kaçma:** Duraklat → Ana menü / Yeniden başla ile kupa kaybından kaçılabiliyordu. Yarıştayken çıkan sonuncu sayılır
  (`Profile.forfeit`); duraklatma penceresi bedeli yazar. Elenmiş oyuncu "TEKRAR"a basınca gerçek sonucu işlenir (önceden ödülü kayboluyordu).
  Bronz lig, ısınma, eğitim, etkinlik ve geri sayımda bedel yok. Uygulamayı kapatmak cezalandırılmaz (çökme ya da arama olabilir).
- **Saat hilesi:** Günlük ödül, görev ve reklam hakları cihaz tarihini ileri geri alarak yenilenebiliyordu. Geri alınan tarih yeni gün sayılmaz;
  çevrimiçiyken sunucu saati (HTTP `Date`) esas alınır (`Quests.set_server_time`).
- **Reklam kilitlenmesi:** Kapanış olayı hiç gelmezse oyun sessiz ve düğmesiz kalıyordu; ara reklam 90 s, ödüllü 180 s sonra bırakılır.
- **Gölge:** Maç güneşi tek parça (ortogonal) gölge kullanır; çizilen üçgen ~680 bin → ~400 bin.
- **Gölgelendiriciler:** Su jeti, duman ve can çubuğu tek ortak Shader kullanır (`MeshUtil.shader`).
- **Metinler:** Eğitim adımı "2 / 7"den başlıyordu; halat adımının İngilizcesi yoktu; hasar uyarısı darbeyi de kapsar ve en sık 6 s'de bir çıkar;
  "X, Y'i eledi" → "X, Y teknesini batırdı"; kaldırılan özelliklerin metinleri silindi.
