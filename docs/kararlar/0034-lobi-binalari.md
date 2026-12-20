# ADR-0034: Ana menüde C&C binaları (banka, sahil güvenlik, akaryakıt)

**Durum:** Kabul edildi (2026-12-20)

## Karar
- **Yerleşim:** Yalnız ana menüde (lobi), teknenin arkasındaki rıhtıma üç C&C binası konur. Maç sahnesine eklenmez.
  - **Akaryakıt:** C&C'deki kulübe, AKARYAKIT tabelası ve iki pompa olduğu gibi.
  - **Banka:** C&C'deki iki katlı şube; "AZALEASAN BANK" tabelası, Azaleasan logosu ve ATM'siyle.
  - **Sahil güvenlik:** C&C karakolu; tabela yok.
- **Kaynak:** Modeller `tools/cc_export/buildings.py` ile C&C'nin büyük limanından bölge kırpılarak çıkarıldı. Kutu içinde ağırlık merkezi olan üçgenler alınır, pivot binanın tabanına taşınır.
  - Kit cepheleri eşzamansız yüklendiği için betik, cephe takımlarını bekler.
  - Sahil güvenlik bölgesinde yazı levhaları (canvas dokulu yüzeyler) atlanır.
  - Çıktılar `assets/harbor/lobby/b_{fuel,bank,sg}.glb`.
- **Çift kulübe yok:** Liman modelinin kendi tabelasız akaryakıt kulübesi hem lobide hem maçta `ModelLib.strip_fuel_kiosk` ile silinir (üçgen düzeyinde, birleşik ağdan). Maçta akaryakıt kulübesi yoktur.
- **Kamera:** Lobi kamerası binalar görünsün diye biraz kaldırıldı (eğim 0,33 → 0,24).
