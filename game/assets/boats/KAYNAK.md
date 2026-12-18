# Tekne modelleri (römorkörler)

Dört sınıfın hepsi römorkördür. Gövde, köprü üstü, direk, radar ve yazılar Azaleasan'ın kendi oyunu **Catch & Capital** (ermtmn/catch-and-capital) içindeki resmî tekne kodundan (`src/ui/ports3d.js`, `G3.serviceBoat`) üretildi; üzerine aynı yapı taşlarıyla (`G3.Geo`) römorkör donanımı eklendi: baş itme usturmacası, kıç usturmacası, asılı lastikler, çekme vinci, H babası, çekme kemeri ve bacalar.

| Dosya | Sınıf | Gerçek ölçü (oyunda ölçeklenir) | Renk |
|---|---|---|---|
| tug_hafif.glb | Hafif | 14,5 × 4,7 m | kırmızı |
| tug_standart.glb | Standart | 16 × 5,7 m | lacivert / sarı |
| tug_agir.glb | Ağır | 21 × 6,9 m | siyah / turuncu |
| tug_destek.glb | Destek | 16 × 5,25 m | turuncu, yangın monitörlü |

Dokular Catch & Capital'ın kullandığı Poly Haven dokularıdır (CC0 1.0).
Yeniden üretmek için: `cc_export/tugs.py tug_hafif tug_standart tug_agir tug_destek` (Catch & Capital sayfası başsız Chrome'da açılır, model three.js GLTFExporter ile `.glb` olarak kaydedilir).
