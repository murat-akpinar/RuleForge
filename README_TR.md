![Claude Code](https://img.shields.io/badge/claude_code-2.1%2B-D97757?logo=anthropic&logoColor=ffffff)
![Docker](https://img.shields.io/badge/docker-compose-2496ED?logo=docker&logoColor=ffffff)
![git-cliff](https://img.shields.io/badge/changelog-git--cliff-000000)

# RuleForge

🇬🇧 [English](README.md) · 🇹🇷 Türkçe

Boş bir dizine kopyalanıp Claude Code ile projeye başlamak için hazırlanmış şablon. Amaç: **önce kararlar, sonra iskelet, en son kod.**

## Kullanım

```bash
git clone https://github.com/murat-akpinar/RuleForge.git
mkdir -p ~/yeni-projem
cp -r RuleForge/template/. ~/yeni-projem/
cd ~/yeni-projem && claude
```

Windows PowerShell (oradaki `cp` aslında `Copy-Item`'dır ve klasörü iç içe kopyalar; PowerShell 5.1'de `&&` yoktur):

```powershell
git clone https://github.com/murat-akpinar/RuleForge.git
New-Item -ItemType Directory -Force $HOME\yeni-projem | Out-Null
Copy-Item -Recurse -Force RuleForge\template\* $HOME\yeni-projem\
cd $HOME\yeni-projem; claude
```

`docs/PROJECT.md` boş olduğu için Claude `project-setup` skill'ini çalıştırır. Kurulumun ilk sorusu dokümanların ve commit açıklamalarının dilidir (varsayılan İngilizce); şablonun kendisi İngilizcedir. Ayrıca projeler arası ortak bir not klasörün olup olmadığını sorar; varsa yalnızca bu proje için (`.claude/settings.local.json`, commit edilmez) Claude'a bağlar. Kutucuk bitiminde Claude, kutucuk başka bir projede de işe yarayacak bir şey öğrettiyse oraya bir not yazar.

```
keşif → kararlar (ADR) → iskelet → todo.md → ilk commit → dur
```

Uygulama kodu bu aşamada yazılmaz. Container'ları ayağa kaldırmak bile `docs/todo.md`'nin ilk kutucuğudur.

## İçindekiler

| Dosya | Ne yapar |
|---|---|
| `CLAUDE.md` | Her oturumda yüklenen proje kuralları: dil, iş akışı, ajanlar, commit protokolü, sınırlar |
| `.claude/settings.json` | Claude imzasını kapatır, tehlikeli komutları engeller veya onaya bağlar; Sonnet ana model, Opus danışman |
| `.claude/hooks/session-context.sh` | Oturum başında ve `/clear` ya da `/compact` sonrası Claude'a güncel fazı, kutucuğu ve commit edilmemiş değişiklikleri söyler |
| `.claude/hooks/check-commit.sh` | Claude imzası taşıyan ya da başlığı Conventional Commits olmayan `git commit`'i çalışmadan engeller; kaynak dosyası kutucuğun review'ından sonra değişmiş `feat`/`fix`/`refactor`/`perf` commit'ini de engeller. Değişiklikler sır (şifre, token, API key) taşıyor gibi görünürse yalnızca faz kapanışında değil her commit'te sana sorar |
| `.claude/hooks/guard-checks.sh` | Claude mevcut bir lint, format ya da tip kontrolü config'ini değiştirmeden veya lint susturma (`# noqa`, `#[allow(`, `eslint-disable`…) eklemeden önce sana sorar; böylece kontrol geçsin diye gevşetilmez. Shell üzerinden yazmayı da kapsar (`sed -i`, `>>`, `Set-Content`) |
| `.claude/hooks/verify-on-stop.sh` | Claude commit edilmemiş kaynak değişikliğiyle turu bitirmeye çalışınca `CLAUDE.md`'deki Test komutunu çalıştırır; başarısızsa Claude çalışmaya devam etmek zorunda kalır. Bir kez engeller; kırmızı kalan kutu döngüye değil rapora varır |
| `.claude/hooks/pre-compact.sh` | Compact öncesi özete güncel kutuyu, kırmızı kontrolleri ve denenmiş her düzeltmeyi korumasını söyler; böylece iki düzeltme sınırı `/compact` sonrasında da sayılır |
| `.claude/hooks/format-file.sh` | Claude'un düzenlediği her dosyayı, kurulumda seçilen formatter ile hemen formatlar |
| `.claude/rules/docker.md` | Yalnızca Dockerfile / compose / nginx dosyalarına dokunulurken yüklenir |
| `.claude/rules/security.md` | Yalnızca kaynak dosyalara dokunulurken yüklenir: OWASP, loglama, tarayıcıya güvenmeme (F12), token ve API key süreleri, çok sunuculu session, SonarQube |
| `.claude/rules/reliability.md` | Kaynak dosyalarla yüklenir: dış çağrılarda timeout, sayfalama sınırı, idempotency key |
| `.claude/rules/testing.md` | Kaynak dosyalarla yüklenir: koddan önce geçerli şekilde kırmızı test, kenar durumlar, referans araçla uyum, çıkış yolları |
| `.claude/rules/state.md` | Kaynak dosyalarla yüklenir: bir state alanını hangi geçişlerin sıfırladığı, eskimiş arka plan işi, seçimin kimlikle tutulması |
| `.claude/rules/database.md` | Migration, model ve SQL dosyalarıyla yüklenir: uygulanmış migration düzenlenmez, geriye uyumlu adımlar, N+1, yedek |
| `.claude/skills/project-setup/` | Karar fazını yürüten kurulum akışı |
| `.claude/agents/` | Model ve efor seviyesi tanımlı alt ajanlar (aşağıda) |
| `docs/PROJECT.md` | Amaç, v1 kapsamı, bilerek kapsam dışı bırakılanlar |
| `docs/MAP.md` | Dizinler, feature indeksi, ortak yardımcılar |
| `docs/todo.md` | Fazlar ve kabul kriterli kutucuklar; her kutucuk model/effort'unu (`Run:`) ve kontrol eden ajanları (`Agents:`) yazar, `architect` seçer |
| `docs/decisions/` | Altyapı kararları (ADR) |
| `cliff.toml` | CHANGELOG üretimi |
| `tmp/` | Kaynak materyal. Git'e ve imaja girmez, Claude yalnızca okur |

## Çalışma düzeni

- **Kutucuk döngüsü:** tek kutucuk → davranış değişiyorsa önce kırmızı test → doğrula (build, kabul kriteri, test, lint) → diff'in review'ı, bulgular testle yeniden üretilir → `[x]` → `MAP.md` güncelle → CHANGELOG ile tek commit → push → durum özeti → `/clear`. Aynı kontrol iki düzeltmeden sonra hâlâ kırmızıysa Claude saatlerce denemek yerine durur ve rapor eder.
- **Faz kapanışı:** her fazın son kutucuğu güvenlik ve test kapanışıdır. Test kapsaması (coverage), bağımlılık taraması, imaj taraması, sır sızıntısı kontrolü geçmeden sonraki faza geçilmez. Kapanış ayrıca fazın tüm diff'ini review eder; iki kez görülen bir bulgu türü, yeni bir kural satırı yerine bir mekanizma önerisine (lint ayarı, tip, hook) dönüşür.
- **Docker:** host'a yalnızca nginx port açar, tüm trafik oradan geçer. Sabit imaj sürümü, multi-stage build, root olmayan kullanıcı, her serviste healthcheck.
- **Kimlik:** commit'ler yalnızca senin git kimliğinle atılır. `Co-Authored-By`, `Generated with Claude` ve `Claude-Session` satırları çıkmaz. `check-commit.sh` hook'u bunu her commit'te zorlar; modelin kuralı hatırlamasına bırakılmaz.
- **Kod:** fonksiyonel ve tekrarsız. Feature blokları `--- START FEATURE: <ad> ---` ile işaretlenir, `MAP.md` bu adlara referans verir. Az yorum, yalnızca "neden" açık değilse; önemli feature bloklarına işaretin altında en fazla 3 satır. `TODO` kodda kalabilir; faz kapanışı hepsini listeler, her biri ya biter ya kutucuğa dönüşür.
- **Tahmin değil, gerçek:** repoda yeni kullanılan API, flag veya config anahtarı önce sabitlenmiş sürümde doğrulanır; özet doğrulananla varsayılanı ayırır.
- **Planlama:** `PROJECT.md`'deki her ana akış "çalıştı"nın neye benzediğini söyler; kutucuklar `Uses:` / `Produces:` taşır, böylece temiz oturum komşu kutucukların adlarını bilir.

## Model dağılımı

Mutfak mantığı: baş şefi havuç doğramaya göndermezsin. Pahalı model kısa ve etkisi büyük işlerde (plan, denetim), ucuz model tekrarlı işlerde (arama, test çalıştırma) kullanılır. Bayrak gerekmez; hepsi `.claude/` içinden kendiliğinden yüklenir.

| Kim | Model / efor | Ne yapar | Nasıl devreye girer |
|---|---|---|---|
| Ana oturum | Sonnet / medium | Seninle konuşur, kodu yazar | `settings.json` → `"model": "sonnet"`, `"effortLevel": "medium"` |
| Danışman | Opus | İki anda danışılır: kutucuğun belirtmediği bir yaklaşımdan önce ve aynı hata tekrar edince | `"advisorModel": "opus"` |
| `Explore` | Haiku / medium, ≤ 12 tur, CLAUDE.md'siz | Birçok dosyada veya web dokümanında açık uçlu arama; salt okunur | Yalnızca yer bilinmiyorsa; hedefli aramaları ana oturum kendisi yapar. Hazır Explore ajanının yerine geçer; o daha büyük bir modelde çalışır (abonelik ve Console hesaplarında Opus) |
| `architect` | Opus / high, ≤ 20 tur | todo.md taslağını ve faz planlarını yazar; salt okunur | Kurulumun 4. adımı, yeni faz veya tek commit'e sığmayan kutucuk. Her kutucukta değil: plan zaten todo.md |
| `plan-reviewer` | Sonnet / medium, ≤ 8 tur, CLAUDE.md'siz | Planı sabit bir listeye göre denetler: kapsam, kararlar, kutucuk boyutu, `Uses`/`Produces`, faz kapanışı | architect her plan ürettiğinde; bir düzeltme turu, sonra sen karar verirsin |
| `test-runner` | Haiku / medium | Test, format ve lint çalıştırır; her komutun çıkış kodunu ve yalnızca hataları bildirir | Her commit öncesi; sıfır olmayan çıkış kodu commit'i durdurur |
| `security-reviewer` | Opus / high, ≤ 15 tur, CLAUDE.md'siz | Kodu `security.md`'ye göre inceler; dosya değiştiremez (Bash yok) | Kutucuk başına yalnızca giriş, oturum, token, ödeme ve sır kodunda; faz kapanışında tüm faz için bir kez (kişisel veri ve silme dahil) |

`maxTurns` bir ajanın ne kadar çalışabileceğini sınırlar; sınıra gelince yarım sonuç döner ve kaldığı yerden devam ettirilebilir. `omitClaudeMd` ajanı CLAUDE.md'siz başlatır (her çağrıda yaklaşık 2k token); yola bağlı kurallar eşleşen dosyayı okuyunca yine yüklenir.

Kod yazmak bilerek ana oturumda kalır: alt ajan konuşmanın bağlamı olmadan başlar, alana göre (ön yüz, ödeme) bölmek bağlamı parçalar. Ödeme ve giriş kodu ucuz modele verilmez; tam tersine en sıkı incelemeyi alır.

### Özelleştirme

- **Daha güçlü planlayıcı:** Fable erişimin varsa ve planlamada onu istiyorsan `.claude/agents/architect.md` içinde `model: fable` yap. En pahalı seviye olduğu için şablon varsayılan olarak Opus kullanır.
- **Bir ajanı adıyla çağırmak:** `@agent-architect ...`. Normalde hangi ajanın çağrılacağına ana model `description` alanına bakarak karar verir; bu bir yönlendirmedir, garanti değildir.
- **Hepsini tek modele zorlamak:** `env` içinde `CLAUDE_CODE_SUBAGENT_MODEL=<model>` ve `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`. Bu, `model:` alanlarını yok sayar.

Bilinmesi gerekenler:
- `--model`, `ANTHROPIC_MODEL` veya oturum içinde `/model` ana modeli değiştirir.
- Danışman yalnızca Anthropic API, Claude Platform on AWS ve Claude Models on Google Cloud üzerinde çalışır; Bedrock, Vertex ve Foundry'de yoktur.
- `advisorModel` ve `--advisor` yardım çıktısında görünmez. İlk oturumda `/advisor` ile danışmanın açık olduğunu kontrol et.
- Skill'e `model:` verilmedi: skill'in `model` alanı yalnızca `/project-setup` elle yazıldığında ve o tur için geçerli. Kurulum uzun bir soru-cevap olduğu için planlama `architect` ajanına devredildi.
- `test-runner` `Bash` kullanmak zorunda; dosya değiştirmemesi yalnızca talimatla sağlanır. Diğer ajanlar araç listesiyle salt okunur, bunu Claude Code zorlar.
- Neden bu seçimler: dokümanlar basit alt ajan işleri için Haiku'yu, kodun çoğu için Sonnet'i, güçlü modeli yalnızca mimari ve inceleme için önerir; kapsamı belli günlük işte `medium`, doğrulamanın önemli olduğu yerde `high`. Aynı modeldeki alt ajan daha akıllı cevap değil, sadece taze bir göz verir; bu yüzden `security-reviewer` kodu yazandan daha güçlü modelde çalışır. `plan-reviewer` yalnızca mekanik bir kontrol listesi uyguladığı için orada Sonnet yeterli.

## İsteğe bağlı plugin'ler

Şablon bunları kurmaz; Claude Code içinde kendin eklersin:

| Plugin | Ne katar | Kurulum |
|---|---|---|
| [superpowers](https://github.com/obra/superpowers) | Beyin fırtınası → plan → uygulama skill'leri, TDD ve hata ayıklama disiplini | `/plugin install superpowers@claude-plugins-official` |
| [ponytail](https://github.com/DietrichGebert/ponytail) | "Tembel kıdemli geliştirici" modu: YAGNI, önce standart kütüphane, en kısa çalışan değişiklik | `/plugin marketplace add DietrichGebert/ponytail` sonra `/plugin install ponytail@ponytail` |
| security-guidance | Düzenleme sırasında riskli kalıplar için uyarır | `/plugin install security-guidance@claude-plugins-official` |
| frontend-design | Özgün arayüz tasarımı için rehberlik | `/plugin install frontend-design@claude-plugins-official` |

Çakışmaya dikkat: superpowers kendi planlama ve uygulama akışını getirir, bu `project-setup` ve `architect` ile yarışır. İki talimat çeliştiğinde Claude birini rastgele seçer. Kurarsan kurulumu ve faz planlamasını şablonun akışına bırak. `subagent-driven-development` ve `dispatching-parallel-agents` skill'leri her görev için ajan açar; bu uzun beklemeye ve yüksek token harcamasına yol açar, `settings.json` ikisini de engeller.

## Gereksinimler

- Claude Code 2.1+ (`.claude/rules/` ve `paths:` desteği için)
- Docker Compose v2+
- [git-cliff](https://git-cliff.org)
- Hook için `bash` (Windows'ta Git for Windows ile gelen Git Bash)

## Önceki sürümün doğrulaması

_2026-09-12'de, şablonun Türkçe, alt ajansız ve hook'suz önceki sürümüyle yapıldı. Dosya sayısı ve bazı akışlar o zamandan beri değişti; Docker ve nginx sonuçları aynı kuralları anlatmaya devam ediyor._

Şablon boş bir dizine kopyalanıp uçtan uca çalıştırıldı: backend (FastAPI) + db (PostgreSQL) + nginx, kurulum akışının ürettiği yapıyla.

_Test ortamı: Docker 29.7.2 · Compose v5.5.1 · git-cliff 2.14.1 · Claude Code 2.1.267 · 2026-09-12_

| Kontrol | Sonuç |
|---|---|
| Kopyalama, gizli dosyalar dahil | 14 dosya eksiksiz |
| `.env` ve `tmp/` git'e girmiyor | tüm geçmişte iz yok |
| `docker compose config --quiet` | temiz |
| Başlangıç sırası db → backend → nginx | healthcheck zinciriyle sırayla açıldı |
| nginx üzerinden `/api/health` | `200`, `{"status":"ok"}` |
| backend ve db host'a kapalı | `:8000` ve `:5432` erişilemez, yalnızca nginx portu açık |
| Root olmayan kullanıcı | backend `app`, nginx `nginx` |
| Güvenlik header'ları | `nosniff`, `DENY`, `Referrer-Policy` geldi |
| Dev override: bind mount + hot reload | kod değişti, yanıt yeniden başlatmadan güncellendi |
| `-f compose.yaml` (prod benzeri) | override yüklenmedi |
| Kutucuk akışı: CHANGELOG + commit | tek commit, doğru kimlik, Claude izi yok |
| `cliff.toml` çıktısı | gruplu bölümlerle üretildi, `--bumped-version` → `0.1.0` (artık `v0.1.0`) |

Test sırasında bulunup düzeltilen iki hata:

1. **Boş depoda ilk commit kırıktı.** `git cliff`, henüz commit'i olmayan depoda `reference 'refs/heads/main' not found` ile düşüyordu. İlk commit artık ters sırada: önce commit, sonra changelog, sonra `--amend`. Ayrıca `git init -b main` eklendi.
2. **Kökteki `.dockerignore` alt build context'lere uygulanmıyordu.** `build: ./backend` yazıldığında Docker dosyayı `backend/` içinde arar; `.env` veya `tmp/` imaja sızabilirdi. Artık her bileşen kendi `.dockerignore`'unu taşıyor.

Hata değil ama bilinmesi gereken: `server_tokens off` yalnızca sürüm numarasını gizler, `Server: nginx` başlığı kalır. Kaldırmak `headers-more` modülü ister, standart imajda yoktur.

## Geçmiş

Depo önceden `.rules/` altında 22 dosyalık, `CLAUDE.md`'deki `@` referanslarının elle açılıp kapatıldığı bir kural setiydi. Yerini yola göre otomatik yüklenen `.claude/rules/` dosyaları ve skill'ler aldı; eski set kaldırıldı. Git geçmişinde duruyor.
