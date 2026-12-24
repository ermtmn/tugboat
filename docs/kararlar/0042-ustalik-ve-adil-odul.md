# ADR-0042: Duran oyuncu kazanmasın, ustalık ödüllensin

**Durum:** Kabul · 24 Aralık 2026 (kullanıcı 1–6. önerileri onayladı)

| Karar | Uygulama |
|---|---|
| Duran oyuncu | 5 s dümen tutmayan oyuncuya bütün rakipler yönelir (`IDLE_BAIT`), ×2,5 hasar alır. Hiç hasar vermeyen ya da sürenin %25'inden az dümen tutan, ilk 3'e girse de 5. sıra ödülü alır (`reward_rank`); görünen sıra değişmez |
| Savurma | Oyuncunun BIRAK ile savurduğu tekne kayaya çarpınca ×2 hasar (yalnız oyuncu) |
| Halattan kurtulma | Ritimli çırpınma seri yapar, en çok +%80 hız (yalnız oyuncu) |
| Çekerken hasar | Rakip çeken oyuncu kayadan ×0,42 hasar alır: oyuncu hasarının ~%60'ı buradan geliyordu |
| Rakip gücü | `Economy.bot_curve`: kupayla kesintisiz artar, lig sınırında sıçramaz. Üst üste ilk 2'ye girende destek azalır, rakip hafif güçlenir |
| Halat düğmesi | Kanca havadayken ikinci basış yok sayılır |
| Kaya uyarısı | `EdgeWarn`: hızla yaklaşırken o kenar kızarır, hafif titreşim |
| Daralan alan | Son 40 s ya da (30. saniyeden sonra) 3 tekne kalınca; dışarıda 9 hasar/s |

## Ölçüm (aynı sanal oyuncular, eski ve yeni sürüm)
| | Eski | Yeni |
|---|---|---|
| Hiç dokunmayan, Altın: ilk 3 | %100 (15) | %7 (13) |
| Acemi, Gümüş: ilk 30 s'de batma | %21 (23) | %0 (23) |
| Deneyimli, Altın: ilk 3 / kazanma | %65 / %21 (23) | %82 / %30 (23) |
| Normal, Altın: ilk 3 / kazanma | %39 / %17 (23) | %65 / %8 (23) |
| Yakında rakip olan süre | %47 | alan daralınca %90, maç geneli %47 |

**Düzeltme:** İlk raporda "ustalık işe yaramıyor" denmişti. Bunun bir bölümü sanal oyuncunun hatasıydı: deneyimli tip
çekerken kayaya çok geç dönüyordu. Düzeltilmiş oyuncu eski sürümde de yeni hesapla %44 kazanıyor (yeni: %44).
Ustalık kazanımı asıl Altın ve üstünde görülüyor. Kazanma yüzdelerindeki küçük farklar bu örnekte rastlantı olabilir.
