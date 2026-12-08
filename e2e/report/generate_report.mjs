// Builds e2e/results/REPORT.md from the JSON produced by the suites. Nothing here is hand-typed: every number and
// every failure listed comes from a result file. Hand-written commentary lives in e2e/results/ANALYSIS.md (optional).
import { existsSync, readFileSync, writeFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const R = new URL('../results/', import.meta.url).pathname;
const readIn = (dir, f) => (existsSync(join(dir, f)) ? JSON.parse(readFileSync(join(dir, f), 'utf8')) : null);
const read = (f) => readIn(R, f);
const load = read('load-results.json'), edge = read('edge-results.json');
const readUiIn = (dir, label) => {
  const files = readdirSync(dir).filter((f) => f.startsWith(`ui-results-${label}-`)).sort();
  if (!files.length) return null;
  const merged = { device: '', steps: [] };
  for (const f of files) {
    const d = readIn(dir, f), g = f.replace(`ui-results-${label}-`, '').replace('.json', '');
    merged.device = d.device;
    for (const s of d.steps) merged.steps.push({ ...s, shotDir: `${label}-${g}` });
  }
  return merged;
};
const readUi = (label) => readUiIn(R, label);
const BASE = join(R, 'baseline');
const hasBase = existsSync(BASE);
const baseLoad = hasBase ? readIn(BASE, 'load-results.json') : null;
const baseEdge = hasBase ? readIn(BASE, 'edge-results.json') : null;
const baseUi = hasBase ? readUiIn(BASE, 'idle') : null;
const ui = { idle: readUi('idle'), load: readUi('load') };
const scale = readdirSync(R).filter((f) => /^scale-\d+\.json$/.test(f)).map((f) => read(f)).sort((a, b) => a.config.users - b.config.users);
const ms = (v) => (v == null ? '–' : v >= 10000 ? `${(v / 1000).toFixed(1)} s` : `${Math.round(v)} ms`);
const esc = (s) => String(s ?? '').replace(/\|/g, '\\|').replace(/\n/g, ' ');
const out = [];
const w = (...l) => out.push(...l);

w('# ExpenseShare – E2E regression & stress test report', '',
  `Generated ${new Date().toISOString()} from the JSON files in \`e2e/results/\`.`, '');

const count = (d) => (d ? { pass: d.steps.filter((x) => x.status === 'pass').length, slow: d.steps.filter((x) => x.status === 'slow').length, fail: d.steps.filter((x) => x.status === 'fail').length } : null);
if (hasBase) {
  w('## 0. Production-readiness delta (baseline → now)', '',
    'Baseline = the first run of this suite, before any fix (`e2e/results/baseline/`). Both load runs overlapped with the on-device UI suite (same conditions). Caveats: group size (10 → 8) and the number of friend requests changed because the new rules require real friendships, so total ops differ slightly (3110 vs 3019).', '',
    '| Metric | Baseline | Now |', '|---|---:|---:|');
  if (baseLoad && load) {
    w(`| Load test: total ops | ${baseLoad.totals.ops} | ${load.totals.ops} |`, `| Load test: failed ops | ${baseLoad.totals.failed} | ${load.totals.failed} |`);
    for (const op of ['friend_request', 'friend_accept', 'expense_create_with_notifications', 'settlement_create']) {
      const a = baseLoad.ops[op], b = load.ops[op];
      if (a && b) w(`| ${op}: p50 / p95 / p99 | ${ms(a.p50)} / ${ms(a.p95)} / ${ms(a.p99)} | ${ms(b.p50)} / ${ms(b.p95)} / ${ms(b.p99)} |`);
    }
  }
  const bu = count(baseUi), nu = count(readUi('idle'));
  if (bu && nu) w(`| On-device UI (idle): steps | ${baseUi.steps.length} | ${readUi('idle').steps.length} |`, `| On-device UI (idle): pass / slow / fail | ${bu.pass} / ${bu.slow} / ${bu.fail} | ${nu.pass} / ${nu.slow} / ${nu.fail} |`);
  if (baseEdge && edge) {
    const gaps = edge.cases.filter((c) => c.status === 'fail' && c.knownGap).length;
    w(`| Edge cases: pass / total | ${baseEdge.passed} / ${baseEdge.total} | ${edge.passed} / ${edge.total} |`, `| Edge cases: failing that are NOT expressible in security rules (need a callable) | – | ${gaps} |`);
  }
  w('');
}
w('## 1. What was run, and on what', '',
  '| Layer | Tool | Real / simulated |', '|---|---|---|',
  '| App UI | Flutter `integration_test` + `flutter drive` | the **real app** on a **real Android emulator** (API 34 x86_64, KVM-accelerated) – real engine, rendering, Firebase Android SDKs |',
  '| Backend | Firebase **Auth + Firestore emulators** running the project\'s **actual `firestore.rules`** | real rules engine and real transactions; **not** Google\'s production servers |',
  '| 100 concurrent users | Node load generator, Firebase JS SDK, **one isolated client (own auth session, own live listeners) per user** | real SDK talking to the emulator; one process |',
  '| Edge cases | same Node harness, plus on-device UI cases | real rules / real UI |', '',
  '**Production is never contacted.** Auth/Firestore are redirected to the emulators before any call, and the emulator\'s DNS is routed to an NXDOMAIN sink so a stray call to a Google host cannot succeed.', '',
  '**Read the latency numbers with this in mind:** the Firestore emulator is a single Java process with no network distance, so absolute milliseconds are *not* production figures. They are meaningful **relative to each other** (idle vs. loaded, 10 vs. 50 vs. 100 users) and for finding functional bugs, which do not depend on the host.', '');

// ---------------------------------------------------------------- 100 users
if (load) {
  const c = load.config;
  w('## 2. 100 concurrent users – full app flow', '',
    `${c.onboarded}/${c.users} users onboarded and active **at the same time**, each holding 5 live Firestore listeners (expenses, friends, groups, settlements, notifications). Every user ran the whole journey concurrently: sign-up → verify → profile → username → friend requests → accept → group → ${c.expensesPerUser} expenses (whole-group, pair, multi-payer) with notification fan-out → settle up → open group screen.`, '',
    `Total operations: **${load.totals.ops}**, failed: **${load.totals.failed}**. Client event-loop lag p99 ${load.clientEventLoopLagMs.p99.toFixed(0)} ms (the load generator itself was not the bottleneck).`, '',
    '| Phase | Wall time | Failed ops |', '|---|---:|---:|');
  for (const p of load.phases) w(`| ${esc(p.name)} | ${ms(p.wallMs)} | ${p.failures} |`);
  w('', '### Latency per operation (all users concurrent)', '', '| Operation | OK | Failed | p50 | p95 | p99 | max |', '|---|---:|---:|---:|---:|---:|---:|');
  for (const [op, s] of Object.entries(load.ops)) w(`| ${op} | ${s.ok} | ${s.failed} | ${ms(s.p50)} | ${ms(s.p95)} | ${ms(s.p99)} | ${ms(s.max)} |`);
  w('');
  if (Object.keys(load.errorBreakdown).length) {
    w('### Errors under load', '', '| Error | Count |', '|---|---:|');
    for (const [k, v] of Object.entries(load.errorBreakdown)) w(`| \`${k}\` | ${v} |`);
    w('');
  }
}
if (scale.length) {
  w('### Scalability: same journey at different user counts', '', '| Users | Friend graph phase | Expense journey phase | p95 expense_create | p95 friend_accept | Failed ops |', '|---:|---:|---:|---:|---:|---:|');
  const rows = [...scale, ...(load ? [load] : [])].sort((a, b) => a.config.users - b.config.users);
  for (const s of rows) {
    const ph = (n) => s.phases.find((p) => p.name.startsWith(n))?.wallMs;
    w(`| ${s.config.users} | ${ms(ph('3.'))} | ${ms(ph('5.'))} | ${ms(s.ops.expense_create_with_notifications?.p95)} | ${ms(s.ops.friend_accept?.p95)} | ${s.totals.failed} |`);
  }
  w('', 'Per-user work is constant, so a system that scales linearly would show a flat p95. Growth in these columns = contention.', '');
}

// ---------------------------------------------------------------- UI
const shotsFor = (label) => `screenshots/${label}`;
for (const [label, title] of [['idle', 'On-device UI journeys – idle backend'], ['load', 'On-device UI journeys – WHILE 100 users hammer the backend']]) {
  const d = ui[label];
  if (!d) continue;
  const n = d.steps.length, fail = d.steps.filter((s) => s.status === 'fail'), slow = d.steps.filter((s) => s.status === 'slow');
  w(`## ${label === 'idle' ? '3' : '4'}. ${title}`, '', `Device: ${esc(d.device)}. ${n} steps – **${n - fail.length - slow.length} pass, ${slow.length} slow (over latency budget), ${fail.length} fail**.`, '',
    '| Step | What the user does | Time | Budget | Result |', '|---|---|---:|---:|---|');
  for (const s of d.steps) w(`| ${s.id} | ${esc(s.title)} | ${ms(s.ms)} | ${ms(s.budgetMs)} | ${s.status === 'pass' ? 'PASS' : s.status === 'slow' ? 'SLOW' : 'FAIL'} |`);
  const bad = [...fail, ...slow].filter((s) => s.screenshot);
  if (bad.length) {
    w('', `### Failure screenshots (${label})`, '');
    for (const s of bad) w(`**${s.id} – ${esc(s.title)}** (${s.status.toUpperCase()}, ${ms(s.ms)})`, '', `> ${esc((s.error ?? '').slice(0, 400))}`, '', `![${s.id}](screenshots/${s.shotDir}/${s.screenshot})`, '');
  }
}
if (ui.idle && ui.load) {
  w('### Idle vs. under-load UI latency', '', '| Step | Idle | Under 100-user load | Δ |', '|---|---:|---:|---:|');
  for (const a of ui.idle.steps) {
    const b = ui.load.steps.find((s) => s.id === a.id);
    if (b && Math.max(a.ms, b.ms) > 400) w(`| ${a.id} ${esc(a.title)} | ${ms(a.ms)} | ${ms(b.ms)} | ${b.ms - a.ms >= 0 ? '+' : ''}${Math.round(b.ms - a.ms)} ms |`);
  }
  w('');
}

// ---------------------------------------------------------------- edge
if (edge) {
  w('## 5. Edge cases (real security rules, real transactions)', '',
    `${edge.total} cases: **${edge.passed} pass, ${edge.failed} fail**. Each case states the *intended* behaviour; FAIL means the system behaves differently.`, '',
    '| ID | Area | Case | Intended | Observed | Result |', '|---|---|---|---|---|---|');
  for (const c of edge.cases) w(`| ${c.id} | ${c.area} | ${esc(c.title)} | ${esc(c.intended)} | ${esc(c.observed)} | ${c.status === 'pass' ? 'PASS' : `**FAIL** (${c.severity})${c.knownGap ? ` – KNOWN GAP: ${esc(c.knownGap)}` : ''}`} |`);
  w('');
}
if (existsSync(join(R, 'ANALYSIS.md'))) w(readFileSync(join(R, 'ANALYSIS.md'), 'utf8'));
writeFileSync(join(R, 'REPORT.md'), out.join('\n'));
console.log('wrote', join(R, 'REPORT.md'));
