// Checks names.txt against v10 and writes name-table.md. Run from the repo root:
//   node .scratch/rename-variables/build-table.mjs [left]
// "left" also lists the names in v10 that the table does not rename.
import fs from 'node:fs';

const dir = '.scratch/rename-variables/';
const prog = 'hsg_tenancy_income_changes_n_weeks_v10.sas';
const raw = fs.readFileSync(prog, 'latin1').replace(/\r/g, '');
const lines = raw.split('\n');
// Titles in the column specifications can hold apostrophes, so blank them before looking for quotes.
const scan = raw.replace(/^\d+\|(\w+)\|.*$/gm, '$1');

// Blank out comments; keep quoted text and line numbers.
let code = '', start = true;
for (let i = 0; i < scan.length;) {
  const block = /\/\*[\s\S]*?\*\//y, stmt = /%?\*[^;]*;/y, quoted = /'[^']*'|"[^"]*"/y;
  block.lastIndex = stmt.lastIndex = quoted.lastIndex = i;
  let m = block.exec(scan) || (start && stmt.exec(scan));
  if (m) { code += m[0].replace(/[^\n]/g, ' '); i += m[0].length; continue; }
  if ((m = quoted.exec(scan))) { code += m[0]; i += m[0].length; start = false; continue; }
  const c = scan[i++];
  code += c;
  if (c === ';') start = true; else if (/\S/.test(c)) start = false;
}
const codeLines = code.toLowerCase().split('\n');
const idents = new Map();
codeLines.forEach((l, n) => {
  for (const m of l.matchAll(/[a-z_]\w*/g)) if (!idents.has(m[0])) idents.set(m[0], n + 1);
});

// Output columns come from the two column specifications.
const outputs = new Set();
lines.forEach(l => { const m = /^\d+\|(\w+)\|/.exec(l); if (m) outputs.add(m[1].toLowerCase()); });

const sections = [[1, '1']];
lines.forEach((l, n) => {
  const m = /^\s*\*{4} (?:SECTION )?(\d+(?:\([A-E]\d?\))?):/.exec(l);
  if (m && n > 240) sections.push([n + 1, m[1]]);
});
const sectionAt = n => sections.filter(s => s[0] <= n).at(-1)[1];

const kinds = { mvar: 'Macro variable', col: 'Column', array: 'Array', data: 'Dataset',
  fmt: 'Format', macro: 'Macro', parm: 'Macro parameter', func: 'Function' };
const rows = [], bad = [], seenNew = new Map(), seenOld = new Set();

for (const t of fs.readFileSync(dir + 'names.txt', 'utf8').split(/\r?\n/)) {
  if (!t || t[0] === '#') continue;
  const p = t.split('|');
  if (p.length !== 4 || !kinds[p[0]]) { bad.push('bad row: ' + t); continue; }
  const [kind, key, nw, meaning] = p;
  const [old, at] = key.split('@');
  const line = +at || idents.get(old);
  if (!line) bad.push('not in program: ' + old);
  else if (at && !new RegExp('\\b' + old + '\\b').test(codeLines[at - 1])) bad.push(`not on line ${at}: ${old}`);
  if (nw.length > (kind === 'fmt' ? 31 : 32) || !/^[a-z_]\w*$/.test(nw)) bad.push(`bad name (${nw.length}): ${nw}`);
  if (kind === 'fmt' && /\d$/.test(nw)) bad.push('format ends in a digit: ' + nw);
  const k = kind + ':' + nw;
  if (seenNew.has(k)) bad.push(`new ${kind} used twice: ${nw} (${seenNew.get(k)}, ${old})`);
  seenNew.set(k, old);
  if (seenOld.has(kind + ':' + old)) bad.push('old name listed twice: ' + old);
  seenOld.add(kind + ':' + old);
  if (idents.has(nw)) bad.push(`new name already in v10: ${nw} (line ${idents.get(nw)}), for ${kind} ${old}`);
  rows.push({ kind, old, nw, meaning, line, at: !!at, out: kind === 'col' && outputs.has(old) });
}

for (const [a, b] of [['array', 'col'], ['parm', 'mvar']])
  for (const r of rows.filter(r => r.kind === a))
    if (rows.some(q => q.kind === b && q.nw === r.nw)) bad.push(`${a} and ${b} share a new name: ${r.nw}`);

const renamed = new Set(rows.map(r => r.old));
console.log(`${rows.length} rows, ${bad.length} problem(s)`);
if (bad.length) console.log(bad.join('\n'));
console.log('output columns kept as internal names: ' + [...outputs].filter(o => !rows.some(r => r.out && r.old === o)).join(' '));
if (process.argv[2] === 'left')
  console.log('NOT RENAMED\n' + [...idents].filter(([k]) => !renamed.has(k) && (k.includes('_') || k.length > 4)).map(([k, n]) => k + ':' + n).join(' '));
if (bad.length) process.exit(1);

const intro = fs.existsSync(dir + 'intro.md') ? fs.readFileSync(dir + 'intro.md', 'utf8').trimEnd() + '\n' : '';
let md = intro, last = '';
for (const r of rows.map((r, i) => ({ ...r, i, s: sectionAt(r.line) })).sort((a, b) => a.line - b.line || a.i - b.i)) {
  if (r.s !== last) {
    md += `\n## Section ${r.s}\n\n| Kind | Old name | New name | What it holds | Output |\n|---|---|---|---|---|\n`;
    last = r.s;
  }
  md += `| ${kinds[r.kind]} | \`${r.old}\` | \`${r.nw}\` | ${r.meaning} | ${r.out ? 'Yes' : ''} |\n`;
}
fs.writeFileSync(dir + 'name-table.md', md);
console.log('wrote name-table.md; output columns renamed internally: ' + rows.filter(r => r.out).length);
