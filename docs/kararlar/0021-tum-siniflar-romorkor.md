# ADR-0021: Bütün sınıflar römorkör (Catch & Capital tarzı)

- Durum: Kabul
- Tarih: 2026-12-18
- ADR-0019'daki balıkçı teknesi modellerinin yerine geçer.

## Karar
Dört sınıfın hepsi römorkör oldu. Gövde, köprü üstü, direk ve yazılar Catch & Capital'ın resmî tekne kodundan (`G3.serviceBoat`) üretildi; üstüne aynı yapı taşlarıyla römorkör donanımı eklendi: baş itme usturmacası, kıç usturmacası, asılı lastikler, çekme vinci, H babası, çekme kemeri ve iki baca.

| Sınıf | Görünüş |
|---|---|
| Hafif | kırmızı, küçük liman römorkörü |
| Standart | lacivert / sarı |
| Ağır | siyah / turuncu, en büyük gövde |
| Destek | turuncu, köprü üstünde yangın monitörleri |

Üretim betiği: `tools/cc_export/tugs.py`. Oyun kuralları ve çarpışma ölçüleri değişmedi; modeller sınıf ölçüsüne ölçeklenir.
