# ADR-0017: Online sıralama: Firebase (ücretsiz plan)

- **Tarih:** 18 Aralık 2026
- **Durum:** Kabul
- **İlgili gereksinimler:** A14

## Bağlam
Uzun Eşek'te Firebase ücretsiz planı ile puan tablosu çalışıyor.

## Karar
Sıralama **Firebase Realtime Database**'de (indirme miktarıyla ölçülür, okuma sayısıyla değil), isim bildirimleri Firestore'da tutulur. Giriş Firebase anonim girişle; Godot'dan REST ile erişilir. Haftalık ve tüm zamanlar listeleri; oyuncunun en iyi tek maç puanı.

## Sonuçlar
Hile önleme: veritabanı kuralları + App Check (denenecek) + konsoldan temizlik.
