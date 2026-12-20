# ADR-0035: İlk maçlar daha kolay

**Durum:** Kabul edildi (2026-12-20)

İlk bölüm (eğitim maçı) oyunculara zor geldi.

## Karar
- **Eğitim maçı (ilk maç):** 4 bot; botlar daha yavaş düşünür (think 1.3), daha güçsüzdür (power 0.32), tehlikeden zor kaçar (hazard 0.2), halat ve su topu kullanmaz.
  Bot dayanıklılığı yarıya iner (`TUTORIAL_BOT_HP`), güçlendirmeleri yoktur, kayalık hasarı 2 katıdır (`TUTORIAL_REEF_MULT`). Oyuncu batmaz (değişmedi).
- **Isınma maçları (2.–4. maç):** Ayardaki zorluktan bağımsız olarak botlar Kolay'dır (`Profile.WARMUP_MATCHES`). Puan çarpanı da Kolay'ınkidir.
- **Kolay botlar** halattan daha zor kurtulur (çırpınma becerisi 0.55 → 0.35).
