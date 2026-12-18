# ADR-0018: Yalnız mobil; hazır 3D modeller (Kenney, CC0)

- **Tarih:** 18 Aralık 2026
- **Durum:** Kabul
- **İlgili gereksinimler:** R-A02-04, R-A02-06, R-A12-04, R-A13-02

## Bağlam
İlk prototipin elle çizilmiş görselleri yetersiz bulundu; oyunun yalnız mobilde yayınlanacağı netleşti.

## Karar
- Oyun **yalnız iOS ve Android** içindir, yatay ekran (sensör yönlü). Web sürümü yalnız test aracıdır ([ADR-0004](0004-web-yalniz-test.md)); klavye desteği yalnız test kolaylığı için kalır, arayüzde gösterilmez.
- Arayüz mobil oyun tarzındadır: büyük dokunma alanları, tıknaz düğmeler, Baloo 2 yazı tipi (OFL), güvenli alan (çentik) payı, duraklat menüsü, titreşim.
- 3D modeller hazır alınır: **Kenney Watercraft Kit 2.1 (CC0)**. Sınıflar: Hafif = boat-tug-b, Standart = boat-tug-a, Ağır = boat-tug-c, Destek = boat-tow-a. Şamandıra, konteyner, kaya ve iskele de aynı paketten.

## Sonuçlar
Lisans dosyaları `game/assets/kenney/LICENSE-Kenney.txt` ve `game/assets/fonts/OFL.txt`. Gerekirse ileride ücretli/özel modellerle değiştirilir; görüntü katmanı simülasyondan ayrı olduğu için oyun kuralları etkilenmez.
