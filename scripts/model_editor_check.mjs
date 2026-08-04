/* Kontrola CubeForge Modeler: klikalność (jsdom, działa wszędzie) oraz
   layout w czterech rozdzielczościach (Playwright, wymaga przeglądarki).

   Dlaczego dwa tryby: sandbox Claude'a nie ma przeglądarki, a Windows Codexa
   ma Edge. Część jsdom-owa musi przechodzić zawsze, część layoutowa
   pomija się sama, gdy nie ma czego uruchomić.

   Uruchomienie:
     node scripts/model_editor_check.mjs            # tylko jsdom
     node scripts/model_editor_check.mjs --layout   # + pomiary w Edge

   Kod wyjścia 1 = któryś warunek nie przeszedł.
*/
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const FILE = path.join(REPO, 'tools', 'model-editor', 'index.html');
const RESOLUTIONS = [[1250, 720], [1366, 768], [1500, 860], [1920, 1080]];

const ok = [], bad = [];
const check = (name, cond, extra = '') => (cond ? ok : bad).push(name + (extra ? ' — ' + extra : ''));

/* ---------------------------------------------------- część 1: klikalność */

/* Repo nie ma package.json, więc jsdom bywa nieosiągalny. Zamiast wywalać się
   stack trace'em, mówimy wprost, czego brakuje. JSDOM_PATH pozwala wskazać
   instalację spoza repo. */
async function loadJsdom() {
  for (const spec of ['jsdom', process.env.JSDOM_PATH].filter(Boolean)) {
    try { return (await import(spec)).JSDOM; } catch { /* następny kandydat */ }
  }
  return null;
}

async function smoke() {
  const JSDOM = await loadJsdom();
  if (!JSDOM) {
    console.log('Brak jsdom — pomijam test klikalności.');
    console.log('  npm i jsdom     albo     JSDOM_PATH=/ścieżka/do/jsdom node scripts/model_editor_check.mjs');
    return;
  }
  const html = fs.readFileSync(FILE, 'utf8');

  /* jsdom nie ma canvasu ani ResizeObserver — bez atrap skrypt startowy
     przerywa się przed pierwszym render() i lista warstw zostaje pusta. */
  const ctx2d = new Proxy({}, {
    get: (_, k) =>
      k === 'canvas' ? {} :
      k === 'measureText' ? (() => ({ width: 10 })) :
      k === 'getImageData' ? (() => ({ data: new Uint8ClampedArray(4) })) :
      (k === 'createLinearGradient' || k === 'createRadialGradient') ? (() => ({ addColorStop() {} })) :
      (() => {})
  });

  const errors = [];
  const dom = new JSDOM(html, {
    runScripts: 'dangerously', pretendToBeVisual: true, url: 'file:///m/index.html',
    beforeParse(win) {
      win.HTMLCanvasElement.prototype.getContext = () => ctx2d;
      win.ResizeObserver = class { observe() {} unobserve() {} disconnect() {} };
      win.confirm = () => true;
      win.alert = () => {};
    }
  });
  const w = dom.window;
  w.addEventListener('error', e => errors.push('pageerror: ' + (e.error?.message || e.message)));
  w.console.error = (...a) => errors.push('console.error: ' + a.join(' '));

  await new Promise(r => w.addEventListener('load', r, { once: true }));
  await new Promise(r => setTimeout(r, 300));
  const $ = s => w.document.querySelector(s);

  const ids = [...html.matchAll(/id="([a-zA-Z0-9_]+)"/g)].map(m => m[1]);
  check('wszystkie id z HTML obecne w DOM', ids.every(i => $('#' + i)));

  const tools = [...w.document.querySelectorAll('[data-tool]')];
  check('7 narzędzi ma handler', tools.length === 7 && tools.every(b => typeof b.onclick === 'function'), tools.length + ' szt.');
  for (const b of tools) {
    b.dispatchEvent(new w.MouseEvent('click', { bubbles: true }));
    check('narzędzie „' + b.dataset.tool + '” aktywuje się', b.classList.contains('active'));
  }

  for (const id of ['viewIsoBtn', 'viewTopBtn', 'viewFrontBtn', 'viewSideBtn', 'wireBtn', 'groundBtn', 'fitBtn', 'paint3dBtn'])
    check('pasek 3D: #' + id + ' istnieje', !!$('#' + id));
  check('pasek 3D ma 3 grupy', w.document.querySelectorAll('.view-toolbar .tb-group').length === 3);
  check('paint3dScope i paint3dColor w grupie malowania', !!$('.tb-group #paint3dScope') && !!$('.tb-group #paint3dColor'));

  check('lista warstw wyrenderowana', w.document.querySelectorAll('#layerList .layer-item').length > 0,
    w.document.querySelectorAll('#layerList .layer-item').length + ' warstw');
  for (const id of ['addLayerBtn', 'duplicateLayerBtn', 'renameLayerBtn', 'deleteLayerBtn', 'isolateLayerBtn'])
    check('warstwy: #' + id + ' ma handler', typeof $('#' + id).onclick === 'function');

  $('#assetName').value = 'BRUD'; $('#assetId').value = 'brud';
  $('#newBtn').dispatchEvent(new w.MouseEvent('click', { bubbles: true }));
  await new Promise(r => setTimeout(r, 120));
  check('newModel: assetName → „Nowy model”', $('#assetName').value === 'Nowy model', $('#assetName').value);
  check('newModel: assetId → „nowy_model”', $('#assetId').value === 'nowy_model', $('#assetId').value);
  check('newModel: licznik voxeli = 0', /Voxele:\s*0\b/.test($('#stats').textContent), $('#stats').textContent);
  check('newModel: narzędzie wraca na „Dodaj”', $('#placeTool').classList.contains('active'));

  errors.forEach(e => bad.push('runtime: ' + e));
}

/* ------------------------------------------------ część 2: layout w Edge */

async function layout() {
  let chromium;
  try { ({ chromium } = await import('playwright')); }
  catch { console.log('\n(pomijam pomiary layoutu — brak pakietu playwright)'); return; }

  let browser;
  for (const channel of ['msedge', 'chrome', undefined]) {
    try { browser = await chromium.launch(channel ? { channel } : {}); break; } catch { /* następny */ }
  }
  if (!browser) { console.log('\n(pomijam pomiary layoutu — brak przeglądarki)'); return; }

  const shotDir = path.join(REPO, 'screenshots');
  fs.mkdirSync(shotDir, { recursive: true });

  for (const [width, height] of RESOLUTIONS) {
    const page = await browser.newPage({ viewport: { width, height } });
    const pageErrors = [];
    page.on('pageerror', e => pageErrors.push(e.message));
    page.on('console', m => m.type() === 'error' && pageErrors.push(m.text()));
    await page.goto('file://' + FILE.replace(/\\/g, '/'));
    await page.waitForTimeout(400);

    const m = await page.evaluate(() => {
      const r = el => el.getBoundingClientRect();
      const tb = document.querySelector('.view-toolbar');
      const groups = [...document.querySelectorAll('.view-toolbar .tb-group')];
      const rows = new Set(groups.map(g => Math.round(r(g).top))).size;
      const off = [...document.querySelectorAll('button, select')]
        .filter(b => { const x = r(b); return x.width && (x.right > innerWidth + 1 || x.left < -1); })
        .map(b => b.id || b.textContent.trim().slice(0, 20));
      return {
        hScroll: document.documentElement.scrollWidth - document.documentElement.clientWidth,
        vScroll: document.documentElement.scrollHeight - document.documentElement.clientHeight,
        toolbarH: Math.round(r(tb).height),
        toolbarRows: rows,
        fontPx: parseFloat(getComputedStyle(document.body).fontSize).toFixed(1),
        preview: Math.round(r(document.querySelector('#previewWrap')).height),
        offscreen: off
      };
    });

    const tag = `${width}x${height}`;
    check(`${tag}: brak poziomego scrolla`, m.hScroll <= 0, 'nadmiar ' + m.hScroll + 'px');
    check(`${tag}: brak pionowego scrolla`, m.vScroll <= 0, 'nadmiar ' + m.vScroll + 'px');
    check(`${tag}: żaden przycisk nie wychodzi poza ekran`, m.offscreen.length === 0, m.offscreen.join(', '));
    check(`${tag}: podgląd 3D ma sensowną wysokość`, m.preview >= 260, m.preview + 'px');
    check(`${tag}: pasek 3D w maks. 2 rzędach`, m.toolbarRows <= 2, m.toolbarRows + ' rzędy');
    check(`${tag}: konsola czysta`, pageErrors.length === 0, pageErrors.slice(0, 2).join(' | '));
    console.log(`  ${tag}: font ${m.fontPx}px · pasek 3D ${m.toolbarH}px/${m.toolbarRows} rz. · podgląd ${m.preview}px`);

    await page.screenshot({ path: path.join(shotDir, `model_editor_${tag}.png`) });
    await page.close();
  }
  await browser.close();
  console.log('  zrzuty: screenshots/model_editor_<rozdzielczość>.png');
}

/* ------------------------------------------------------------------ main */

await smoke();
if (process.argv.includes('--layout')) await layout();

console.log('\n=== PRZESZŁO (' + ok.length + ') ===');
ok.forEach(s => console.log('  ✓ ' + s));
if (bad.length) {
  console.log('\n=== NIE PRZESZŁO (' + bad.length + ') ===');
  bad.forEach(s => console.log('  ✗ ' + s));
}
process.exit(bad.length ? 1 : 0);
