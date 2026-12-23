# ADR-0040: Sınıf siluetleri, batma sahnesi, canlı liman, sezon

**Durum:** Kabul edildi (2026-12-23)

- **Siluet (`TugKit`):** C&C modeli korunur, köşeleri sınıfa göre bükülür ve üstüne parça eklenir. Hafif: sivri baş, kanat. Ağır: iki iri baca,
  ikinci köşk, itme tamponu. Destek: kafes bomlu vinç. Çarpışma ölçüleri değişmedi (yalnız görünüm).
- **Görünen geliştirme:** motor = krom egzoz sayısı, gövde = borda levhası sayısı, vinç = büyüyen tambur; 5. kademe altın. Botlarda da lig kademesi görünür.
- Eklenen parçalar tek ağ, tek malzemedir (`PartBuilder`): tekne başına +1 çizim.
- **Batma (`SinkFx`):** yan yatar, kıçtan iner; köpük halkası, kabarcık, yüzen tahta/sandık/simit/lastik/varil (9 s).
- **Canlı liman (`HarborLife`):** martılar (fırtınada yok), rıhtımda dönen konteyner vinci, baş güvertede kaptan. Düşük kalitede azalır.
- **Lobi binaları** malzemeye göre birleştirilir (`ModelLib.merge_static`): 1144 → 630 çizim.
- **Aylık sezon (`Season`):** maç başına 10 + eleme×4 + derece; 12 basamak × 60 puan (yaklaşık 40 maç). Son basamak ayın özel boyası, kalıcı.
- **Haftalık lig ödülü:** haftada 5 maç oynayana, hafta dönünce ligine göre 100–800 para; Sezon penceresinden alınır.
- **Bildirim (`Notify`):** sunucusuz, telefonda zamanlanır. İzin ilk günlük ödülden sonra istenir; en çok iki bildirim (ödül günü 18:00, iki gün sonra).
  Ayarlar'dan kapanır. iOS kodu `AzMonetizeIOS.mm` içinde, UserNotifications bağlanır.
