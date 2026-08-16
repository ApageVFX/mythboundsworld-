(() => {
  'use strict';

  const PALETTE_SEEDS = Object.freeze([
    {id:'kute_zelazo',name:'Kute żelazo',family:'metal',colors:'#171c20, #303941, #59666d, #85949a, #c5d0cf',description:'Neutralne żelazo od sadzy do jasnej krawędzi.'},
    {id:'zuzyta_stal',name:'Zużyta stal',family:'metal',colors:'#23282c, #475158, #717e83, #9da9a9, #d8ddd7',description:'Chłodna, matowa stal dla zwykłego ekwipunku.'},
    {id:'stary_braz',name:'Stary brąz',family:'metal',colors:'#261b13, #563820, #8c5d2d, #c08a46, #e2bb72',description:'Ciepły brąz bez jaskrawych barw.'},
    {id:'sloneczne_zloto',name:'Słoneczne złoto',family:'metal',colors:'#2b2112, #66501d, #a68228, #d5b04a, #f2dc87',description:'Czytelne złoto do zdobień i rzadszych wariantów.'},
    {id:'lesna_skora',name:'Leśna skóra',family:'leather',colors:'#171b12, #30351f, #526034, #77824d, #a9a274',description:'Zgaszona skóra o leśnym, oliwkowym charakterze.'},
    {id:'popielata_skora',name:'Popielata skóra',family:'leather',colors:'#1c1917, #39312b, #625449, #8e7965, #c0a88b',description:'Naturalne brązy i popiół do rękawic, pasów i butów.'},
    {id:'glebinowa_stal',name:'Głębinowa stal',family:'metal',colors:'#111b22, #1f3443, #31536b, #4f7d91, #91bac0',description:'Chłodna niebieska stal pasująca do mrocznego świata.'},
    {id:'obsydian_i_zar',name:'Obsydian i żar',family:'mystic',colors:'#0c0d0e, #202326, #3b3e40, #7e3626, #d06a39',description:'Czarny kamień z oszczędnym, pomarańczowym akcentem.'},
    {id:'stara_kosc',name:'Stara kość',family:'bone',colors:'#28261f, #555142, #89816a, #bfb598, #ece4c9',description:'Kość i stare płótno bez czystej bieli.'}
  ]);

  const RARITIES = Object.freeze([
    ['trash','Trash','#8a9295'],['common','Common','#e7ecea'],['uncommon','Uncommon','#65cf70'],
    ['rare','Rare','#5aa7ef'],['epic','Epic','#9b78df'],['legendary','Legendary','#e4b34f'],['mystic','Mystic','#ef5d57']
  ]);

  const state = {baseId:'',paletteId:'',rarity:'common',itemLevel:1,seed:41731};
  const hexPattern = /^#[0-9a-f]{6}$/i;
  const normalizeHex = value => {
    const text=String(value||'').trim().toLowerCase();
    if(/^#[0-9a-f]{3}$/i.test(text))return '#'+[...text.slice(1)].map(char=>char+char).join('');
    return hexPattern.test(text)?text:'#ffffff';
  };
  const parseColors = value => String(value||'').split(/[\s,;]+/).map(normalizeHex).filter((color,index,list)=>hexPattern.test(color)&&list.indexOf(color)===index);
  const luminance = color => {
    const n=parseInt(normalizeHex(color).slice(1),16),rgb=[(n>>16)&255,(n>>8)&255,n&255].map(value=>{
      const channel=value/255;return channel<=.04045?channel/12.92:Math.pow((channel+.055)/1.055,2.4);
    });
    return .2126*rgb[0]+.7152*rgb[1]+.0722*rgb[2];
  };
  const slug = value => String(value||'item').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9]+/g,'_').replace(/^_+|_+$/g,'').slice(0,56)||'item';
  const uniqueModelColors = asset => [...new Set((asset?.voxels||[]).map(voxel=>normalizeHex(voxel?.color)).filter(hexPattern.test.bind(hexPattern)))];
  const buildColorMap = (sourceColors,paletteColors) => {
    const source=[...new Set((sourceColors||[]).map(normalizeHex))].sort((a,b)=>luminance(a)-luminance(b));
    const target=[...new Set((paletteColors||[]).map(normalizeHex))].sort((a,b)=>luminance(a)-luminance(b));
    if(!target.length)return {};
    return Object.fromEntries(source.map((color,index)=>{
      const targetIndex=source.length===1?Math.floor((target.length-1)/2):Math.round(index*(target.length-1)/(source.length-1));
      return [color,target[targetIndex]];
    }));
  };
  const colorMapFromItem = item => {
    const raw=item?.color_map;
    if(raw&&typeof raw==='object'&&!Array.isArray(raw))return raw;
    try{const parsed=JSON.parse(String(raw||'{}'));return parsed&&typeof parsed==='object'&&!Array.isArray(parsed)?parsed:{}}catch{return {}};
  };
  const assetForItem = (project,item) => {
    const ref=String(item?.model||''),id=ref.replace(/^cubeforge:\/\/models\//,'');
    return (project?.assets?.models||[]).find(asset=>asset&&typeof asset==='object'&&(asset.id===id||asset.ref===ref))||null;
  };
  const ensureProject = project => {
    project.data??={};project.data.item_palettes??=[];let changed=false;
    for(const seed of PALETTE_SEEDS){
      const current=project.data.item_palettes.find(palette=>palette.id===seed.id);
      if(!current){project.data.item_palettes.push({...seed});changed=true;}
      else for(const [key,value] of Object.entries(seed))if(current[key]===undefined){current[key]=value;changed=true;}
    }
    return changed;
  };
  const nextId = (project,baseId,paletteId,rarity) => {
    const root=slug(`${baseId}_${paletteId}_${rarity}`);let id=root,index=2;
    while((project.data.items||[]).some(item=>item.id===id))id=`${root}_${index++}`;
    return id;
  };
  const createVariant = (project,options={}) => {
    const base=(project.data.items||[]).find(item=>item.id===options.baseId);
    const palette=(project.data.item_palettes||[]).find(item=>item.id===options.paletteId);
    if(!base)throw new Error('Nie znaleziono bazowego itemu.');
    if(!palette)throw new Error('Nie znaleziono palety.');
    const asset=assetForItem(project,base);
    if(!asset)throw new Error('Bazowy item nie wskazuje modelu z Asset Studio.');
    const sourceColors=uniqueModelColors(asset),targetColors=parseColors(palette.colors);
    if(!sourceColors.length)throw new Error('Model nie zawiera kolorowych voxeli.');
    if(targetColors.length<2)throw new Error('Paleta musi zawierać co najmniej dwa kolory.');
    const rarity=RARITIES.some(([id])=>id===options.rarity)?options.rarity:'common';
    const id=nextId(project,base.id,palette.id,rarity),name=String(options.name||'').trim()||`${base.name||base.id} — ${palette.name}`;
    const variant={...structuredClone(base),id,name,base_item:base.id,palette:palette.id,color_map:JSON.stringify(buildColorMap(sourceColors,targetColors)),generated_seed:Number(options.seed)||0,rarity,item_level:Math.max(1,Math.floor(Number(options.itemLevel)||Number(base.item_level)||1)),model:base.model};
    variant.tags=[...new Set(String(base.tags||'').split(',').map(tag=>tag.trim()).filter(Boolean).concat(['palette_variant','generated']))].join(', ');
    return variant;
  };
  const resolveSelection = project => {
    ensureProject(project);
    const bases=(project.data.items||[]).filter(item=>assetForItem(project,item));
    const palettes=project.data.item_palettes||[];
    if(!bases.some(item=>item.id===state.baseId))state.baseId=bases[0]?.id||'';
    if(!palettes.some(item=>item.id===state.paletteId))state.paletteId=palettes[0]?.id||'';
    const base=bases.find(item=>item.id===state.baseId)||null,palette=palettes.find(item=>item.id===state.paletteId)||null,asset=assetForItem(project,base);
    return {bases,palettes,base,palette,asset,map:buildColorMap(uniqueModelColors(asset),parseColors(palette?.colors))};
  };
  const previewName = selection => selection.base&&selection.palette?`${selection.base.name||selection.base.id} — ${selection.palette.name}`:'Brak modelu bazowego';
  const page = ({project,esc}) => {
    const safe=esc||((value)=>String(value??'')),selection=resolveSelection(project),rarity=RARITIES.find(([id])=>id===state.rarity)||RARITIES[1];
    const baseOptions=selection.bases.map(item=>`<option value="${safe(item.id)}" ${item.id===state.baseId?'selected':''}>${safe(item.name||item.id)}</option>`).join('');
    const paletteOptions=selection.palettes.map(item=>`<option value="${safe(item.id)}" ${item.id===state.paletteId?'selected':''}>${safe(item.name||item.id)}</option>`).join('');
    const source=uniqueModelColors(selection.asset),target=parseColors(selection.palette?.colors);
    const swatches=target.map(color=>`<i class="ig-swatch" style="--swatch:${color}" title="${color}"></i>`).join('');
    const mapping=Object.entries(selection.map).map(([from,to])=>`<span class="ig-map-pair"><i style="--swatch:${from}"></i><b>→</b><i style="--swatch:${to}"></i></span>`).join('');
    return `<div class="page-head"><div><h1>⚒ Generator wariantów itemów</h1><p>Jeden model voxelowy, wiele kontrolowanych wersji kolorystycznych — bez kopiowania geometrii.</p></div><div class="actions"><button data-ig-open-palettes>Edytuj palety</button><button data-ig-open-items>Lista itemów</button></div></div>
      <div class="ig-layout"><section class="panel"><div class="panel-head"><h2>1. Baza i paleta</h2><span class="pill">${selection.bases.length} modeli gotowych</span></div><div class="panel-body ig-controls">
        <label>Bazowy item<select id="igBase"><option value="">— wybierz model —</option>${baseOptions}</select></label>
        <label>Kontrolowana paleta<select id="igPalette">${paletteOptions}</select></label>
        <label>Rzadkość<select id="igRarity">${RARITIES.map(([id,label])=>`<option value="${id}" ${id===state.rarity?'selected':''}>${label}</option>`).join('')}</select></label>
        <label>Item level<input id="igLevel" type="number" min="1" max="999" value="${state.itemLevel}"></label>
        <label>Seed wariantu<input id="igSeed" type="number" step="1" value="${state.seed}"></label>
        <button id="igRandomPalette">↻ Inna bezpieczna paleta</button>
        <div class="ig-rule"><strong>Blokada przypadkowych kolorów</strong><span>Generator korzysta wyłącznie z zapisanych palet. Nie losuje RGB, więc róż lub neon nie pojawi się sam.</span></div>
      </div></section>
      <section class="panel ig-preview-panel"><div class="panel-head"><h2>2. Podgląd</h2><span class="ig-rarity" style="--rarity:${rarity[2]}">${rarity[1]}</span></div><div class="panel-body"><canvas id="igCanvas" width="520" height="420"></canvas><h3 id="igPreviewName">${safe(previewName(selection))}</h3><div class="ig-swatches">${swatches||'<span class="hint">Wybierz paletę.</span>'}</div><p class="hint">${safe(selection.palette?.description||'')}</p><div class="ig-map">${mapping}</div></div></section>
      <section class="panel ig-save"><div class="panel-head"><h2>3. Zapis wariantu</h2></div><div class="panel-body"><p>Nowy item użyje modelu <code>${safe(selection.base?.model||'—')}</code>. Zapisujemy tylko małą mapę ${source.length} kolorów, nie drugi model.</p><label>Własna nazwa (opcjonalnie)<input id="igName" placeholder="${safe(previewName(selection))}"></label><button id="igSave" class="primary" ${selection.base&&selection.palette?'':'disabled'}>＋ Zapisz gotowy wariant itemu</button><p class="hint">Po zapisie wariant pojawi się w „Przedmiotach” i będzie gotowy do przypisania do loot table lub receptury.</p></div></section></div>`;
  };
  const drawPreview = (canvas,asset,map) => {
    const ctx=canvas?.getContext?.('2d');if(!ctx)return;
    ctx.imageSmoothingEnabled=false;ctx.clearRect(0,0,canvas.width,canvas.height);
    const gradient=ctx.createRadialGradient(canvas.width*.5,canvas.height*.38,20,canvas.width*.5,canvas.height*.45,canvas.width*.58);gradient.addColorStop(0,'#2c3a40');gradient.addColorStop(1,'#0b1114');ctx.fillStyle=gradient;ctx.fillRect(0,0,canvas.width,canvas.height);
    const voxels=asset?.voxels||[];if(!voxels.length){ctx.fillStyle='#9db0a9';ctx.font='16px sans-serif';ctx.textAlign='center';ctx.fillText('Wybierz item z modelem z Asset Studio',canvas.width/2,canvas.height/2);return;}
    const front=new Map();for(const voxel of voxels){const p=voxel.position;if(!Array.isArray(p)||p.length<3)continue;const key=`${p[0]},${p[1]}`,old=front.get(key);if(!old||Number(p[2])<old.z)front.set(key,{x:Number(p[0]),y:Number(p[1]),z:Number(p[2]),color:normalizeHex(voxel.color)});}
    const cells=[...front.values()],xs=cells.map(v=>v.x),ys=cells.map(v=>v.y),minX=Math.min(...xs),maxX=Math.max(...xs),minY=Math.min(...ys),maxY=Math.max(...ys),spanX=maxX-minX+1,spanY=maxY-minY+1,cell=Math.max(2,Math.floor(Math.min((canvas.width-70)/spanX,(canvas.height-70)/spanY))),offsetX=Math.floor((canvas.width-spanX*cell)/2),offsetY=Math.floor((canvas.height-spanY*cell)/2);
    for(const voxel of cells){ctx.fillStyle=map[voxel.color]||voxel.color;ctx.fillRect(offsetX+(voxel.x-minX)*cell,offsetY+(maxY-voxel.y)*cell,cell+.35,cell+.35);}
    ctx.fillStyle='#0005';ctx.fillRect(0,canvas.height-31,canvas.width,31);ctx.fillStyle='#aabbb4';ctx.font='12px ui-monospace, Consolas, monospace';ctx.textAlign='left';ctx.fillText(`${voxels.length} voxeli · widok z przodu · geometria bez zmian`,14,canvas.height-11);
  };
  const bind = ({project,save,notify,render,openItems,openPalettes}) => {
    const selection=resolveSelection(project);drawPreview(document.querySelector('#igCanvas'),selection.asset,selection.map);
    const update=(key,value)=>{state[key]=value;render();};
    document.querySelector('#igBase')?.addEventListener('change',event=>update('baseId',event.target.value));
    document.querySelector('#igPalette')?.addEventListener('change',event=>update('paletteId',event.target.value));
    document.querySelector('#igRarity')?.addEventListener('change',event=>update('rarity',event.target.value));
    document.querySelector('#igLevel')?.addEventListener('change',event=>update('itemLevel',Math.max(1,Number(event.target.value)||1)));
    document.querySelector('#igSeed')?.addEventListener('change',event=>update('seed',Number(event.target.value)||0));
    document.querySelector('#igRandomPalette')?.addEventListener('click',()=>{const palettes=selection.palettes;if(!palettes.length)return;const current=Math.max(0,palettes.findIndex(palette=>palette.id===state.paletteId));state.paletteId=palettes[(current+1)%palettes.length].id;state.seed=(state.seed*1664525+1013904223)>>>0;render();});
    document.querySelector('#igSave')?.addEventListener('click',()=>{try{const variant=createVariant(project,{baseId:state.baseId,paletteId:state.paletteId,rarity:state.rarity,itemLevel:state.itemLevel,seed:state.seed,name:document.querySelector('#igName')?.value});project.data.items.push(variant);save();notify(`Zapisano wariant: ${variant.name}`);openItems(variant.id);}catch(error){notify(error?.message||String(error));}});
    document.querySelector('[data-ig-open-items]')?.addEventListener('click',()=>openItems());
    document.querySelector('[data-ig-open-palettes]')?.addEventListener('click',()=>openPalettes());
  };

  const api={PALETTE_SEEDS,RARITIES,normalizeHex,parseColors,luminance,uniqueModelColors,buildColorMap,colorMapFromItem,assetForItem,ensureProject,createVariant,page,bind,drawPreview};
  if(typeof module!=='undefined'&&module.exports)module.exports=api;
  if(typeof window!=='undefined')window.CubeForgeItemGenerator=Object.freeze(api);
})();
