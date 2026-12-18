# Üçüncü taraf varlıklar

| Varlık | Kaynak | Lisans |
|---|---|---|
| three.js r187 (three.min.js, GLTFLoader, SkeletonUtils) | https://github.com/mrdoob/three.js | MIT |
| İnsan karakterleri (gövde, deri, göz, kaş, saç, iş tulumu, sivil kıyafetler, ayakkabı), oyun motoru iskeleti | MakeHuman sistem varlıkları + MPFB2 — https://static.makehumancommunity.org | CC0 1.0 (varlıklar); MPFB2 kodu yalnız üretimde kullanıldı, oyuna girmez |
| Karakter hareketleri (bekleme, yürüme, kasa taşıma, koşma, oturma, çay, sigara, uzanma, diz çökme, halat çekme, sohbet, el sallama) | Adobe Mixamo — https://www.mixamo.com | Mixamo kullanım şartları: oyunlara gömülü olarak ticari kullanım serbest, ham dosya ayrıca dağıtılmaz. Ham FBX dosyaları depoda yok; yalnız oyuna pişirilmiş hali (src/data/anims.js) |
| Doku: concrete (concrete_floor_worn_001) — Dimitrios Savva, Rico Cilliers | Poly Haven — https://polyhaven.com/a/concrete_floor_worn_001 | CC0 1.0 |
| Doku: paver (patterned_concrete_pavers) | Poly Haven — https://polyhaven.com/a/patterned_concrete_pavers | CC0 1.0 |
| Modeller: street_lamp_01, plastic_crate_02, wooden_crate_01, barrel_03, hand_truck, painted_wooden_bench, rock_07, rock_09, coast_land_rocks_02; ağaç görüntüleri: island_tree_01, island_tree_02 | Poly Haven — https://polyhaven.com/models | CC0 1.0 |
| Doku: plaster (plastered_wall_02) — Charlotte Baglioni | Poly Haven — https://polyhaven.com/a/plastered_wall_02 | CC0 1.0 |
| Doku: roof (clay_roof_tiles_02) — Amal Kumar | Poly Haven — https://polyhaven.com/a/clay_roof_tiles_02 | CC0 1.0 |
| Doku: rock (rock_06) — Rob Tuytel | Poly Haven — https://polyhaven.com/a/rock_06 | CC0 1.0 |
| Doku: sand (coast_sand_01) — Rob Tuytel | Poly Haven — https://polyhaven.com/a/coast_sand_01 | CC0 1.0 |
| Doku: deck (wood_floor_deck) — Dimitrios Savva | Poly Haven — https://polyhaven.com/a/wood_floor_deck | CC0 1.0 |
| Doku: wood (rough_wood) — Rob Tuytel | Poly Haven — https://polyhaven.com/a/rough_wood | CC0 1.0 |
| Doku: hullplank (weathered_plank_siding) — Dimitrios Savva | Poly Haven — https://polyhaven.com/a/weathered_plank_siding | CC0 1.0 |
| Doku: metal (metal_plate) — Rob Tuytel | Poly Haven — https://polyhaven.com/a/metal_plate | CC0 1.0 |

CC0 atıf istemez; yine de MakeHuman topluluğuna ve Poly Haven'a teşekkür ederiz. Karakterler tools/mh/ betikleriyle Blender 4.2 + MPFB2'de üretildi; dokular 512 px'e küçültüldü, iş tulumu oyunda rol rengine boyanabilsin diye griye çevrildi (src/data/charsmh.js).

Poly Haven dokuları 512 px'e küçültüldü; renk ortalaması oyunun paletine eşlendi (src/tex/textures.js).

## Taranmış deniz canlıları (src/data/fishscan.js)

ffish.asia / floraZia.com (Kyushu Open University, Kyushu Univ.) fotogrametri taramaları, **CC0 1.0** (kamu malı). Sketchfab'dan indirildi, Blender ile sadeleştirildi, dokular köşe rengine işlendi (tools/fishscan).
İstavrit (Trachurus japonicus), kolyoz (Scomber japonicus), orkinos (Thunnus orientalis), palamut yerine çizgili orkinos (Katsuwonus pelamis), iskorpit yerine Sebastiscus marmoratus, sarıkuyruk (Seriola quinqueradiata), yengeç (Charybdis japonica), aslan balığı (Pterois lunulata), balon balığı (Takifugu niphobles).

Ayrıca (ffish.asia, CC0): yengeç (Portunus pelagicus), karides (Penaeus semisulcatus), kalamar (Uroteuthis edulis), sübye (Sepia esculenta), mavi köpekbalığı (Prionace glauca; camgöz de bu modeli kullanır), ahtapot (Octopus minor).

## Deniz canlıları — CC BY 4.0 (yazar adı belirtilmesi gerekir)

- Kılıç balığı: "Sword Fish" — Carlos.Maciel, Sketchfab, CC BY 4.0
- Yunus: "Dolphin - Animated - Marine mammals series", Sketchfab, CC BY 4.0
- Kambur balina: "Humpback Whale - Animated - Marine mammals", Sketchfab, CC BY 4.0
- Balina: "Blue Whale - Textured", Sketchfab, CC BY 4.0
- Deniz anası: "moon jellyfish" — foxcc, Sketchfab, CC BY 4.0

Hepsi sadeleştirildi ve dokuları köşe rengine işlendi (değiştirilmiştir). Bu dosya oyunla birlikte dağıtılır; CC BY atıf şartı bu dosyayla karşılanır.

## Tekne içi eşyalar (src/data/props3d.js, v0.77)

Sketchfab'dan indirildi, Blender ile sadeleştirildi (tools/props/proc2.py, değiştirilmiştir):
- Retro buzdolabı kapağı: "Fridge" (retro fridge) — Sketchfab, CC BY 4.0
- Yatak takımı (şilte, yorgan, yastık): "Old Bed" — pepper777_, Sketchfab, CC BY 4.0
- Eski radyo: "Vintage Radio" — Sketchfab, CC BY 4.0
- Porselen tabak: "CC0 - Plate" — plaggy, Sketchfab, CC0
- Ahşap dümen: "Ship Wheel" — Suddenspark_, Sketchfab (lisans indirme sayfasında doğrulanmalı; NonCommercial ise çıkarılacak)
"Basic Fridge" indirildi ama kullanılmadı.

## Tekne içi dokular (v0.79) — Poly Haven, CC0
- white_planks_clean (lambri), laminate_floor_02 (zemin), white_oak_veneer (meşe kaplama) — https://polyhaven.com — CC0 1.0, atıf gerekmez. 512 px'e küçültüldü, src/tex/textures.js içinde.

## Liman dokuları (v0.80) — Poly Haven, CC0
- leafy_grass (çim), coast_sand_01 (kumsal), herringbone_pavement (rıhtım parkesi) — https://polyhaven.com — CC0 1.0. 512 px'e küçültüldü, src/tex/textures.js içinde.

## Liman, kasaba ve deniz modelleri (v0.84) — Poly Haven, CC0
https://polyhaven.com — CC0 1.0, atıf gerekmez. Blender ile sadeleştirildi (tools/props/proc3.py, kit.py, imp2.py), src/data/props_town.js içinde.
- Modeller: metal_trash_can, modular_street_seating (bank), fire_hydrant, concrete_road_barrier, utility_box_01/02, modular_electricity_poles, street_lamp_02, lifebuoy, ocean_buoy, lateral_sea_marker, old_tyre, trashbag, cardboard_box_01, wooden_barrels_01, propane_tank, covered_car, rollershutter_door, rollershutter_window_01, plastic_monobloc_chair_01, plastic_jerrycan, cement_bag, outdoor_table_chair_set_01, coastal_cliff_01/02, coast_rocks_05.
- Cephe takımları: modular_urban_apartments_facade, modular_factory_facade.
- Ağaç/çalı görüntüleri: island_tree_01/02/03, jacaranda_tree, tree_small_02, pine_sapling_small, searsia_lucida, fir_sapling, shrub_02.
- Dokular: red_brick_03, stone_wall, white_plaster_rough_01, clay_roof_tiles, corrugated_iron, white_sandstone_bricks, concrete_tile_facade, painted_metal_shutter (src/tex/textures.js).

## Yapay zekâ (isteğe bağlı, varsayılan kapalı)
| Bileşen | Kaynak | Lisans |
|---|---|---|
| node-llama-cpp (masaüstü kabuğunda yerel model çalıştırıcı) | https://github.com/withcatai/node-llama-cpp | MIT |
| Tayfa sohbet modeli (models/tayfa.gguf, oyunla ya da ücretsiz DLC olarak) | ör. Qwen3.5 2B Instruct | Apache 2.0 (lisans metni models/ klasörüne konur) |
Ayrıntılar ve Steam açıklaması: docs/STEAM_AI.md

## İbadethaneler — CC BY 4.0 (yazar adı belirtilmesi gerekir)

Sketchfab'dan indirildi; gltf-transform ile sadeleştirildi (üçgen azaltma, doku küçültme, nicemleme). Dosya: src/data/worship3d.js

- Cami: "Mosque Cami" — askardes — https://sketchfab.com/3d-models/mosque-cami-91a3f0479b0e414485f65ce246af3574 — CC BY 4.0
- Ortodoks kilise: "Сhurch at the breach, Pskov, Russia" — Mikhail Volkov — https://sketchfab.com/3d-models/hurch-at-the-breach-pskov-russia-126033519af94e13852efbf2d4de7c15 — CC BY 4.0
- Ortodoks kilise (ikinci): "Eastern Orthodox Church" — Viesturs Dille — https://sketchfab.com/3d-models/eastern-orthodox-church-152c516594e84d0e984a0e01a18d7c92 — CC BY 4.0
- Kilise: "Church" — Tiago Lopes — https://sketchfab.com/3d-models/church-867a847b67364484bf44912e1af190af — CC BY 4.0


## Araçlar — CC BY 4.0 (yazar adı belirtilmesi gerekir)

Sketchfab'dan indirildi; gltf-transform ile sadeleştirildi (doku 512 px, nicemleme; ağır olanlarda üçgen azaltma). Dosya: src/data/vehicles3d.js. Yakıt tankerinin kasasındaki marka logoları dokudan silindi.

- "Kiri '86 - Low poly model" — Daniel Zhabotinsky — https://sketchfab.com/3d-models/kiri-86-low-poly-model-5c17c582ef9549798f694b660feea42a — CC BY 4.0
- "Phoenix 455 '71 - Low poly model" — Daniel Zhabotinsky — https://sketchfab.com/3d-models/phoenix-455-71-low-poly-model-955edc733c6d44fabc0ad7c246a15896 — CC BY 4.0
- "Doutrive '78 - Low poly model" — Daniel Zhabotinsky — https://sketchfab.com/3d-models/doutrive-78-low-poly-model-30700a84311c4bea9ef722f0773ce92a — CC BY 4.0
- "Oldsmobile" — YJ_ — https://sketchfab.com/3d-models/oldsmobile-280549325b60427f9eb877ee6706298b — CC BY 4.0
- "MMC Generic Small SUV Car" — MMC Works — https://sketchfab.com/3d-models/mmc-generic-small-suv-car-5db696c6ed5d4bdc87905c1040fa072a — CC BY 4.0
- "LCT 3000 '07- Low poly model" — Daniel Zhabotinsky — https://sketchfab.com/3d-models/lct-3000-07-low-poly-model-3be03b6a43aa41898c9ca806b8787052 — CC BY 4.0
- "Box-truck" — Cristian Rus — https://sketchfab.com/3d-models/box-truck-b0e8788b6b774fe3a18eda1895a2b8fe — CC BY 4.0
- "VEHICLE - MERCEDES BENZ LP608" — Thcyrax — https://sketchfab.com/3d-models/vehicle-mercedes-benz-lp608-378ecb0399384472b1ebdb368817fc3a — CC BY 4.0
- "Fire Truck" — sayedgamal655 — https://sketchfab.com/3d-models/fire-truck-bdaa56e372ac43c7abf2c5d652733e76 — CC BY 4.0
- "Fuel Truck" — simonthedigger — https://sketchfab.com/3d-models/fuel-truck-443da3cd0f4547c980e52168bfbe7b76 — CC BY 4.0
- "Harley-Davidson Seventy-Two HD FXT 2015❤️" — ᗩᒪE᙭. Kᗩ.🚗 — https://sketchfab.com/3d-models/harley-davidson-seventy-two-hd-fxt-2015-15e67a3076494bb99ba7504c9913ceb5 — CC BY 4.0
- "Motorcycle" — Silas6 — https://sketchfab.com/3d-models/motorcycle-693e83d86e1e4e5b95e4314dbdd95d40 — CC BY 4.0
- "Forklift Truck" — Kray Ewan — https://sketchfab.com/3d-models/forklift-truck-1567f5f71c1a40eebe487b1b8f570250 — CC BY 4.0
- "Hand Truck Cart" — louis-muir — https://sketchfab.com/3d-models/hand-truck-cart-4ca4915c16e64a5c8f46fe03ac8777bf — CC BY 4.0
- "Ultra Low Poly Bicycles | set of 3" — MechanicalOnion — https://sketchfab.com/3d-models/ultra-low-poly-bicycles-set-of-3-fca3293dcac3417ebce7625f5261275c — CC BY 4.0


## v0.99 liman eşyaları, binalar, içecekler — Sketchfab

Dosya: src/data/props99.js. gltf-transform ile sadeleştirildi (doku küçültme, gerekiyorsa üçgen azaltma, nicemleme).
Modellerin kendi marka/logo yazıları kaldırıldı: dükkân tabelaları Türkçe genel adlarla, içki etiketleri Azaleasan markası ve logosuyla yeniden çizildi;
ambulansın yazıları, plakası ve ön logosu, telefon kulübesinin yazısı, trafik levhalarının yazıları, balık kasasındaki etiket değiştirildi.

CC BY 4.0 (yazar adı belirtilmesi gerekir):
- "Small Motorboat" — Timon Matthews — https://sketchfab.com/3d-models/small-motorboat-b488d632a4804cd783e9ef009976bcd4
- "T - Bollard" — Sebastian Webster — https://sketchfab.com/3d-models/t-bollard-e7e5f9b0c9c046869e81dd2fecd9dbc1
- "Box Of Fish | Remake" — Gnossiennes — https://sketchfab.com/3d-models/box-of-fish-remake-253c714d667844bba42a446063d82525
- "London telephone booth" — Mahdi.G — https://sketchfab.com/3d-models/london-telephone-booth-6eae0ad6204747f683cae4012dc3f8ce
- "Ambulance car" — RES1N — https://sketchfab.com/3d-models/ambulance-car-333e7d10b5ee48c791fff8f62199dd31
- "Traffic Lights [Street Assets Vol. 02]" — Alt — https://sketchfab.com/3d-models/traffic-lights-street-assets-vol-02-ab3efdd259a54d4aba5f878eacbe3f20
- "Buildings" — Elbolillo — https://sketchfab.com/3d-models/buildings-53fdd165f327434e9a88873253f710a5
- "Bottles pack - Ideal for liquid shader" — Veeds — https://sketchfab.com/3d-models/bottles-pack-ideal-for-liquid-shader-2210c49edd554bb1b95be93af73a1da5
- "Low poly Pack Alcohol bottles" — DaengNu — https://sketchfab.com/3d-models/low-poly-pack-alcohol-bottles-98ffcad6a45c4a71922227bf0005590e
- "Glass of wine" — pavito — https://sketchfab.com/3d-models/glass-of-wine-da0535a0e553491c8a8b7f07eba6b45e
- Rakı şişesi ("Yeni Rakı" adlı model; etiketi Azaleasan olarak yeniden çizildi) — Reinaw13 — https://sketchfab.com/3d-models/yeni-rak-3dc8e71b7f384907ab9ebb59ec8078af

Sketchfab Standart lisans (oyunda kullanım serbest; modelin kendisi ayrıca dağıtılamaz/satılamaz):
- "Free Lowpoly City Props Pack | By MaHa" — Low Poly Models — https://sketchfab.com/3d-models/free-lowpoly-city-props-pack-by-maha-c81469186c6f442e88dc8a29fedcd082
  (kullanılanlar: otobüs durağı, çöp konteyneri, çöp kutusu, koni, beton bariyer, varil; yazılı parçalar kullanılmadı)

Not (v0.99): MakeHuman kıyafet dokularındaki MakeHuman logoları ve köşe yazıları, bir spor ayakkabıdaki marka çizgileri silindi;
araç modellerindeki marka amblemleri, plaka ve isim rozetleri (Kiri, Phoenix, Doutrive, LCT, Oldsmobile), LP608 ve yakıt tankerindeki yıldız amblemi,
itfaiye aracındaki amblem ve forkliftteki marka yazısı kaldırıldı.

## v1.04 sualtı modelleri (src/data/props_uw.js)
Sketchfab, CC BY 4.0 (http://creativecommons.org/licenses/by/4.0/) — modeller küçültüldü (üçgen sayısı ve doku boyutu düşürüldü):
- "Rock Scan - 15" — Loïc Norgeot — https://sketchfab.com/3d-models/rock-scan-15-b7722c2409d847e38bfc35d6b4384f8f
- "Moss rock 01 Rock Pack Vol.1" — Kless Gyzen — https://sketchfab.com/klessgyzen
- "Underwater Terrain - #AgisoftNatureChallenge" — yuma.jp — https://sketchfab.com/YYouzhen
- "Illetes beach seafloor with Halimeda Incrassata" — SRVGroupUIB — https://sketchfab.com/3d-models/illetes-beach-seafloor-with-halimeda-incrassata-8390dfa88ee4410f8372b50c1494f656
- "Jellyfish" — milkfromsaturn — https://sketchfab.com/milkfromsaturn
- "Realistic Shark" — MotionStreamStudios — https://sketchfab.com/MotionStreamStudios
Quaternius, CC0: "Manta ray" (Fish Pack Animated) — https://quaternius.itch.io/lowpoly-animated-fish

## v1.05 ağlar (src/data/nets.js)
- Ağ dokusu: ambientCG "Net002A" — CC0 (https://ambientcg.com) — güverte/rıhtım ağ yığınları ve sualtı ağı.
- "Old Fishnet Buoy" — Moshe Caine — https://sketchfab.com/3d-models/old-fishnet-buoy-e5ab93af2343400ea3f95380861f3efe — CC BY 4.0
- "Fishing Supplies Set" — FrodoUndead — https://sketchfab.com/3d-models/fishing-supplies-set-8742c7af23584443a42c24e52d25b60c — CC BY 4.0 (kovalar, olta, kepçe, takım kutusu)
