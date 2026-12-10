// Walks the app in one language, screenshotting each screen and reporting
// English text still visible (fa), plus layout direction checks. Usage:
//   node crawl.js <webdir> <lang> <outdir> [port] [scenario-filter]
const L = require('./lib');
const fs = require('fs');
const path = require('path');

const [dir, lang, outDir, port = '8099', only = ''] = process.argv.slice(2);
const arbDir = path.join(__dirname, '../../lib/l10n');
const en = JSON.parse(fs.readFileSync(path.join(arbDir, 'app_en.arb'), 'utf8'));
const fa = JSON.parse(fs.readFileSync(path.join(arbDir, `app_${lang}.arb`), 'utf8'));
// English text -> text in the language under test.
const byEnglish = new Map();
for (const [k, v] of Object.entries(en)) {
  if (k.startsWith('@') || typeof v !== 'string' || /\{/.test(v)) continue;
  if (!byEnglish.has(v)) byEnglish.set(v, fa[k]);
}
const tt = (english) => (lang === 'en' ? english : byEnglish.get(english) || english);

// Click the semantics node whose label equals `text` (first line), else
// contains it; the smallest match wins.
async function tap(page, english, { contains = false, nth = 0 } = {}) {
  const text = tt(english);
  const hit = await page.evaluate(({ text, contains, nth }) => {
    const nodes = [...document.querySelectorAll('flt-semantics, [role]')].map((e) => {
      const l = (e.getAttribute('aria-label') || (e.children.length === 0 ? e.textContent : '') || '').trim();
      const r = e.getBoundingClientRect();
      return { l, r, area: r.width * r.height };
    }).filter((n) => n.l && n.area > 0 && (contains ? n.l.includes(text) : n.l === text || n.l.split('\n')[0] === text));
    nodes.sort((a, b) => a.area - b.area);
    const n = nodes[nth];
    return n ? { x: n.r.x + n.r.width / 2, y: n.r.y + n.r.height / 2 } : null;
  }, { text, contains, nth });
  if (!hit) { console.log(`   (tap miss: ${english} -> ${text})`); return false; }
  await page.mouse.click(hit.x, hit.y);
  await page.waitForTimeout(1100);
  return true;
}

const SCENARIOS = [
  ['home', async () => true],
  ['chats', (p) => tap(p, 'Chats')],
  ['store', (p) => tap(p, 'Store')],
  ['settings', (p) => tap(p, 'Settings')],
  ...['Account', 'Profile', 'Appearance', 'Wallet', 'Setup', 'Approvals', 'Connections', 'Messengers', 'Agents',
    'Notifications', 'Privacy', 'Devices', 'Storage', 'About'].map((pane) => [
    `settings-${pane.toLowerCase()}`,
    async (p) => (await tap(p, 'Settings')) && tap(p, pane),
  ]),
  ['chat-room', async (p) => (await tap(p, 'Chats')) && (await tap(p, 'Atlas Collective', { contains: true })) && tap(p, '\ngeneral\n', { contains: true })],
  ['chat-dm', async (p) => (await tap(p, 'Chats')) && tap(p, 'Maya Chen', { contains: true })],
  ['chat-agent', async (p) => (await tap(p, 'Chats')) && tap(p, 'AlphaBot', { contains: true })],
  ['workspace', async (p) => (await tap(p, 'Chats')) && (await tap(p, 'Atlas Collective', { contains: true })) && (await tap(p, '\ngeneral\n', { contains: true })) && tap(p, 'Workspace', { contains: true })],
  // Ad-hoc path: TAPS="You>Store" taps each label (contains-match with a leading '~') in turn.
  ...(process.env.TAPS ? [[process.env.SCENARIO_NAME || 'custom', async (p) => {
    for (const step of process.env.TAPS.split('>')) {
      if (!(await tap(p, step.replace(/^~/, ''), { contains: step.startsWith('~') }))) return false;
    }
    return true;
  }]] : []),
  ['notifications', (p) => tap(p, 'Notifications')],
  ['search', (p) => tap(p, 'Search')],
  ['new-post', (p) => tap(p, 'New post', { contains: true })],
  ['gadgets', (p) => tap(p, 'Manage gadgets', { contains: true })],
  ...(lang === 'en' ? [['switch-language', switchFlow]] : []),
];

// In-app language switch: start in English, pick Persian in Settings, then
// switch back; checks the layout flips both ways.
async function switchFlow(page) {
  const railX = async (label) => page.evaluate((l) => {
    const nodes = [...document.querySelectorAll('flt-semantics, [role]')]
      .map((e) => ({ t: (e.getAttribute('aria-label') || (e.children.length === 0 ? e.textContent : '') || '').trim(), r: e.getBoundingClientRect() }))
      .filter((n) => n.t.split('\n')[0] === l && n.r.width > 0)
      .sort((a, b) => a.r.width * a.r.height - b.r.width * b.r.height);
    return nodes.length ? nodes[0].r.x + nodes[0].r.width / 2 : null;
  }, label);
  const width = page.viewportSize().width;
  const results = {};
  await L.enableSemantics(page);
  results.enRail = (await railX('Home')) < width / 2 ? 'left' : 'right';
  await tap(page, 'Settings');
  await tap(page, 'Appearance');
  await L.enableSemantics(page);
  await L.shot(page, outDir, 'switch-1-en-appearance');
  const toFa = await tap(page, 'فارسی', { contains: true });
  await page.waitForTimeout(1500);
  await L.enableSemantics(page);
  await L.shot(page, outDir, 'switch-2-fa-after');
  results.faRail = (await railX('خانه')) > width / 2 ? 'right' : 'left';
  results.faRailRaw = await railX('خانه');
  const toEn = await tap(page, 'English', { contains: true });
  await page.waitForTimeout(1500);
  await L.enableSemantics(page);
  await L.shot(page, outDir, 'switch-3-en-again');
  results.enAgainRail = (await railX('Home')) < width / 2 ? 'left' : 'right';
  console.log('   switch:', JSON.stringify({ toFa, toEn, ...results }));
  return toFa && toEn && results.enRail === 'left' && results.faRail === 'right' && results.enAgainRail === 'left';
}

(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  const s = await L.start({ dir, port: Number(port), lang, size: process.env.SIZE ? { width: +process.env.SIZE.split('x')[0], height: +process.env.SIZE.split('x')[1] } : { width: 1280, height: 800 } });
  const { page } = s;
  const seenLeft = new Set();
  const report = [];
  for (const [name, run] of SCENARIOS) {
    if (only && !name.includes(only)) continue;
    await page.goto(`http://127.0.0.1:${port}/?lang=${lang}`);
    await page.waitForSelector('flt-glass-pane, flutter-view', { timeout: 60000 });
    await page.waitForTimeout(3500);
    await L.enableSemantics(page);
    let ok = true;
    try { ok = await run(page); } catch (e) { ok = false; console.log('   step error', e.message); }
    await page.waitForTimeout(700);
    await L.enableSemantics(page);
    const labels = await L.labels(page);
    const left = lang === 'fa' ? L.englishLeft(labels).filter((l) => !seenLeft.has(l)) : [];
    left.forEach((l) => seenLeft.add(l));
    await L.shot(page, outDir, `${lang}-${name}`);
    report.push({ name, ok, labels: labels.length, english: left });
    console.log(`[${lang}] ${name} ok=${ok} labels=${labels.length} english=${left.length}`);
    for (const l of left.slice(0, 40)) console.log('     EN:', JSON.stringify(l.replace(/\n/g, ' | ')));
    if (process.env.DUMP) console.log('     ALL:', JSON.stringify(labels.map((x) => x.replace(/\n/g, ' | '))));
  }
  fs.writeFileSync(path.join(outDir, `${lang}-report.json`), JSON.stringify(report, null, 1));
  console.log('page errors', s.errors.filter((e) => !/ERR_CONNECTION|Unexpected token/.test(e)).slice(0, 5));
  await s.close();
})().catch((e) => { console.error(e); process.exit(1); });
