# ADR-0037: 2 dakikalık maç, rakibin son darbesi batırır

**Durum:** Kabul edildi (2026-12-20)

- Maç süresi 240 s → **120 s** (`SimWorld.TIME_LIMIT`).
- Önceden kayalık dışındaki hasar dayanıklılığı %10'un altına indirmiyordu; gücü bitmiş tekneye çarpmak bir şey yapmıyordu.
  Artık **bir rakibin darbesi** (çarpışma, ya da onun ittiği/çektiği tekneyle mayın) son darbe olabilir ve eleme vurana yazılır.
  Sahipsiz hasar (girdap, kimsenin itmediği mayın) yine %10'da durur. Kayalık her zaman batırır.
- Süre bitince sıralama: önce eleme sayısı, sonra kalan dayanıklılık **yüzdesi** (mutlak can değil).
- Denge (bot maçları): Ağır kütle 2,5 → 2,1, can 140 → 125; Hafif kütle 1,0 → 1,1, can 80 → 92.
  40 maçlık bot denemesinde Ağır'ın kazanma payı %70 → %45'e indi.
- Teknelerin üstündeki "BOT" etiketi kaldırıldı; rakipler yalnız adıyla görünür.
- Lobideki akaryakıt tabelası Türkçe dışındaki dillerde "FUEL" (`ModelLib.localize_signs`).
