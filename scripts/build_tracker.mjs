import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Workbook, SpreadsheetFile } from '@oai/artifact-tool';

const repoRoot = process.env.CUBEFORGE_REPO_ROOT ? path.resolve(process.env.CUBEFORGE_REPO_ROOT) : path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const outputDir = path.join(repoRoot, 'tracking');
const outputPath = path.join(outputDir, 'CubeForge_Tracker.xlsx');
await fs.mkdir(outputDir, { recursive: true });

const wb = Workbook.create();
const C = { dark:'#142025', dark2:'#1E2C32', green:'#76D36A', green2:'#B8F58F', pale:'#EAF4EC', line:'#C8D5CF', text:'#173029', muted:'#60736B', amber:'#F0BF5B', red:'#E96B64', blue:'#62B8E8', white:'#FFFFFF' };
const dataStatuses = ['Brak','Szkic','W toku','Do testów','Gotowe'];
const taskStatuses = ['Planowane','W toku','Zablokowane','Gotowe'];
const priorities = ['Niska','Średnia','Wysoka','Krytyczna'];
const gameProject = JSON.parse(await fs.readFile(path.join(repoRoot,'godot','game','data','cubeforge_game_data.json'),'utf8'));
const gameData = gameProject.data;
const abilityName = id => gameData.abilities.find(entry=>entry.id===id)?.name || id;

const racesCfg = [
 ['purrianie','Purrianie','Koci instynkt','speed','×1.06'],['czlowiek','Człowiek','Adaptacja','stamina','×1.10'],['elf','Elf','Sokoli wzrok','crit_chance','+0.05'],['krasnolud','Krasnolud','Kamienna skóra','armor','+8'],['ork','Ork','Wojenny zapał','damage','×1.08']
];
const classesCfg = gameData.classes.map(cls=>{
 const specs=String(cls.specializations||'').split(',').map(x=>x.trim()).filter(Boolean).map(id=>gameData.specializations.find(entry=>entry.id===id));
 return [cls.id,cls.name,cls.resource,abilityName(cls.passive_ability),`${abilityName(cls.basic_attack)} / ${abilityName(cls.right_mouse_ability)}`,specs[0]?.name||'',specs[1]?.name||''];
});
const specCfg = gameData.specializations.map(spec=>[spec.id,spec.name,spec.class_id,abilityName(spec.signature_ability)]);
const baseTraits = [
 ['silny','Silny','damage','multiply',1.15,'uncommon','physical'],['szybki','Szybki','speed','multiply',1.12,'rare','movement'],['odporny','Odporny','health','add',25,'common','defense']
];
const raceTraits = racesCfg.map(r=>[r[2].toLowerCase().replaceAll(' ','_').normalize('NFD').replace(/[\u0300-\u036f]/g,''),r[2],r[3],r[4].startsWith('×')?'multiply':'add',Number(r[4].slice(1)),'rare','racial']);
const classTraits = classesCfg.map(c=>[`klasa_${c[0]}`,c[3],c[0]==='warrior'?'armor':c[0]==='ninja'?'speed':c[0]==='hunter'?'crit_chance':c[0]==='priest'?'health':c[0]==='shaman'?'stamina':'damage',c[0]==='mage'||c[0]==='berserker'||c[0]==='ninja'?'multiply':'add',c[0]==='warrior'?5:c[0]==='ninja'?1.10:c[0]==='hunter'?0.04:c[0]==='priest'?18:c[0]==='shaman'?15:c[0]==='berserker'?1.12:1.08,'rare','class']);
const specTraits = specCfg.map(s=>[`talent_${s[0]}`,`Mistrzostwo: ${s[1]}`,classesCfg.find(c=>c[0]===s[2])?.[0]==='warrior'?'armor':'damage','multiply',1.08,'epic','specialization']);
const traits = [...baseTraits,...raceTraits,...classTraits,...specTraits];
const abilities = gameData.abilities.map(a=>[a.id,a.name,a.kind,a.damage||0,a.cooldown||0,a.resource_cost??a.stamina_cost??0,a.range||0,a.granted_trait||'',a.description||'']);

const lists = wb.worksheets.add('Listy');
lists.showGridLines = false;
lists.getRange('A1:D1').values = [['Status danych','Status zadania','Priorytet','Właściciel']];
lists.getRange('A2:A6').values = dataStatuses.map(x=>[x]);
lists.getRange('B2:B5').values = taskStatuses.map(x=>[x]);
lists.getRange('C2:C5').values = priorities.map(x=>[x]);
lists.getRange('D2:D6').values = [['Nieprzypisane'],['Ty'],['AI'],['Ty + AI'],['Zewnętrzne']];
lists.getRange('A1:D6').format = { borders:{preset:'all',style:'thin',color:C.line} };
lists.getRange('A1:D1').format = { fill:C.dark, font:{bold:true,color:C.white} };
lists.getRange('A:D').format.columnWidth = 20;

function colLetter(n){let s='';for(n++;n>0;n=Math.floor((n-1)/26))s=String.fromCharCode(65+(n-1)%26)+s;return s}
function titleBlock(sheet,title,subtitle,lastCol){
 sheet.showGridLines=false; sheet.mergeCells(`A1:${lastCol}1`); sheet.getRange('A1').values=[[title]]; sheet.getRange(`A1:${lastCol}1`).format={fill:C.dark,font:{bold:true,color:C.white,size:18},rowHeight:32,verticalAlignment:'center'};
 sheet.mergeCells(`A2:${lastCol}2`); sheet.getRange('A2').values=[[subtitle]]; sheet.getRange(`A2:${lastCol}2`).format={fill:C.dark2,font:{color:C.pale,italic:true},rowHeight:24,verticalAlignment:'center'};
 sheet.freezePanes.freezeRows(3);
}
function addStatusCF(range){
 range.conditionalFormats.add('containsText',{text:'Gotowe',format:{fill:'#DDF4D8',font:{color:'#256B28',bold:true}}});
 range.conditionalFormats.add('containsText',{text:'W toku',format:{fill:'#DCEFF9',font:{color:'#1D6287'}}});
 range.conditionalFormats.add('containsText',{text:'Zablokowane',format:{fill:'#FBE0DD',font:{color:'#9D2B25',bold:true}}});
 range.conditionalFormats.add('containsText',{text:'Brak',format:{fill:'#F7E7C5',font:{color:'#8A5A00'}}});
}
function addDataSheet(name,title,subtitle,headers,rows,widths,tableName){
 const sh=wb.worksheets.add(name), last=colLetter(headers.length-1), end=3+rows.length; titleBlock(sh,title,subtitle,last);
 sh.getRange(`A3:${last}3`).values=[headers]; sh.getRange(`A4:${last}${end}`).values=rows;
 sh.getRange(`A3:${last}3`).format={fill:C.green,font:{bold:true,color:C.dark},wrapText:true,rowHeight:30,verticalAlignment:'center'};
 sh.getRange(`A4:${last}${end}`).format={font:{color:C.text},borders:{insideHorizontal:{style:'thin',color:'#E3EBE7'}},verticalAlignment:'top'};
 const table=sh.tables.add(`A3:${last}${end}`,true,tableName);table.style='TableStyleMedium4';table.showFilterButton=true;
 headers.forEach((h,i)=>{sh.getRange(`${colLetter(i)}:${colLetter(i)}`).format.columnWidth=widths[i]||16;if(h.includes('Status')){sh.getRange(`${colLetter(i)}4:${colLetter(i)}200`).dataValidation={rule:{type:'list',values:dataStatuses}};addStatusCF(sh.getRange(`${colLetter(i)}4:${colLetter(i)}200`));}if(h==='Właściciel')sh.getRange(`${colLetter(i)}4:${colLetter(i)}200`).dataValidation={rule:{type:'list',formula1:"'Listy'!$D$2:$D$6"}};});
 const notes=headers.indexOf('Notatki');if(notes>=0)sh.getRange(`${colLetter(notes)}4:${colLetter(notes)}${end}`).format.wrapText=true;
 return sh;
}

const raceRows=racesCfg.map(r=>[r[0],r[1],r[2],r[3],r[4],r[0]==='purrianie'?'procedural://purrian_avatar/body_type_1':`models/races/${r[0]}_male.obj`,r[0]==='purrianie'?'procedural://purrian_avatar/body_type_2':`models/races/${r[0]}_female.obj`,'Gotowe',r[0]==='purrianie'?'Gotowe':'Szkic','Do testów',r[0]==='purrianie'?'AI':'Ty + AI',r[0]==='purrianie'?'2 sylwetki, 20 twarzy, 20 fryzur, ogon i wyposażenie.':'Stworzyć dwie czytelne sylwetki i palety.']);
addDataSheet('Rasy','Rasy grywalne','Pięć ras, warianty male/female, pasywki i status produkcji.', ['ID','Nazwa','Pasywka','Statystyka','Modyfikator','Model male','Model female','Status danych','Status modeli','Status balansu','Właściciel','Notatki'],raceRows,[18,18,24,16,13,30,30,16,16,16,16,34],'RacesTable');
const classRows=classesCfg.map(c=>[c[0],c[1],c[2],c[3],c[4],c[5],c[6],c[0]==='warrior'?20:0,c[0]==='mage'?3:1,c[0]==='warrior'?5:0,'Gotowe','Do testów','Ty + AI','LMB buduje zasób, RMB zużywa 25–100; 4 aktywne sloty.']);
addDataSheet('Klasy','Klasy postaci','Sześć rodzin klas, każda z własnym zasobem, dwiema akcjami broni i dwiema specjalizacjami.', ['ID','Nazwa','Zasób','Pasywka','LMB / RMB','Specjalizacja A','Specjalizacja B','HP bonus','DMG bonus','Armor bonus','Status danych','Status balansu','Właściciel','Notatki'],classRows,[17,18,14,24,30,23,23,12,12,12,16,16,16,34],'ClassesTable');
const specRows=specCfg.map(s=>[s[0],s[1],s[2],1,abilityName(gameData.specializations.find(x=>x.id===s[0])?.passive_ability),s[3],`drzewko_${s[0]}`,'Gotowe','Szkic','Ty + AI','6 zdolności; gracz przypisuje 4.']);
addDataSheet('Specjalizacje','Specjalizacje klas','Dwie ścieżki na rodzinę; wybór od startu, zdolności odblokowywane w drzewku.', ['ID','Nazwa','Klasa','Poziom','Pasywka','Ultimate','Drzewko','Status danych','Status efektów','Właściciel','Notatki'],specRows,[28,24,16,12,29,25,31,16,16,16,38],'SpecsTable');
const treeRows=specCfg.map(s=>[`drzewko_${s[0]}`,`Talenty — ${s[1]}`,s[0],8,'tier 1 | zdolności 1–2\ntier 2 | zdolności 3–4\ntier 3 | zdolność 5\ntier 4 | ultimate','Gotowe','Do testów','Ty + AI','1 character point za poziom; znaczące warianty zamiast węzłów +1%.']);
addDataSheet('Drzewka','Małe drzewka talentów','Krótkie drzewka specjalizacji bez zbędnego rozdrobnienia.', ['ID','Nazwa','Specjalizacja','Maks. punktów','Węzły','Status danych','Status balansu','Właściciel','Notatki'],treeRows,[32,27,28,14,55,16,16,16,35],'TreesTable').getRange('E4:E17').format.wrapText=true;
const traitRows=traits.map(t=>[t[0],t[1],t[2],t[3],t[4],t[5],t[6],'Gotowe','Do testów','Ty + AI','']);
addDataSheet('Traity','Traity i modyfikatory','Cechy rasowe, klasowe, specjalizacyjne i losowane.', ['ID','Nazwa','Statystyka','Operacja','Wartość','Rzadkość','Tagi','Status danych','Status balansu','Właściciel','Notatki'],traitRows,[29,29,18,14,12,14,20,16,16,16,30],'TraitsTable');
const playableRuntimeAbilities=new Set([
 'warrior_weapon_combo','warrior_weapon_finisher','warrior_charge','warrior_whirlwind','warrior_guard_break','warrior_weapon_guard',
 'shaman_spirit_strike','shaman_totemic_burst','shaman_spirit_bolt','shaman_renewal_totem','shaman_ancestral_wave','shaman_wolf_claws','shaman_spirit_link','shaman_ancestor_stampede',
 'shaman_fire_totem','shaman_chain_lightning','shaman_tidal_wave','shaman_stone_spikes','shaman_storm_step','shaman_elemental_convergence'
]);
const abilityRows=gameData.abilities.map(a=>[a.id,a.name,a.kind,a.input_role||'legacy',a.damage||0,a.cooldown||0,a.resource_cost??a.stamina_cost??0,a.resource_gain||0,a.unlock_tier||0,a.range||0,a.granted_trait||'',a.description||'','Gotowe',playableRuntimeAbilities.has(a.id)?'Gotowe':a.kind==='passive'?'Do testów':'Szkic',playableRuntimeAbilities.has(a.id)?'AI':'Ty + AI',playableRuntimeAbilities.has(a.id)?'Działa w runtime Warriora/Shamana':'Projekt danych; wdrożyć pionowo']);
addDataSheet('Umiejętności','Umiejętności i pasywki','LMB/RMB, pasywki oraz 72 zdolności 12 specjalizacji. Fizyczna stamina ruchu pozostaje osobna.', ['ID','Nazwa','Rodzaj','Rola','Moc','Cooldown','Koszt zasobu','Zysk zasobu','Tier','Zasięg','Trait','Opis','Status danych','Status VFX','Właściciel','Notatki'],abilityRows,[31,28,15,13,11,12,14,14,9,11,30,34,16,16,16,32],'AbilitiesTable');
const professionRows = [
 ['mining','Mining','gathering','gathering',100,10,'ore, stone','Gotowe','Gotowe','AI','Skill 1–100; Copper, Iron, Gold i Mana Crystal'],
 ['herbalism','Herbalism','gathering','gathering',100,20,'herb, plant','Gotowe','Gotowe','AI','Skill 1–100; regionalne rośliny wymagają kolejnych progów'],
 ['fishing','Fishing','secondary','gathering',100,30,'fish','Gotowe','Gotowe','AI','Profesja poboczna dostępna każdej klasie'],
 ['first_aid','First Aid','secondary','crafting',100,40,'cloth','Gotowe','Gotowe','AI','Bandaże i opatrunki; widoczne w angielskim Adventure Menu'],
 ['alchemy','Alchemy','crafting','crafting',100,50,'herb, water','Gotowe','Gotowe','AI','Mikstury przy stole alchemicznym'],
 ['blacksmithing','Blacksmithing','crafting','crafting',100,60,'ore, metal','Gotowe','Gotowe','AI','Broń i pancerz przy workbenchu, kuźni lub kowadle'],
];
addDataSheet('Profesje','Profesje wspólne dla klas','Sześć ścieżek 1–100; kolejność i angielskie klucze UI są współdzielone przez CubeForge i Godota.', ['ID','Nazwa w grze','Kategoria','Typ aktywności','Maks. skill','Kolejność UI','Tagi zasobów','Status danych','Status runtime','Właściciel','Notatki'],professionRows,[20,22,16,18,13,14,22,16,16,16,40],'ProfessionsTable');
addDataSheet('Przedmioty','Przedmioty','Bronie, materiały i pozostałe przedmioty gry.', ['ID','Nazwa','Typ','Rzadkość','Model','Wartość','Obrażenia','Pancerz','Umiejętności','Traity','Status danych','Status modelu','Właściciel','Notatki'],[
 ['drewniany_miecz','Drewniany miecz','weapon','common','models/wood_sword.obj',8,5,0,'ciecie','','Gotowe','Szkic','Ty + AI','Broń startowa'],
 ['kostur_poczatkujacego','Kostur początkującego','weapon','common','procedural://equipment/shaman_staff',9,4,0,'pocisk_ducha, totem_odnowy','','Gotowe','Gotowe','AI','Broń startowa Shamana; Intellect +2, Spirit +3'],
 ['galaz','Gałąź','material','common','models/branch.obj',1,0,0,'','','Gotowe','Szkic','Ty + AI','Materiał startowy'],
 ['ruda_zlota','Ruda złota','material','uncommon','',8,0,0,'','','Gotowe','Brak','Ty + AI','Łup Kamiennego Żuka'],
 ['srebrnik_lakowy','Srebrnik łąkowy','material','common','',3,0,0,'','','Gotowe','Gotowe','Ty + AI','Zbierany przez Zielarstwo'],
 ['mala_ryba','Mała ryba','material','common','',2,0,0,'','','Gotowe','Gotowe','Ty + AI','Połów z łąkowego łowiska'],
 ['fiolka_wody','Fiolka wody','material','common','',1,0,0,'','','Gotowe','Brak','Ty + AI','Składnik startowych receptur Alchemii'],
 ['material_lniany','Materiał lniany','material','common','',2,0,0,'','','Gotowe','Brak','Ty + AI','Nagroda zadania Miry'],
 ['bandaz_lniany','Bandaż lniany','consumable','common','',8,0,0,'','','Gotowe','Brak','Ty + AI','Pierwsza pomoc; użycie 5 s'],
 ['mikstura_leczenia','Mikstura leczenia','consumable','common','models/items/potion_bottle.obj',12,0,0,'','','Gotowe','Szkic','Ty + AI','Picie w ruchu; leczenie'],
 ['eliksir_pospiechu','Eliksir godzinnego pośpiechu','consumable','uncommon','models/items/potion_bottle.obj',35,0,0,'','','Gotowe','Szkic','Ty + AI','Efekt 3600 s'],
 ['amulet_zloty_lniany','Złoty amulet na lnianym sznurze','armor','uncommon','',45,0,1,'','','Gotowe','Brak','Ty + AI','Receptura złoto + len'],
 ['rdzen_straznika','Rdzeń pradawnego strażnika','material','epic','',125,0,0,'','','Gotowe','n/a','AI','Unikalny łup z Zapomnianego Gaju'],
 ['amulet_straznika_gaju','Amulet Strażnika Gaju','armor','epic','procedural://equipment/grove_guardian_amulet',190,0,2,'','','Gotowe','Gotowe','AI','Slot amulet; STR/AGI/INT +2, STA +6, Spirit +5, Versatility +12; widoczny na postaci'],
 ['totem_srebrnego_laka','Totem Srebrnej Łąki','armor','uncommon','procedural://equipment/silver_meadow_totem',32,0,0,'','Intellect +1; Spirit +2','Gotowe','Gotowe','AI','Slot off_hand; Kowalstwo 1 przy workbenchu'],
 ['kaptur_zwiadowcy_miry','Kaptur zwiadowczyni Miry','armor','uncommon','procedural://equipment/mira_scout_hood',28,0,1,'','Agility +1; Stamina +1','Gotowe','Gotowe','AI','Slot head, cloth; nagroda zadania Zapasy na szlak'],
 ['pancerz_kamiennego_zuka','Pancerz Kamiennego Żuka','armor','rare','procedural://equipment/stone_beetle_chest',70,0,2,'','Strength +1; Stamina +2','Gotowe','Gotowe','AI','Slot chest, mail; 7% wagi łupu Kamiennego Żuka'],
 ['karwasze_runicznego_szlaku','Karwasze Runicznego Szlaku','armor','uncommon','procedural://equipment/runic_trail_bracers',48,0,1,'','Intellect +1; Spirit +1','Gotowe','Gotowe','AI','Slot hands, mail; Kowalstwo 1 przy workbenchu'],
 ['buty_purrianskiego_tropiciela','Buty Purriańskiego Tropiciela','armor','uncommon','procedural://equipment/purrian_tracker_boots',45,0,1,'','Agility +2; Stamina +1','Gotowe','Gotowe','AI','Slot feet, leather; nagroda zadania Ślad starego sanktuarium'],
 ['pierscien_kamiennego_szlaku','Pierścień Kamiennego Szlaku','armor','uncommon','procedural://equipment/stone_trail_ring',52,0,0,'','Stamina +1; Versatility +4','Gotowe','Gotowe','AI','Wspólny slot ring; stack 2; Kowalstwo 1 przy workbenchu']
],[25,24,15,14,28,11,12,11,22,20,16,16,16,30],'ItemsTable');
addDataSheet('Stworzenia','Stworzenia i NPC','Parametry, zachowanie, biome oraz loot.', ['ID','Nazwa','Rasa','Model','Poziom min','Poziom max','HP','DMG','Zachowanie','Biomy','Umiejętności','Traity','Loot','Status danych','Status modelu','Właściciel','Notatki'],[
 ['lesny_slime','Leśny slime','','procedural://forest_slime_cute_v1',1,3,30,4,'chase_attack','purrian_meadow','','odporny','slime_loot','Gotowe','Gotowe','AI','Przyjazny voxelowy model, pogoń, stun, atak, śmierć i respawn'],
 ['kamienny_zuk','Kamienny Żuk','','procedural://creatures/stone_beetle',2,4,82,12,'charge_telegraph','purrian_meadow','','odporny','stone_beetle_loot','Gotowe','Gotowe','AI','Przyjazna sylwetka, płaskie oczy, ostrzeżenie i szarża'],
 ['zwiadowczyni_mira','Zwiadowczyni Mira','purrianie','procedural://npcs/purrian_scout',1,1,100,0,'friendly','purrian_meadow','','','','Gotowe','Gotowe','AI','NPC dialogowy z mapą, torbą i znacznikami zadań'],
 ['pradawny_straznik','Pradawny Strażnik','','procedural://bosses/ancient_guardian',5,8,520,18,'boss_two_phase','forgotten_grove','runiczne uderzenie, promień strażnika','','ancient_guardian_loot','Gotowe','Gotowe','AI','Boss Zapomnianego Gaju; dwie fazy, HUD i atomowo zapisywane zwycięstwo']
],[22,22,16,27,12,12,10,10,15,21,23,20,20,16,16,16,30],'CreaturesTable');
addDataSheet('Biomy','Biomy świata','Reguły klimatu, wysokości, palet i populacji.', ['ID','Nazwa','Teren','Temperatura','Wilgotność','Wys. min','Wys. max','Paleta','Rośliny','Stworzenia','Muzyka','Status danych','Status świata','Właściciel','Notatki'],[
 ['zielone_laki','Zielone Łąki','plains',.6,.45,0,35,'#66c95a, #3f8f49','models/tree.obj','lesny_slime, kamienny_zuk','','Gotowe','Szkic','Ty + AI','Biom bazowy w danych'],
 ['purrian_meadow','Purriańska Łąka','plains',.62,.48,0,20,'#69bd5b, #50ad55, #ffe184','cubeforge://models/drzewo_bazowe','lesny_slime, kamienny_zuk','','Gotowe','Gotowe','AI','10 chunków szerokości; drzewo CubeForge instancjonowane przez MultiMesh w skali 1,35–1,70'],
 ['forgotten_grove','Zapomniany Gaj','ancient_forest',.48,.72,2,28,'#315b46, #527a52, #8fcf75','procedural://forgotten_grove/ancient_trees','pradawny_straznik','','Gotowe','Gotowe','AI','Spłaszczona proceduralna arena bossa; dekoracje świata są wykluczone w obszarze dungeonu'],
 ['verdant_forest','Verdant Forest','forest',.58,.58,0,42,'bright green, warm stone','trees, meadow herbs','forest creatures, bandits','music_verdant_travel','Szkic','Brak','Ty + AI','Pierwsza pełna kraina: 1 wioska, regionalny quest, obóz, miniboss i główny dungeon.'],
 ['gloamwood','Gloamwood','dark_forest',.38,.78,0,46,'cool green, violet fog','mushrooms, cursed herbs','spirits, beasts, patrols','music_gloamwood_travel','Szkic','Brak','Ty + AI','Drugi biom docelowy; gęstsza mgła, ruiny/katakumby i osobny skybox.'],
 ['ashen_caldera','Ashen Caldera','volcanic',.94,.12,0,58,'basalt, ember, lava','ash herbs, hot ore','fire creatures, cultists','music_caldera_travel','Szkic','Brak','Ty + AI','Trzeci biom docelowy; lawa z host-authoritative damage per second i dungeon kuźni/tuneli.']
],[22,23,15,14,14,12,12,25,25,23,24,16,16,16,30],'BiomesTable');
addDataSheet('Osady','Osady świata','Data-driven osady, rozmieszczenie, skład rasowy i budżet streamowanego POI.', ['ID','Nazwa','Typ','Rasa gospodarza','Chunk X','Chunk Z','Promień','Populacja','Skład rasowy','Zestaw wizualny','Status danych','Status runtime','Właściciel','Notatki'],[
 ['first_hearth','First Hearth','racial','purrianie',-3,2,12,'4–8','Purrian 80%, Human 10%, Elf 10%','purrian_first_hearth_v1','Gotowe','Gotowe','AI','Streamowany POI 24×24; nie przecina spawnu ani Forgotten Grove; trwały seed, obrót i odkrycie.']
],[22,24,14,20,11,11,12,12,31,28,16,16,16,46],'SettlementsTable');
addDataSheet('Drogi świata','Drogi wyłącznie między wioskami','Plan trwałego grafu wiosek, wariantów nawierzchni, jaskiń i oszczędnych latarni. Dzikie POI nie są węzłami.', ['ID archetypu','Typ segmentu','Szerokość','Nawierzchnia','Obrzeże','Latarnie co','Zasięg światła','Zagrożenie','Status danych','Status runtime','Właściciel','Notatki'],[
 ['surface_trail','surface_trail','3–5 voxeli','ubita ziemia / biom road tint','nieregularny szary kamień','28–44 m','7–9 m','regionalne','Szkic','Brak','Ty + AI','Podstawowa droga między wioskami; nie prowadzi do dzikich studni, kapliczek ani dungeonów.'],
 ['settlement_approach','settlement_approach','5 voxeli','jaśniejsza ubita ziemia','gęstszy szary kamień','16–24 m','7–9 m','niskie','Szkic','Brak','Ty + AI','Szerskie i czytelniejsze wejście do wioski.'],
 ['mountain_pass','mountain_pass','3 voxele','kamień i żwir','szary blok górski','24–40 m','7–9 m','wysokie','Szkic','Brak','Ty + AI','Serpentyna lub przełęcz zamiast zbyt stromego stopnia.'],
 ['cave_passage','cave_passage','3 voxele','kamienny ślad / koleiny','skała i grzyby','14–24 m','7–9 m','wysokie','Szkic','Brak','Ty + AI','Techniczny odcinek drogi z parą wejście–wyjście, nie osobny dungeon.']
],[23,23,15,28,27,16,17,16,16,16,16,52],'WorldRoadsTable');
addDataSheet('Krainy','Krainy proceduralne','Kanon regionów: jedna wioska standardowo, dwie tylko w dużej krainie; minimum jeden główny dungeon.', ['ID szablonu','Rozmiar','Biom','Wioski min','Wioski max','Min. dystans','Dungeon główny','Drugi dungeon','Finał','Prowadzi dalej','Status danych','Status runtime','Właściciel','Notatki'],[
 ['verdant_standard','standard','verdant_forest',1,1,'n/a','forest_hall','0%','miniboss + dungeon','tak','Szkic','Brak','Ty + AI','Pierwsza pełna kraina produkcyjna.'],
 ['gloamwood_standard','standard','gloamwood',1,1,'n/a','gloam_catacombs','0%','regional threat + dungeon','tak','Szkic','Brak','Ty + AI','Druga kraina po potwierdzeniu Verdant Forest.'],
 ['caldera_standard','standard','ashen_caldera',1,1,'n/a','ember_forge','0%','lava boss + dungeon','tak','Szkic','Brak','Ty + AI','Lawa zadaje obrażenia na sekundę.'],
 ['large_region','large','any',1,2,'6 chunków','biome main','szansa konfigurowalna','template driven','tak','Szkic','Brak','Ty + AI','Druga wioska tylko po poprawnym rozmieszczeniu ≥6 chunków; drugi dungeon opcjonalny.']
],[23,15,22,14,14,18,23,18,25,15,16,16,16,46],'RegionsTable');
addDataSheet('Pętla krainy','Pętla przygody w krainie','Osiem etapów podróży; quest wskazuje kierunek, ale nie odkrywa wszystkich dzikich POI.', ['Kolejność','Etap','Wejście','Rezultat','Wymagane w pierwszej krainie','Status projektu','Status runtime','Właściciel','Notatki'],[
 [10,'Wejście do regionu','granica krainy','nazwa + muzyka + skybox + mgła','tak','Gotowe','Brak','AI','Kontrakt opisany w MYTHBOUNDS_VISION.md.'],
 [20,'Orientacja','krajobraz / droga / patrol','wybrany kierunek','tak','Gotowe','W toku','Ty + AI','Drogi prowadzą wyłącznie między wioskami.'],
 [30,'Odkrycie wioski','wioska / NPC / waystone','regionalny rozdział','tak','Gotowe','W toku','Ty + AI','First Hearth potwierdza usługi, nie pełny generator regionu.'],
 [40,'Przygotowanie','zasoby / receptury / profesje','obóz i ulepszenia','tak','Gotowe','Gotowe','AI','Systemy 0.17–0.35 istnieją; wymagają integracji regionalnej.'],
 [50,'Zagrożenie','obozowisko / patrol / miniboss','postęp finału','tak','Gotowe','W toku','Ty + AI','Patrol klasowy działa; dyspozycja i dzikie obozy planowane.'],
 [60,'Dungeon','wejście fizyczne','boss + personal loot','tak','Gotowe','W toku','Ty + AI','Forgotten Grove jest prototypem; proceduralne moduły biomu planowane.'],
 [70,'Finał krainy','wymagania szablonu','ukończenie rozdziału','tak','Gotowe','Brak','Ty + AI','Jeden dungeon obowiązkowy; drugi opcjonalny.'],
 [80,'Dalsza podróż','oddanie finału','quest/wskazówka do sąsiada','tak','Gotowe','Brak','Ty + AI','Gracz może zostać i kończyć poboczne odkrycia.']
],[12,24,28,30,25,17,17,16,48],'RegionLoopTable');
addDataSheet('Progresje użycia','Równoległa progresja','Poziom postaci, broń, Defense i profesje rosną osobno oraz mają zabezpieczenia przeciw farmieniu bez ryzyka.', ['ID','System','Zakres','Zdarzenie postępu','Wykluczenia','Efekt','Widoczne w UI','Status danych','Status runtime','Właściciel','Notatki'],[
 ['character_point','Character Point','0–49','zdobycie poziomu','śmierć nie odbiera','1 punkt za poziom','Talents','Szkic','Brak','Ty + AI','Drzewka klasy, specjalizacji i przygody.'],
 ['weapon_skill','Weapon Skill','1–300','poprawne trafienie/użycie','powietrze, szary cel, spam targetu','mały bonus obrażeń/celności','Weapon Skills','Gotowe','Gotowe','AI','Miecze i kostury działają w 0.23; rozszerzyć na kolejne bronie.'],
 ['defense_skill','Defense','1–300','trafienie albo poprawny blok','lawa, self damage, ally, szary cel, tick spam','mała redukcja/blok/stagger resist','Defense','Szkic','Brak','Ty + AI','Twardy limit; nie może dać nieśmiertelności.'],
 ['profession_skill','Profession Skill','1–100','poprawne gather/craft','błędna receptura, brak surowca','progi zasobów i receptur','Professions','Gotowe','Gotowe','AI','Mining, Herbalism, Fishing, First Aid, Alchemy, Blacksmithing.']
],[22,24,15,31,38,31,20,16,16,16,48],'UseProgressionsTable');
addDataSheet('Sloty docelowe','Docelowe sloty ekwipunku','11 slotów noszonych oraz weapon/off_hand; obecny save v6 wymaga jawnej migracji.', ['Kolejność','ID slotu','Nazwa UI','Warstwa widoczna','Obecny runtime','Migracja','Gemy','Status danych','Status runtime','Właściciel','Notatki'],[
 [10,'head','Head','tak','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[20,'back','Scarf / Cape','tak','nie','nowy pusty slot','później','Szkic','Brak','Ty + AI','Jeden wspólny slot dla szala i peleryny.'],[30,'neck','Neck','opcjonalna','amulet','amulet → neck','później','Szkic','Brak','AI','Migracja musi zachować przedmiot.'],[40,'chest','Chest','tak','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[50,'waist','Waist','tak','nie','nowy pusty slot','później','Szkic','Brak','Ty + AI',''],[60,'legs','Legs','tak','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[70,'hands','Hands','tak','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[80,'feet','Feet','tak','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[90,'ring_1','Ring 1','nie','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[100,'ring_2','Ring 2','nie','tak','bez zmian','później','Gotowe','Gotowe','AI',''],[110,'trinket_1','Trinket','opcjonalna','nie','nowy pusty slot','później','Szkic','Brak','Ty + AI','Na razie tylko jeden.'],[120,'weapon','Weapon','tak','tak','bez zmian','nie','Gotowe','Gotowe','AI',''],[130,'off_hand','Off-hand','tak','tak','bez zmian','nie','Gotowe','Gotowe','AI','']
],[12,20,22,18,18,23,14,16,16,16,40],'TargetSlotsTable');
addDataSheet('Loot co-op','Loot w co-opie','Host zatwierdza dropy; zwykły loot jest wspólny, boss ma osobny claim dla każdego uczestnika.', ['Źródło','Widoczność','Własność','Autorytet','Trwałość','Reconnect','Warunek udziału','Status projektu','Status runtime','Właściciel','Notatki'],[
 ['ordinary_enemy','wszyscy','pierwsze zatwierdzone podniesienie','host','drop claimed atomowo','nie dotyczy po zabraniu','uczestnik sesji','Gotowe','Brak','AI','Dwa jednoczesne żądania nie mogą zduplikować przedmiotu.'],
 ['boss_chest','jedna wspólna skrzynia','personal_loot_claim per gracz','host','claim zapisany przed pokazaniem','claim przetrwa krótkie rozłączenie','obecność + minimalny wkład','Gotowe','Brak','AI','Otwarcie przez jedną osobę nie zużywa nagrody innych.']
],[21,23,32,16,28,26,28,17,17,16,48],'CoopLootTable');
addDataSheet('NPC usługowi','NPC usługowi','Cztery lekkie role First Hearth i ich rzeczywiste kontrakty gameplayowe.', ['ID','Nazwa w grze','Rola','Rasa','Punkt POI','Koszt / mnożnik','Oferta','Status danych','Status runtime','Właściciel','Notatki'],[
 ['first_hearth_trainer','Ari the Wayfinder','trainer','purrianie','trainer_yard','25 gold','Specialization Retraining','Gotowe','Gotowe','AI','Zmiana specjalizacji tylko w bieżącej klasie; prawdziwy talent reset później z punktami talentów.'],
 ['first_hearth_recipe_merchant','Nim of the Amber Vials','recipe_merchant','purrianie','recipe_stall','15 gold','Hourstride Elixir Formula','Gotowe','Gotowe','AI','Plan vendor-only; trwała wiedza receptury w profession save v2.'],
 ['first_hearth_blacksmith','Orren Emberpaw','blacksmith','purrianie','forge','linked anvil','hearthglow_anvil','Gotowe','Gotowe','AI','Otwiera istniejący fizyczny anvil_forge; brak zdalnego craftingu.'],
 ['first_hearth_general_merchant','Sela Reedbasket','general_merchant','purrianie','general_stall','value ×1.0','Water, linen, bandage, potion','Gotowe','Gotowe','AI','Atomowy zakup do inventory; brak podwójnego obciążenia.']
],[30,27,20,14,18,19,31,16,16,16,48],'ServiceNpcsTable');
addDataSheet('Loot','Tabele łupów','Losowania nagród z wagami i zakresem ilości.', ['ID','Nazwa','Losowania','Wpisy','Status danych','Status balansu','Właściciel','Notatki'],[
 ['slime_loot','Łup slime’a',1,'galaz, 70, 1, 2\ndrewniany_miecz, 5, 1, 1','Gotowe','Do testów','Ty + AI',''],
 ['stone_beetle_loot','Łup Kamiennego Żuka',1,'ruda_zlota, 78, 1, 2\ngalaz, 15, 1, 1\npancerz_kamiennego_zuka, 7, 1, 1','Gotowe','Gotowe','AI','Rzadki pancerz: waga 7%; 1000 seedowanych losowań zaliczone'],
 ['ancient_guardian_loot','Skarb pradawnego strażnika',1,'rdzen_straznika, 100, 1, 1','Gotowe','Gotowe','AI','Jednorazowy rdzeń zapisany atomowo z ukończeniem bossa']
],[22,24,13,42,16,16,16,30],'LootTable').getRange('D4:D20').format.wrapText=true;
addDataSheet('Receptury','Receptury craftingu','Wyniki, stacje i wymagane składniki.', ['ID','Nazwa','Stacja','Wynik','Liczba','Składniki','Wymagany trait','Status danych','Status balansu','Właściciel','Notatki'],[
 ['miecz_z_galezi','Miecz z gałęzi','workbench','drewniany_miecz',1,'galaz, 5','','Gotowe','Do testów','Ty + AI',''],
 ['kostur_z_galezi','Kostur z gałęzi','workbench','kostur_poczatkujacego',1,'galaz, 4\nsrebrnik_lakowy, 2','','Gotowe','Gotowe','AI','Startowy kostur Shamana; receptura poziomu 1'],
 ['bandaz_z_lnu','Bandaż z lnu','first_aid','bandaz_lniany',1,'material_lniany, 2','','Gotowe','Gotowe','AI','Działa w runtime i leczy 35 HP'],
 ['mikstura_z_srebrnika','Mikstura ze srebrnika','alchemy_table','mikstura_leczenia',1,'srebrnik_lakowy, 2\nfiolka_wody, 1','','Gotowe','Gotowe','AI','Startowa receptura Alchemii'],
 ['amulet_zloto_i_len','Złoty amulet na lnianym sznurze','anvil','amulet_zloty_lniany',1,'ruda_zlota, 3\nmaterial_lniany, 6','','Gotowe','Do testów','Ty + AI','Wymaga Kowalstwa 25'],
 ['amulet_straznika_gaju_kowalstwo','Amulet Strażnika Gaju','anvil','amulet_straznika_gaju',1,'rdzen_straznika, 1\nruda_zlota, 3\nmaterial_lniany, 6','','Gotowe','Gotowe','AI','Kowalstwo 1; pełna pętla boss → Mira → kowadło → auto-equip'],
 ['totem_srebrnego_laka_kowalstwo','Totem Srebrnej Łąki','workbench','totem_srebrnego_laka',1,'galaz, 4\nsrebrnik_lakowy, 3','','Gotowe','Gotowe','AI','Kowalstwo 1; odnawialne składniki; 30 XP'],
 ['karwasze_runicznego_szlaku_kowalstwo','Karwasze Runicznego Szlaku','workbench','karwasze_runicznego_szlaku',1,'galaz, 5\nsrebrnik_lakowy, 2','','Gotowe','Gotowe','AI','Kowalstwo 1; crafting transakcyjny; 30 XP'],
 ['pierscien_kamiennego_szlaku_kowalstwo','Pierścień Kamiennego Szlaku','workbench','pierscien_kamiennego_szlaku',1,'galaz, 3\nsrebrnik_lakowy, 4','','Gotowe','Gotowe','AI','Kowalstwo 1; partia 2 sztuk przetestowana; 30 XP/szt.']
],[25,25,16,25,11,30,21,16,16,16,30],'RecipesTable');
addDataSheet('Questy','Questy','Cele, wymagania, nagrody i powiązania.', ['ID','Tytuł','Typ','Opis','Cel','Liczba','Nagrody','XP','Następny quest','Status danych','Status dialogu','Właściciel','Notatki'],[
 ['hearth_vessel_for_road','A Vessel for the Road','purchase','Kup Empty Flask od Seli.','pusta_fiolka',1,'3 gold',25,'hearth_water_for_trail','Gotowe','Gotowe','AI','Mira → Sela; zakup z realnego service contract.'],
 ['hearth_water_for_trail','Water from First Hearth','gather_resource','Napełnij fiolkę przy studni First Hearth.','first_hearth_well',1,'4 gold + bandaż',35,'hearth_meadow_remedy','Gotowe','Gotowe','AI','Sela → Nim; fiolka jest zużywana atomowo.'],
 ['hearth_meadow_remedy','Meadow Remedy','gather_resource','Zbierz regionalny Meadow Silverleaf.','meadow_silverleaf',1,'6 gold + mikstura',45,'hearth_camp_before_night','Gotowe','Gotowe','AI','Nim → Nim; wymaga Herbalism 1.'],
 ['hearth_camp_before_night','Camp Before Nightfall','place_camp','Kup i ustaw Travel Bedroll.','bedroll',1,'8 gold + campfire kit',55,'hearth_hold_the_night','Gotowe','Gotowe','AI','Nim → Mira; starting economy finansuje bedroll.'],
 ['hearth_hold_the_night','Hold the Night','encounter','Odeprzyj skoordynowany patrol przy obozie.','wandering_class_patrol',1,'20 gold + kaptur + len',120,'','Gotowe','Gotowe','AI','Mira → Mira; defeat lub retreat kończy etap.'],
 ['mira_zielona_plaga','Zielona plaga','kill','Pokonaj 3 leśne slime’y na szlaku.','lesny_slime',3,'15 złota + mikstura leczenia',60,'mira_zapasy_na_szlak','Gotowe','Gotowe','AI','Przyjęcie i oddanie u Miry'],
 ['mira_zapasy_na_szlak','Zapasy na szlak','collect','Zbierz 3 gałęzie do naprawy drogowskazów.','galaz',3,'20 złota + 2× materiał lniany + kaptur Miry',75,'mira_stare_sanktuarium','Gotowe','Gotowe','AI','Kaptur zwiadowczyni jest jednorazową nagrodą; postęp przez wspólny sygnał podniesienia'],
 ['mira_stare_sanktuarium','Ślad starego sanktuarium','explore','Odkryj kamienny znak na wschód od obozu.','stare_sanktuarium',1,'30 złota + ruda złota + buty tropiciela',110,'mira_straznik_gaju','Gotowe','Gotowe','AI','Buty są jednorazową nagrodą; odkrycie i stan zapisują się w save v6'],
 ['mira_straznik_gaju','Serce Zapomnianego Gaju','kill','Pokonaj Pradawnego Strażnika i wróć do Miry.','pradawny_straznik',1,'55 złota + 2× ruda złota + 4× len',220,'','Gotowe','Gotowe','AI','Retroaktywne ukończenie po bossie; nagroda i stan zadania zapisują się atomowo']
],[24,25,14,42,20,11,25,11,23,16,16,16,30],'QuestsTable');

addDataSheet('Camping 0.26','Camping 0.26','Placeable camp objects shared by CubeForge data and Mythbounds runtime.', ['ID','Item','Recipe','Role','Sleep','Rest quality','Risk multiplier','Placement radius','Visual','Status danych','Status runtime','Właściciel','Notatki'],[
 ['campfire','campfire_kit','campfire_kit_recipe','fire','no',1,1.10,2.0,'procedural://camping/campfire','Gotowe','Gotowe','AI','Crafting station; flat outdoor placement; extra firewood cost.'],
 ['travel_bedroll','travel_bedroll','travel_bedroll_recipe','bedroll','yes',1,1.00,1.5,'procedural://camping/travel_bedroll','Gotowe','Gotowe','AI','Rest after dusk; time x5; wake at 06:00.'],
 ['trail_tent','trail_tent','trail_tent_recipe','tent','yes',3,0.65,2.5,'procedural://camping/trail_tent','Gotowe','Gotowe','AI','Better rest quality and lower future encounter risk.']
],[22,22,25,14,11,14,16,16,34,16,16,16,42],'Camping026Table');

addDataSheet('Quest Flow 0.26','Quest Flow 0.26','Stable giver, turn-in, prerequisite and next-quest references for the First Hearth chain.', ['ID','Title','Giver NPC','Turn-in NPC','Prerequisite','Kind','Target','Count','Reward gold','Reward XP','Next quest','Status danych','Notatki'],[
 ['mira_zielona_plaga','Green Menace','zwiadowczyni_mira','zwiadowczyni_mira','','kill','lesny_slime',3,15,60,'mira_zapasy_na_szlak','Gotowe','First stage.'],
 ['mira_zapasy_na_szlak','Trail Supplies','zwiadowczyni_mira','zwiadowczyni_mira','mira_zielona_plaga','collect','galaz',3,20,75,'mira_stare_sanktuarium','Gotowe','Requires Green Menace.'],
 ['mira_stare_sanktuarium','Trace of the Old Sanctuary','zwiadowczyni_mira','zwiadowczyni_mira','mira_zapasy_na_szlak','explore','stare_sanktuarium',1,30,110,'mira_straznik_gaju','Gotowe','Exploration stage.'],
 ['mira_straznik_gaju','Heart of the Forgotten Grove','zwiadowczyni_mira','zwiadowczyni_mira','mira_stare_sanktuarium','kill','pradawny_straznik',1,55,220,'','Gotowe','Final boss stage.']
],[29,29,25,25,29,14,22,10,14,12,29,16,38],'QuestFlow026Table');

addDataSheet('Quest Chain 0.35','First Hearth Quest Chain 0.35','Five playable steps connecting village services, water, regional gathering, camp placement and coordinated patrol combat.', ['Seq','ID','Title','Giver NPC','Event','Target','Turn-in NPC','Gold','XP','Runtime hook','Status danych','Status runtime','Właściciel','Notatki'],[
 [10,'hearth_vessel_for_road','A Vessel for the Road','zwiadowczyni_mira','purchase','pusta_fiolka','first_hearth_general_merchant',3,25,'VillageServiceSystem','Gotowe','Gotowe','AI','Real purchase; ordinary item pickup cannot fake progress.'],
 [20,'hearth_water_for_trail','Water from First Hearth','first_hearth_general_merchant','gather_resource','first_hearth_well','first_hearth_recipe_merchant',4,35,'GatheringResourceNode','Gotowe','Gotowe','AI','Consumes Empty Flask and yields Water Flask.'],
 [30,'hearth_meadow_remedy','Meadow Remedy','first_hearth_recipe_merchant','gather_resource','meadow_silverleaf','first_hearth_recipe_merchant',6,45,'StreamedWorldResources','Gotowe','Gotowe','AI','Regional herb gated by Herbalism 1.'],
 [40,'hearth_camp_before_night','Camp Before Nightfall','first_hearth_recipe_merchant','place_camp','bedroll','zwiadowczyni_mira',8,55,'CampPlacementSystem','Gotowe','Gotowe','AI','Starting gold and earlier rewards exactly fund the bedroll.'],
 [50,'hearth_hold_the_night','Hold the Night','zwiadowczyni_mira','encounter','wandering_class_patrol','zwiadowczyni_mira',20,120,'PatrolTacticsController','Gotowe','Gotowe','AI','First sleep check reliably spawns the quest patrol; defeat or retreat resolves it.']
],[10,29,27,30,18,27,30,11,11,27,16,16,16,48],'QuestChain035Table');

addDataSheet('Rest Encounters 0.27','Rest Encounters 0.27','Deterministic biome wake-ups and the first lightweight three-class patrol.', ['ID','Outcome','Biomes','Weight','Min. rest s','Party size','Creature pool','Class pool','Level offset','Spawn radius','Wake','Status danych','Status runtime','Właściciel','Notatki'],[
 ['meadow_animal_wakeup','biome_animal','zielone_laki, purrian_meadow',65,6,1,'kamienny_zuk, 100','','-1…+1',12,'yes','Gotowe','Gotowe','AI','One authored biome creature wakes the player; result is cached in save v9.'],
 ['wandering_class_patrol','class_patrol','zielone_laki, purrian_meadow',35,12,3,'','warrior 40 / hunter 35 / mage 25','0…+2',16,'yes','Gotowe','Gotowe','AI','Exactly three lightweight class enemies in a readable formation; no reroll after F9.']
],[31,18,31,11,14,13,25,39,15,14,11,16,16,16,46],'RestEncounters027Table');

const modelRows=[];
for(const r of racesCfg){modelRows.push([`${r[0]}_male`,`Rasa — ${r[1]} male`,r[0],'male',`models/races/${r[0]}_male.obj`,'Szkic','Brak','Ty + AI','Unikalna sylwetka']);modelRows.push([`${r[0]}_female`,`Rasa — ${r[1]} female`,r[0],'female',`models/races/${r[0]}_female.obj`,'Szkic','Brak','Ty + AI','Unikalna sylwetka']);}
modelRows.push(
 ['wood_sword','Drewniany miecz','item','n/a','models/wood_sword.obj','Szkic','Brak','Ty + AI',''],
 ['drzewo_bazowe','Drzewo — baza','environment/tree','v1','cubeforge://models/drzewo_bazowe','Gotowe','Brak','Ty + AI','17 195 voxeli; 2 347 połączonych quadów; runtime 14 082 wierzchołki; 4 kolory'],
 ['rock','Skała','environment/rock','n/a','models/environment/rock.obj','Szkic','Brak','Ty + AI','Preset i kategoria gotowe'],
 ['cloud','Chmura','environment/cloud','n/a','models/environment/cloud.obj','Szkic','Brak','Ty + AI','Preset i kategoria gotowe'],
 ['slime','Leśny slime','creature','cute_v1','procedural://forest_slime_cute_v1','Gotowe','Gotowe','AI','Ponad 100 voxeli w maks. 6 grupach renderowania'],
 ['stone_beetle','Kamienny Żuk','creature','friendly_v1','procedural://creatures/stone_beetle','Gotowe','Gotowe','AI','Ponad 130 voxeli, 6 MultiMesh i telegraph szarży'],
 ['purrian_scout','Zwiadowczyni Mira','npc','scout_v1','procedural://npcs/purrian_scout','Gotowe','Gotowe','AI','Purrian z mapą, torbą i znacznikami zadania'],
 ['gold_ore_node','Żyła złota','environment/resource','v1','procedural://gathering/gold_ore','Gotowe','n/a','AI','Górnictwo, łup i respawn'],
 ['meadow_herb_node','Srebrnik łąkowy','environment/resource','v1','procedural://gathering/meadow_herb','Gotowe','n/a','AI','Zielarstwo, łup i respawn'],
 ['branch_tree_node','Młode drzewo','environment/resource','v1','procedural://gathering/branch_tree','Gotowe','n/a','AI','Gałęzie, łup i respawn'],
 ['fishing_spot_node','Spokojne łowisko','environment/resource','v1','procedural://gathering/fishing_spot','Gotowe','n/a','AI','Wędkarstwo, łup i respawn'],
 ['alchemy_table_station','Stół alchemiczny','environment/crafting','v1','procedural://crafting/alchemy_table','Gotowe','n/a','AI','Stanowisko Alchemii; maks. 3 grupy MultiMesh'],
 ['anvil_forge_station','Kowadło i kuźnia','environment/crafting','v1','procedural://crafting/anvil_forge','Gotowe','n/a','AI','Obsługuje receptury forge i anvil'],
 ['first_aid_station','Zestaw pierwszej pomocy','environment/crafting','v1','procedural://crafting/first_aid_kit','Gotowe','n/a','AI','Stanowisko Pierwszej pomocy'],
 ['campfire_workbench_station','Ognisko i stół warsztatowy','environment/crafting','v1','procedural://crafting/campfire_workbench','Gotowe','n/a','AI','Obsługuje workbench i campfire'],
 ['purrian_runtime','Purrian — model grywalny','character','body type 1/2','procedural://purrian_avatar','Gotowe','Gotowe','AI','20 twarzy, 20 fryzur, ogon i moduły wyposażenia'],
 ['guardian_amulet','Amulet Strażnika Gaju','item/accessory','v1','procedural://equipment/grove_guardian_amulet','Gotowe','Gotowe','AI','Złota voxelowa oprawa i zielony rdzeń; widoczny po założeniu']
);
addDataSheet('Modele','Biblioteka modeli','Śledzenie modeli, wariantów i gotowości eksportu.', ['ID','Nazwa','Kategoria','Wariant','Ścieżka','Status modelu','Status animacji','Właściciel','Notatki'],modelRows,[24,30,18,14,34,17,17,16,34],'ModelsTable');
const buildingCategoryRows=[
 ['building','Cały budynek','solid','Dom, kuźnia, karczma lub wejście do dungeonu'],['wall','Ściana','solid','Moduł z socketami krawędzi'],['roof','Dach','solid','Wspólna skala z zestawem ścian'],['door','Drzwi','doorway','Otwór zgodny z postacią i nawigacją AI'],['window','Okno','solid','Rama i opcjonalny materiał szkła'],['floor','Podłoga','walkable','Przechodnia powierzchnia wnętrza'],['furniture','Mebel','decorative','Wyposażenie bez ciężkiej logiki'],['lamp','Lampa','decorative','Emisja oraz limitowane światło runtime'],['road','Droga','walkable','Nawierzchnia, obrzeże lub mostek']
].map(row=>[...row,'Gotowe','Ty + AI','Presety i publikacja gotowe; automatyczne składanie runtime planowane.']);
addDataSheet('Budynki','Budynki i moduły','Kategorie Modelera, kolizja i status pipeline voxelowych osad oraz dungeonów.', ['ID kategorii','Nazwa','Kolizja','Zastosowanie','Status narzędzia','Właściciel','Notatki'],buildingCategoryRows,[18,22,16,48,18,16,42],'BuildingAssetsTable');

const appearanceRows=[];
for(const race of racesCfg){
 const purrianReady=race[0]==='purrianie';
 for(const gender of ['male','female'])for(const bodyType of ['body_type_1','body_type_2'])appearanceRows.push([race[0],'Ciało',gender,bodyType,bodyType==='body_type_1'?1:2,`${race[0]}_body_${gender}_${bodyType}`,purrianReady?`procedural://purrian_avatar/${bodyType}`:bodyType==='body_type_1'?`models/races/${race[0]}_${gender}.obj`:'','Postać HD','32×32×64',0.04,purrianReady?'Gotowe':bodyType==='body_type_1'?'Szkic':'Brak',purrianReady?'AI':'Ty + AI',purrianReady?'Model runtime ze wspólnym pivotem i modułami wyposażenia.':'Wspólny pivot przy stopach.']);
 for(let variant=1;variant<=20;variant++)appearanceRows.push([race[0],'Twarz','all','all',variant,`${race[0]}_face_${String(variant).padStart(2,'0')}`,purrianReady?`procedural://purrian_avatar/face/${variant}`:'','Postać HD','32×32×64',0.04,purrianReady?'Gotowe':'Brak',purrianReady?'AI':'Ty + AI',purrianReady?'Płaski subtelny wariant twarzy.':'']),appearanceRows.push([race[0],'Fryzura','all','all',variant,`${race[0]}_hair_${String(variant).padStart(2,'0')}`,purrianReady?`procedural://purrian_avatar/hair/${variant}`:'','Postać HD','32×32×64',0.04,purrianReady?'Gotowe':'Brak',purrianReady?'AI':'Ty + AI',purrianReady?'Proceduralna fryzura voxelowa.':'']);
}
addDataSheet('Wyglądy','Biblioteka wyglądu postaci','220 slotów HD: 20 twarzy i 20 fryzur na rasę oraz dwa typy ciała male/female.', ['Rasa','Element','Wariant płci','Typ ciała','Numer','ID slotu','Model / referencja','Profil','Siatka','Skala voxela','Status modelu','Właściciel','Notatki'],appearanceRows,[16,15,15,17,10,36,38,15,14,14,16,16,31],'CharacterLooksTable');

const matrixLast=colLetter(2+classesCfg.length);
const matrix=wb.worksheets.add('Macierz postaci'); titleBlock(matrix,'Macierz ras i klas','Kontrola dostępności 30 kombinacji oraz dwóch wariantów wyglądu.',matrixLast);
matrix.getRange(`A3:${matrixLast}3`).values=[['Rasa','Male','Female',...classesCfg.map(c=>c[1])]];
matrix.getRange(`A4:${matrixLast}8`).values=racesCfg.map(r=>[r[1],'Model wymagany','Model wymagany',...classesCfg.map(()=> 'Dozwolona')]);
matrix.getRange(`A3:${matrixLast}3`).format={fill:C.green,font:{bold:true,color:C.dark},wrapText:true};matrix.getRange(`A4:${matrixLast}8`).format={borders:{preset:'all',style:'thin',color:C.line},horizontalAlignment:'center'};matrix.getRange('A:A').format.columnWidth=18;matrix.getRange('B:C').format.columnWidth=18;matrix.getRange(`D:${matrixLast}`).format.columnWidth=15;matrix.freezePanes.freezeRows(3);matrix.freezePanes.freezeColumns(1);
matrix.getRange('B4:C8').conditionalFormats.add('containsText',{text:'wymagany',format:{fill:'#F7E7C5',font:{color:'#8A5A00'}}});matrix.getRange(`D4:${matrixLast}8`).conditionalFormats.add('containsText',{text:'Dozwolona',format:{fill:'#DDF4D8',font:{color:'#256B28'}}});

const prog=wb.worksheets.add('Progresja'); titleBlock(prog,'Progresja poziomów','Edytowalne założenia i formula-driven krzywa XP.','H');
prog.getRange('A4:B9').values=[['Założenie','Wartość'],['Maks. poziom',50],['Bazowe XP',100],['Wzrost XP',1.16],['Specjalizacja od',1],['Punkty za poziom',1]];prog.getRange('A4:B4').format={fill:C.green,font:{bold:true,color:C.dark}};prog.getRange('A4:B9').format.borders={preset:'all',style:'thin',color:C.line};prog.getRange('B7').format.numberFormat='0.00';prog.getRange('A:A').format.columnWidth=24;prog.getRange('B:B').format.columnWidth=15;
prog.getRange('D4:H4').values=[['Poziom','XP do poziomu','XP na kolejny','Punkty postaci','Specjalizacja']];const levels=Array.from({length:50},(_,i)=>[i+1]);prog.getRange('D5:D54').values=levels;prog.getRange('E5').formulas=[["=ROUND($B$6*(POWER($B$7,D5-1)-1)/($B$7-1),0)"]];prog.getRange('E5:E54').fillDown();prog.getRange('F5').formulas=[["=IF(D5<$B$5,E6-E5,\"\")"]];prog.getRange('F5:F54').fillDown();prog.getRange('G5').formulas=[["=MAX(0,(D5-1)*$B$9)"]];prog.getRange('G5:G54').fillDown();prog.getRange('H5').formulas=[["=IF(D5>=$B$8,\"Odblokowana\",\"Zablokowana\")"]];prog.getRange('H5:H54').fillDown();prog.getRange('D4:H54').format.borders={insideHorizontal:{style:'thin',color:'#E3EBE7'}};prog.getRange('D4:H4').format={fill:C.green,font:{bold:true,color:C.dark}};prog.getRange('D:H').format.columnWidth=18;prog.getRange('E5:G54').format.numberFormat='#,##0';prog.getRange('H5:H54').conditionalFormats.add('containsText',{text:'Odblokowana',format:{fill:'#DDF4D8',font:{color:'#256B28'}}});

const roadmap=wb.worksheets.add('Roadmap'); titleBlock(roadmap,'Roadmap produkcji','Statusy są edytowalne; postęp i dashboard aktualizują się automatycznie.','J');
const tasks=[
 ['T-001','Narzędzia','Centrum danych CubeForge','Wysoka','Gotowe','AI',null,'','', 'Działa lokalnie'],['T-002','Narzędzia','Edytor voxelowy i malowanie','Wysoka','Gotowe','AI',null,'','T-001',''],['T-003','Dane','5 ras i warianty male/female','Wysoka','Gotowe','Ty + AI',null,'','T-001','Modele pozostają do wykonania'],['T-004','Dane','7 klas i 14 specjalizacji','Wysoka','Gotowe','Ty + AI',null,'','T-001',''],['T-005','Dane','Małe drzewka talentów','Średnia','Gotowe','Ty + AI',null,'','T-004',''],['T-006','Integracja','Runtime loader Godot','Krytyczna','Gotowe','AI',null,'','T-001','Godot 4.7; smoke test danych i meshy przechodzi'],['T-007','Modele','Modele 5 ras male','Wysoka','Planowane','Ty + AI',null,'','T-003',''],['T-008','Modele','Modele 5 ras female','Wysoka','Planowane','Ty + AI',null,'','T-003',''],['T-009','Animacja','Rig humanoida z części sztywnych','Wysoka','Planowane','Ty + AI',null,'','T-007',''],['T-010','Gameplay','Kontroler postaci TPP','Krytyczna','Gotowe','Ty + AI',null,'','T-006','WASD, kamera, kolizja, unik i respawn'],['T-011','Gameplay','Pierwsza klasa grywalna','Krytyczna','W toku','Ty + AI',null,'','T-010','Purrian Warrior działa; zdolności klasowe do rozwinięcia'],['T-012','Walka','Walka, obrażenia i trafienia','Krytyczna','W toku','Ty + AI',null,'','T-011','Atak mieczem i obrażenia działają; animacje/VFX później'],['T-013','Świat','Chunki 16×16×16','Wysoka','Planowane','Ty + AI',null,'','T-010','Compatibility renderer'],['T-014','Świat','Pierwszy biom Zielone Łąki','Wysoka','Planowane','Ty + AI',null,'','T-013',''],['T-015','AI','Leśny slime i zachowanie','Wysoka','W toku','Ty + AI',null,'','T-012','Pościg, atak, śmierć i respawn działają'],['T-016','Systemy','Loot i ekwipunek','Średnia','W toku','Ty + AI',null,'','T-012','Drop i podstawowe wyposażanie działają'],['T-017','Systemy','XP, poziomy i specjalizacja','Wysoka','W toku','Ty + AI',null,'','T-011','XP i poziom działają; specjalizacja do podłączenia'],['T-018','Systemy','Crafting i receptury','Niska','Planowane','Ty + AI',null,'','T-016',''],['T-019','Content','Pierwszy quest','Średnia','Planowane','Ty + AI',null,'','T-014',''],['T-020','QA','Test wydajności UHD 620','Krytyczna','W toku','Ty + AI',null,'','T-013','Arena zoptymalizowana MultiMesh; pełny benchmark po finalnym modelu']
];
const deliveredStatus={
 'T-013':['Gotowe','AI','5 aktywnych chunków 16×16, streaming i budowa etapami'],
 'T-009':['Gotowe','AI','Proceduralne idle, walk, attack, hurt i death'],
 'T-011':['Gotowe','AI','Purrian Warrior i Shaman są grywalni; obie klasy mają kanoniczny LMB–zasób–RMB i cztery sloty'],
 'T-012':['Gotowe','AI','Atak, stożek, AoE, buff, stun, cooldowny i koszty staminy'],
 'T-014':['Gotowe','AI','Deterministyczna Purriańska Łąka z dekoracjami MultiMesh'],
 'T-015':['Gotowe','AI','Model cute_v1, pościg, atak, stun, śmierć i respawn'],
 'T-016':['Gotowe','AI','10 trwałych slotów, auto-equip, runtime statystyk i widoczny Amulet Strażnika'],
 'T-017':['Gotowe','AI','XP, poziom, zapis klasy i cztery grywalne specjalizacje Warrior/Shaman'],
 'T-019':['Gotowe','AI','Mira: 4 zadania kill/collect/explore/boss z przyjęciem, oddaniem i zapisem'],
 'T-018':['Gotowe','AI','Stanowiska 3D, ekran receptur, crafting transakcyjny i używalne wyniki'],
 'T-020':['Gotowe','AI','Intel UHD 620 0.21: core 60/60 FPS przy 447 węzłach; boss 60/60 FPS przy 448']
};
for(const task of tasks){const delivered=deliveredStatus[task[0]];if(delivered){task[4]=delivered[0];task[5]=delivered[1];task[9]=delivered[2];}}
const biomeTask=tasks.find(task=>task[0]==='T-014');if(biomeTask)biomeTask[2]='Pierwszy biom Purriańska Łąka';
const classDataTask=tasks.find(task=>task[0]==='T-004');if(classDataTask){classDataTask[2]='6 rodzin klas i 12 specjalizacji';classDataTask[9]='72 zdolności specjalizacji zsynchronizowane z JSON i GDD';}
tasks.push(['T-165','Narzędzia','CubeForge Building Editor categories and presets','Wysoka','Gotowe','AI',null,'','T-002','64×64×96 profile; house, wall, roof, door, window and lamp presets; publication to building_assets.']);
tasks.push(['T-166','Świat','Runtime modular building assembler','Wysoka','Planowane','Ty + AI',null,'','T-165,T-137','Validated socket matching, footprint, collision, navigation and deterministic settlement placement.']);
tasks.push(['T-167','UI/UX','Mythbounds Main Menu 0.38','Wysoka','Gotowe','AI',null,'','T-163,T-164','English 3D voxel menu; Continue/New Journey/Co-op/Testing Grounds/Playground/Settings/Quit; persistent audio/display settings; 12/12 checks.']);
tasks.push(['T-168','Walka','Kanoniczny Shaman Runtime 0.39','Krytyczna','Gotowe','AI',null,'','T-059,T-145,T-164','LMB daje 10 Spirit po trafieniu, RMB wydaje 25–100, 2×6 zdolności, 4 aktywne sloty, totemy i reakcja Wet + Lightning; 59/59 oraz Full 66/66.']);
tasks.push(['T-021','Dokumentacja','Pełna dokumentacja i instrukcje dla AI','Wysoka','Gotowe','AI',null,'','T-001','README, AGENTS, AI_CONTEXT i dokumenty tematyczne']);
tasks.push(['T-022','Narzędzia','Lekka aplikacja Windows EXE','Wysoka','Gotowe','AI',null,'','T-002','Neutralinojs + WebView2, pojedynczy plik']);
tasks.push(['T-023','Narzędzia','Biblioteka części i kreator wyglądu postaci','Wysoka','Gotowe','AI',null,'','T-002','220 slotów, publikowanie z Modelera i składanie zestawu']);
tasks.push(['T-024','Modele','20 twarzy na każdą z 5 ras','Średnia','Planowane','Ty + AI',null,'','T-023','100 modeli; zacząć od Purrian i 3 subtelnych wariantów']);
tasks.push(['T-025','Modele','20 fryzur na każdą z 5 ras','Średnia','Planowane','Ty + AI',null,'','T-023','100 modeli; zacząć od Purrian, warianty mogą współdzielić palety']);
tasks.push(['T-026','Modele','Body type 1 i 2 dla male/female każdej rasy','Wysoka','Planowane','Ty + AI',null,'','T-023','20 modeli ciała; wspólny pivot i skala']);
tasks.push(['T-027','Narzędzia','Profil Postać HD i dokładny preset referencyjny','Wysoka','Gotowe','AI',null,'','T-023','Siatka 32×32×64, skala 0,04 i eksport do Godot']);
tasks.push(['T-028','Modele','Widoczne warstwy zbroi i broni na postaci','Wysoka','Gotowe','AI',null,'','T-023','Napierśnik, miecz i tarcza jako przełączalne moduły']);
tasks.push(['T-029','Modele','Finalny model Purrian: body type 1 i 2','Wysoka','Gotowe','AI',null,'','T-023','2 sylwetki, 20 twarzy, 20 fryzur, ogon i 5 palet']);
tasks.push(['T-030','Narzędzia','Asset Studio i wizualna biblioteka modeli','Wysoka','Gotowe','AI',null,'','T-002','Miniatury, kategorie, użycia i powrót do Modelera']);
tasks.push(['T-031','Narzędzia','Import, scalanie projektów i historia','Wysoka','Gotowe','AI',null,'','T-001','Podgląd konfliktów, 4 strategie importu i 3 migawki']);
tasks.push(['T-032','Modele','Generatory drzew, skał, chmur i brył','Średnia','Gotowe','AI',null,'','T-002','Presety środowiska i sześć brył proceduralnych']);
tasks.push(['T-033','Narzędzia','Profile środowiska 48/64/96 i budżet modelu','Wysoka','Gotowe','AI',null,'','T-002','96×96×192 jest eksperymentalne do benchmarku UHD 620']);
tasks.push(['T-034','Narzędzia','Grupowanie, izolacja i transformacje warstw','Średnia','Gotowe','AI',null,'','T-002','Obrót, przesunięcie, wyciąganie i undo/redo']);
tasks.push(['T-035','Optymalizacja','Greedy meshing cięższych modeli','Wysoka','Gotowe','AI',null,'','T-020','Łączenie ścian według koloru; test płyty 4×4 = 6 quadów']);
tasks.push(['T-036','Narzędzia','Zaznaczenie i kopiuj/wklej fragmentów warstw','Średnia','Gotowe','AI',null,'','T-034','Prostokątne zaznaczenie, Ctrl+C/V i undo/redo']);
tasks.push(['T-037','Gameplay','Pierwsza grywalna arena voxelowa','Krytyczna','Gotowe','AI',null,'','T-010','Compatibility, MultiMesh podłoża, drzewa i ruina']);
tasks.push(['T-038','Gameplay','Slime, loot, XP i biegłość miecza — prototyp','Wysoka','Gotowe','AI',null,'','T-012','3 slime’y, respawn, drop, XP i rozwój mieczy']);
tasks.push(['T-039','Systemy','Zapis, odczyt i autosave prototypu','Wysoka','Gotowe','AI',null,'','T-037','F5/F9, pozycja, poziom, plecak i umiejętności']);
tasks.push(['T-040','Integracja','Automatyczna podmiana placeholdera modelem Purrian','Wysoka','Gotowe','AI',null,'','T-029','Kompletny opublikowany asset jest ładowany z assets.models']);
tasks.push(['T-041','Gameplay','Trzy aktywne zdolności Warriora','Krytyczna','Gotowe','AI',null,'','T-011','Potężne cięcie, Taniec ostrzy i Okrzyk bojowy']);
tasks.push(['T-042','Specjalizacja','Mistrz Ostrza zmieniający styl walki','Wysoka','Gotowe','AI',null,'','T-041','Tańszy, szybszy i silniejszy Wir stali o większym zasięgu']);
tasks.push(['T-043','Content','Purriańska Łąka i zadanie Zielona plaga','Wysoka','Gotowe','AI',null,'','T-014','Biom, 3 cele, nagroda, zapis i HUD']);
tasks.push(['T-044','Modele','Przyjazny voxelowy Leśny Slime','Wysoka','Gotowe','AI',null,'','T-015','Ponad 100 voxeli, płaskie rysy i 6 grup renderowania']);
tasks.push(['T-045','Animacja','Zestaw ruchu Purrianina','Wysoka','Gotowe','AI',null,'','T-009','Idle, chód, atak, trafienie, śmierć i obrót AoE']);
tasks.push(['T-046','Świat','Streaming 5 chunków wokół gracza','Krytyczna','Gotowe','AI',null,'','T-013','Seed 70421, 30 dekoracji/chunk, 2 buildy/klatkę']);
tasks.push(['T-047','Content','Zwiadowczyni Mira i cztery zadania MMO','Wysoka','Gotowe','AI',null,'','T-019','Dialog, znaczniki, akceptacja, postęp, oddanie, boss i save']);
tasks.push(['T-048','AI','Kamienny Żuk z telegraphem szarży','Wysoka','Gotowe','AI',null,'','T-012','Drugi typ przeciwnika, ruda, XP i respawn']);
tasks.push(['T-049','Grafika','Proceduralne materiały voxelowe 8/16 px','Średnia','Gotowe','AI',null,'','T-046','Grass, stone, wood, fabric i ore; nearest + cache']);
tasks.push(['T-050','Integracja','Godot MCP dla Codexa','Średnia','Gotowe','AI',null,'','T-006','Przypięty commit 1209744, 14 narzędzi, Godot 4.7']);
tasks.push(['T-051','Świat','Heightmap, zapis różnic i POI per chunk','Wysoka','W toku','Ty + AI',null,'','T-046','Heightmap gotowy; zapis różnic i POI per chunk pozostają']);
tasks.push(['T-052','Świat','Schodkowy teren FastNoiseLite','Krytyczna','Gotowe','AI',null,'','T-046','8×8 komórek/chunk, ciągłe szwy, jeden mesh i collision/chunk']);
tasks.push(['T-053','Systemy','Sześć profesji wspólnych dla klas','Wysoka','Gotowe','AI',null,'','T-017','XP, poziomy, unlocki, skill check, crafting i save v3']);
tasks.push(['T-054','Świat','Cztery zbieralne zasoby','Wysoka','Gotowe','AI',null,'','T-052,T-053','Ruda, zioło, drzewo i łowisko; wyczerpanie, respawn i zapis']);
tasks.push(['T-055','Systemy','Cztery stanowiska craftingu 3D','Wysoka','Gotowe','AI',null,'','T-018,T-053','Alchemia, kuźnia/kowadło, pierwsza pomoc i ognisko/workbench']);
tasks.push(['T-056','UI','Ekran receptur przy stanowisku','Wysoka','Gotowe','AI',null,'','T-055','Filtr stanowiska, poziomu i składników; ilość, klawiatura i mysz']);
tasks.push(['T-057','Gameplay','Pętla zbierz → wytwórz → użyj/załóż','Krytyczna','Gotowe','AI',null,'','T-054,T-056','Gałęzie tworzą miecz; len bandaż; zioła i fiolka miksturę']);
tasks.push(['T-058','Zapis','Respawn zasobów uwzględniający czas offline','Wysoka','Gotowe','AI',null,'','T-054','Save danych v2, bezpieczny rollback zegara i limit 30 dni']);
tasks.push(['T-059','Gameplay','Grywalny Shaman jako druga klasa','Krytyczna','Gotowe','AI',null,'','T-011','Pocisk ducha, Totem odnowy, osobny Duch, kostur i lekki VFX']);
tasks.push(['T-060','Specjalizacja','Przywoływacz Duchów i Tkacz Burz','Wysoka','Gotowe','AI',null,'','T-059','Dynamiczny slot 3: Echo przodków albo Łańcuch błyskawic']);
tasks.push(['T-061','UI','Modal wyboru klasy i specjalizacji','Wysoka','Gotowe','AI',null,'','T-059','Klawisz C, pauza, mysz/Enter/Esc i blokada konfliktu z craftingiem']);
tasks.push(['T-062','Zapis','Save v4 z klasą i migracją','Krytyczna','Gotowe','AI',null,'','T-039,T-061','Walidacja pary klasa/spec, migracja v3 i przebudowa Playera po F9']);
tasks.push(['T-063','Content','Kostur Shamana i receptura startowa','Średnia','Gotowe','AI',null,'','T-056,T-059','Kostur z 4 gałęzi i 2 srebrników; biegłość kosturów rośnie']);
tasks.push(['T-064','QA','Regresja i benchmark wydania 0.19','Krytyczna','Gotowe','AI',null,'','T-059,T-062','20 zestawów; soak 419/450; UHD 620 avg 59,5 FPS, min 57 FPS']);
tasks.push(['T-065','Świat','Proceduralny Zapomniany Gaj','Krytyczna','Gotowe','AI',null,'','T-046,T-052','Deterministyczna arena leśna; spłaszczony teren i wykluczenie dekoracji świata w dungeonie']);
tasks.push(['T-066','Boss','Pradawny Strażnik — dwie fazy','Krytyczna','Gotowe','AI',null,'','T-065,T-012','Faza podstawowa i furia; telegraphy, ataki obszarowe oraz warunek zwycięstwa']);
tasks.push(['T-067','UI','HUD walki z bossem','Wysoka','Gotowe','AI',null,'','T-066','Nazwa, pasek HP, faza i czytelny stan aktywnej walki']);
tasks.push(['T-068','Zapis','Save v5 i atomowy zapis zwycięstwa','Krytyczna','Gotowe','AI',null,'','T-039,T-066','Migracja do v5; pokonanie bossa zapisuje się atomowo i nie dubluje nagrody']);
tasks.push(['T-069','QA','Regresja runtime i testy wizualne 0.20','Krytyczna','Gotowe','AI',null,'','T-065,T-066,T-067,T-068','23 zestawy headless i 3 zestawy wizualne — wszystkie zielone; dungeon_exclusion_test: 5 kontroli; soak 440/470 węzłów']);
tasks.push(['T-070','QA','Benchmark z aktywnym bossem','Krytyczna','Gotowe','AI',null,'','T-066,T-069','Intel UHD 620: core 60,0/60,0 FPS przy 440 węzłach; aktywny boss 60,0/60,0 FPS przy 441 węzłach']);
tasks.push(['T-071','Content','Czwarte zadanie Miry — Serce Zapomnianego Gaju','Krytyczna','Gotowe','AI',null,'','T-047,T-066','Boss może zostać pokonany przed akceptacją; quest save v2 migruje ukończony stary łańcuch']);
tasks.push(['T-072','Systemy','Trwałe wyposażenie i statystyki runtime — save v6','Krytyczna','Gotowe','AI',null,'','T-016,T-039','10 slotów; Stamina, Agility, class power, armor, Spirit i Versatility realnie działają']);
tasks.push(['T-073','Crafting','Amulet Strażnika: rdzeń → Mira → kowadło','Krytyczna','Gotowe','AI',null,'','T-056,T-066,T-072','Receptura data-driven; wytworzenie automatycznie zakłada amulet w pusty slot']);
tasks.push(['T-074','QA','Regresja, wizualne QA i benchmark 0.21','Krytyczna','Gotowe','AI',null,'','T-071,T-072,T-073','26 headless + 4 visual; UHD 620 60/60 FPS; 447/448 węzłów']);
tasks.push(['T-075','UI','Interaktywny ekran pełnego wyposażenia','Wysoka','Gotowe','AI',null,'','T-072','Modal 10 slotów; porównanie, equip/unequip, autosave i leniwy podgląd 3D']);
tasks.push(['T-076','Produkcja','Rozdzielenie marki Mythbounds i CubeForge','Średnia','Gotowe','AI',null,'','T-074','Mythbounds jest nazwą gry; CubeForge pozostaje toolkitem; zachowany katalog save']);
tasks.push(['T-077','Content','Sześć elementów wyposażenia i trzy receptury 0.22','Wysoka','Gotowe','AI',null,'','T-053,T-075','6 przedmiotów; crafting Kowalstwa 1, nagrody Miry i 7% wagi łupu Żuka']);
tasks.push(['T-078','QA','Pełna regresja, wizualne QA i benchmark 0.22','Krytyczna','Gotowe','AI',null,'','T-075,T-077','26/26 headless i 8/8 graficznych/wydajnościowych; menu 23/23; content 17/17; 1025 losowań; visual 1280×720; baza 60/60 FPS 449, boss 60/60 FPS 450, menu 60/60 FPS 587 (preview 78)']);
tasks.push(['T-079','Desktop','Desktop QA i finalny artefakt EXE 0.22','Krytyczna','Gotowe','AI',null,'','T-078','HTTP 200; 24/24 zakładki; generator postaci; poprawny wybór i scroll istniejących warstw; 0 błędów/ostrzeżeń; EXE 1 930 240 B; SHA-256 5A90A27576EA3F23AE5D9876F848FD0A420EED7277E43EE65C56854204772416']);
tasks.push(['T-080','Balans','Macierz TTK Warriora i Shamana','Krytyczna','Gotowe','AI',null,'','T-078','combat_balance_test 18/18; podstawowe TTK: slime Warrior 3,36 s / Shaman 3,72 s, Żuk 7,20 s / 8,68 s, Strażnik 44,64 s / 55,80 s; luka bossa 25%']);
tasks.push(['T-081','Systemy','Data-driven skalowanie przeciwników','Wysoka','Gotowe','AI',null,'','T-080','HP/DMG/XP rosną domyślnie 18%/10%/12% na poziom, Strażnik 14%/8%/10%; clamp do zakresu autora; slime L1 120 HP, Strażnik L5 3000 HP; runtime slime/Żuk/boss']);
tasks.push(['T-082','Content','Pierwszy przedmiot slotu legs i kontrolowany łup','Wysoka','Gotowe','AI',null,'','T-075,T-080','nogawice_zielonego_szlaku: leather, Armor +1, Stamina +2, Versatility +4 i proceduralna nakładka; slime loot 90/5/5; 2000 seedowanych losowań, wynik 5,40%; auto-equip i save']);
tasks.push(['T-083','QA','Automatyczne testy balansu, skalowania i legs','Krytyczna','Gotowe','AI',null,'','T-080,T-081,T-082','27/27 headless; balans 18/18, content 21/21 i 3025 losowań, legs rate 0,0540, equipment runtime 32/32: realne basic attack mastery, F9 skaluje przeciwników z zachowaniem proporcji HP i sanitizacja save; menu 23/23, player class runtime 36/36']);
tasks.push(['T-084','QA','Wizualne QA i benchmark runtime 0.23','Krytyczna','Gotowe','AI',null,'','T-083','8/8 graficznych/wydajnościowych i 5/5 visual; Intel UHD 620: baza 60/60 FPS 449 węzłów, boss 60/60 450, menu 60/60 583, preview 76']);
tasks.push(['T-085','Desktop','Desktop QA i artefakt EXE 0.23','Krytyczna','Gotowe','AI',null,'','T-084','Realny CubeForge-win_x64.exe 0.23.0 posiada port 59321; main/modeler HTTP 200; embedded Mythbounds/allowed_classes/layer aria; browser 24/24, 2 warstwy, click+wheel tylko istniejące, height 720, 0 logów; EXE 1 932 800 B; SHA-256 A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8']);
tasks.push(['T-086','Świat','Data-driven osady i skład rasowy mieszkańców','Krytyczna','Gotowe','Ty + AI',null,'','T-003,T-052','Kolekcje settlements i settlement_npcs, ważony skład ras, POI, relacje, migracja, schema i walidacja; First Hearth ma trwały seed w chunku (-3,2).']);
tasks.push(['T-087','NPC','Usługi NPC w osadzie','Wysoka','Gotowe','Ty + AI',null,'','T-053,T-055,T-061,T-086','4 lekkich NPC: Specialization Retraining, vendor planów, linked anvil oraz general merchant; transakcje atomowe i bez duplikacji.']);
tasks.push(['T-088','Świat','Luźny kamień i drewno jako zasoby zbieralne','Wysoka','Planowane','Ty + AI',null,'','T-054,T-058','loose_stone i fallen_wood: deterministyczny spawn, podniesienie do inventory, XP profesji, wyczerpanie, respawn offline i zapis stanu; niski budżet węzłów/MultiMesh']);
tasks.push(['T-089','Survival','Ognisko, śpiwór i namiot','Wysoka','Planowane','Ty + AI',null,'','T-055,T-058,T-088','Craftowalne obiekty z podglądem ustawiania, kontrolą kolizji i terenu, podniesieniem oraz save/load; ognisko zachowuje funkcję stacji, śpiwór i namiot tworzą punkt odpoczynku']);
tasks.push(['T-090','Survival','Nocny odpoczynek 5× z przerwaniem i ryzykiem biomu','Krytyczna','Planowane','Ty + AI',null,'','T-086,T-089','Odpoczynek przyspiesza noc maks. 5× i kończy się o świcie; wróg, obrażenia lub zdarzenie biomu przerywa sen; ryzyko jest data-driven, brak snu w walce/bossie i brak exploitu czasu w save']);
tasks.push(['T-091','AI','Trzyosobowy patrol NPC oparty na klasach','Krytyczna','Planowane','Ty + AI',null,'','T-011,T-060,T-081,T-086','Patrol 3 NPC używa klas i ról; lider, formacja, aggro, assist, leash i regroup; uśpienie poza zasięgiem, fallback nawigacji i brak duplikacji po respawnie; test ról, walki i cleanup']);
tasks.push(['T-092','Content','Integracja przyszłych łańcuchów zadań i dungeonów','Wysoka','Planowane','Ty + AI',null,'','T-065,T-071,T-087,T-090,T-091','Kontrakt zdarzeń dla usług, zbierania, odpoczynku, patroli i dungeonów; walidowane cele/nagrody/referencje, wejście i powrót z dungeonu, zapis/migracja oraz test przykładowego przepływu bez hardcodowania fabuły']);
tasks.push(['T-093','Świat','Studnie i naturalne źródła wody','Wysoka','Planowane','Ty + AI',null,'','T-086,T-088','Data-driven typy well/spring/natural_water z biomem, jakością, pojemnością i czasem odnowy; interakcja napełnia właściwy pojemnik jako fiolka_wody, blokuje duplikację i zapisuje zużycie oraz respawn offline']);
tasks.push(['T-094','Profesje','Regionalne zioła tierowane poziomem profesji','Wysoka','Planowane','Ty + AI',null,'','T-053,T-054,T-086','Co najmniej 3 tiery ziół przypisane do regionu/biomu, wag spawnu i required profession level; zbyt niski poziom nie zbiera surowca i pokazuje wymaganie; deterministyczny spawn, respawn offline i poprawne referencje receptur']);
tasks.push(['T-095','Balans','Poziom i zagrożenie przeciwników według odległości od spawnu','Krytyczna','Planowane','Ty + AI',null,'','T-081,T-086','Data-driven pasma odległości od world spawn łączą poziom i danger rating z limitami biomu; deterministyczne granice, override dungeonu, zachowanie proporcji HP po zmianie oraz testy progów i save/load']);
tasks.push(['T-096','UI','Angielski gameplay UI i autorskie lekkie menu voxel RPG','Krytyczna','Gotowe','AI',null,'','T-053,T-075','Adventure Menu pod P: Character, Equipment i Professions; First Aid i 5 pozostałych profesji; autorski layout Mythbounds, mysz/klawiatura, 1280×720 i angielski runtime UI']);
tasks.push(['T-097','Integracja','Jeden kontrakt profesji CubeForge → Godot','Krytyczna','Gotowe','AI',null,'','T-053,T-096','Dokładnie 6 profesji, limit 100, kolejność 10–60, stabilne name_key/description_key, ranki i tylko zweryfikowane receptury z bazy; migracja usuwa historyczne Tailoring']);
tasks.push(['T-098','QA','Regresja i benchmark Adventure Menu 0.24','Krytyczna','Gotowe','AI',null,'','T-096,T-097','28/28 headless i 10/10 graficznych/wydajnościowych; menu 21/21; konsystencja danych zielona; Intel UHD 620: baza/boss/menu 60 FPS, Adventure Menu mieści się w 1280×720']);
tasks.push(['T-099','Świat','Streamowany First Hearth i lekka voxelowa architektura','Krytyczna','Gotowe','AI',null,'','T-086','WorldPoiSystem ładuje osadę przez wszystkie chunki footprintu; 5 MultiMesh, 6 zgrubnych kolizji, zielony plac, 4 NPC i unload bez pozostałości.']);
tasks.push(['T-100','Crafting','Trwałe poznawanie i kupowanie receptur','Krytyczna','Gotowe','AI',null,'','T-053,T-087','Profession save v2; default/vendor/quest/drop, recipe_not_learned, migracja v1 i Hourstride Formula za 15 gold.']);
tasks.push(['T-101','Zapis','Save v7 z trwałymi instancjami POI','Krytyczna','Gotowe','AI',null,'','T-039,T-099','poi_instances i chunk_diffs; zapis pozycji, obrotu, seedu i wersji generatora; migracja v6 zachowuje dotychczasowy świat.']);
tasks.push(['T-102','QA','Regresja i benchmark First Hearth 0.25','Krytyczna','Gotowe','AI',null,'','T-099,T-100,T-101','39/39 headless i 11/11 graficznych/wydajnościowych; baza 60/60 FPS 452 węzły, dungeon 453, menu 586 (preview 76), First Hearth 501 z 4 mieszkańcami.']);
tasks.push(['T-103','Desktop','Pakiet CubeForge 0.25 na Pulpicie','Krytyczna','Gotowe','AI',null,'','T-102','EXE 1 952 256 B; SHA-256 038860540AAD9AE21AA40D066362860AA75E676C8EA0788B95064271FF664744; tracker, dokumentacja i dwa zrzuty First Hearth zsynchronizowane na Pulpit.']);
for(const [id,status,note] of [
 ['T-088','Gotowe','0.26: streamed loose stone and firewood, deterministic state, collection and save.'],
 ['T-089','Gotowe','0.26: Campfire, Travel Bedroll and Trail Tent with preview, placement, packing and save.'],
 ['T-090','Gotowe','0.27: rest x5 performs deterministic biome checks, wakes safely and persists resolved outcomes in save v9.'],
 ['T-091','Gotowe','0.27: exactly three lightweight Warrior/Hunter/Mage enemies spawn in formation with class combat profiles.']
]){const row=tasks.find(task=>task[0]===id);if(row){row[4]=status;row[5]='AI';row[9]=note;}}
tasks.push(['T-104','World','Streamed loose resources 0.26','Wysoka','Gotowe','AI',null,'','T-088','Loose stone and firewood; deterministic IDs, chunk streaming and state round-trip.']);
tasks.push(['T-105','Camping','Camp placement and save v8','Krytyczna','Gotowe','AI',null,'','T-089,T-101','Three camp types, green/red preview, terrain and combat validation, placed_camps persistence.']);
tasks.push(['T-106','World','World clock and rest x5','Krytyczna','Gotowe','AI',null,'','T-090,T-105','Dawn/day/dusk/night, lighting, healing and wake at 06:00.']);
tasks.push(['T-107','Quest','Stable quest-chain data contract','Wysoka','Gotowe','AI',null,'','T-047,T-099','Five quests; giver, turn-in, prerequisite, next quest and reward gold validation.']);
tasks.push(['T-108','QA','Regression and benchmarks 0.26','Krytyczna','Gotowe','AI',null,'','T-104,T-105,T-106,T-107','47/47 headless, 8/8 visual, 5/5 benchmark/soak; base 133.8 FPS, First Hearth 130.7 FPS.']);
tasks.push(['T-109','Docs','Screenshot report 0.26','Wysoka','Gotowe','AI',null,'','T-108','14 screenshots covering CubeForge and Mythbounds; RELEASE_026_REPORT.md.']);
tasks.push(['T-110','AI','Biome rest encounters and class patrol','Krytyczna','Gotowe','AI',null,'','T-090,T-091,T-106','Two data-driven outcomes; deterministic resolver, cache, wake-up and lightweight Warrior/Hunter/Mage patrol.']);
tasks.push(['T-111','Dokumentacja','Praktyczny workflow twórcy 0.27','Wysoka','Gotowe','AI',null,'','T-110','README_TWORCY, model drzewa, eksport, synchronizacja, test_game runner and asset Definition of Done.']);
tasks.push(['T-112','QA','Regression and release package 0.27','Krytyczna','Gotowe','AI',null,'','T-110,T-111','52/52 headless, 9/9 visual, 5/5 benchmark/soak; Desktop 28/28 tabs, modeler layer click+wheel pass, 0 console errors; EXE SHA-256 8378DC86AE90C7971090BA0CE8EEC399AD0BA90048228188549AC30D9A9F1BDB.']);
tasks.push(['T-113','Visual','Distant Horizons atmosphere 0.28','Wysoka','Gotowe','AI',null,'','T-112','Procedural day/dusk/night skybox, distance fog, dungeon blend and visible terrain winding; 53/53 headless, 9/9 visual, 5/5 benchmark/soak; UHD 620 world/dungeon about 124.9 FPS.']);
tasks.push(['T-114','QA','Testing Grounds and Playground 0.29','Krytyczna','Gotowe','AI',null,'','T-113','Separate TEST and PLAYGROUND saves; native F1 panel with 20 actions and F12 screenshots; desktop launchers; 54/54 headless, 10/10 visual and 5/5 benchmark/soak.']);
tasks.push(['T-115','Gameplay','Trail Movement 0.30','Krytyczna','Gotowe','AI',null,'','T-114','Space jump with buffer/coyote time; Shift sprint x1.55 with stamina; Ctrl invulnerable dodge roll; automatic 0.6-unit step-up; dedicated movement test 15/15; 55/55 headless, 10/10 visual and 5/5 benchmark/soak.']);
tasks.push(['T-116','World','Horizon Streaming 0.31','Krytyczna','Gotowe','AI',null,'','T-115','Ten-chunk-wide horizon: radius 5 diamond with 61 terrain chunks; radius 2 detail/POI/resource ring with 13 chunks; fog at about 80 m; 56/56 headless, 11/11 visual and 5/5 benchmark/soak; UHD 620 base 133.8 FPS at 873 nodes.']);
tasks.push(['T-117','Tools','CubeForge Animation Studio','Wysoka','Gotowe','AI',null,'','T-116','Rigid-part timeline for humanoid, creature and environment assets; 9 presets, position/rotation/scale keyframes, JSON export, migration and Godot runtime player; logic 12/12 and runtime 6/6.']);
tasks.push(['T-118','World','Authored CubeForge tree in streamed world 0.32','Krytyczna','Gotowe','Ty + AI',null,'','T-116,T-117','Drzewo — baza recovered from Modeler autosave and linked to Purrian Meadow; 17,195 voxels become 2,347 greedy quads; 1.35–1.70 scale; 58/58 headless, visual proof and 5/5 benchmark/soak.']);
tasks.push(['T-119','Tools','Direct color replacement in Modeler 3D preview','Wysoka','Gotowe','AI',null,'','T-117','CubeForge Desktop 0.28.1: visible target color; one box with X/Y/Z or connected surface; undo and locked-layer protection; interactive QA passed on a 144-voxel platform.']);
tasks.push(['T-120','Quest','Data-driven multi-NPC Quest Journal','Krytyczna','Gotowe','AI',null,'','T-107','Nine runtime quests, multiple chapters, explicit accept/turn-in, atomic rewards, marker routing and legacy state import.']);
tasks.push(['T-121','Content','First Hearth Quest Chain 0.35','Krytyczna','Gotowe','AI',null,'','T-104,T-105,T-110,T-120','Five steps connect Empty Flask purchase, well, regional herb, Travel Bedroll and coordinated patrol.']);
tasks.push(['T-122','QA','Regression, visual and UHD 620 verification 0.35','Krytyczna','Gotowe','AI',null,'','T-121','64/64 Full, 14/14 Visual and 7/7 Benchmark/Soak; First Hearth quest integration 32/32.']);
tasks.push(['T-123','Desktop','CubeForge 0.29 and Mythbounds 0.35 package','Krytyczna','Gotowe','AI',null,'','T-122','CubeForge EXE/ZIP, categorized Mythbounds Testing package, hashes, tracker and Desktop synchronization completed.']);
tasks.push(['T-124','Network','Co-op Alpha transport and lobby 0.36','Krytyczna','Gotowe','AI',null,'','T-123','ENet/UDP 7777, host + one guest, protocol handshake, movement/name/presence snapshots and lightweight remote Purrian.']);
tasks.push(['T-125','QA','Clean portable package and two-process loopback','Krytyczna','Gotowe','AI',null,'','T-124','65/65 Full, 14/14 Visual, 7/7 Benchmark; clean package host/client smoke PASS with 0 script errors.']);
tasks.push(['T-126','Network','15-minute two-PC LAN or Hamachi test','Krytyczna','Planowane','Ty + AI',null,'','T-125','Use the same ZIP; guest enters host LAN/Hamachi IPv4, never localhost. Record disconnects, FPS and visibility.']);
tasks.push(['T-127','Network','Replicate host world clock, rest and weather','Wysoka','Planowane','AI',null,'','T-126','Reliable initial snapshot plus host updates; client never advances authoritative time.']);
tasks.push(['T-128','Network','Host-authoritative enemies, combat and loot','Krytyczna','Planowane','AI',null,'','T-127','Stable network entity IDs, validated action requests, host damage/loot/XP and reconnect state.']);
tasks.push(['T-129','Network','Shared interactions, crafting and quest journal','Krytyczna','Planowane','AI',null,'','T-128','Request/response contracts, idempotent rewards and separate host-world / guest-character saves.']);
tasks.push(['T-130','World','Village-only road graph design','Wysoka','Gotowe','AI',null,'','T-086,T-116','WORLD_ROADS_AND_LANTERNS.md: only villages are nodes; shrines, wells, ruins and dungeons remain wild discoveries.']);
tasks.push(['T-131','World','Deterministic road graph between two villages','Krytyczna','Planowane','AI',null,'','T-126,T-130','Start with First Hearth and a second test village; connected base graph plus sparse loops.']);
tasks.push(['T-132','World','Chunk road surface and grey voxel edging','Wysoka','Planowane','Ty + AI',null,'','T-131','3–5 voxel road, subtle biome tint, irregular grey edges, wild-POI exclusions and step-height validation.']);
tasks.push(['T-133','World','Mountain pass and dangerous cave road segment','Wysoka','Planowane','Ty + AI',null,'','T-132','Paired road entrance/exit and continuous guide line; unrelated caves and dungeons stay wild.']);
tasks.push(['T-134','World','Emissive lanterns and pooled night lights','Wysoka','Planowane','Ty + AI',null,'','T-132','Deterministic spacing; emissive at distance; no-shadow OmniLight pool target 6 and hard cap 8.']);
tasks.push(['T-135','QA','Road determinism, connectivity, cave and UHD 620 tests','Krytyczna','Planowane','AI',null,'','T-133,T-134','Same seed, connected villages, wild-POI exclusion, max 8 lights, 30 FPS floor and host-authoritative encounters.']);
tasks.push(['T-136','Design','Canonical Mythbounds product vision','Krytyczna','Gotowe','AI',null,'','T-130','MYTHBOUNDS_VISION.md: regional loop, combat, progression, loot, first three biomes and Definition of Done.']);
tasks.push(['T-137','Data','Region and region-template data contract','Krytyczna','Planowane','AI',null,'','T-136','Seeded region ID, size, biome, settlement budget, dungeon budget, capstone and neighbor leads; schema + CubeForge + validator.']);
tasks.push(['T-138','World','Deterministic village placement per region','Krytyczna','Planowane','AI',null,'','T-131,T-137','One village standard; second only in large region with >=6 chunks separation and valid terrain exclusions.']);
tasks.push(['T-139','World','Region boundary presentation','Wysoka','Planowane','Ty + AI',null,'','T-137','Large English region title without pausing movement; blend music, skybox, fog and light profile.']);
tasks.push(['T-140','Quest','Regional quest director and next-region lead','Krytyczna','Planowane','AI',null,'','T-120,T-137','Template-driven threats, required main dungeon, optional second dungeon and final quest that points to a neighboring region.']);
tasks.push(['T-141','Combat','Relative threat color classifier','Krytyczna','Planowane','AI',null,'','T-128,T-136','Grey/green/yellow/orange/red for enemies; blue only for identified friendly NPCs; no enemy level number in normal HUD.']);
tasks.push(['T-142','Combat','Pressure combo resistance break','Krytyczna','Planowane','AI',null,'','T-141','Weapon-speed-aware combo window; orange can recover normal damage, red remains capped; never bypass immunity or invulnerable phase.']);
tasks.push(['T-143','Progression','Defense skill 1–300','Wysoka','Planowane','AI',null,'','T-128,T-141','Progress on meaningful damage/block only; reject environment, self, ally, grey targets and repeated tick farming.']);
tasks.push(['T-144','Progression','One character point per gained level','Wysoka','Planowane','AI',null,'','T-017,T-136','Small multi-rank class/spec/adventure trees, trainer reset and save migration; death never removes points.']);
tasks.push(['T-145','UI','Four-slot assignable action bar','Wysoka','Planowane','Ty + AI',null,'','T-144','Four chosen specialization abilities; LMB/RMB and traversal stay outside class bar; keyboard/gamepad remapping.']);
tasks.push(['T-163','Gameplay','MMB dodge and Ctrl climbing','Krytyczna','Gotowe','AI',null,'','T-010','25/25 movement checks; climbing costs physical stamina and excludes sprint/dodge/step-up.']);
tasks.push(['T-164','Walka','Migrate Warrior to LMB–Rage–RMB loop','Krytyczna','Gotowe','Ty + AI',null,'','T-012,T-145','Canonical Weapon Master runtime: hit-confirmed LMB Rage, charged 25–100 RMB, four slots and separate movement stamina.']);
tasks.push(['T-146','Equipment','Target equipment slots and save migration','Krytyczna','Planowane','AI',null,'','T-075,T-136','11 worn slots + weapon/off_hand; amulet→neck; preserve all inventory and update UI/runtime/visual overlays.']);
tasks.push(['T-147','Items','Gem sockets after affix generator','Niska','Planowane','Ty + AI',null,'','T-056,T-146','0–2 sockets by item tier; stable gem records and comparison UI; explicitly after first complete region.']);
tasks.push(['T-148','Gameplay','Waystone respawn and non-level-loss death penalty','Krytyczna','Planowane','AI',null,'','T-137,T-129','Nearest activated waystone, region village fallback; initial tuning 3% carried gold and 5% current-level XP, never delevel.']);
tasks.push(['T-149','Movement','Shared adventure-skill framework','Wysoka','Planowane','AI',null,'','T-115,T-136','Sprint, climb, sneak, swim/boat and later glider; not stored on the class action bar.']);
tasks.push(['T-150','Movement','Tree and cliff climbing','Krytyczna','Planowane','Ty + AI',null,'','T-149','Stamina, surface rules, ledge exit, animation and host validation; no arbitrary flight exploit.']);
tasks.push(['T-151','World','Verdant Forest complete region','Krytyczna','Planowane','Ty + AI',null,'','T-137,T-138,T-139','One village, biome resources/population, wild POIs, regional quest hooks and stable streaming.']);
tasks.push(['T-152','Content','Verdant camp and roaming miniboss','Wysoka','Planowane','Ty + AI',null,'','T-140,T-151','Authored territory, quest integration, class-capable enemies and capstone contribution.']);
tasks.push(['T-153','Dungeon','Modular Verdant Forest dungeon generator','Krytyczna','Planowane','Ty + AI',null,'','T-151','Physical building, high roof, optional underground modules, guaranteed solvable path and boss arena.']);
tasks.push(['T-154','Content','Gloamwood region','Wysoka','Planowane','Ty + AI',null,'','T-161','Dark forest resources, spirits, mist profile and ruins/catacombs dungeon.']);
tasks.push(['T-155','Content','Ashen Caldera region and lava','Wysoka','Planowane','Ty + AI',null,'','T-161','Host-authoritative lava damage per second, volcanic resources, fire creatures and forge/tunnel dungeon.']);
tasks.push(['T-156','UI','Terrain-aware 3D minimap and M map','Krytyczna','Planowane','Ty + AI',null,'','T-116,T-137','Low-cost terrain silhouette, discoveries only, region borders and shared markers without exposing wild POIs.']);
tasks.push(['T-157','Audio','Biome music and atmosphere crossfade','Wysoka','Planowane','Ty + AI',null,'','T-113,T-139','Travel/danger layers, village/dungeon/boss context and original/licensed audio only.']);
tasks.push(['T-158','AI','Patrol disposition and cautious identification','Wysoka','Planowane','AI',null,'','T-121,T-141','Friendly/neutral/recruitable/hostile patrols; distant disposition hidden; NPC classes cast shared abilities.']);
tasks.push(['T-159','Network','Shared ordinary loot first-pick','Krytyczna','Planowane','AI',null,'','T-128','Host atomically grants first valid pickup; simultaneous requests are idempotent and cannot duplicate drops.']);
tasks.push(['T-160','Network','Boss chest personal loot claims','Krytyczna','Planowane','AI',null,'','T-159','One chest, persistent per-participant claim, contribution eligibility and reconnect-safe grant before reveal.']);
tasks.push(['T-161','QA','Complete Verdant Forest co-op vertical slice','Krytyczna','Planowane','Ty + AI',null,'','T-140,T-142,T-143,T-145,T-146,T-148,T-150,T-152,T-153,T-156,T-157,T-158,T-160','30–45 min two-player loop, death/reconnect/save, personal boss loot and >=30 FPS on Intel UHD 620.']);
tasks.push(['T-162','World','Authored explosive cave blockers only','Średnia','Planowane','Ty + AI',null,'','T-137','No free digging or tree cutting; explosive works only on stable-ID blockers and saves/replays the opened state.']);
roadmap.getRange('A3:J3').values=[['ID','Obszar','Zadanie','Priorytet','Status','Właściciel','Termin','Postęp','Zależność','Notatki']];roadmap.getRange(`A4:J${3+tasks.length}`).values=tasks;roadmap.getRange('H4').formulas=[["=IF(E4=\"Gotowe\",1,IF(E4=\"W toku\",0.5,IF(E4=\"Zablokowane\",0.25,0)))"]];roadmap.getRange(`H4:H${3+tasks.length}`).fillDown();roadmap.getRange('H4:H300').format.numberFormat='0%';roadmap.getRange('A3:J3').format={fill:C.green,font:{bold:true,color:C.dark},wrapText:true};roadmap.getRange(`A3:J${3+tasks.length}`).format.borders={insideHorizontal:{style:'thin',color:'#E3EBE7'}};roadmap.tables.add(`A3:J${3+tasks.length}`,true,'RoadmapTable').style='TableStyleMedium4';roadmap.freezePanes.freezeRows(3);['A','B','C','D','E','F','G','H','I','J'].forEach((c,i)=>roadmap.getRange(`${c}:${c}`).format.columnWidth=[12,17,38,15,17,16,14,12,14,34][i]);roadmap.getRange('D4:D300').dataValidation={rule:{type:'list',values:priorities}};roadmap.getRange('E4:E300').dataValidation={rule:{type:'list',values:taskStatuses}};roadmap.getRange('F4:F300').dataValidation={rule:{type:'list',formula1:"'Listy'!$D$2:$D$6"}};addStatusCF(roadmap.getRange('E4:E300'));roadmap.getRange('H4:H300').conditionalFormats.add('dataBar',{color:C.green,gradient:true});roadmap.getRange('J4:J300').format.wrapText=true;

const dash=wb.worksheets.add('Dashboard'); dash.showGridLines=false;dash.mergeCells('A1:L2');dash.getRange('A1').values=[['MYTHBOUNDS — TRACKER PRODUKCJI']];dash.getRange('A1:L2').format={fill:C.dark,font:{bold:true,color:C.white,size:20},horizontalAlignment:'left',verticalAlignment:'center'};dash.mergeCells('A3:L3');dash.getRange('A3').values=[['Gra Mythbounds · narzędzia CubeForge · dane, modele, balans i roadmapa w jednym miejscu']];dash.getRange('A3:L3').format={fill:C.dark2,font:{color:C.pale,italic:true}};
const contentSheets=['Rasy','Klasy','Specjalizacje','Drzewka','Traity','Umiejętności','Profesje','Przedmioty','Stworzenia','Biomy','Loot','Receptury','Questy','Osady','Drogi świata','Krainy','Pętla krainy','Progresje użycia','Sloty docelowe','Loot co-op','NPC usługowi','Camping 0.26','Quest Flow 0.26','Quest Chain 0.35','Rest Encounters 0.27','Modele','Budynki','Wyglądy'];
const elementCountFormula='='+contentSheets.map(s=>`COUNTA('${s}'!$A$4:$A$300)`).join('+');
const cards=[['A5:C5','A6:C7','Elementy danych',elementCountFormula],['D5:F5','D6:F7','Postęp roadmapy',"=IFERROR(AVERAGE('Roadmap'!$H$4:$H$300),0)"],['G5:I5','G6:I7','Gotowe zadania',"=COUNTIF('Roadmap'!$E$4:$E$300,\"Gotowe\")"],['J5:L5','J6:L7','Gotowe sloty wyglądu',"=COUNTIF('Wyglądy'!$K$4:$K$223,\"Gotowe\")"]];
for(const [labelR,valueR,label,formula] of cards){dash.mergeCells(labelR);dash.mergeCells(valueR);dash.getRange(labelR.split(':')[0]).values=[[label]];dash.getRange(valueR.split(':')[0]).formulas=[[formula]];dash.getRange(labelR).format={fill:C.dark2,font:{bold:true,color:C.pale},horizontalAlignment:'center',verticalAlignment:'center',borders:{preset:'outside',style:'thin',color:C.line}};dash.getRange(valueR).format={fill:C.white,font:{bold:true,color:C.dark,size:22},horizontalAlignment:'center',verticalAlignment:'center',borders:{preset:'outside',style:'thin',color:C.line}};}
dash.getRange('D6').format.numberFormat='0%';
dash.getRange('A10:B10').values=[['Status roadmapy','Liczba']];dash.getRange('A11:A14').values=taskStatuses.map(x=>[x]);dash.getRange('B11').formulas=[["=COUNTIF('Roadmap'!$E$4:$E$300,A11)"]];dash.getRange('B11:B14').fillDown();dash.getRange('A10:B14').format.borders={preset:'all',style:'thin',color:C.line};dash.getRange('A10:B10').format={fill:C.green,font:{bold:true,color:C.dark}};
const contentEndRow=18+contentSheets.length;dash.getRange('A18:B18').values=[['Kategoria','Liczba']];dash.getRange(`A19:A${contentEndRow}`).values=contentSheets.map(x=>[x]);contentSheets.forEach((s,i)=>dash.getRange(`B${19+i}`).formulas=[[`=COUNTA('${s}'!$A$4:$A$300)`]]);dash.getRange(`A18:B${contentEndRow}`).format.borders={preset:'all',style:'thin',color:C.line};dash.getRange('A18:B18').format={fill:C.green,font:{bold:true,color:C.dark}};
const statusChart=dash.charts.add('doughnut',dash.getRange('A10:B14'));statusChart.title='Status roadmapy';statusChart.hasLegend=true;statusChart.setPosition('D10','H24');
const contentChart=dash.charts.add('bar',dash.getRange(`A18:B${contentEndRow}`));contentChart.title='Liczba elementów według kategorii';contentChart.hasLegend=false;contentChart.xAxis={axisType:'textAxis',textStyle:{fontSize:9}};contentChart.yAxis={numberFormatCode:'0'};contentChart.setPosition('D25','L55');
for(let i=0;i<12;i++)dash.getRange(`${colLetter(i)}:${colLetter(i)}`).format.columnWidth=12;dash.freezePanes.freezeRows(3);

// Reorder is not required for correctness; Dashboard remains easy to select by tab.
const inspect = await wb.inspect({kind:'table',range:`Dashboard!A1:L${contentEndRow}`,include:'values,formulas',tableMaxRows:50,tableMaxCols:12});
console.log(inspect.ndjson);
const professionInspect = await wb.inspect({kind:'table',range:'Profesje!A1:K10',include:'values,formulas',tableMaxRows:10,tableMaxCols:11});
console.log(professionInspect.ndjson);
const releaseInspect = await wb.inspect({kind:'table',range:`Roadmap!A${tasks.length}:J${3+tasks.length}`,include:'values,formulas',tableMaxRows:6,tableMaxCols:10});
console.log(releaseInspect.ndjson);
const mainMenuInspect = await wb.inspect({kind:'match',sheetId:'Roadmap',searchTerm:'T-167',options:{useRegex:false,maxResults:10},summary:'Main Menu 0.38 tracker row'});
console.log(mainMenuInspect.ndjson);
const shamanInspect = await wb.inspect({kind:'match',sheetId:'Roadmap',searchTerm:'T-168',options:{useRegex:false,maxResults:10},summary:'Shaman Runtime 0.39 tracker row'});
console.log(shamanInspect.ndjson);
const roadInspect = await wb.inspect({kind:'table',range:'Drogi świata!A1:L8',include:'values,formulas',tableMaxRows:8,tableMaxCols:12});
console.log(roadInspect.ndjson);
const regionInspect = await wb.inspect({kind:'table',range:'Krainy!A1:N8',include:'values,formulas',tableMaxRows:8,tableMaxCols:14});
console.log(regionInspect.ndjson);
const progressionInspect = await wb.inspect({kind:'table',range:'Progresje użycia!A1:K8',include:'values,formulas',tableMaxRows:8,tableMaxCols:11});
console.log(progressionInspect.ndjson);
const slotsInspect = await wb.inspect({kind:'table',range:'Sloty docelowe!A1:K16',include:'values,formulas',tableMaxRows:16,tableMaxCols:11});
console.log(slotsInspect.ndjson);
const levelProgressInspect = await wb.inspect({kind:'table',range:'Progresja!A4:H12',include:'values,formulas',tableMaxRows:12,tableMaxCols:8});
console.log(levelProgressInspect.ndjson);
const coopLootInspect = await wb.inspect({kind:'table',range:'Loot co-op!A1:K7',include:'values,formulas',tableMaxRows:7,tableMaxCols:11});
console.log(coopLootInspect.ndjson);
const regionStyleInspect = await wb.inspect({kind:'computedStyle',sheetId:'Krainy',range:'A1:N8',maxChars:2500});
console.log(regionStyleInspect.ndjson);
const questInspect = await wb.inspect({kind:'table',range:'Quest Chain 0.35!A1:N8',include:'values,formulas',tableMaxRows:8,tableMaxCols:14});
console.log(questInspect.ndjson);
const errors = await wb.inspect({kind:'match',searchTerm:'#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A',options:{useRegex:true,maxResults:300},summary:'formula error scan'});
console.log(errors.ndjson);

// Save the validated workbook before optional PNG previews. The native Windows
// renderer can terminate the process on some WebView2/graphics combinations;
// that must not discard an otherwise valid tracker artifact.
const xlsx=await SpreadsheetFile.exportXlsx(wb);
await xlsx.save(outputPath);
console.log(`SAVED ${outputPath}`);

if(process.env.CUBEFORGE_PREVIEW_DIR){
 await fs.mkdir(process.env.CUBEFORGE_PREVIEW_DIR,{recursive:true});
 const previewRanges=process.env.CUBEFORGE_PREVIEW_COMPACT ? [
  ['Roadmap',`A${Math.max(4,tasks.length-24)}:J${3+tasks.length}`,'roadmap_latest.png']
 ] : [
  ['Dashboard',`A1:L${contentEndRow}`,'dashboard.png'],['Roadmap',`A1:J${3+tasks.length}`,'roadmap.png'],['Listy','A1:D6','listy.png'],
  ['Rasy','A1:P10','rasy.png'],['Klasy','A1:P12','klasy.png'],['Specjalizacje','A1:M20','specjalizacje.png'],
  ['Drzewka','A1:I20','drzewka.png'],['Traity','A1:K36','traity.png'],['Umiejętności','A1:M58','umiejetnosci.png'],
  ['Profesje','A1:K10','profesje.png'],['Przedmioty','A1:N24','przedmioty.png'],['Stworzenia','A1:Q10','stworzenia.png'],['Biomy','A1:O12','biomy.png'],
  ['Loot','A1:H10','loot.png'],['Receptury','A1:K14','receptury.png'],['Questy','A1:M15','questy.png'],
  ['Camping 0.26','A1:M8','camping_026.png'],['Quest Flow 0.26','A1:M9','quest_flow_026.png'],['Quest Chain 0.35','A1:N8','quest_chain_035.png'],['Rest Encounters 0.27','A1:O8','rest_encounters_027.png'],
  ['Osady','A1:N8','osady.png'],['Drogi świata','A1:L8','drogi.png'],['Krainy','A1:N8','krainy.png'],['Pętla krainy','A1:I12','petla_krainy.png'],
  ['Progresje użycia','A1:K8','progresje_uzycia.png'],['Sloty docelowe','A1:K16','sloty_docelowe.png'],['Loot co-op','A1:K7','loot_coop.png'],['NPC usługowi','A1:K10','npc_uslugowi.png'],
  ['Modele','A1:I35','modele.png'],['Budynki','A1:M24','budynki.png'],['Wyglądy','A1:L35','wyglady.png'],['Macierz postaci','A1:I12','macierz.png'],
  ['Progresja','A1:H25','progresja.png']
 ];
 for(const [sheetName,range,fileName] of previewRanges){
  const preview=await wb.render({sheetName,range,scale:1.2,format:'png'});
  await fs.writeFile(path.join(process.env.CUBEFORGE_PREVIEW_DIR,fileName),new Uint8Array(await preview.arrayBuffer()));
 }
 console.log(`PREVIEW ${process.env.CUBEFORGE_PREVIEW_DIR}`);
}

const drawingCheck=await wb.inspect({kind:'drawing',sheetId:'Dashboard',maxChars:3000});console.log(drawingCheck.ndjson);
console.log('Tracker generated.');
