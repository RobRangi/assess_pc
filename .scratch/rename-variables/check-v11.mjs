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
  const take = t => { out.push({ t, line }); };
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
      for (const w of s.slice(i, e).match(/\w+|\W/g)) take(w);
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
  ['d37_wages_salary', 'cms_wages_salary'], ['d38_ftc', 'cms_ftc'], ['d39_mftc', 'cms_mftc']]) allow(o, n);

// Names the CMS macro builds: put the v10 pattern back before comparing.
function restore(list) {
  const suffix = { _evidence: ['income_', '_all'], _weekly: ['income_', '_summed'], _latest: ['income_', '_last'],
    _current: ['income_', ''], _changes: ['exclusions_', ''], _new_evidence: ['exclusion_', ''], _amount_check: ['exc_check_', ''] };
  const out = [];
  for (let i = 0; i < list.length; i++) {
    const s = list[i].t === '&' && list[i + 1]?.t === 'evidence_name' && list[i + 2]?.t === '.' && suffix[list[i + 3]?.t];
    if (!s) { out.push(list[i]); continue; }
    const at = t => ({ t, line: list[i].line });
    out.push(at(s[0]), at('&'), at('short'), at('.'));
    if (s[1]) out.push(at(s[1]));
    i += 3;
  }
  return out;
}

const a = tokens(base + '10.sas'), b = restore(tokens(file));
const used = new Map(), added = [], errors = [];
let i = 0, j = 0;
while (i < a.length || j < b.length) {
  const x = a[i]?.t, y = b[j]?.t;
  if (x === y) { i++; j++; continue; }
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
const unused = [...pairs].flatMap(([o, s]) => [...s].map(n => o + ' -> ' + n)).filter(k => !used.has(k));
console.log(`${a.length} v10 tokens compared; ${used.size} renames used ${[...used.values()].reduce((x, y) => x + y, 0)} times; ${added.length} added rename options (${added.reduce((x, g) => x + g.list.length / 3, 0)} pairs)`);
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
