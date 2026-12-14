# ADR-0002: Programlama dili: GDScript

- **Tarih:** 14 Aralık 2026
- **Durum:** Kabul
- **İlgili gereksinimler:** R-A01-01, R-A07-02

## Bağlam
Godot 4'te C# projeleri web'e dışa aktarılamıyor; testler tarayıcıda yapılacak.

## Karar
İstemci ve oyun sunucusu (Godot headless) **GDScript** ile yazılır.

## Sonuçlar
Web testi mümkün. Performans gerektiren yerler ileride GDExtension ile ele alınabilir.
