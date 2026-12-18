# ADR-0003: Ağ taşıması: WebSocket, sunucu otoriter

- **Tarih:** 14 Aralık 2026
- **Durum:** İptal (ADR-0016)
- **İlgili gereksinimler:** R-A07-02, R-A07-03

## Bağlam
Tarayıcı UDP açamaz; testler tarayıcıda yapılacak.

## Karar
Oyun trafiği **WebSocket** (TLS) üzerinden; sunucu otoriter, 30 Hz tick, istemci yalnız kendi gemisini tahmin eder.

## Sonuçlar
Web test sürümü ve mobil aynı sunucuya bağlanabilir. Yayında web kapansa da taşıma değişmez.
