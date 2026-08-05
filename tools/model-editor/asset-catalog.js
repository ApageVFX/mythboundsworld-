(() => {
  'use strict';

  const groups = [
    {label:'Przedmioty i postacie', entries:[
      ['weapon','Broń'],['armor','Pancerz'],['potion','Mikstura'],['material','Materiał'],
      ['tool','Narzędzie'],['item','Zwykły przedmiot'],['character','Postać / element wyglądu']
    ]},
    {label:'Przyroda', world:true, entries:[
      ['tree','Drzewo'],['rock','Skała'],['cloud','Chmura'],['plant','Roślina']
    ]},
    {label:'Budynki', world:true, collection:'building', entries:[
      ['building','Cały budynek','ground','none','solid'],
      ['wall','Ściana','ground','none','solid'],['roof','Dach','ground','none','solid'],
      ['door','Drzwi','ground','open','doorway'],['window','Okno','wall','none','solid'],
      ['floor','Podłoga','ground','none','walkable'],['stairs','Schody','ground','none','walkable']
    ]},
    {label:'Infrastruktura miejska', world:true, collection:'infrastructure', entries:[
      ['road','Droga','ground','none','walkable'],['plaza','Plac / chodnik','ground','none','walkable'],
      ['bridge','Most','ground','none','walkable'],['fence','Płot','ground','none','solid'],
      ['gate','Brama','ground','open','doorway'],['well','Studnia','ground','gather','solid'],
      ['fountain','Fontanna','ground','inspect','solid'],['market_stall','Stragan','ground','vendor','solid'],
      ['signpost','Drogowskaz','ground','inspect','decorative'],['lamp','Latarnia','ground','light','decorative',true]
    ]},
    {label:'Dungeon — konstrukcja', world:true, collection:'dungeon', entries:[
      ['dungeon_room','Komnata','ground','none','solid'],['dungeon_corridor','Korytarz','ground','none','walkable'],
      ['dungeon_wall','Ściana dungeonu','ground','none','solid'],['dungeon_floor','Posadzka dungeonu','ground','none','walkable'],
      ['dungeon_door','Drzwi dungeonu','ground','open','doorway'],['dungeon_stairs','Schody dungeonu','ground','none','walkable']
    ]},
    {label:'Dungeon — wyposażenie', world:true, collection:'dungeon', entries:[
      ['dungeon_torch','Pochodnia','wall','light','decorative',true],['dungeon_skeleton','Szkielet','ground','inspect','decorative'],
      ['dungeon_chest','Skrzynia','ground','loot','solid'],['dungeon_table','Stół','ground','none','solid'],
      ['dungeon_chair','Krzesło','ground','sit','solid'],['dungeon_barrel','Beczka','ground','break','solid'],
      ['dungeon_crate','Skrzynka','ground','break','solid'],['dungeon_statue','Posąg','ground','inspect','solid'],
      ['dungeon_altar','Ołtarz','ground','interact','solid'],['dungeon_trap','Pułapka','ground','trap','decorative'],
      ['dungeon_rubble','Gruz','ground','none','decorative'],['dungeon_chains','Łańcuchy','ceiling','none','decorative']
    ]},
    {label:'Świat', world:true, entries:[['terrain','Element terenu'],['effect','Efekt / VFX']]}
  ];

  const entries = [];
  for (const group of groups) for (const raw of group.entries) {
    const [id,label,placement='ground',interaction='none',collision='solid',light=false] = raw;
    entries.push({id,label,group:group.label,world:Boolean(group.world),collection:group.collection||'',placement,interaction,collision,light});
  }
  const byId = Object.fromEntries(entries.map(entry => [entry.id, entry]));

  window.CubeForgeAssetCatalog = Object.freeze({
    groups,
    entries,
    byId,
    moduleCategories: entries.filter(entry => entry.collection).map(entry => entry.id),
    worldCategories: entries.filter(entry => entry.world).map(entry => entry.id)
  });
})();
