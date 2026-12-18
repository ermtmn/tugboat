# ADR-0022: Mobil oyun tarzı arayüz; testler TestFlight'ta, web sürümü yok

- Durum: Kabul
- Tarih: 2026-12-18
- ADR-0004'teki (web test sürümü) kararın yerine geçer.

## Bağlam
Oyun yalnız mobil olacak; testler telefonda yapılacak. Arayüzün popüler iOS oyunları gibi olması istendi.

## Araştırma (özet)
- Apple HIG "Game controls" / "Designing for games": sık düğmeler ≥ 44 pt, menüler ≥ 28 pt; çentik ve ana çubuk alanından uzak; joystick sol yarıda parmağın değdiği yerde belirsin, dinlenirken solsun; yazı yerine eylemi anlatan simge; görünür + dokunsal (titreşim) + sesli basma durumu; oyunu oynarken öğret; iyi varsayılan ayarlar; arka plana geçince duraklat.
- Clash Royale / Brawl Stars incelemeleri: ana işlevler ekranın alt yarısında, tek elle; lobide ortada karakter, köşelerde gruplanmış düğmeler, büyük sarı "Oyna"; açılır pencereler tam ekran değil (arka plan görünür).
- Mobil UX yazıları: kısa oturumlar, anında geri bildirim, ilerleme hissi (XP/seviye), ilk oturum (onboarding) belirleyici.

## Karar
- Lobi: limanda yüzen seçili römorkör (3D), sol üstte profil/seviye/XP, sağ üstte SIRALAMA ve AYARLAR, sol altta RÖMORKÖRÜN (seçim ekranı aynı sahnenin önünde açılır), sağ altta zorluk ve büyük sarı OYNA.
- Maç: simgeli düğmeler (kanca, sarma, yetenek simgesi) + kısa ad; basınca parlama, ses, titreşim; joystick dinlenirken soluk; ilk 3 maçta bağlamsal ipuçları ve vurgulanan düğme; kamera sarsıntısı; uygulama arka plana geçince duraklama.
- Ses: sentezle üretilmiş efektler (`tools/sfx/make_sfx.py`), motor sesi hıza göre.
- Ayarlar: ses, titreşim, grafik (eski iPhone'larda varsayılan düşük), gizlilik politikası.
- İlerleme: maç başına XP (20 + puan/30), seviye; sonuç ekranında dolan çubuk.
- Uygulama simgesi ve açılış ekranı oyunun römorkörüyle.
- Web sürümü ve GitHub Pages kaldırıldı; GitHub Actions yalnız testleri ve başsız açılış denemesini çalıştırır. Telefonda test Codemagic → TestFlight.
