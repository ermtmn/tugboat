# ADR-0010: Sesli sohbet servisi: LiveKit

- **Tarih:** 18 Aralık 2026
- **Durum:** İptal (ADR-0016)
- **İlgili gereksinimler:** R-A09-05, R-A12-02

## Bağlam
[04-sesli-sohbet](../faz1/04-sesli-sohbet.md) karşılaştırması.

## Karar
Sesli sohbet **LiveKit** ile yapılır. Geliştirme ve betada LiveKit Cloud ücretsiz planı; maliyet ~150 $/ay'ı aşınca kendi sunucumuz. Faz 2'nin ilk işi `godot-livekit` + Godot 4.8 + iOS denemesi.

## Sonuçlar
Deneme başarısız olursa yedek: LiveKit'in resmi iOS SDK'sını saran ince Godot eklentisi.
