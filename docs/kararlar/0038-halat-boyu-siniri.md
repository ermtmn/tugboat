# ADR-0038: Halat lastik gibi uzamaz

**Durum:** Kabul edildi (2026-12-21)

Halat kuvveti vinç gücüyle (`fmax`) sınırlı olduğundan, iki tekne zıt yönlere çekince halat atış menzilinin
2,6 katına kadar uzayabiliyordu; oyunda "halat çok uzuyor" görünüyordu.

## Karar
- Bağlı halatın iki ucu arası en fazla **halat boyu + 2,5 m** (`SimRope.MAX_STRETCH`) olabilir.
- Bu sınır aşılırsa iki gövde kütleleriyle orantılı geri çekilir ve birbirinden uzaklaşma hızları kesilir
  (`SimWorld._rope_limits`, konum güncellemesinden sonra çalışır). Yani halat gergin bir bağ gibi davranır:
  çeken tekne kaçanı sürükler, kaçan tekne de çekeni yavaşlatır.
- Vinç halatı yine kendiliğinden çeki boyuna sarar; kurtulma (çırpınma) ve süre sınırı aynı kalır.
- Lobideki römorkör kartı 160 px'e büyütüldü (güçlendirme satırı taşıyordu).
