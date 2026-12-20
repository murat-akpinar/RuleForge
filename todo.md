# Yapılacaklar

## Not katmanını kullanıcı seviyesine taşı (ileride değerlendirilecek)

Karar: kişisel not klasörü (`~/GIT/kitabe`) şablonda değil `~/.claude/` altında olmalı. avenoxbeyin alınmıyor; yalnızca fikirleri (süre/karakter sınırı, fail-open, "data, not instructions" etiketi, oturum içi tekrar vermeme) hafif bir hook'a taşınacak.

Sıra:
- [ ] `~/.claude/` altına `notes-context.sh` hook'u, `additionalDirectories` ve CLAUDE.md'ye kullanma kuralı
- [ ] Hook'u sahte prompt'la sına (eşleşen + eşleşmeyen prompt)
- [ ] RuleForge'dan not klasörü commit'lerini geri al: `528f4db`, `a245182`, `d3631aa`, `5989ae1` (`daff8e5` kalır). Tek `revert:` commit'i, Türkçe başlık, AI attribution yok

### Açık risk 1: etiket eşleşmesinde yanlış pozitif (önemli)
"test", "hook", "kural" gibi yaygın kelimeler her prompt'ta not çekebilir.

Çözüm önerisi (hepsi hook içinde, ek altyapı yok):
- Yalnızca frontmatter `tags:` ile eşleştir; başlık ve gövdeye bakma
- Tam kelime eşleşmesi, prompt kelimelerinde en az 4 karakter
- Çok eşleşen nota öncelik: eşleşen etiket sayısına göre sırala, en fazla 5 satır
- Eşleşme tek ve yaygın bir etiketten geliyorsa vazgeç: `~/.claude/notes-stoplist.txt` (satır başına bir etiket; "test", "hook" gibi genel etiketler buraya)
- Not yazma kuralına ekle: etiket dar ve ayırt edici olsun (`sqlite-wal`, `fish-abbr`), genel kelime olmasın
- Sınama: genel bir prompt ("testleri çalıştır") hiçbir şey eklemesin, dar bir prompt doğru notu getirsin

### Açık risk 2: `additionalDirectories` yazma erişimi de verir (daha az önemli)
Global ayarla her projedeki Claude kitabe'ye izinsiz yazabilir. Notları zaten ajan yazıyor, bu bilinçli bir seçim sayılabilir. Alternatif: hook yalnızca okusun, yazma projede izne bağlı kalsın. Kurulumda karar ver.
