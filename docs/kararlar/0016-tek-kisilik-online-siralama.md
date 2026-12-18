# ADR-0016: Kapsam değişikliği: tek kişilik oyun + online sıralama

- **Tarih:** 18 Aralık 2026
- **Durum:** Kabul
- **İlgili gereksinimler:** Tüm matris

## Bağlam
Online oyun ve sesli sohbet sürekli çalışan ücretli sunucu gerektiriyor; ilk etabın ücretsiz olması isteniyor.

## Karar
Oyun **tek kişiliktir**: oyuncu botlara karşı oynar (4 mod, 6 arena, 3 zorluk). **Online maç, sesli/yazılı sohbet, arkadaş, klan, oda, seyirci, turnuva, dereceli lig kaldırılır.** Yalnız **sıralama listesi online**dır ve oynayan herkes listede görünür. Ayrıntı: [06-tek-kisilik-ve-online-siralama](../faz1/06-tek-kisilik-ve-online-siralama.md).

## Sonuçlar
Sunucu yok, işletme maliyeti 0 €. ADR-0003, 0005, 0008, 0010, 0011, 0012 bu kararla iptal edilir ya da daralır. Fizik cihazda çalışır; skor cihazda hesaplandığı için hile önleme sınırlıdır.
