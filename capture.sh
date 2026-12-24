#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR to the evidence output directory}"
RUNTIME_DIR="${RUNTIME_DIR:-/home/runner/work/_temp/omgithub-runtime}"
export CAPTURE_URL CAPTURE_DIR RUNTIME_DIR

/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
if [[ ! -f "$RUNTIME_DIR/scripts/default-capture.mjs" ]]; then
  echo "Capture runtime is unavailable at $RUNTIME_DIR." >&2
  exit 75
fi

# Use the worker's configured headed Chromium and save final desktop/mobile evidence.
/usr/bin/time -p node --input-type=module <<'NODE'
import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { performance } from 'node:perf_hooks';

const runtime = join(process.env.HOME, '.local/share/omgithub-playwright');
const require = createRequire(join(runtime, 'package.json'));
const { chromium } = require('playwright');
const config = JSON.parse(readFileSync(join(runtime, process.platform === 'darwin' ? 'metal.json' : 'linux.json'), 'utf8'));
if (process.platform === 'linux') process.env.DISPLAY ||= ':' + readFileSync(join(runtime, 'display'), 'utf8').trim();
const target = process.env.CAPTURE_URL;
const output = process.env.CAPTURE_DIR;
const elapsed = (label, start) => console.log(`${label}: real ${((performance.now() - start) / 1000).toFixed(2)}`);
const transient = error => Object.assign(error, { exitCode: 75 });
let browser;
try {
  let started = performance.now();
  try { browser = await chromium.launch({ ...config.browser.launchOptions, timeout: 30000 }); }
  catch (error) { throw transient(error); }
  elapsed('browser launch', started);

  for (const [name, width, height] of [['desktop', 1280, 900], ['mobile', 390, 844]]) {
    started = performance.now();
    const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: 1 });
    page.setDefaultTimeout(30000);
    const pageErrors = [];
    page.on('pageerror', error => pageErrors.push(error.message));
    let response;
    try { response = await page.goto(target, { waitUntil: 'load', timeout: 45000 }); }
    catch (error) { throw transient(error); }
    elapsed(`${name} navigation`, started);
    if (!response?.ok()) {
      const status = response?.status();
      const error = new Error(`Preview returned HTTP ${status ?? 'no response'} at ${target}`);
      error.exitCode = !status || [408, 425, 429, 500, 502, 503, 504].includes(status) ? 75 : 1;
      throw error;
    }

    started = performance.now();
    await page.locator('body').waitFor({ state: 'visible' });
    await page.waitForFunction(() => document.readyState === 'complete' && document.fonts.status === 'loaded');
    await page.evaluate(async () => {
      await Promise.all([...document.images].map(image => image.decode().catch(() => {})));
      await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    });
    elapsed(`${name} rendered-content wait`, started);
    if (!await page.locator('body').evaluate(element => element.innerText.trim().length > 0 || element.querySelector('canvas,svg,video'))) {
      throw new Error(`No rendered content found at ${target} (${name}).`);
    }
    if (pageErrors.length) throw new Error(`JavaScript rendering error (${name}): ${pageErrors.join('; ')}`);

    started = performance.now();
    try { await page.screenshot({ path: join(output, `final-${name}.png`), timeout: 30000 }); }
    catch (error) { if (error.name === 'TimeoutError' || !browser.isConnected()) throw transient(error); throw error; }
    elapsed(`${name} screenshot`, started);
    await page.close();
  }
} catch (error) {
  console.error(error);
  process.exitCode = error.exitCode || 1;
} finally {
  if (browser) {
    const started = performance.now();
    try { await browser.close(); elapsed('browser close', started); }
    catch (error) { console.error(error); process.exitCode ||= 75; }
  }
}
NODE
