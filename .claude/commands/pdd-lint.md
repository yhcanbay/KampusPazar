---
description: PDD dokümanları, kararlar, promptlar ve kod arasındaki tutarlılığı denetler, docs/lint-report.md yazar (.agents/skills/pdd-lint/SKILL.md).
argument-hint: "[boş = yalnız rapor | düzelt]"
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

<!-- İnce sarmalayıcı: içerik .agents/skills/pdd-lint/SKILL.md'dedir; değişiklik orada yapılır.
     .claude/skills symlink'i çalışan makinelerde aynı adlı skill bu komutun önüne geçer. -->

1. `docs/PDD.md` şemasını oku.
2. `.agents/skills/pdd-lint/SKILL.md` dosyasını oku ve adımlarını eksiksiz uygula.

Girdi: $ARGUMENTS

Varsayılan yalnız rapordur; "düzelt" dersem yalnız mekanik bulguları düzelt.
