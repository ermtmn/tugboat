# ADR-0031: Kayalıkta kademeli hasar, hasar göstergeleri, 3-2-1 geri sayım

**Durum:** Kabul edildi (2026-12-20)

## Karar
- **Kayalık hasarı:** Kayalığa değen tekne anında batmaz (ADR-0026 ve ADR-0030'daki "değen batar" kuralının yerine).
  - Darbe: 10 + 3,5 × çarpma hızı (m/s). Aynı tekneye 0,5 s'de bir.
  - Sürtünme: kayaya değdiği sürece saniyede 14.
  - Dayanıklılık biterse tekne batar. Batma, son 5 s içinde iten, çeken ya da su sıkan rakibe yazılır.
  - Diğer hasarlar (çarpışma, mayın, girdap) yine en fazla %10'a kadar düşürür; yalnız kayalık batırır.
- **Hasar göstergeleri:**
  - Can çubuğu yeşil / sarı (%60 altı) / kırmızı (%30 altı).
  - Darbede teknenin üstünde yükselen "-N" sayısı (kaya kırmızı, diğer sarı).
  - %50 altında bacadan duman; %25 altında koyu duman ve kıvılcım.
  - Hasar arttıkça tekne suya gömülür ve başa doğru yatar.
  - Oyuncu ağır hasarlıyken kayalığa çarparsa uyarı çıkar.
- **Geri sayım:** Maç 3-2-1-BAŞLA! ile başlar. Simülasyon bekler; kamera ve deniz canlıdır, sesli ve titreşimli. Otomatik pilotta ve geliştirme çekimlerinde atlanır.

## Sonuç
16 bot maçında ilk batma ortalama ~22 s'de oldu (önce ~10 s), maçlar 1–2,5 dk sürdü. 112 batmanın 111'i bir rakibe yazıldı.
