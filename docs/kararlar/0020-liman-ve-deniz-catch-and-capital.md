# ADR-0020: Liman, deniz ve rıhtım Catch & Capital'dan

- Durum: Kabul
- Tarih: 2026-12-18

## Bağlam
Kenney arena nesneleri ve basit deniz beğenilmedi. Oyunun daha gerçekçi olması, limanın, denizin ve rıhtımın Catch & Capital'daki (C&C) gibi görünmesi istendi.

## Karar
- Arena, C&C'deki büyük liman (Samsun limanı düzeni, kasabasız) içinde geçer: rıhtım, iki mendirek, fenerler, beton iskele ve liman yapıları `game/assets/harbor/harbor.glb` olarak dışa aktarıldı.
- Deniz, C&C okyanus shader'ının Godot'ya taşınmış hâlidir (`cc_ocean.gdshader`): Gerstner dalgaları, gökyüzü yansıması, köpük ve tekne izleri. Dalga ayarı C&C'deki sakin liman denizi (kuvvet 2).
- Tekneler dalgaya göre iner-kalkar ve yalpalar (`Ocean.height/tilt`), hızlanınca baş kalkar.
- C&C malzemeleri (üç yönlü PBR doku) `cc_surface.gdshader` + `CCMaterials` ile yeniden kuruldu; dokular `game/assets/cc_tex/`.
- Arena nesneleri: kaya (coast_rocks_05), yanal şamandıra, kayık (eski "mavna" yerine, 1,2 t), mayınlar özel. Liman ağzında yüzer bariyer arena sınırıdır.
- Arena 111 × 54,5 m; rıhtım üst sınır, sağda beton iskele (kırılmaz).
- Hayalet/sis saydamlığı ekran-kapısı (dither) yöntemiyle yapılır; mobilde derinlik sıralaması gerektirmez.
- Kenney paketi tamamen kaldırıldı.

## Sonuçlar
- Liman modeli ~48 bin üçgen; düşük donanımlı telefonlarda performans ölçülecek, gerekirse sadeleştirilir.
- Simülasyon kuralları değişmedi; yalnızca arena yerleşimi değişti (testler güncellendi).
