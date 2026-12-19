---
description: PDD yapısını kurar, doküman taslaklarını doldurmaya rehberlik eder ya da dokümanları onaylar (.agents/skills/pdd-init/SKILL.md).
argument-hint: "[boş | taslak <doküman> | onayla <doküman|hepsi>]"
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

<!-- İnce sarmalayıcı: içerik .agents/skills/pdd-init/SKILL.md'dedir; değişiklik orada yapılır.
     .claude/skills symlink'i çalışan makinelerde aynı adlı skill bu komutun önüne geçer. -->

1. `docs/PDD.md` şemasını oku.
2. `.agents/skills/pdd-init/SKILL.md` dosyasını oku ve adımlarını eksiksiz uygula.

Girdi: $ARGUMENTS

Boşsa kurulum durumunu kontrol et ve eksikleri raporla; hiçbir dosyanın üzerine yazma.
