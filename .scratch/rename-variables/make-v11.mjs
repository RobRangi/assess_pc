// Builds v11 from v10 and the approved names.txt. Run from the repo root:
//   node .scratch/rename-variables/make-v11.mjs
// Line numbers below are v10 line numbers. v10 is never written.
import fs from 'node:fs';

const dir = '.scratch/rename-variables/';
const base = 'hsg_tenancy_income_changes_n_weeks_v';
const src = fs.readFileSync(base + '10.sas', 'utf8').replace(/\r\n/g, '\n').split('\n');

const byOld = new Map();
for (const t of fs.readFileSync(dir + 'names.txt', 'utf8').split(/\r?\n/)) {
  if (!t || t[0] === '#') continue;
  const [kind, key, nw] = t.split('|');
  const old = key.split('@')[0];
  if (!byOld.has(old)) byOld.set(old, {});
  byOld.get(old)[kind] = nw;
}
// The table shows item 1 of each numbered family in the CMS macro.
for (const [o, n, max] of [['table', 'evidence_table', 5], ['short_name_table', 'evidence_name', 5],
  ['income_variable', 'amount_column', 5], ['freq_variable', 'frequency_column', 3]])
  for (let i = 1; i <= max; i++) byOld.set(o + i, { mvar: n + i });

const range = (a, b) => Array.from({ length: b - a + 1 }, (_, i) => a + i);

// Words with ordinary meanings: rename only on these lines.
const only = {
  vars: [374, 377, 378, 405, 409], gross: range(751, 876), net: range(751, 881),
  signatory: [1515, 1520], freq: range(1961, 1969), incm: [1577, 1613, 1876, 2813, 4183],
  srte: [2202, 2219, 2225, 2237, 4182], ssup: [2827, 2832], warrants: [1773, 1781, 1840],
  entitlement: [2055, 2062, 2072], exceptions: [2068, 4420], date: [1924],
  income: [2002, 2004, 2006, 2045, 2048, 2052, 3819, 3975, 3977, 3979], order: [2159, 2167, 2176],
  temp: [2154, 2156, 2801], all: [2307, 2353], change: [2611, 2616, 2618, 2625, 4187, 4188],
  cirp: [2865, 3569, 3654, 3678, 3763, 3772], boarders: [3222, 3233, 3248],
  count: [3247, 3252, 3256, 3261], board: [3819, 3976, 3978, 3980],
  inc: [3854, 3986, 3987, 3988, 3997], js: [3854, 3986, 3987, 3988, 3997],
  est: [3900, 4036, 4037, 4039], source: range(4178, 4335), check: [4417, 4522],
  input: [1796], output: [1796], short: [2909, 2942],
  out: [3819, 3854, 3976, 3978, 3980, 3986, 3987, 3988, 3997],
};
// Steps that still hold source columns under their source names.
const sourceCols = new Set(('srtecde reffecdt ratepw ratedec2 abrate serv srvst pnswn nsrt rsncd srtet effdt '
  + 'inpdt inptime sanctcd recompdt sanctdt sanctpct sanctamt swn2 incno incst inccd amnt freq chgtp chgdt '
  + 'amountpaid_ weeklyincome_summed assetsvalue_summed otherincome_summed wagesorsalary_summed').split(' '));
const sourceLines = new Set([[994, 998], [1150, 1175], [1537, 1554], [1573, 1575], [1577, 1582],
  [1611, 1628], [1671, 1673], [1876, 1883], [1897, 1930], [2145, 2161], [2202, 2223], [2812, 2817],
  [2823, 2829], [2865, 2875], [3587, 3592], [4183, 4183]].flatMap(([a, b]) => range(a, b)));
// Messages that name source tables and columns.
const messages = new Set([453, 788, 816]);

function newName(word, n, before, after, inString) {
  const old = word.toLowerCase(), k = byOld.get(old);
  if (!k) return null;
  if (/(swffull|curcfull|hsgmart|ipvwaifa|salsfull|waspfull|hsgday)\.$/i.test(before)) return null;
  if (sourceCols.has(old) && (sourceLines.has(n) || messages.has(n))) return null;
  if (old === 'srte' && messages.has(n)) return null;
  const amp = /&$/.test(before) || /&=$/.test(before);
  if (amp) return k.parm || k.mvar || null;
  if (inString && !old.includes('_')) return null;
  if (only[old] && !only[old].includes(n)) return null;
  if (old === 'income') return n >= 3819 ? k.parm : k.col;
  if (old === 'full' || old === 'calculated') return after[0] === '[' ? k.array : null;
  if (old === 'amnt') return after[0] === '{' ? k.array : k.col;
  if (old === 'primary_swn') return (n === 1520 && /^\)/.test(after)) || /^\.\)/.test(after) ? k.fmt : null;
  if (k.fmt && k.data) return /\$$/.test(before) || (/use_fmt/.test(src[n - 1]) && /^\);/.test(after)) ? k.fmt : k.data;
  if (old === 'mixed_custody') return [1287, 1340, 1353].includes(n) ? k.data : k.col;
  if (old === 'all_income') return [3671, 3902].includes(n) ? k.data : k.col;
  if (old === 'aga_income_flag') return n === 4420 || (n === 4343 && /^data $/.test(before)) ? k.data : k.col;
  if (old === 'tax_rate_s') return n >= 2307 && n <= 2319 ? k.col : k.mvar;
  if (old === 'est_irr' || old === 'hh_irr') return k.macro;
  return Object.values(k)[0];
}

// The exception call builds income_exceptions from its suffix.
// CMS macro: dataset names built from the short name.
const templates = [
  [/income_&short\._all/g, '&evidence_name._evidence'], [/income_&short\._summed/g, '&evidence_name._weekly'],
  [/income_&short\._last/g, '&evidence_name._latest'], [/income_&short\./g, '&evidence_name._current'],
  [/exclusions_&short\./g, '&evidence_name._changes'], [/exclusion_&short\./g, '&evidence_name._new_evidence'],
  [/exc_check_&short\./g, '&evidence_name._amount_check'],
  [/&&short_name_table&/g, '&&evidence_name&'], [/&&income_variable&/g, '&&amount_column&'],
  [/&&freq_variable&/g, '&&frequency_column&'], [/&&table&/g, '&&evidence_table&'],
  [/^(\s+dataout=)excep,/, '$1exceptions,'], [/= D6_ASSET;/, '= CMS_ASSET;'], [/= D15_OTHER_INCOME;/, '= CMS_OTHER_INCOME;'],
  [/= D37_WAGES_SALARY;/, '= CMS_WAGES_SALARY;'], [/= D38_FTC;/, '= CMS_FTC;'], [/= D39_MFTC;/, '= CMS_MFTC;'],
];

const benefit = 'serv=service_code srvst=benefit_status_code';
const mainMap = [], suppMap = [];
{
  let target = mainMap;
  src.forEach((l, i) => {
    if (/^data supp_column_spec;/.test(l)) target = suppMap;
    const m = /^\d+\|(\w+)\|/.exec(l);
    const nw = m && byOld.get(m[1].toLowerCase())?.col;
    if (nw) target.push(`${nw}=${m[1]}`);
  });
}
const list = (items, pad) => items.map((x, i) => (i ? ' '.repeat(pad) : '') + x).join('\n');

// Added code. Each edit changes one line after renaming: [line, find, replace].
const edits = [
  [995, 'abrate)', `abrate\n                             rename=(srtecde=benefit_rate_code\n                                     reffecdt=rate_effective_date\n                                     ratepw=weekly_rate\n                                     ratedec2=rate_description\n                                     abrate=threshold_amount))`],
  [1154, 'age)', `age\n                                       rename=(serv=service_code\n                                               srvst=benefit_status_code\n                                               pnswn=partner_swn))`],
  [1166, 'age)', `age\n                                       rename=(serv=service_code\n                                               srvst=benefit_status_code\n                                               pnswn=partner_swn))`],
  [1537, ')', `\n                      rename=(${benefit}\n                              rsncd=benefit_reason_code srtet=payable_rate_code\n                              nsrt=nonstandard_rate))`],
  [1538, 'srvst)', `srvst\n                                rename=(${benefit}\n                                        nsrt=nonstandard_rate))`],
  [1573, 'sex)', 'sex rename=(pnswn=partner_swn))'],
  [1611, 'child_care_exemption)', 'child_care_exemption\n                             rename=(serv=service_code))'],
  [1612, 'slp_exemption_text)', 'slp_exemption_text\n                            rename=(serv=service_code))'],
  [1672, 'sanctamt)', `sanctamt\n                                rename=(inpdt=input_date inptime=input_time\n                                        sanctcd=sanction_code\n                                        recompdt=recompliance_date\n                                        sanctdt=sanction_date\n                                        sanctpct=sanction_percent\n                                        sanctamt=sanction_amount))`],
  [1899, 'in=in_benefit)', 'in=in_benefit rename=(service_code=serv))'],
  [1918, "incm/incms')", `incm/incms'\n                               rename=(serv=service_code\n                                       effdt=effective_from_date\n                                       incno=income_record_number\n                                       incst=income_status_code\n                                       inccd=income_code\n                                       amnt=income_amount\n                                       freq=income_frequency_code))`],
  [2145, ';', ' (rename=(swn2=second_swn srvst=benefit_status_code\n                          effdt=effective_from_date));'],
  [2202, ')', `\n                            rename=(${benefit}\n                                    rsncd=benefit_reason_code\n                                    effdt=effective_from_date\n                                    inpdt=input_date inptime=input_time\n                                    chgtp=rate_change_type_code))`],
  [2827, 'maints)', 'maints\n                                              rename=(serv=service_code))'],
  [2865, 'rename=(wklyrt=cirp_weekly_payment)', 'rename=(wklyrt=cirp_weekly_payment\n                            chgdt=cirp_change_date)'],
  [3281, ';', ' (rename=(amountpaid_=cms_rent_text));'],
  [3588, 'assetsvalue_summed)', 'assetsvalue_summed\n                            rename=(weeklyincome_summed=cms_asset_weekly_income\n                                    assetsvalue_summed=cms_asset_value))'],
  [3590, 'otherincome_summed)', 'otherincome_summed\n                                      rename=(otherincome_summed=cms_other_income))'],
  [3592, 'wagesorsalary_summed)', 'wagesorsalary_summed\n                                   rename=(wagesorsalary_summed=cms_wages_salary))'],
  [4183, "where=(incst = '1'))", "where=(incst = '1')\n                                     rename=(effdt=effective_from_date))"],
  [4843, ';', ` (rename=(${list(mainMap, 35)}));`],
  [4861, ';', ` (rename=(${list(suppMap, 35)}));`],
];

// Comments above the two places where output names are applied.
const commentAfter = new Map([
  [4837, ['*   - RENAME maps internal names to the frozen S2P names (ADR 0001).          ;']],
  [4856, ['*   - RENAME maps internal names to the frozen file names (ADR 0001).         ;']],
]);

// Ordinary words used as names in comments: rename only these, on these lines.
const commentWords = JSON.parse(fs.existsSync(dir + 'comment-words.json')
  ? fs.readFileSync(dir + 'comment-words.json', 'utf8') : '{}');

function renameComment(line, n) {
  const before = line;
  let t = line.replace(/[A-Za-z_]\w*/g, (w, at) => {
    const o = w.toLowerCase(), k = byOld.get(o);
    const fixed = commentWords[n]?.[w];
    if (fixed) return fixed;
    if (!k || sourceCols.has(o) || !o.includes('_') || /[.]$/.test(line.slice(0, at)) && /swffull/i.test(line)) return w;
    if (o === 'primary_swn') return w;
    const nw = o === 'all_income' ? k.col : o === 'all_caseparticipant' ? k.data : Object.values(k)[0];
    return w === w.toUpperCase() ? nw.toUpperCase() : nw;
  });
  const whole = commentWords[n]?.['='];
  if (whole) t = /^\s*%?\*+\s*/.exec(line)[0] + whole.trimStart() + ' ' + /\**;$/.exec(line.trimEnd())[0];
  if (t === before) return [line];
  const m = /^(\s*)(%?\*+)(\s*)(.*?)\s*(\**;)$/.exec(t);
  if (!m) return [t];
  const [, ind, star, gap, text, end] = m, width = before.length;
  const room = width - end.length - 1, out = [];
  let cur = ind + star + gap + text;
  const hang = ind + star + gap + (text.startsWith('- ') ? '  ' : '');
  while (cur.length > room) {
    const cut = cur.lastIndexOf(' ', room);
    if (cut <= hang.length) break;
    out.push(cur.slice(0, cut));
    cur = hang + cur.slice(cut + 1);
  }
  out.push(cur);
  return out.map(x => x.padEnd(width - end.length) + end);
}

function renameCode(line, n) {
  if (/^\d+\|/.test(line)) return line; // output column specifications
  let t = line;
  for (const [a, b] of templates) t = t.replace(a, b);
  let out = '', i = 0, q = null;
  while (i < t.length) {
    const c = t[i];
    if (q ? c === q : c === "'" || c === '"') { q = q ? null : c; out += c; i++; continue; }
    const m = /^[A-Za-z_]\w*/.exec(t.slice(i));
    if (!m || /\w/.test(t[i - 1] || '')) { out += c; i++; continue; }
    out += newName(m[0], n, t.slice(0, i), t.slice(i + m[0].length), !!q) || m[0];
    i += m[0].length;
  }
  return out;
}

// Splits a long code line. hang is the indent for the lines it continues on.
function wrap(line, hang) {
  const out = [];
  let cur = line;
  while (cur.length > 88) {
    // Prefer to break before a clause, then after a comma, then between names.
    // Break at an arithmetic operator only when nothing else fits.
    const first = /^\s*/.exec(cur)[0].length;
    let cut = -1, best = -1, depth = 0, q = null;
    for (let i = first + 1; i <= 88; i++) {
      if (q) { if (cur[i] === q) q = null; continue; }
      if (cur[i] === "'" || cur[i] === '"') { q = cur[i]; continue; }
      if (cur[i] === '(') depth++; else if (cur[i] === ')') depth--;
      if (cur[i] !== ' ') continue;
      const prev = cur.slice(0, i), next = cur.slice(i + 1);
      let score;
      if (/(=|<|>|\b(le|ge|lt|gt|eq|ne|in|not|and|or|then|else|if|when|by|data|set))$/i.test(prev)
        || /^(=|<|>|(le|ge|lt|gt|eq|ne|in)\b)/i.test(next)) continue;
      if (/[-+/]$/.test(prev) || /^\*/.test(next)) continue;
      if (/\*$/.test(prev) || /^[-+/]/.test(next)) score = 0;
      else score = i < 45 ? 1 : /^(and|or|then|where=|keep=|rename=|out=)/i.test(next) ? 30 - 5 * Math.max(depth, 0)
        : /,$/.test(prev) ? 12 - Math.max(depth, 0) : 5;
      if (score >= best) { best = score; cut = i; }
    }
    if (cut <= first) break;
    out.push(cur.slice(0, cut));
    cur = hang + cur.slice(cut + 1);
  }
  return [...out, cur];
}
const canWrap = l => !/^\d+\||%put/.test(l) && !((l.match(/['"]/g) || []).length % 2);
const isNote = l => l === undefined || /^\s*(%?\*|$)/.test(l);
const nameList = l => /^\s*[\w]+([ ,]+\w+)*[),;]*$/.test(l);

// Wraps code. Text left over from a list of names flows into the next line of that list.
function layout(all) {
  const out = [];
  for (let i = 0; i < all.length; i++) {
    const line = all[i];
    if (isNote(line) || line.length <= 88 || !canWrap(line)) { out.push(line); continue; }
    const own = /^\s*/.exec(line)[0];
    const prev = out.length && !isNote(out.at(-1)) ? out.at(-1) : ';';
    const next = all[i + 1];
    const open = !/;$/.test(line) && !isNote(next);
    const after = open ? /^\s*/.exec(next)[0] : '';
    const hang = after.length > own.length ? after
      : /(;|\bdo;?|then|else)$/.test(prev.trimEnd()) ? own + '    ' : own;
    const parts = wrap(line, hang);
    const rest = parts.at(-1);
    if (parts.length > 1 && open && nameList(rest) && !/[);]$/.test(rest) && nameList(next)) {
      out.push(...parts.slice(0, -1));
      all[i + 1] = hang + rest.trim() + ' ' + next.trim();
      // keep the joined line even when it is short
      continue;
    }
    out.push(...parts);
  }
  return out;
}

const changeLog = `**** 20DEC2026  Rob Rangi      DMAID-16587
****            v11: names now say what they hold. No change to any
****              calculation, to which rows are suppressed or to any output.
****              Columns, macro variables, datasets, macros and formats
****                renamed. Output column names, titles and order unchanged.
****              Source columns are renamed after they are read.
****              Internal names are mapped to the output names once, when
****                each output is built (Section 11).
****`.split('\n').map(l => l.padEnd(80) + '****;');

const out = [];
let inComment = false;
src.forEach((line, idx) => {
  const n = idx + 1;
  if (n === 124) out.push(...changeLog);
  if (n <= 241) { out.push(line); return; }
  const isComment = /^\s*%?\*/.test(line);
  if (isComment) out.push(...renameComment(line, n));
  else {
    let t = renameCode(line, n);
    for (const [at, find, rep] of edits) {
      if (at !== n) continue;
      if (t.split(find).length !== 2) throw new Error(`edit on line ${n} does not fit: ${t}`);
      t = t.replace(find, () => rep);
    }
    out.push(...t.split('\n'));
  }
  if (commentAfter.has(n)) out.push(...commentAfter.get(n));
});
const final = [...out.slice(0, 260), ...layout(out.slice(260))];
fs.writeFileSync(base + '11.sas', final.join('\r\n'));
console.log(`v10 ${src.length} lines, v11 ${final.length} lines; mapped ${mainMap.length} main and ${suppMap.length} suppressed columns`);
console.log('longest code line: ' + Math.max(...final.filter(l => !/^\s*%?\*|^\d+\|/.test(l)).map(l => l.length)));
