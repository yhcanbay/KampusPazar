---
description: Bir PDD promptunu çalıştırıp kodu üretir, doğrular, ayrıntıları prompta geri yazar ve çalışma günlüğüne (docs/calisma-gunlugu.md) kaydeder (.agents/skills/pdd-run/SKILL.md).
argument-hint: "P-## [düzeltme <ne> | günlük]"
disable-model-invocation: true
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs)
  - Bash(node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs *)
  - Bash(git log *)
  - Bash(git diff *)
  - Bash(git status)
  - Bash(git status *)
---

<!-- İnce sarmalayıcı: içerik .agents/skills/pdd-run/SKILL.md'dedir; değişiklik orada yapılır.
     .claude/skills symlink'i çalışan makinelerde aynı adlı skill bu komutun önüne geçer. -->

1. `docs/PDD.md` şemasını oku.
2. `.agents/skills/pdd-run/SKILL.md` dosyasını oku ve adımlarını eksiksiz uygula.

Girdi: $ARGUMENTS

Prompt kimliği yoksa indeksteki çalıştırılmamış ya da kodu bayat ilk promptu öner ve onayımı bekle. Uygulama sırasında docs/ dokümanlarını okuma; yalnız prompt bloklarını kullan.
