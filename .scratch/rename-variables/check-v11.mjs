// Reverses the renames in v11 and compares its code with v10, ignoring comments and spacing.
//   node .scratch/rename-variables/check-v11.mjs [file] [detail]
// Fails on any difference that is neither an approved rename nor an added rename= option.
import fs from 'node:fs';

const dir = '.scratch/rename-variables/';
const base = 'hsg_tenancy_income_changes_n_weeks_v';
const file = process.argv[2] || base + '11.sas';

function tokens(path) {
  const s = fs.readFileSync(path, 'utf8').replace(/\r\n/g, '\n');
  const out = [];
  let start = true, i = 0, line = 1;
  const take = (t, quoted) => { out.push({ t, line, quoted }); };
  while (i < s.length) {
    const c = s[i];
    if (c === '\n') { line++; i++; continue; }
    if (/\s/.test(c)) { i++; continue; }
    const row = (s[i - 1] === '\n' || i === 0) && /^\d+\|[^\n]*/.exec(s.slice(i, i + 400));
    if (row) { take(row[0]); i += row[0].length; start = false; continue; }
    if (s.startsWith('/*', i) || (start && /^%?\*/.test(s.slice(i, i + 2)))) {
      const block = s.startsWith('/*', i), e = block ? s.indexOf('*/', i) + 2 : s.indexOf(';', i) + 1;
      line += s.slice(i, e).split('\n').length - 1; i = e; continue;
    }
    if (c === "'" || c === '"') { // compare quoted text word by word, keeping its spaces
      const e = s.indexOf(c, i + 1) + 1;
      for (const w of s.slice(i, e).match(/\w+|\W/g)) take(w, true);
      line += s.slice(i, e).split('\n').length - 1; i = e; start = false; continue;
    }
    const w = /^\w+/.exec(s.slice(i, i + 200));
    const t = w ? w[0] : c;
    take(t); i += t.length; start = t === ';';
  }
  return out;
}

const pairs = new Map();
const allow = (o, n) => { if (!pairs.has(o)) pairs.set(o, new Set()); pairs.get(o).add(n); };
for (const t of fs.readFileSync(dir + 'names.txt', 'utf8').split(/\r?\n/)) {
  if (!t || t[0] === '#') continue;
  const [, key, nw] = t.split('|');
  allow(key.split('@')[0], nw);
}
for (const [o, n, max] of [['table', 'evidence_table', 5], ['short_name_table', 'evidence_name', 5],
  ['income_variable', 'amount_column', 5], ['freq_variable', 'frequency_column', 3]]) {
  for (let i = 1; i <= max; i++) allow(o + i, n + i);
  allow(o, n);
}
for (const [o, n] of [['d6_asset', 'cms_asset'], ['d15_other_income', 'cms_other_income'],
  ['d37_wages_salary', 'cms_wages_salary'], ['d38_ftc', 'cms_ftc'], ['d39_mftc', 'cms_mftc'], ['excep', 'exceptions']]) allow(o, n);

// Names the CMS macro builds: put the v10 pattern back before comparing.
function restore(list) {
  const suffix = { _evidence: ['income_', '_all'], _weekly: ['income_', '_summed'], _latest: ['income_', '_last'],
    _current: ['income_', ''], _changes: ['exclusions_', ''], _new_evidence: ['exclusion_', ''], _amount_check: ['exc_check_', ''] };
  const out = [];
  for (let i = 0; i < list.length; i++) {
    const s = list[i].t === '&' && list[i + 1]?.t === 'evidence_name' && list[i + 2]?.t === '.' && suffix[list[i + 3]?.t];
    if (!s) { out.push(list[i]); continue; }
    const at = t => ({ t, line: list[i].line, restored: true });
    out.push(at(s[0]), at('&'), at('short'), at('.'));
    if (s[1]) out.push(at(s[1]));
    i += 3;
  }
  return out;
}

const a = tokens(base + '10.sas'), b = restore(tokens(file));
const used = new Map(), added = [], errors = [], kept = new Map();
// Old names left in v11 must be on the reviewed list in kept-names.txt: name|v10 lines|reason.
const reviewed = new Set();
if (fs.existsSync(dir + 'kept-names.txt'))
  for (const t of fs.readFileSync(dir + 'kept-names.txt', 'utf8').split(/\r?\n/)) {
    if (!t || t[0] === '#') continue;
    const [name, where] = t.split('|');
    for (const r of where.split(' ')) {
      const [from, to = from] = r.split('-').map(Number);
      for (let n = from; n <= to; n++) reviewed.add(name + ':' + n);
    }
  }
function keep(old, at) {
  const k = old.t.toLowerCase();
  if (!pairs.has(k) || at.restored || (old.quoted && !k.includes('_')) || reviewed.has(k + ':' + old.line)) return;
  if (!kept.has(k)) kept.set(k, new Map());
  kept.get(k).set(old.line, at.line);
}
let i = 0, j = 0;
while (i < a.length || j < b.length) {
  const x = a[i]?.t, y = b[j]?.t;
  if (x === y) { keep(a[i], b[j]); i++; j++; continue; }
  if (x && y && pairs.get(x.toLowerCase())?.has(y.toLowerCase())) {
    const k = x.toLowerCase() + ' -> ' + y.toLowerCase();
    used.set(k, (used.get(k) || 0) + 1); i++; j++; continue;
  }
  // An added option: "rename=(...)" inside existing brackets, "(rename=(...))" on its own,
  // or one more pair inside an existing rename list.
  let k = j;
  const own = b[k]?.t === '(' && b[k + 1]?.t === 'rename';
  if (own) k++;
  if (b[k]?.t === 'rename' && b[k + 1]?.t === '=' && b[k + 2]?.t === '(') {
    let e = k + 3; while (b[e].t !== ')') e++;
    const list = b.slice(k + 3, e).map(t => t.t);
    if (own) e++;
    added.push({ line: b[j].line, list }); j = e + 1; continue;
  }
  if (x === ')' && y === 'chgdt' && b[j + 1].t === '=' && b[j + 2].t === 'cirp_change_date') {
    added.push({ line: b[j].line, list: ['chgdt', '=', 'cirp_change_date'] }); j += 3; continue;
  }
  errors.push(`v10 line ${a[i]?.line} "${a.slice(i, i + 6).map(t => t.t).join(' ')}" / v11 line ${b[j]?.line} "${b.slice(j, j + 6).map(t => t.t).join(' ')}"`);
  break;
}
// Every pair in an added option must be an approved rename, in either direction.
for (const g of added) for (let p = 0; p < g.list.length; p += 3) {
  const [o, eq, n] = g.list.slice(p, p + 3).map(t => t.toLowerCase());
  if (eq !== '=' || !(pairs.get(o)?.has(n) || pairs.get(n)?.has(o))) errors.push(`added rename not in the table, v11 line ${g.line}: ${o}=${n}`);
}
for (const [k, lines] of kept)
  errors.push(`old name left behind and not reviewed: ${k}, v10 lines ${[...lines.keys()].join(' ')} (v11 ${[...lines.values()].join(' ')})`);

// Every keyword in a call to a macro defined in the file must be one of its parameters.
const v = tokens(file).filter(t => !t.quoted);
const low = v.map(t => t.t.toLowerCase());
const close = k => { let d = 0; do { if (low[k] === '(') d++; if (low[k] === ')') d--; k++; } while (d && k < low.length); return k - 1; };
const params = new Map();
low.forEach((t, k) => {
  if (t !== 'macro' || low[k - 1] !== '%') return;
  const list = new Set();
  if (low[k + 2] === '(') for (let m = k + 3; m < close(k + 2); m++) if (/^[a-z_]/.test(low[m]) && /[(,]/.test(low[m - 1])) list.add(low[m]);
  params.set(low[k + 1], list);
});
low.forEach((t, k) => {
  if (!params.has(t) || low[k - 1] !== '%' || low[k + 1] !== '(') return;
  for (let m = k + 2, d = 0; m < close(k + 1); m++) {
    if (d === 0 && low[m + 1] === '=' && /[(,]/.test(low[m - 1]) && !params.get(t).has(low[m]))
      errors.push(`%${t} has no parameter ${low[m]}=, v11 line ${v[m].line}`);
    if (low[m] === '(') d++; if (low[m] === ')') d--;
  }
});

// Every work dataset that is read must be created. Names built by macros are expanded first.
const text = v.map(t => t.t.toLowerCase()).join(' ').replace(/& /g, '&').replace(/ ?\. ?/g, '.');
const suffixes = [...text.matchAll(/output_suffix = (\w+)/g)].map(m => m[1]);
const evidence = ['cms_asset', 'cms_other_income', 'cms_wages_salary', 'cms_ftc', 'cms_mftc'];
const expand = n => n.includes('&output_suffix.') ? suffixes.map(x => n.replace('&output_suffix.', x))
  : n.includes('&evidence_name.') ? evidence.map(x => n.replace('&evidence_name.', x)) : [n];
const strip = q => { let o = '', d = 0; for (const c of q) { if (c === '(') d++; if (!d) o += c; if (c === ')') d--; } return o; };
const names = q => strip(q).replace(/% \w+/g, ' ').split(/ +/).filter(n => /^[a-z_&][\w&.]*$/.test(n)).flatMap(expand);
const made = new Set(), read = [];
for (const st of text.split(';').map(x => x.trim())) {
  let m;
  if ((m = /^data (.*)$/.exec(st))) names(m[1].replace(/\/ view.*/, '')).forEach(n => made.add(n));
  else if ((m = /^(set|merge) (.*)$/.exec(st))) read.push(...names(m[2].replace(/% (if|else|do|end)\b.*/, '').replace(/ (end|point|nobs) = \w+/g, '')));
  if ((m = /% add_case_to_exceptions \( (\w+) , (\w+) \)/.exec(st))) { read.push(m[1]); made.add(m[2]); }
  for (m of st.matchAll(/\bspec_out = (\w+)/g)) made.add(m[1]);
  for (m of st.matchAll(/% derive_weekly_income \(.*?\boutput_suffix = (\w+)/g)) made.add('income_' + m[1]);
  if ((m = /^create table ([\w&.]+)/.exec(st))) made.add(m[1]);
  if (/^(proc|output) /.test(st)) for (m of st.matchAll(/\bout = ([\w&.]+)/g)) expand(m[1]).forEach(n => made.add(n));
  if (/^proc /.test(st)) for (m of st.matchAll(/\b(?:data|cntlin) = ([\w&.]+)/g)) read.push(...expand(m[1]));
  if (/\bselect\b/.test(st)) for (m of st.matchAll(/\b(?:from|join) ([\w&.]+)/g)) read.push(m[1]);
  if ((m = /% use_fmt \( ([\w&.]+)/.exec(st))) read.push(...expand(m[1]));
}
const missing = [...new Set(read)].filter(n => !made.has(n.replace(/^work\./, '')) && !/^(swffull|curcfull|hsgmart|ipvwaifa|salsfull|waspfull|hsgday|&\w+)\./.test(n) && !/^&/.test(n));
for (const n of missing) errors.push('dataset read but never created: ' + n);

const unused = [...pairs].flatMap(([o, s]) => [...s].map(n => o + ' -> ' + n)).filter(k => !used.has(k));
console.log(`${a.length} v10 tokens compared; ${used.size} renames used ${[...used.values()].reduce((x, y) => x + y, 0)} times; ${params.size} macros and ${new Set(read).size} datasets checked; ${added.length} added rename options (${added.reduce((x, g) => x + g.list.length / 3, 0)} pairs)`);
console.log('approved but not used in code: ' + (unused.join(', ') || 'none'));
if (process.argv[3] === 'detail') {
  added.forEach(g => console.log(`  v11 ${g.line}: ${g.list.join(' ').replace(/ = /g, '=')}`));
  console.log('old names still in v11 code:');
  const left = new Map();
  for (const t of b) if (pairs.has(t.t.toLowerCase())) { const k = t.t.toLowerCase(); (left.get(k) || left.set(k, []).get(k)).push(t.line); }
  for (const [k, l] of left) console.log(`  ${k}: ${[...new Set(l)].slice(0, 30).join(' ')}`);
}
console.log(errors.length ? 'FAIL\n' + errors.join('\n') : 'PASS: v11 code is v10 code apart from the approved renames and added rename options');
process.exit(errors.length ? 1 : 0);
