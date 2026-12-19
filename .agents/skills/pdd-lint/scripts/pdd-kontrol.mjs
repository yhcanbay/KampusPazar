#!/usr/bin/env node
// PDD mekanik denetim betiği. Bağımlılık yoktur (Node 18+).
//
// Kullanım (depo kökünden):
//   node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs              # rapor
//   node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index      # rapor + docs/00-index.md bloklarını yeniden üret
//   node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --prompt P-03  # tek prompt: kodlamaya hazır değilse çıkış kodu 1
//   node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --siradaki karar|prompt  # sıradaki boş kimlik
//   seçenekler: --docs <klasör> (varsayılan: docs) · --json · --kati (Y bulgusu varsa çıkış kodu 1)

import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";

// ---------- argümanlar ----------
const args = process.argv.slice(2);
const opt = (name) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : undefined;
};
const has = (name) => args.includes(name);
const DOCS = path.resolve(opt("--docs") || "docs");
const KOK = path.dirname(DOCS);

if (!fs.existsSync(DOCS)) {
  console.error(`Klasör bulunamadı: ${DOCS}. Depo kökünden çalıştırın ya da --docs verin.`);
  process.exit(2);
}

// ---------- yardımcılar ----------
const rel = (p) => path.relative(KOK, p).split(path.sep).join("/");
const oku = (p) => fs.readFileSync(p, "utf8").replace(/\r\n/g, "\n");
const mdListe = (dir) =>
  fs.existsSync(dir)
    ? fs.readdirSync(dir).filter((f) => f.endsWith(".md") && !f.startsWith("_SABLON")).map((f) => path.join(dir, f))
    : [];

function deger(v) {
  v = v.trim();
  if (v === "" || v === "null" || v === "~") return null;
  if (/^-?\d+$/.test(v)) return Number(v);
  if (v.startsWith("[") && v.endsWith("]"))
    return v.slice(1, -1).split(",").map((s) => s.trim().replace(/^["']|["']$/g, "")).filter(Boolean);
  return v.replace(/^["']|["']$/g, "");
}
const yorumSil = (s) => {
  // tırnak dışındaki " #" yorumunu at
  let q = null;
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (q) { if (c === q) q = null; continue; }
    if (c === '"' || c === "'") q = c;
    else if (c === "#" && (i === 0 || /\s/.test(s[i - 1]))) return s.slice(0, i);
  }
  return s;
};

function frontmatter(metin) {
  const m = metin.match(/^---\n([\s\S]*?)\n---\n?/);
  if (!m) return { fm: null, govde: metin };
  const fm = {};
  let anahtar = null;
  for (const hamSatir of m[1].split("\n")) {
    const satir = yorumSil(hamSatir).replace(/\s+$/, "");
    if (!satir.trim()) continue;
    const ust = satir.match(/^([A-Za-z_][\w-]*):\s*(.*)$/);
    if (ust) {
      anahtar = ust[1];
      fm[anahtar] = ust[2].trim() === "" ? undefined : deger(ust[2]);
      continue;
    }
    const liste = satir.match(/^\s+-\s+(.*)$/);
    if (liste && anahtar) {
      if (!Array.isArray(fm[anahtar])) fm[anahtar] = [];
      fm[anahtar].push(liste[1].trim().replace(/^["']|["']$/g, ""));
      continue;
    }
    const ic = satir.match(/^\s+([A-Za-z_][\w-]*):\s*(.*)$/);
    if (ic && anahtar) {
      if (typeof fm[anahtar] !== "object" || fm[anahtar] === null || Array.isArray(fm[anahtar])) fm[anahtar] = {};
      fm[anahtar][ic[1]] = deger(ic[2]);
    }
  }
  for (const k of Object.keys(fm)) if (fm[k] === undefined) fm[k] = null;
  return { fm, govde: metin.slice(m[0].length) };
}

const dizi = (v) => (Array.isArray(v) ? v : v == null ? [] : [String(v)]);
const kararNo = (id) => (id && /^D-(\d+)$/.test(id) ? Number(id.slice(2)) : 0);

// ---------- bulgular ----------
const bulgular = [];
const bul = (seviye, kategori, mesaj, dosya) => bulgular.push({ seviye, kategori, mesaj, dosya: dosya ? rel(dosya) : null });

// ---------- şema ----------
const semaYolu = path.join(DOCS, "PDD.md");
let sema = { fm: {}, govde: "" };
if (fs.existsSync(semaYolu)) sema = frontmatter(oku(semaYolu));
else bul("Y", "şema", "docs/PDD.md bulunamadı; pdd-init çalıştırın.", null);

// Kimlik ön eklerini PDD.md'deki tablodan oku: `FR-###` → sayısal, `DM-<AD>` → ad
const onEkler = {};
for (const m of sema.govde.matchAll(/^\|\s*`([A-Z]+)-(###|<AD>)`\s*\|/gm)) onEkler[m[1]] = m[2] === "###" ? "sayi" : "ad";
for (const p of ["D", "P"]) delete onEkler[p]; // dosya ile tanımlanırlar
if (!Object.keys(onEkler).length)
  Object.assign(onEkler, { FR: "sayi", NFR: "sayi", ARCH: "sayi", SCR: "sayi", UX: "sayi", SEC: "sayi", DM: "ad", ROLE: "ad", MOD: "ad" });

const sayiliOnEk = Object.keys(onEkler).filter((k) => onEkler[k] === "sayi").join("|");
const adliOnEk = Object.keys(onEkler).filter((k) => onEkler[k] === "ad").join("|");
const ID_KALIP = new RegExp(
  `\\b(?:${[sayiliOnEk && `(?:${sayiliOnEk})-\\d{3,}`, adliOnEk && `(?:${adliOnEk})-[A-Z0-9]+(?:-[A-Z0-9]+)*`].filter(Boolean).join("|")})\\b`,
  "g"
);
const idleriBul = (s) => [...s.matchAll(ID_KALIP)].map((m) => m[0]);

// ---------- dokümanlar ----------
const dokumanlar = new Map(); // rel yol -> {fm, govde, yol}
for (const f of [...mdListe(DOCS).filter((f) => /^\d{2}-/.test(path.basename(f)) && !path.basename(f).startsWith("00-")), ...mdListe(path.join(DOCS, "modules"))]) {
  const { fm, govde } = frontmatter(oku(f));
  dokumanlar.set(rel(f), { fm: fm || {}, govde, yol: f });
  if (!fm) { bul("O", "biçim", "Frontmatter yok.", f); continue; }
  for (const k of ["durum", "rev"]) if (fm[k] == null) bul("O", "biçim", `Frontmatter alanı eksik: ${k}`, f);
  if (fm.durum && !["taslak", "onayli"].includes(fm.durum)) bul("O", "biçim", `Geçersiz durum: ${fm.durum}`, f);
  if (fm.durum === "onayli" && !(fm.rev >= 1)) bul("O", "biçim", "Onaylı dokümanın rev değeri en az 1 olmalı.", f);
}

// Tanımlar
const tanimlar = new Map(); // id -> {dosya, kaldirildi}
for (const [yol, d] of dokumanlar) {
  const modulDosyasi = path.basename(path.dirname(d.yol)) === "modules";
  for (const satir of d.govde.split("\n")) {
    let id = null;
    const b = satir.match(/^#{1,6}\s+(\S+)/);
    const t = satir.match(/^\|\s*([^|\s]+)\s*\|/);
    if (b && idleriBul(b[1]).includes(b[1])) id = b[1];
    else if (t && idleriBul(t[1]).includes(t[1])) id = t[1];
    if (!id) continue;
    // MOD kimliği yalnız modules/ altında, diğer kimlikler yalnız numaralı dokümanlarda tanımlanır; öbür yerdeki geçiş atıftır.
    if (id.startsWith("MOD-") !== modulDosyasi) continue;
    if (tanimlar.has(id) && tanimlar.get(id).dosya !== yol)
      bul("Y", "çift-kimlik", `${id} iki yerde tanımlı: ${tanimlar.get(id).dosya} ve ${yol}`, d.yol);
    else if (!tanimlar.has(id)) tanimlar.set(id, { dosya: yol, kaldirildi: /kald[ıi]r[ıi]ld[ıi]/i.test(satir) });
  }
  if (d.fm.tur === "modul" && d.fm.id && !tanimlar.has(d.fm.id)) tanimlar.set(d.fm.id, { dosya: yol, kaldirildi: false });
}

// Doküman içi kırık kimlik referansları
for (const [yol, d] of dokumanlar) {
  const eksik = [...new Set(idleriBul(d.govde).filter((id) => !tanimlar.has(id)))];
  if (eksik.length) bul("O", "kırık-kimlik", `Tanımı olmayan kimlik(ler): ${eksik.join(", ")}`, d.yol);
}

// ---------- kararlar ----------
const kararlar = new Map();
for (const f of mdListe(path.join(DOCS, "decisions"))) {
  const { fm } = frontmatter(oku(f));
  if (!fm || !fm.id) { bul("O", "biçim", "Karar dosyasında frontmatter / id yok.", f); continue; }
  if (kararlar.has(fm.id)) bul("Y", "çift-kimlik", `${fm.id} iki karar dosyasında.`, f);
  kararlar.set(fm.id, { ...fm, yol: f });
  for (const k of ["baslik", "tarih", "durum", "karar_veren", "kaynak"]) if (fm[k] == null) bul("O", "biçim", `Karar alanı eksik: ${k}`, f);
  if (fm.durum && !["kabul", "yerine-gecti", "reddedildi"].includes(fm.durum)) bul("O", "biçim", `Geçersiz karar durumu: ${fm.durum}`, f);
  const eksik = dizi(fm.etkilenen_idler).filter((id) => !tanimlar.has(id));
  if (eksik.length) bul("O", "kırık-kimlik", `Kararda tanımı olmayan kimlik(ler): ${eksik.join(", ")}`, f);
}
const kararDegisiklikleri = []; // {karar, dosya, eski, yeni}
for (const k of kararlar.values()) {
  if (k.durum === "reddedildi") continue;
  for (const s of dizi(k.etkilenen_dokumanlar)) {
    const m = String(s).match(/^(.+?):\s*(\d+)\s*->\s*(\d+)\s*$/);
    if (!m) { bul("D", "biçim", `etkilenen_dokumanlar satırı okunamadı: "${s}" (biçim: yol: 3 -> 4)`, k.yol); continue; }
    const dosya = m[1].trim();
    kararDegisiklikleri.push({ karar: k.id, dosya, eski: +m[2], yeni: +m[3], idler: dizi(k.etkilenen_idler) });
    const d = dokumanlar.get(dosya);
    if (!d) bul("O", "kırık-bağlantı", `Kararın etkilediği doküman yok: ${dosya}`, k.yol);
    else if ((d.fm.rev ?? 0) < +m[3]) bul("Y", "tutarsız-rev", `${k.id} ${dosya} için rev ${m[3]} diyor, doküman rev ${d.fm.rev}.`, k.yol);
  }
  if (k.yerine_gectigi) {
    const e = kararlar.get(k.yerine_gectigi);
    if (!e) bul("O", "kırık-bağlantı", `yerine_gectigi bulunamadı: ${k.yerine_gectigi}`, k.yol);
    else if (e.durum !== "yerine-gecti" || e.yerine_gecen !== k.id)
      bul("O", "tek-yönlü", `${e.id} durumu "yerine-gecti" ve yerine_gecen: ${k.id} olmalı.`, e.yol);
  }
}
for (const [yol, d] of dokumanlar)
  if (d.fm.son_karar && !kararlar.has(d.fm.son_karar)) bul("O", "kırık-bağlantı", `son_karar bulunamadı: ${d.fm.son_karar}`, d.yol);

// ---------- promptlar ----------
const promptlar = new Map();
for (const f of mdListe(path.join(DOCS, "prompts"))) {
  const metin = oku(f);
  const { fm, govde } = frontmatter(metin);
  if (!fm || !fm.id) { bul("O", "biçim", "Prompt dosyasında frontmatter / id yok.", f); continue; }
  if (promptlar.has(fm.id)) bul("Y", "çift-kimlik", `${fm.id} iki prompt dosyasında.`, f);
  const blok = govde.match(/<!--\s*PROMPT:BASLANGIC\s*-->([\s\S]*?)<!--\s*PROMPT:BITIS\s*-->/);
  promptlar.set(fm.id, { ...fm, yol: f, blok: blok ? blok[1] : null });
}

// Şablondaki <...> yer tutucuları; aktif promptta kod bloğu içinde bile kalmamalı
const sablonYolu = path.join(DOCS, "prompts", "_SABLON-prompt.md");
const sablonTutuculari = new Set(fs.existsSync(sablonYolu) ? oku(sablonYolu).replace(/<!--[\s\S]*?-->/g, "").match(/<[^<>\n]+>/g) || [] : []);

// space.md, radius.md gibi tasarım tokenları dosya adı değildir; ön ekleri token tablolarının ilk hücresinden okunur
const tokenOnEkleri = new Set(["color", "text", "space", "radius"]);
for (const metin of [...[...dokumanlar.values()].map((x) => x.govde), promptlar.get("P-00")?.blok || ""])
  for (const t of metin.matchAll(/^\|\s*`([a-z]+)\.[a-z]/gm)) tokenOnEkleri.add(t[1]);
const tokenMi = (s) => /^[a-z]+\.md$/.test(s) && tokenOnEkleri.has(s.slice(0, -3));

const kodUretir = (p) => !["hayir", "hayır", "false", false].includes(p.kod_uretir);
for (const p of promptlar.values()) {
  const aktif = p.durum === "aktif";
  for (const k of ["baslik", "durum", "rev", "kod_rev"]) if (p[k] == null) bul("O", "biçim", `Prompt alanı eksik: ${k}`, p.yol);
  if (p.durum && !["taslak", "aktif", "arsiv"].includes(p.durum)) bul("O", "biçim", `Geçersiz prompt durumu: ${p.durum}`, p.yol);
  if (p.durum === "arsiv") continue;

  // Kendine yeterlilik
  if (p.blok == null) bul("Y", "biçim", "PROMPT:BASLANGIC / PROMPT:BITIS işaretleri yok.", p.yol);
  else {
    // "Çıktı" bölümü üretilecek dosyaları sayar (ör. README.md); orada yalnız docs/ ve wiki/ yasaktır.
    const govde = p.blok.replace(/<!--[\s\S]*?-->/g, "");
    const ciktiHaric = govde.replace(/^## (?:\d+\.\s*)?Çıktı[^\n]*\n[\s\S]*?(?=^## |(?![\s\S]))/m, "");
    const dis = [
      ...(ciktiHaric.match(/[^\s`()[\]"'|<>]+\.md\b/g) || []).filter((s) => !tokenMi(s)),
      ...(govde.match(/(?<![\w./-])(?:docs|wiki)\/[^\s`()[\]"'|<>]*/g) || []),
    ];
    if (dis.length) bul("Y", "kendine-yetmiyor", `Prompt gövdesi başka bir belgeye referans veriyor: ${[...new Set(dis)].join(", ")}. İçeriği gövdeye yazın; referans yalnız frontmatter'da.`, p.yol);
    const kodsuz = govde.replace(/```[\s\S]*?```/g, "").replace(/`[^`\n]*`/g, "");
    const bos = [
      ...(kodsuz.match(/<[^<>\n]{3,}>/g) || []).filter((s) => !/^<\/?[a-z][\w-]*>?$/i.test(s)),
      ...(govde.match(/<[^<>\n]+>/g) || []).filter((s) => sablonTutuculari.has(s)),
      ...(govde.match(/#_{3,}/g) || []),
    ];
    if (aktif && bos.length) bul("Y", "doldurulmamış", `Aktif prompt gövdesinde şablon yer tutucusu kalmış: ${[...new Set(bos)].slice(0, 3).join(" ")}`, p.yol);
  }

  // Kimlikler
  const kapsar = dizi(p.kapsar);
  const yok = kapsar.filter((id) => !tanimlar.has(id));
  if (yok.length) bul("Y", "kırık-kimlik", `kapsar alanında tanımı olmayan kimlik(ler): ${yok.join(", ")}`, p.yol);
  const kalkan = kapsar.filter((id) => tanimlar.get(id)?.kaldirildi);
  if (kalkan.length) bul("O", "bayat", `Kaldırılmış gereksinimi kapsıyor: ${kalkan.join(", ")}`, p.yol);
  for (const o of dizi(p.onkosul)) if (!promptlar.has(o) && !mdListe(path.join(DOCS, "prompts")).some((f) => path.basename(f).startsWith(o + "-")))
    bul("O", "kırık-bağlantı", `Önkoşul prompt yok: ${o}`, p.yol);
  if (p.son_karar && !kararlar.has(p.son_karar)) bul("O", "kırık-bağlantı", `son_karar bulunamadı: ${p.son_karar}`, p.yol);

  // Bayatlık
  p.bayatNedenleri = [];
  const kapsarKume = new Set(kapsar);
  for (const s of dizi(p.kaynaklar)) {
    const m = String(s).match(/^(.+?)@(\d+)$/);
    if (!m) { bul("O", "biçim", `kaynaklar satırı "yol@rev" biçiminde değil: ${s}`, p.yol); continue; }
    const [_, dosya, r] = m;
    const d = dokumanlar.get(dosya);
    if (!d) { bul("Y", "kırık-bağlantı", `Kaynak doküman yok: ${dosya}`, p.yol); continue; }
    if (aktif && d.fm.durum !== "onayli") bul("Y", "onaysız-kaynak", `Aktif prompt onaylanmamış dokümandan derlenmiş: ${dosya}`, p.yol);
    const guncel = d.fm.rev ?? 0;
    if (guncel <= +r) continue;
    const ilgili = kararDegisiklikleri.filter((c) => c.dosya === dosya && c.yeni > +r);
    const kapsananRevler = new Set(ilgili.map((c) => c.yeni));
    const kararsiz = [];
    for (let v = +r + 1; v <= guncel; v++) if (!kapsananRevler.has(v)) kararsiz.push(v);
    const kesisen = ilgili.filter((c) => c.idler.some((id) => kapsarKume.has(id)));
    if (kesisen.length) p.bayatNedenleri.push(`${dosya} @${r}→@${guncel}: ${[...new Set(kesisen.map((c) => c.karar))].join(", ")} kapsadığı kimlikleri değiştirdi`);
    if (kararsiz.length) p.bayatNedenleri.push(`${dosya} rev ${kararsiz.join(", ")} karar kaydı olmadan değişmiş; kapsamı etkileyip etkilemediği bilinmiyor`);
    if (!kesisen.length && !kararsiz.length)
      bul("D", "kaynak-ilerledi", `${dosya} @${r}→@${guncel} değişti ama kapsadığı kimlikler etkilenmedi; kaynak rev'i güncellenebilir.`, p.yol);
  }
  const sonNo = kararNo(p.son_karar);
  for (const k of kararlar.values()) {
    if (k.durum === "reddedildi" || kararNo(k.id) <= sonNo) continue;
    const kes = dizi(k.etkilenen_idler).filter((id) => kapsarKume.has(id));
    if (kes.length && !p.bayatNedenleri.some((n) => n.includes(k.id)))
      p.bayatNedenleri.push(`${k.id} (${kes.join(", ")}) son derlemeden (${p.son_karar || "hiç"}) sonra gelmiş`);
  }
  if (p.bayatNedenleri.length) bul("Y", "bayat-prompt", `Prompt yeniden derlenmeli: ${p.bayatNedenleri.join(" · ")}`, p.yol);

  // Kod durumu
  if (aktif && kodUretir(p)) {
    if ((p.kod_rev ?? 0) === 0) bul("D", "çalıştırılmadı", "Prompt henüz çalıştırılmamış (kod_rev: 0).", p.yol);
    else if (p.kod_rev < p.rev) bul("O", "bayat-kod", `Kod rev ${p.kod_rev}'e göre üretilmiş, prompt rev ${p.rev}. Yeniden çalıştırma gerekiyor.`, p.yol);
    else if (p.kod_rev > p.rev) bul("O", "biçim", `kod_rev (${p.kod_rev}) rev'den (${p.rev}) büyük olamaz.`, p.yol);
  }
}

// Önkoşul döngüsü
{
  const durum = new Map();
  const ziyaret = (id, yigin) => {
    if (durum.get(id) === 2) return;
    if (durum.get(id) === 1) { bul("O", "döngü", `Önkoşul döngüsü: ${[...yigin, id].join(" → ")}`, promptlar.get(id)?.yol); return; }
    durum.set(id, 1);
    for (const o of dizi(promptlar.get(id)?.onkosul)) if (promptlar.has(o)) ziyaret(o, [...yigin, id]);
    durum.set(id, 2);
  };
  for (const id of promptlar.keys()) ziyaret(id, []);
}

// ---------- kapsama ve sayımlar ----------
const aktifPromptlar = [...promptlar.values()].filter((p) => p.durum === "aktif");
const kapsayan = new Map();
for (const p of aktifPromptlar) for (const id of dizi(p.kapsar)) kapsayan.set(id, [...(kapsayan.get(id) || []), p.id]);
const onEkiNe = (id) => id.split("-")[0];
const gecerliTanimlar = [...tanimlar.entries()].filter(([, t]) => !t.kaldirildi).map(([id]) => id);
if (aktifPromptlar.length) {
  for (const id of gecerliTanimlar) {
    if (kapsayan.has(id)) continue;
    const on = onEkiNe(id);
    if (["FR", "SEC"].includes(on)) bul("O", "kapsanmamış", `${id} hiçbir aktif promptta yok.`, path.join(KOK, tanimlar.get(id).dosya));
    else if (["DM", "SCR", "NFR"].includes(on)) bul("D", "kapsanmamış", `${id} hiçbir aktif promptta yok.`, path.join(KOK, tanimlar.get(id).dosya));
  }
}
const kontroller = sema.fm?.kontroller || {};
for (const [k, v] of Object.entries(kontroller)) {
  const m = k.match(/^min_([A-Z]+)$/);
  if (!m || !(v > 0)) continue;
  const n = gecerliTanimlar.filter((id) => onEkiNe(id) === m[1]).length;
  if (n < v) bul("Y", "proje-kuralı", `${m[1]} tanım sayısı ${n}, en az ${v} olmalı (PDD.md → kontroller).`, semaYolu);
}

// ---------- git: rev artırılmadan değişen onaylı doküman ----------
try {
  const st = execFileSync("git", ["-c", "core.quotePath=false", "status", "--porcelain", "--", rel(DOCS)], { cwd: KOK, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
  for (const satir of st.split("\n").filter(Boolean)) {
    const dosya = satir.slice(3).trim().replace(/^"|"$/g, "");
    const d = dokumanlar.get(dosya);
    if (!d) continue;
    let eski;
    try { eski = frontmatter(execFileSync("git", ["show", `HEAD:${dosya}`], { cwd: KOK, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] })).fm; } catch { continue; }
    if (eski?.durum === "onayli" && eski.rev === d.fm.rev)
      bul("O", "kararsız-değişiklik", `Onaylı doküman rev artırılmadan değiştirilmiş (rev ${d.fm.rev}). pdd-decide ile kaydedin ya da değişikliği geri alın.`, d.yol);
  }
} catch { /* git yok ya da depo değil */ }

// ---------- indeks ----------
function indeksBloklari() {
  const tablo = (baslik, satirlar) => [baslik, baslik.replace(/[^|]+/g, "---"), ...satirlar].join("\n");
  const dok = tablo("| Doküman | Durum | Rev | Son karar |",
    [...dokumanlar.entries()].map(([y, d]) => `| [${y.replace(/^docs\//, "")}](${path.relative(DOCS, d.yol).split(path.sep).join("/")}) | ${d.fm.durum ?? "?"} | ${d.fm.rev ?? "?"} | ${d.fm.son_karar ?? "—"} |`));
  const sirali = [];
  const g = new Set();
  const ekle = (id) => { if (g.has(id) || !promptlar.has(id)) return; g.add(id); dizi(promptlar.get(id).onkosul).forEach(ekle); sirali.push(promptlar.get(id)); };
  [...promptlar.keys()].sort().forEach(ekle);
  const prm = tablo("| Prompt | Başlık | Durum | Rev | Kod | Önkoşul | Uyarı |",
    sirali.map((p) => {
      const uyari = p.bayatNedenleri?.length ? "⚠ prompt bayat" : p.durum === "aktif" && kodUretir(p) && p.kod_rev > 0 && p.kod_rev < p.rev ? "⚠ kod bayat" : p.durum === "aktif" && kodUretir(p) && !p.kod_rev ? "çalıştırılmadı" : "";
      return `| [${p.id}](${path.relative(DOCS, p.yol).split(path.sep).join("/")}) | ${p.baslik ?? ""} | ${p.durum} | ${p.rev} | ${kodUretir(p) ? p.kod_rev : "—"} | ${dizi(p.onkosul).join(", ") || "—"} | ${uyari} |`;
    }));
  const krr = tablo("| Karar | Başlık | Tarih | Durum | Etkilenen |",
    [...kararlar.values()].sort((a, b) => kararNo(a.id) - kararNo(b.id)).map((k) =>
      `| [${k.id}](${path.relative(DOCS, k.yol).split(path.sep).join("/")}) | ${k.baslik ?? ""} | ${k.tarih ?? ""} | ${k.durum ?? ""} | ${dizi(k.etkilenen_idler).join(", ")} |`));
  const gruplar = {};
  for (const id of gecerliTanimlar) (gruplar[onEkiNe(id)] ||= []).push(id);
  const kps = tablo("| Tür | Tanımlı | Aktif promptta | Kapsanmayan |",
    Object.entries(gruplar).sort().map(([on, ids]) => {
      const eksik = ids.filter((i) => !kapsayan.has(i));
      return `| ${on} | ${ids.length} | ${ids.length - eksik.length} | ${eksik.slice(0, 8).join(", ")}${eksik.length > 8 ? " …" : ""} |`;
    }));
  return { DOKUMANLAR: dok, PROMPTLAR: prm, KARARLAR: krr, KAPSAMA: kps };
}
const indeksYolu = path.join(DOCS, "00-index.md");
if (fs.existsSync(indeksYolu)) {
  const bloklar = indeksBloklari();
  let metin = oku(indeksYolu);
  const eski = metin;
  for (const [ad, icerik] of Object.entries(bloklar)) {
    const re = new RegExp(`(<!-- PDD:${ad}:BASLANGIC -->)[\\s\\S]*?(<!-- PDD:${ad}:BITIS -->)`);
    metin = metin.replace(re, `$1\n${icerik}\n$2`);
  }
  if (has("--index")) { if (metin !== eski) fs.writeFileSync(indeksYolu, metin); }
  else if (metin !== eski) bul("D", "indeks", "00-index.md güncel değil; --index ile yeniden üretin.", indeksYolu);
}

// ---------- çıktı ----------
if (has("--siradaki")) {
  const tur = opt("--siradaki");
  if (tur === "karar") {
    const n = Math.max(0, ...[...kararlar.keys()].map(kararNo)) + 1;
    console.log(`D-${String(n).padStart(3, "0")}`);
  } else {
    const n = Math.max(-1, ...[...promptlar.keys()].map((id) => Number(id.slice(2)) || 0)) + 1;
    console.log(`P-${String(n).padStart(2, "0")}`);
  }
  process.exit(0);
}

if (has("--prompt")) {
  const id = opt("--prompt");
  const p = promptlar.get(id);
  if (!p) { console.error(`Prompt bulunamadı: ${id}`); process.exit(2); }
  const ilgili = bulgular.filter((b) => b.dosya === rel(p.yol));
  const engel = ilgili.filter((b) => b.seviye === "Y");
  console.log(`${id} — ${p.baslik} | durum: ${p.durum} | rev: ${p.rev} | kod_rev: ${p.kod_rev}`);
  console.log(`Önkoşullar: ${dizi(p.onkosul).join(", ") || "yok"}`);
  for (const b of ilgili) console.log(`[${b.seviye}] ${b.kategori}: ${b.mesaj}`);
  if (p.durum !== "aktif") { console.log("ENGEL: prompt aktif değil."); process.exit(1); }
  if (engel.length) { console.log("ENGEL: önce yukarıdaki [Y] bulgularını düzeltin (pdd-decide / pdd-compile / pdd-init onayla)."); process.exit(1); }
  // Önkoşul promptlar da yapay zekâya verilir; biri eksikse bu prompt da hazır değildir.
  const zincir = new Set();
  const topla = (pid) => { for (const o of dizi(promptlar.get(pid)?.onkosul)) if (o !== id && !zincir.has(o)) { zincir.add(o); topla(o); } };
  topla(id);
  const hazirDegil = [];
  for (const o of zincir) {
    const op = promptlar.get(o);
    if (!op) hazirDegil.push(`${o} yok`);
    else if (op.durum !== "aktif") hazirDegil.push(`${o} aktif değil (durum: ${op.durum})`);
    else {
      const y = bulgular.filter((b) => b.seviye === "Y" && b.dosya === rel(op.yol));
      if (y.length) hazirDegil.push(`${o}: ${[...new Set(y.map((b) => b.kategori))].join(", ")}`);
    }
  }
  if (hazirDegil.length) { console.log(`ENGEL: önkoşul hazır değil — ${hazirDegil.join(" · ")}`); process.exit(1); }
  console.log("Çalıştırılabilir.");
  process.exit(0);
}

const sira = { Y: 0, O: 1, D: 2 };
bulgular.sort((a, b) => sira[a.seviye] - sira[b.seviye] || a.kategori.localeCompare(b.kategori));
const say = (s) => bulgular.filter((b) => b.seviye === s).length;

if (has("--json")) {
  console.log(JSON.stringify({ ozet: { dokuman: dokumanlar.size, karar: kararlar.size, prompt: promptlar.size, tanim: tanimlar.size, Y: say("Y"), O: say("O"), D: say("D") }, bulgular }, null, 2));
} else {
  console.log(`PDD denetimi — ${dokumanlar.size} doküman, ${tanimlar.size} tanım, ${kararlar.size} karar, ${promptlar.size} prompt`);
  console.log(`Bulgular: Y:${say("Y")} O:${say("O")} D:${say("D")}${has("--index") ? " · 00-index.md güncellendi" : ""}`);
  for (const b of bulgular) console.log(`[${b.seviye}] ${b.kategori}${b.dosya ? ` (${b.dosya})` : ""}: ${b.mesaj}`);
}
process.exit(has("--kati") && say("Y") ? 1 : 0);
