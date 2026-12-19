---
description: Onaylı dokümanlardan kendine yeten promptlar derler ya da etkilenen promptları bütünlüklerini bozmadan günceller; kod üretmez (.agents/skills/pdd-compile/SKILL.md).
argument-hint: "[bayat | ilk | etkilenen D-### … | P-##]"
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

<!-- İnce sarmalayıcı: içerik .agents/skills/pdd-compile/SKILL.md'dedir; değişiklik orada yapılır.
     .claude/skills symlink'i çalışan makinelerde aynı adlı skill bu komutun önüne geçer. -->

1. `docs/PDD.md` şemasını oku.
2. `.agents/skills/pdd-compile/SKILL.md` dosyasını oku ve adımlarını eksiksiz uygula.

Girdi: $ARGUMENTS

Boşsa "bayat" modunu uygula. "ilk" modunda prompt planını göster ve onayımı bekle.
