import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const FILE = path.join(ROOT, 'index.html');
const PNPM_ROOT = path.join(ROOT, 'node_modules', '.pnpm');
const SHOTS = path.join(ROOT, 'screenshots');

async function findChromium() {
  try { return (await import('playwright')).chromium; } catch {}
  try {
    const folder = fs.readdirSync(PNPM_ROOT).find(name => name.startsWith('playwright@'));
    if (folder) return (await import(pathToFileURL(path.join(PNPM_ROOT, folder, 'node_modules', 'playwright', 'index.mjs')).href)).chromium;
  } catch {}
  throw new Error('Brak Playwright — użyj środowiska projektu CubeForge.');
}

const chromium = await findChromium();
let browser;
for (const channel of ['msedge', 'chrome', undefined]) {
  try { browser = await chromium.launch(channel ? { channel } : { headless: true }); break; } catch {}
}
if (!browser) throw new Error('Nie udało się uruchomić Edge/Chromium.');

fs.mkdirSync(SHOTS, { recursive: true });
const errors = [];
const page = await browser.newPage({ viewport: { width: 1366, height: 768 }, deviceScaleFactor: 1 });
page.on('pageerror', error => errors.push(error.message));
page.on('console', message => {
  if (message.type() === 'error' && message.text() !== 'Failed to load resource: net::ERR_FILE_NOT_FOUND') errors.push(message.text());
});
page.on('requestfailed', request => {
  if (!request.url().endsWith('/js/neutralino.js')) errors.push(`${request.failure()?.errorText || 'request failed'}: ${request.url()}`);
});

const fixture = {
  format: 'kostka-forge-project', version: 1,
  meta: { name: 'Mythbounds', created: new Date().toISOString(), updated: new Date().toISOString() },
  settings: { chunk_size: 16, view_distance: 8, voxel_size: 1, world_seed: 12345 },
  assets: { models: [
    { id: 'purrian_body_01', name: 'Purrian — body type 1', category: 'character_body', ref: 'cubeforge://models/purrian_body_01', voxel_count: 1840 },
    { id: 'purrian_helmet_scout', name: 'Hełm zwiadowcy', category: 'armor', ref: 'cubeforge://models/purrian_helmet_scout', voxel_count: 462 },
    { id: 'forest_tree_oak_01', name: 'Dąb leśny — duży', category: 'nature', ref: 'cubeforge://models/forest_tree_oak_01', voxel_count: 3120 },
    { id: 'dungeon_torch_01', name: 'Pochodnia lochu', category: 'dungeon_prop', ref: 'cubeforge://models/dungeon_torch_01', voxel_count: 96 },
    { id: 'village_blacksmith_anvil', name: 'Kowadło wiejskie', category: 'building_prop', ref: 'cubeforge://models/village_blacksmith_anvil', voxel_count: 288 },
  ] },
  data: {},
};

await page.addInitScript(data => {
  localStorage.setItem('kostka-forge-project', JSON.stringify(data));
  localStorage.removeItem('cubeforge-ui-sidebar-collapsed');
  localStorage.removeItem('cubeforge-ui-density');
}, fixture);
await page.goto(pathToFileURL(FILE).href, { waitUntil: 'load' });
await page.locator('#content').waitFor({ state: 'visible' });

const initial = await page.evaluate(() => ({
  innerHeight,
  bodyHeight: document.body.getBoundingClientRect().height,
  bodyScrollHeight: document.body.scrollHeight,
  appHeight: document.querySelector('.app').getBoundingClientRect().height,
  sidebarWidth: document.querySelector('.sidebar').getBoundingClientRect().width,
  contentWidth: document.querySelector('.content').getBoundingClientRect().width,
  density: document.body.dataset.density,
}));
if (Math.abs(initial.bodyHeight - initial.innerHeight) > 1 || Math.abs(initial.appHeight - initial.innerHeight) > 1) throw new Error(`Powłoka nie trzyma viewportu: body=${initial.bodyHeight}, app=${initial.appHeight}, viewport=${initial.innerHeight}`);
if (initial.bodyScrollHeight > initial.innerHeight + 1) throw new Error(`Cała strona nadal scrolluje: ${initial.bodyScrollHeight}px > ${initial.innerHeight}px`);
if (initial.sidebarWidth < 200 || initial.sidebarWidth > 230) throw new Error(`Nieprawidłowa kompaktowa szerokość sidebara: ${initial.sidebarWidth}px`);
if (initial.density !== 'compact') throw new Error(`1366×768 powinno startować w compact, jest ${initial.density}`);

await page.screenshot({ path: path.join(SHOTS, 'cubeforge_redesign_dashboard_1366x768.png') });
await page.locator('#densityToggle').click();
const density = await page.evaluate(() => ({ value: document.body.dataset.density, stored: localStorage.getItem('cubeforge-ui-density') }));
if (density.value !== 'comfortable' || density.stored !== 'comfortable') throw new Error('Przełącznik gęstości nie zapisuje trybu comfortable.');

await page.locator('#sidebarToggle').click();
await page.waitForTimeout(250);
const collapsed = await page.evaluate(() => ({
  className: document.body.className,
  sidebarWidth: document.querySelector('.sidebar').getBoundingClientRect().width,
  contentWidth: document.querySelector('.content').getBoundingClientRect().width,
  stored: localStorage.getItem('cubeforge-ui-sidebar-collapsed'),
}));
if (!collapsed.className.includes('sidebar-collapsed') || collapsed.sidebarWidth > 2 || collapsed.stored !== '1') throw new Error('Zwijanie sidebara nie działa lub nie zapisuje stanu.');
if (collapsed.contentWidth <= initial.contentWidth) throw new Error('Workspace nie rozszerza się po schowaniu sidebara.');

await page.locator('#sidebarToggle').click();
await page.waitForTimeout(250);
await page.locator('[data-nav="asset_library"]').click();
await page.locator('.asset-grid').waitFor({ state: 'visible' });
if (await page.locator('.asset-card').count() !== fixture.assets.models.length) throw new Error('Asset Studio nie pokazuje całej biblioteki testowej.');
await page.locator('.asset-card').nth(2).click();
if ((await page.locator('#assetInspector h2').textContent()) !== 'Dąb leśny — duży') throw new Error('Stały podgląd nie reaguje na wybór assetu.');
await page.locator('#assetInspectorDetails').click();
if (!(await page.locator('#modal').evaluate(node => node.classList.contains('show')))) throw new Error('Szczegóły wybranego assetu nie otwierają się.');
await page.locator('#modalClose').click();
await page.screenshot({ path: path.join(SHOTS, 'cubeforge_redesign_assets_1366x768.png') });

const layout = await page.evaluate(() => ({
  bodyScrollHeight: document.body.scrollHeight,
  viewport: innerHeight,
  contentOverflow: getComputedStyle(document.querySelector('.content')).overflowY,
  navOverflow: getComputedStyle(document.querySelector('.sidebar')).overflowY,
}));
if (layout.bodyScrollHeight > layout.viewport + 1) throw new Error('Asset Studio ponownie rozpycha całe okno.');
if (!['auto', 'scroll'].includes(layout.contentOverflow) || !['auto', 'scroll'].includes(layout.navOverflow)) throw new Error('Workspace nie ma lokalnych obszarów scrollowania.');
if (errors.length) throw new Error('Konsola CubeForge: ' + errors.join(' | '));

await browser.close();
console.log(`CUBEFORGE_SHELL_VISUAL_OK viewport=1366x768 sidebar=${Math.round(initial.sidebarWidth)} density=${initial.density}`);
console.log('SCREENSHOT ' + path.join(SHOTS, 'cubeforge_redesign_dashboard_1366x768.png'));
console.log('SCREENSHOT ' + path.join(SHOTS, 'cubeforge_redesign_assets_1366x768.png'));
