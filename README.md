# Tugboat Arena

Römorkörlerle oynanan, botlara karşı tek kişilik arena oyunu; online sıralama listesiyle.

> **Durum:** Faz 2 — çekirdek oyun prototipi oynanabilir: 4 gemi sınıfı, 5 yetenek, halat, çarpışma, girdap, mayınlar, 3 zorlukta 7 bot, puan ekranı. Online sıralama sonraki adım.
> Web test: https://ermtmn.github.io/tugboat/

## Kısa özet (V1 kapsamı)

- **Platformlar:** iOS, Android (Web yalnız test için)
- **Görünüm:** 16:9 yatay, hafif açılı 2.5D
- **Motor / altyapı:** Godot 4 (GDScript); sunucu yok — online sıralama Firebase ücretsiz planında
- **Oyun:** tek kişilik, 7 BOT'a karşı (3 zorluk), 4 mod, 6 fantastik arena, akıllı halat, geçici güçlendirmeler, özel yetenekler, hayalet gemiler, BOT takım arkadaşları
- **Online:** yalnız sıralama listesi (haftalık + tüm zamanlar, oynayan herkes görünür)
- **Ekonomi:** ücretsiz; reklam + kozmetik (iOS/Android); pay-to-win yok
- **Kimlik:** com.azaleasan.tugboatarena · **Yaş:** 12+
- **Diğer:** maç tekrarı, erişilebilirlik, 12 dil, analitik; internetsiz oynanabilir

## Prototipi çalıştırma

- Tarayıcıda: https://ermtmn.github.io/tugboat/
- Oyun yalnız mobil içindir (yatay). Web adresi yalnız test içindir; telefonda açıp yan çevirerek dene.
- Kontroller: sol yarıda sürükle = yön, HALAT (at/bırak), SAR (basılı tut), yetenek düğmesi, sağ üstte duraklat.
- Testler: `godot --headless --path game --script res://tests/run_tests.gd`

## Belgeler

- [Derleme ve test (Web, iOS)](docs/derleme.md)

### Faz 1 — Teknik tasarım
- [Özet ve karar listesi](docs/faz1/00-ozet-ve-kararlar.md)
- [**Tek kişilik oyun ve online sıralama (geçerli kapsam)**](docs/faz1/06-tek-kisilik-ve-online-siralama.md)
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

## Teşekkür

- Römorkör modelleri: Azaleasan — Catch & Capital resmî tekne kodundan üretildi (dokular Poly Haven, CC0)
- Liman, deniz, rıhtım ve arena nesneleri: Azaleasan — Catch & Capital (dokular Poly Haven, CC0)
- Yazı tipi: Baloo 2 — SIL Open Font License
