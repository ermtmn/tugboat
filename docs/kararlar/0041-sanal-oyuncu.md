# ADR-0041: Sanal oyuncu ve ilk bulguların düzeltilmesi

**Durum:** Kabul · 23 Aralık 2026

## Karar
Her güncellemeden önce oyunu bir insan gibi oynayan **sanal oyuncu** (`game/scripts/dev/robot.gd`) çalışır:
gerçek dokunuş olaylarıyla menülerde gezer, maç oynar, 0,22–0,4 s tepki süresiyle yalnız ekranda gördüğü
rakiplere saldırır; işlemeyen düğmeyi, ekrandan taşan yazıyı, küçük düğme/yazıyı, donan maçı ve zorluk
dengesini raporlar.

    godot --headless --fixed-fps 30 --path game -- --tr --robot 24 --robotseed 1 [--robotsize 2732x2048] [--noease] > log
    python3 tools/robot_ozet.py log

Her sürümde üç ekran: 2532x1170 (iPhone), 1334x750 (SE), 2732x2048 (iPad). Her koşu boş `XDG_DATA_HOME` ile.

## İlk koşuların bulguları ve düzeltmeler
| Bulgu | Düzeltme |
|---|---|
| Kolay'da kazanma %0, ilk 3 %21, ilk 30 s'de ölüm %26 (desteksiz, 38 maç) | `Profile.ease_now()`: ısınmada tam, 250 kupaya kadar azalıp biten destek (alınan hasar en çok −%45, verilen +%35, rakip dayanıklılığı −%20); üst üste kötü biten maçlarda biraz artar. Sonuç: kazanma %18, ilk 3 %57, erken ölüm %5 |
| Seviye 5'e 25. maçta | İlk 5 seviye 40/70/110/160/220 XP: 13. maçta |
| iPad ve SE'de römorkör seçiminde yazılar karttan, TAMAM ekrandan taşıyor | Bar kısalır, sol açıklama dar ekranda gizlenir |
| En küçük yazı 8 pt, düğmeler 26–31 pt | Yazı en az 10 pt, düğmeler en az 32 pt |
| Harita ve boya kartlarında yazı kesiliyor | Kartlar büyüdü |
| Eğitimde "kanca rakibe takılır" derken şamandıraya takılıyor | Eğitimde oyuncunun halatı yalnız tekneye gider |
| Ad penceresi ilk maçtan önce | İlk maçtan sonra |
| Sonuç ekranında "GİRDAP GELİYOR!" | Sonuç açılınca maç içi uyarılar atılır |

Destek gizlidir ama skor sıralamasını etkiler (250 kupanın altındaki oyuncu biraz kolay puan alır);
Bronz/Kolay puan çarpanı ×0,5 olduğundan üst sıralara etkisi küçüktür.
