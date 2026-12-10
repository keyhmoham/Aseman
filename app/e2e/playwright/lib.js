// Shared helpers for driving the Flutter web build with Playwright.
const { chromium } = require('playwright');
const { serve } = require('./serve');
const fs = require('fs');
const path = require('path');

const ARGS = [
  '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--ignore-gpu-blocklist', '--no-sandbox',
];

async function start({ dir, port = 8099, lang = 'en', size = { width: 1280, height: 800 }, scale = 1, extra = '' }) {
  const server = await serve(dir, port);
  const browser = await chromium.launch({ headless: true, args: ARGS });
  const context = await browser.newContext({ viewport: size, deviceScaleFactor: scale, locale: lang === 'fa' ? 'fa-IR' : 'en-US' });
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
  page.on('console', (m) => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
  await page.goto(`http://127.0.0.1:${port}/?lang=${lang}${extra}`);
  await page.waitForSelector('flt-glass-pane, flutter-view', { timeout: 120000 });
  await page.waitForTimeout(4000);
  await enableSemantics(page);
  return { server, browser, page, errors, close: async () => { await browser.close(); server.close(); } };
}

async function enableSemantics(page) {
  await page.evaluate(() => {
    const p = document.querySelector('flt-semantics-placeholder');
    if (p) p.click();
    // Read-only use: let real pointer events reach the canvas, otherwise the
    // semantics overlay swallows taps on list rows.
    if (!document.getElementById('e2e-nopointer')) {
      const st = document.createElement('style');
      st.id = 'e2e-nopointer';
      st.textContent = 'flt-semantics-host, flt-semantics-host * { pointer-events: none !important; }';
      document.head.appendChild(st);
    }
  });
  await page.waitForTimeout(3000);
}

// Every label the semantics tree exposes right now.
async function labels(page) {
  return page.evaluate(() => {
    const out = [];
    for (const e of document.querySelectorAll('flt-semantics, [role]')) {
      const t = (e.getAttribute('aria-label') || '').trim();
      if (t) out.push(t);
      else if (e.children.length === 0) {
        const x = (e.textContent || '').trim();
        if (x) out.push(x);
      }
    }
    return [...new Set(out)];
  });
}

const LATIN = /[A-Za-z]{3,}/;
// Words that stay Latin in Persian UI: product/protocol names and units.
const KEEP = /^(Buddy|Decillion|Elpian|MCP|API|JSON|JS|OAuth|OpenID|Connect|Google|Apple|WhatsApp|Telegram|Signal|Slack|Teams|SMS|Docker|Godot|QR|URL|GIF|PDF|AG-UI|Markdown|IANA|HTML|CSS|SCIM|LLM|AI|Bearer|vCPU|GB|MB|ms|Vazirmatn|Flutter|Go|Postgres|Instagram|LinkedIn|Messenger|Discord|Zulip|Glama|Composio|Arcade|DeepSeek|Harness|QuickJS|VM|HTTP|HTTPS|ID|IDs|UTC|USD|EUR|GBP|JPY|SSO|MFA|FAB|Acme|Labs|Atlas|Collective)$/i;

function englishLeft(list) {
  const bad = [];
  for (const l of list) {
    const words = l.match(/[A-Za-z][A-Za-z'’-]{2,}/g) || [];
    const real = words.filter((w) => !KEEP.test(w));
    if (real.length) bad.push(l);
  }
  return bad;
}

async function shot(page, dir, name) {
  fs.mkdirSync(dir, { recursive: true });
  await page.screenshot({ path: path.join(dir, name + '.png') });
}

module.exports = { start, labels, englishLeft, shot, enableSemantics };
