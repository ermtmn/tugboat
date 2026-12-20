# ADR-0032: Tekne seçimi kart düzeni (tasarım B) ve bordada sınıf adı

**Durum:** Kabul edildi (2026-12-20)

## Karar
- **Kart düzeni:** Tekne seçimi, üç taslak arasından (A vitrin, B kartlar, C tersane) seçilen B düzeninde. Dört römorkör yan yana kart olarak görünür.
  - **Her kartta:**
    - Teknenin canlı 3B görüntüsü: kendi küçük SubViewport'u, bir kez çizilir, bayrak ve ad dahil.
    - Sınıf adı ve rol etiketi (HIZLI / DENGELİ / TANK / HALATÇI).
    - Kısa açıklama.
    - Hız, Çekiş, Dayanıklılık ve Halat çubukları. Seçili güçlendirmenin etkisi değerde yeşil "+%" ile görünür.
  - **Seçili kart:** Sarı çerçeve, ışıma ve "SEÇİLİ" rozeti alır.
  - **Alt satır:** 4 güçlendirme düğmesi (ad + kısa etki), "+ her römorkörde su topu" notu ve TAMAM.
- **Bordadaki ad:** Lobide ve kartlarda teknenin bordasında genel "RÖMORKÖR" yerine sınıf adı yazar (STANDART, AĞIR…; İngilizcede LIGHT, HEAVY…). `ModelLib.dress(root, country, hull_name)`. Maçta da her teknenin bordasında kendi adı yazar: botlarda bot adı (Lodos, Poyraz…), oyuncuda kaptan adı (yoksa sınıf adı).
