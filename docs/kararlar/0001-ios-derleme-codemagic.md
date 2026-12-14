# ADR-0001: iOS derlemesi Codemagic ile

- **Tarih:** 14 Aralık 2026
- **Durum:** Kabul
- **İlgili gereksinimler:** R-A01-04, R-A01-06

## Bağlam
Geliştirici Windows kullanıyor; Godot iOS dışa aktarımı Xcode (macOS) gerektiriyor.

## Karar
iOS (ve isteğe bağlı Android) derlemeleri **Codemagic** bulut macOS ortamında yapılır. İmzalama sertifikaları ve profilleri Codemagic'te saklanır, depoya girmez.

## Sonuçlar
Mac satın almaya gerek yok. Codemagic hesabı, Apple Developer API anahtarı ve derleme dakikası bütçesi gerekir. Faz 1'de deneme iOS derlemesi alınacak.
