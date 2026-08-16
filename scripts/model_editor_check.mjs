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
import { fileURLToPath, pathToFileURL } from 'node:url';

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
    runScripts: 'dangerously', resources: 'usable', pretendToBeVisual: true, url: 'file:///' + FILE.replace(/\\/g, '/'),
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

  for (const id of ['dungeonTorchBtn', 'dungeonSkeletonBtn', 'dungeonChestBtn', 'dungeonTableBtn', 'roadBtn', 'bridgeBtn', 'wellBtn', 'marketBtn'])
    check('preset świata: #' + id + ' ma handler', typeof $('#' + id).onclick === 'function');
  check('kategorie dungeonów są dostępne', ['dungeon_torch','dungeon_skeleton','dungeon_chest','dungeon_table'].every(value => $(`#assetCategory option[value="${value}"]`)));
  check('kategorie infrastruktury są dostępne', ['road','plaza','bridge','fence','well','market_stall'].every(value => $(`#assetCategory option[value="${value}"]`)));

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
  for (const spec of ['playwright', process.env.PLAYWRIGHT_PATH].filter(Boolean)) {
    try { ({ chromium } = await import(spec)); break; } catch { /* następny kandydat */ }
  }
  if (!chromium) {
    const pnpmRoot = path.join(REPO, 'node_modules', '.pnpm');
    const folder = fs.existsSync(pnpmRoot) ? fs.readdirSync(pnpmRoot).find(name => name.startsWith('playwright@')) : null;
    try { if (folder) ({ chromium } = await import(pathToFileURL(path.join(pnpmRoot, folder, 'node_modules', 'playwright', 'index.mjs')).href)); }
    catch { /* komunikat poniżej */ }
  }
  if (!chromium) { console.log('\n(pomijam pomiary layoutu — brak pakietu playwright)'); return; }

  let browser;
  for (const channel of ['msedge', 'chrome', undefined]) {
    try { browser = await chromium.launch(channel ? { channel } : {}); break; } catch { /* następny */ }
  }
  if (!browser) { console.log('\n(pomijam pomiary layoutu — brak przeglądarki)'); return; }

  const shotDir = path.join(REPO, 'screenshots');
  fs.mkdirSync(shotDir, { recursive: true });

  for (const [width, height] of RESOLUTIONS) {
    const page = await browser.newPage({ viewport: { width, height } });
    page.on('dialog', dialog => dialog.accept());
    await page.addInitScript(() => {
      const body={id:'purrian_body_test',name:'Purrian body',voxels:[{position:[0,0,0],color:'#333333'},{position:[1,0,0],color:'#777777'}]};
      const head={id:'purrian_head_test',name:'Purrian head',voxels:[{position:[0,0,0],color:'#555555'}]};
      const project = {format:'kostka-forge-project',meta:{name:'Test',updated:''},assets:{models:[body,head],character_parts:[]},data:{items:[],races:[{id:'purrianie',name:'Purrianie'},{id:'czlowiek',name:'Człowiek'},{id:'elf',name:'Elf'},{id:'krasnolud',name:'Krasnolud'},{id:'ork',name:'Ork'}],building_assets:[],character_looks:[],character_rigs:[{id:'purrianie_male_body_type_1',name:'Purrian male 1',rig_profile:'humanoid',race_id:'purrianie',gender:'male',body_type:'body_type_1',scale:1,parts:{body:{model:'purrian_body_test',offset:[0,0,0]},head:{model:'purrian_head_test',offset:[0.5,5,0]},weapon:{model:'',offset:[2,3,0]}}}]}};
      window.__cubeforgeWrites = [];
      window.Neutralino = {init(){},filesystem:{readFile:async () => JSON.stringify(project),writeFile:async (target,data) => {window.__cubeforgeWrites.push({target,data});}}};
    });
    const pageErrors = [];
    page.on('pageerror', e => pageErrors.push(e.message));
    page.on('console', m => m.type() === 'error' && pageErrors.push(m.text()));
    await page.goto('file://' + FILE.replace(/\\/g, '/'));
    await page.waitForTimeout(400);

    if (width === RESOLUTIONS[0][0] && height === RESOLUTIONS[0][1]) {
      await page.locator('#dungeonTorchBtn').evaluate(button => { button.closest('details').open = true; });
      await page.click('#dungeonTorchBtn');
      const torch = await page.evaluate(() => ({
        category: document.querySelector('#assetCategory').value,
        voxels: Number(document.querySelector('#stats').textContent.match(/Voxele:\s*(\d+)/)?.[1] || 0),
        collection: document.querySelector('#assetCollection').value,
        interaction: document.querySelector('#assetInteraction').value,
        light: document.querySelector('#assetLightSource').value,
        fieldsVisible: !document.querySelector('#moduleAssetFields').hidden
      }));
      check('preset pochodni tworzy voxele', torch.voxels > 0, torch.voxels + ' voxeli');
      check('preset pochodni trafia do dungeonu', torch.category === 'dungeon_torch' && torch.collection === 'dungeon');
      check('preset pochodni ustawia światło', torch.interaction === 'light' && torch.light === 'yes' && torch.fieldsVisible);
      await page.locator('#publishBtn').evaluate(button => button.click());
      await page.waitForFunction(() => window.__cubeforgeWrites.length > 0);
      const published = await page.evaluate(() => {
        const project = JSON.parse(window.__cubeforgeWrites.at(-1).data), module = project.data.building_assets[0];
        return {status:document.querySelector('#status').textContent, models:project.assets.models.length, module};
      });
      check('publikacja zapisuje model bezpośrednio do pliku gry', published.status.includes('pliku gry') && published.models === 3);
      check('publikacja zachowuje profil pochodni', published.module?.collection === 'dungeon' && published.module?.module_kind === 'dungeon_torch' && published.module?.light_source === 'yes' && published.module?.footprint_x > 0);
      await page.locator('#roadBtn').evaluate(button => { button.closest('details').open = true; });
      await page.click('#roadBtn');
      const road = await page.evaluate(() => ({category:document.querySelector('#assetCategory').value, collection:document.querySelector('#assetCollection').value, collision:document.querySelector('#assetCollision').value}));
      check('preset drogi jest przechodnią infrastrukturą', road.category === 'road' && road.collection === 'infrastructure' && road.collision === 'walkable');
      const presetCases = [
        ['floorBtn','floor','building'],['plazaBtn','plaza','infrastructure'],['bridgeBtn','bridge','infrastructure'],
        ['fenceBtn','fence','infrastructure'],['wellBtn','well','infrastructure'],['marketBtn','market_stall','infrastructure'],
        ['lampBtn','lamp','infrastructure'],['signpostBtn','signpost','infrastructure'],
        ['dungeonSkeletonBtn','dungeon_skeleton','dungeon'],['dungeonChestBtn','dungeon_chest','dungeon'],
        ['dungeonTableBtn','dungeon_table','dungeon'],['dungeonBarrelBtn','dungeon_barrel','dungeon'],
        ['dungeonAltarBtn','dungeon_altar','dungeon'],['dungeonTrapBtn','dungeon_trap','dungeon'],
        ['dungeonWallBtn','dungeon_wall','dungeon']
      ];
      for (const [id, category, collection] of presetCases) {
        await page.locator('#' + id).evaluate(button => { button.closest('details').open = true; button.click(); });
        const result = await page.evaluate(() => ({
          category: document.querySelector('#assetCategory').value,
          collection: document.querySelector('#assetCollection').value,
          voxels: Number(document.querySelector('#stats').textContent.match(/Voxele:\s*(\d+)/)?.[1] || 0)
        }));
        check(`preset #${id} buduje poprawny asset`, result.category === category && result.collection === collection && result.voxels > 0, `${result.category}/${result.collection}, ${result.voxels} voxeli`);
      }
    }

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
    if (width === 1366 && height === 768) {
      await page.click('#rigBtn');
      await page.locator('#rigOverlay:not([hidden])').waitFor();
      const rigMetrics = await page.evaluate(() => ({
        saved: document.querySelectorAll('#rigExisting option').length,
        selected: document.querySelector('#rigExisting').value,
        rows: document.querySelectorAll('#rigRows tr[data-part]').length,
        attachments: ['weapon','shield','sheath_back','sheath_hip'].every(part=>document.querySelector(`#rigRows tr[data-part="${part}"]`)),
        body: document.querySelector('#rigRows tr[data-part="body"] .rp-model').value,
        scroll: document.querySelector('#rigHost').scrollWidth-document.querySelector('#rigHost').clientWidth
      }));
      check('Kreator rasy wczytuje zapisany rig', rigMetrics.saved === 2 && rigMetrics.selected === 'purrianie_male_body_type_1');
      check('Kreator rasy pokazuje komplet czesci humanoida', rigMetrics.rows === 13, rigMetrics.rows + ' wierszy');
      check('Kreator rasy zachowuje cztery kotwice wyposazenia', rigMetrics.attachments);
      check('Kreator rasy przypisuje zapisany model ciala', rigMetrics.body === 'purrian_body_test');
      check('Kreator rasy nie rozpycha okna poziomo', rigMetrics.scroll <= 1, rigMetrics.scroll + 'px');
      await page.screenshot({ path: path.join(shotDir, 'rig_assembler_1366x768.png') });
    }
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
