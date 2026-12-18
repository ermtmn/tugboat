# ADR-0012: Barındırma: aşamalı, ilk etap ücretsiz

- **Tarih:** 18 Aralık 2026
- **Durum:** İptal (ADR-0016)
- **İlgili gereksinimler:** R-A07-01

## Bağlam
İlk etabın ücretsiz olması istendi.

## Karar
**Faz 2:** sunucu yok (çevrimdışı prototip; web test GitHub Pages, iOS Codemagic ücretsiz kota, ses LiveKit ücretsiz plan). **Faz 3 (online testler):** önce Oracle Cloud Always Free (Ampere A1, 2 OCPU / 12 GB) denenir; kapasite bulunamaz ya da yetmezse Hetzner CX33 (~8,5 €/ay). **Yayın:** Hetzner Almanya, ayrılmış işlemcili sunucular.

## Sonuçlar
Oracle ücretsiz katmanı ARM işlemcili; Godot sunucu derlemesinin ARM'da çalışması Faz 3 başında doğrulanır. Ücretsiz katman kuralları Oracle tarafından değiştirilebilir; kalıcı yayın için güvenilmez.
