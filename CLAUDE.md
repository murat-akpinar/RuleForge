# RuleForge

Bu depo tek bir şey barındırır: `template/`, boş bir dizine kopyalanıp Claude Code ile projeye başlamak için kullanılan şablon. Buradaki kurallar **şablonu geliştirirken** geçerlidir; şablonun kendi kuralları `template/CLAUDE.md` içindedir.

## Şablonu değiştirirken
- `template/CLAUDE.md` 200 satırın altında kalır. Yalnızca belirli dosyalarda geçerli olan kural oraya değil, `paths:` frontmatter'ı olan bir `.claude/rules/*.md` dosyasına yazılır.
- Bir kural hem `template/CLAUDE.md` hem bir rules dosyasında yer alıyorsa çelişmediğinden emin ol. Çelişen talimatlarda Claude birini rastgele seçer.
- Yeni kural eklemeden önce sor: bu, modelin varsayılan davranışından gerçekten farklı mı? Değilse ekleme, sadece token harcar.

- Çekirdek türden bağımsız kalır: Docker, web, TUI ya da script'e özgü her şey `template/.claude/skills/project-setup/types/<tür>/` altına yazılır; kurulum oradan yalnızca ekler, çekirdekten metin silmez.

## Değişiklikten sonra doğrula
```bash
python3 -c "import json,pathlib; json.loads(pathlib.Path('template/.claude/settings.json').read_text())"
python3 -c "import re,yaml,pathlib,glob
for f in glob.glob('template/.claude/**/*.md', recursive=True):
    m = re.match(r'^---\n(.*?)\n---\n', pathlib.Path(f).read_text(), re.S)
    if m: yaml.safe_load(m.group(1))"
```
`template/CLAUDE.md` ya da bir rules dosyası değiştiyse şablonun kopyalandığı geçici bir dizinde `/doctor prompt-audit` çalıştır: çelişen ve eskimiş talimatları listeler.
Hook değiştiyse `bash tests/hooks.sh` çalıştır; yeni davranış için oraya bir `check` satırı ekle. Hook'un gerçek CLI'da tetiklendiğini görmek için geçici bir depoda `claude -p --model haiku` ile dene: Claude Code `.claude/` altına yazmayı ayrıca onaya bağlar, birim testi bunu göstermez.
`cliff.toml` değiştiyse geçici bir depoda birkaç commit atıp `git cliff --with-commit "feat: x" -o CHANGELOG.md` çıktısına bak.

## Dil
- `template/` içindeki her şey İngilizce; üretilen projenin doküman dilini kurulum sorar.
- `README.md` İngilizce, `README_TR.md` Türkçe; biri değişince diğeri aynı commit'te güncellenir.
- Bu dosya ve commit açıklamaları Türkçe. Commit başlığı Conventional Commits.
