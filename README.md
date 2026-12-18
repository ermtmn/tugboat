# Tugboat Arena

Römorkörlerle oynanan, 2–8 oyunculu online arena oyunu.

> **Durum:** Faz 1 onaylandı → Faz 2 çekirdek oyun prototipi. `game/` altında yalnız derleme testi için boş Godot projesi var.
> Web test: https://ermtmn.github.io/tugboat/

## Kısa özet (V1 kapsamı)

- **Platformlar:** iOS, Android (Web yalnız test için)
- **Görünüm:** 16:9 yatay, hafif açılı 2.5D
- **Motor / altyapı:** Godot 4 + özel backend (PostgreSQL, Redis, tek sunucu)
- **Oyun:** 2–8 oyuncu, 4 mod, 6 fantastik arena, hibrit fizik, akıllı halat, geçici güçlendirmeler, özel yetenekler, hayalet gemiler, takım kombinasyonları
- **Sosyal:** arkadaş odaları, lobi, sesli/yazılı sohbet, klanlar, turnuvalar, seyirci, tekrar/klip, dereceli ligler, BOT
- **Ekonomi:** ücretsiz; reklam + kozmetik (iOS/Android); pay-to-win yok
- **Kimlik:** com.azaleasan.tugboatarena · **Yaş:** 12+
- **Diğer:** erişilebilirlik, çocuk güvenliği, 12 dil, analitik, çevrimdışı antrenman

## Belgeler

- [Derleme ve test (Web, iOS)](docs/derleme.md)

### Faz 1 — Teknik tasarım
- [Özet ve karar listesi](docs/faz1/00-ozet-ve-kararlar.md)
- [Fizik kural kitabı](docs/faz1/01-fizik-kural-kitabi.md)
- [Ağ mesajları sözlüğü](docs/faz1/02-ag-mesajlari.md)
- [Veri modeli](docs/faz1/03-veri-modeli.md)
- [Sesli sohbet servis seçimi](docs/faz1/04-sesli-sohbet.md)
- [Sunucu ve barındırma](docs/faz1/05-sunucu-ve-barindirma.md)

### Faz 0
- [Gereksinim takip matrisi](docs/faz0/01-gereksinim-matrisi.md)
- [Mimari tasarım](docs/faz0/02-mimari.md)
- [Karar kayıtları (ADR)](docs/kararlar/README.md)
- [Kapsam ve çelişki listesi — onaylandı](docs/faz0/03-kapsam-ve-celiskiler.md)

### Ana plan

- [Ayrıntılı proje ve planlama dokümanı (Markdown)](docs/proje-plani.md)
- [Orijinal Word dosyası](docs/Tugboat_Arena_V1_Proje_Plani.docx)

---
© Azaleasan
