import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const FILE = path.join(ROOT, 'index.html');
const PNPM_ROOT = path.join(ROOT, 'node_modules', '.pnpm');

async function playwright() {
  try { return (await import('playwright')).chromium; } catch {}
  try {
    const folder=fs.readdirSync(PNPM_ROOT).find(name=>name.startsWith('playwright@'));
    if(folder)return (await import(pathToFileURL(path.join(PNPM_ROOT,folder,'node_modules','playwright','index.mjs')).href)).chromium;
  } catch {}
  throw new Error('Brak Playwright — uruchom model_editor_check.mjs --layout, aby sprawdzić instalację.');
}

const fixture = {
  format:'kostka-forge-project',version:1,
  meta:{name:'Mythbounds Item Generator Test',created:new Date().toISOString(),updated:new Date().toISOString()},
  settings:{chunk_size:16,view_distance:6,voxel_size:1,world_seed:1},
  assets:{models:[{id:'rekawice_testowe',name:'Rękawice testowe',format:'cubeforge-model',version:6,category:'armor',ref:'cubeforge://models/rekawice_testowe',gridSize:8,maxY:8,voxel_scale:.08,voxels:[
    {position:[2,0,1],color:'#191919'},{position:[3,0,1],color:'#555555'},{position:[4,0,1],color:'#555555'},{position:[5,0,1],color:'#191919'},
    {position:[2,1,1],color:'#555555'},{position:[3,1,1],color:'#aaaaaa'},{position:[4,1,1],color:'#aaaaaa'},{position:[5,1,1],color:'#555555'},
    {position:[2,2,1],color:'#aaaaaa'},{position:[3,2,1],color:'#eeeeee'},{position:[4,2,1],color:'#eeeeee'},{position:[5,2,1],color:'#aaaaaa'},
    {position:[2,3,1],color:'#555555'},{position:[3,3,1],color:'#aaaaaa'},{position:[4,3,1],color:'#aaaaaa'},{position:[5,3,1],color:'#555555'}
  ]}]},
  data:{items:[{id:'rekawice_testowe',name:'Rękawice testowe',kind:'armor',slot:'hands',armor_type:'leather',rarity:'common',item_level:2,stack_size:1,random_mode:'fixed',model:'cubeforge://models/rekawice_testowe',armor:2,tags:'armor, hands'}]}
};

const chromium=await playwright();
let browser;
for(const channel of ['msedge','chrome',undefined]){
  try{browser=await chromium.launch(channel?{channel}:{headless:true});break}catch{}
}
if(!browser)throw new Error('Nie udało się uruchomić Edge/Chromium.');

const page=await browser.newPage({viewport:{width:1366,height:768},deviceScaleFactor:1});
const errors=[];
page.on('pageerror',error=>errors.push(error.message));
page.on('console',message=>{
  if(message.type()==='error'&&message.text()!=='Failed to load resource: net::ERR_FILE_NOT_FOUND')errors.push(message.text());
});
page.on('requestfailed',request=>{
  if(!request.url().endsWith('/js/neutralino.js'))errors.push(`${request.failure()?.errorText||'request failed'}: ${request.url()}`);
});
await page.addInitScript(data=>localStorage.setItem('kostka-forge-project',JSON.stringify(data)),fixture);
await page.goto(pathToFileURL(FILE).href,{waitUntil:'load'});
await page.locator('[data-nav="item_generator"]').click();
await page.locator('#igCanvas').waitFor({state:'visible'});

const before=await page.evaluate(()=>JSON.parse(localStorage.getItem('kostka-forge-project')));
if(before.data.item_palettes.length!==9)throw new Error(`Oczekiwano 9 palet, jest ${before.data.item_palettes.length}.`);
const beforeItemCount=before.data.items.length;
if(await page.locator('#igBase option').count()<2)throw new Error('Generator nie widzi bazowego itemu z modelem.');
const canvasInk=await page.locator('#igCanvas').evaluate(canvas=>{
  const data=canvas.getContext('2d').getImageData(0,0,canvas.width,canvas.height).data;let changed=0;
  for(let i=0;i<data.length;i+=4)if(data[i+3]>0)changed++;
  return changed;
});
if(canvasInk<1000)throw new Error('Podgląd modelu pozostał pusty.');

await page.screenshot({path:path.join(ROOT,'screenshots','item_generator_1366x768.png'),fullPage:true});
await page.locator('#igRarity').selectOption('rare');
await page.locator('#igSave').click();
await page.waitForTimeout(600);
const after=await page.evaluate(()=>JSON.parse(localStorage.getItem('kostka-forge-project')));
if(after.data.items.length!==beforeItemCount+1)throw new Error(`Przycisk zapisu nie utworzył jednego wariantu itemu (przed: ${beforeItemCount}, po: ${after.data.items.length}).`);
const variant=after.data.items.find(item=>item.base_item==='rekawice_testowe');
if(!variant||variant.model!=='cubeforge://models/rekawice_testowe'||variant.rarity!=='rare')throw new Error('Zapisany wariant ma nieprawidłowy kontrakt.');
if(after.assets.models.length!==1)throw new Error('Generator skopiował geometrię modelu.');
if(errors.length)throw new Error('Konsola aplikacji: '+errors.join(' | '));

await browser.close();
console.log(`ITEM_GENERATOR_VISUAL_OK palettes=9 canvas_pixels=${canvasInk} saved_variant=${variant.id}`);
console.log('SCREENSHOT '+path.join(ROOT,'screenshots','item_generator_1366x768.png'));
