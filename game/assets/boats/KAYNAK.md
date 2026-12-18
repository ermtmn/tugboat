# Tekne modelleri

Bu modeller Azaleasan'ın kendi oyunu **Catch & Capital** (ermtmn/catch-and-capital) içindeki prosedürel tekne kodundan (src/ui/g3d.js, `G3.boat`) üretilip GLB olarak dışa aktarıldı.

| Dosya | Catch & Capital tekne ailesi | Tugboat Arena sınıfı |
|---|---|---|
| kompozit.glb | Kompozit hızlı balıkçı (8 m) | Hafif |
| yengecci.glb | Yengeç ve sepet teknesi (7 m) | Standart |
| trol.glb | Dip trolü teknesi (14 m) | Ağır |
| kucukgirgir.glb | Küçük gırgır (12 m) | Destek |

Teknelerdeki dokular Catch & Capital'ın kullandığı Poly Haven dokularından gelir (CC0 1.0); ayrıntı: Catch & Capital `THIRD_PARTY.md`.
Yeniden üretmek için: Catch & Capital sayfası tarayıcıda açılır, `REIS.g3d.boat(id)` çıktısı three.js GLTFExporter ile `.glb` olarak kaydedilir.
