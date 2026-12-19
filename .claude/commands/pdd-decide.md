---
description: Sohbetteki, koddaki ya da prompt çalıştırmasındaki karar değişikliklerini onaylatıp docs/decisions ve dokümanlara işler, ardından pdd-compile çalıştırır (.agents/skills/pdd-decide/SKILL.md).
argument-hint: "[boş = bu sohbet | <karar metni> | kod | git <aralık> | P-##]"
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

<!-- İnce sarmalayıcı: içerik .agents/skills/pdd-decide/SKILL.md'dedir; değişiklik orada yapılır.
     .claude/skills symlink'i çalışan makinelerde aynı adlı skill bu komutun önüne geçer. -->

1. `docs/PDD.md` şemasını oku.
2. `.agents/skills/pdd-decide/SKILL.md` dosyasını oku ve adımlarını eksiksiz uygula.

Girdi: $ARGUMENTS

Karar adaylarını göster ve onayımı bekle; onaylamadığım hiçbir kararı yazma. Onaydan sonra pdd-compile adımını ayrıca sormadan uygula.
