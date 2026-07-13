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

const racesCfg = [
 ['czlowiek','Człowiek','Adaptacja','stamina','×1.10'],['elf','Elf','Sokoli wzrok','crit_chance','+0.05'],['krasnolud','Krasnolud','Kamienna skóra','armor','+8'],['ork','Ork','Wojenny zapał','damage','×1.08'],['lunari','Lunari','Księżycowy przepływ','stamina','+20']
];
const classesCfg = [
 ['shaman','Shaman','spirit','Instynkt: Shaman','Pocisk ducha','Przywoływacz Duchów','Tkacz Burz'],
 ['priest','Priest','mana','Instynkt: Priest','Mniejsze leczenie','Światłonośca','Strażnik Życia'],
 ['mage','Mage','mana','Instynkt: Mage','Pocisk arkany','Piromanta','Władca Mrozu'],
 ['warrior','Warrior','stamina','Instynkt: Warrior','Uderzenie tarczą','Guardian','Blademaster'],
 ['berserker','Berserker','rage','Instynkt: Berserker','Dziki zamach','Żniwiarz Krwi','Juggernaut'],
 ['ninja','Ninja','focus','Instynkt: Ninja','Cios cienia','Tancerz Cienia','Duelista'],
 ['hunter','Hunter','focus','Instynkt: Hunter','Celny strzał','Beastmaster','Ranger']
];
const specCfg = [
 ['shaman_spirit_caller','Przywoływacz Duchów','shaman','Echo przodków'],['shaman_storm_weaver','Tkacz Burz','shaman','Łańcuch błyskawic'],
 ['priest_lightbringer','Światłonośca','priest','Promień świtu'],['priest_life_warden','Strażnik Życia','priest','Krąg odnowy'],
 ['mage_pyromancer','Piromanta','mage','Meteor'],['mage_frostbinder','Władca Mrozu','mage','Lodowa nawałnica'],
 ['warrior_guardian','Guardian','warrior','Mur tarcz'],['warrior_blademaster','Blademaster','warrior','Taniec ostrzy'],
 ['berserker_blood_reaver','Żniwiarz Krwi','berserker','Krwawy wir'],['berserker_juggernaut','Juggernaut','berserker','Niepowstrzymany'],
 ['ninja_shadow_dancer','Tancerz Cienia','ninja','Krok przez cień'],['ninja_duelist','Duelista','ninja','Tysiąc cięć'],
 ['hunter_beastmaster','Beastmaster','hunter','Wezwanie bestii'],['hunter_ranger','Ranger','hunter','Deszcz strzał']
];
const baseTraits = [
 ['silny','Silny','damage','multiply',1.15,'uncommon','physical'],['szybki','Szybki','speed','multiply',1.12,'rare','movement'],['odporny','Odporny','health','add',25,'common','defense']
];
const raceTraits = racesCfg.map(r=>[r[2].toLowerCase().replaceAll(' ','_').normalize('NFD').replace(/[\u0300-\u036f]/g,''),r[2],r[3],r[4].startsWith('×')?'multiply':'add',Number(r[4].slice(1)),'rare','racial']);
const classTraits = classesCfg.map(c=>[`klasa_${c[0]}`,c[3],c[0]==='warrior'?'armor':c[0]==='ninja'?'speed':c[0]==='hunter'?'crit_chance':c[0]==='priest'?'health':c[0]==='shaman'?'stamina':'damage',c[0]==='mage'||c[0]==='berserker'||c[0]==='ninja'?'multiply':'add',c[0]==='warrior'?5:c[0]==='ninja'?1.10:c[0]==='hunter'?0.04:c[0]==='priest'?18:c[0]==='shaman'?15:c[0]==='berserker'?1.12:1.08,'rare','class']);
const specTraits = specCfg.map(s=>[`talent_${s[0]}`,`Mistrzostwo: ${s[1]}`,classesCfg.find(c=>c[0]===s[2])?.[0]==='warrior'?'armor':'damage','multiply',1.08,'epic','specialization']);
const traits = [...baseTraits,...raceTraits,...classTraits,...specTraits];
const abilities = [
 ['ciecie','Cięcie','melee',12,.65,6,2,'','Podstawowy atak'],
 ...racesCfg.map(r=>[`rasa_${r[0]}_pasywka`,r[2],'passive',0,0,0,0,r[2],'Pasywka rasowa']),
 ...classesCfg.map(c=>[`${c[0]}_pasywka`,c[3],'passive',0,0,0,0,`klasa_${c[0]}`,'Pasywka klasy']),
 ...classesCfg.map(c=>[c[4].toLowerCase().replaceAll(' ','_').normalize('NFD').replace(/[\u0300-\u036f]/g,''),c[4],['priest'].includes(c[0])?'healing':['mage','shaman'].includes(c[0])?'magic':['hunter'].includes(c[0])?'ranged':['ninja'].includes(c[0])?'movement':'melee',12,1.1,8,10,'','Umiejętność startowa']),
 ...specCfg.map(s=>[`${s[0]}_pasywka`,`Mistrzostwo: ${s[1]}`,'passive',0,0,0,0,`talent_${s[0]}`,'Pasywka specjalizacji']),
 ...specCfg.map(s=>[s[3].toLowerCase().replaceAll(' ','_').normalize('NFD').replace(/[\u0300-\u036f]/g,''),s[3],s[2]==='priest'?'healing':['mage','shaman'].includes(s[2])?'magic':s[2]==='hunter'?'ranged':s[2]==='ninja'?'movement':'melee',28,7,24,14,'','Umiejętność charakterystyczna'])
];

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

const raceRows=racesCfg.map(r=>[r[0],r[1],r[2],r[3],r[4],`models/races/${r[0]}_male.obj`,`models/races/${r[0]}_female.obj`,'Gotowe','Szkic','Do testów','Ty + AI','Stworzyć dwie czytelne sylwetki i palety.']);
addDataSheet('Rasy','Rasy grywalne','Pięć ras, warianty male/female, pasywki i status produkcji.', ['ID','Nazwa','Pasywka','Statystyka','Modyfikator','Model male','Model female','Status danych','Status modeli','Status balansu','Właściciel','Notatki'],raceRows,[18,18,24,16,13,30,30,16,16,16,16,34],'RacesTable');
const classRows=classesCfg.map(c=>[c[0],c[1],c[2],c[3],c[4],c[5],c[6],c[0]==='warrior'?20:c[0]==='berserker'?15:0,c[0]==='mage'||c[0]==='berserker'?3:1,c[0]==='warrior'?5:0,'Gotowe','Do testów','Ty + AI','Sprawdzić tempo zasobu i rolę w walce.']);
addDataSheet('Klasy','Klasy postaci','Siedem klas, każda z własnym zasobem, pasywką i dwiema specjalizacjami.', ['ID','Nazwa','Zasób','Pasywka','Startowa umiejętność','Specjalizacja A','Specjalizacja B','HP bonus','DMG bonus','Armor bonus','Status danych','Status balansu','Właściciel','Notatki'],classRows,[17,18,14,24,24,23,23,12,12,12,16,16,16,34],'ClassesTable');
const specRows=specCfg.map(s=>[s[0],s[1],s[2],10,`Mistrzostwo: ${s[1]}`,s[3],`drzewko_${s[0]}`,'Gotowe','Szkic','Ty + AI','Każda specjalizacja powinna wyraźnie zmieniać styl.']);
addDataSheet('Specjalizacje','Specjalizacje klas','Dwie ścieżki na klasę, odblokowywane domyślnie na poziomie 10.', ['ID','Nazwa','Klasa','Poziom','Pasywka','Umiejętność','Drzewko','Status danych','Status efektów','Właściciel','Notatki'],specRows,[28,24,16,12,29,25,31,16,16,16,38],'SpecsTable');
const treeRows=specCfg.map(s=>[`drzewko_${s[0]}`,`Talenty — ${s[1]}`,s[0],5,'fundament | 12 | 1 | wzmacnia podstawową mechanikę\nwybór A | 18 | 2 | wariant bezpieczny\nwybór B | 18 | 2 | wariant ofensywny\nmistrzostwo | 28 | 2 | wzmacnia umiejętność charakterystyczną','Gotowe','Do testów','Ty + AI','Maksymalnie kilka znaczących wyborów.']);
addDataSheet('Drzewka','Małe drzewka talentów','Krótkie drzewka specjalizacji bez zbędnego rozdrobnienia.', ['ID','Nazwa','Specjalizacja','Maks. punktów','Węzły','Status danych','Status balansu','Właściciel','Notatki'],treeRows,[32,27,28,14,55,16,16,16,35],'TreesTable').getRange('E4:E17').format.wrapText=true;
const traitRows=traits.map(t=>[t[0],t[1],t[2],t[3],t[4],t[5],t[6],'Gotowe','Do testów','Ty + AI','']);
addDataSheet('Traity','Traity i modyfikatory','Cechy rasowe, klasowe, specjalizacyjne i losowane.', ['ID','Nazwa','Statystyka','Operacja','Wartość','Rzadkość','Tagi','Status danych','Status balansu','Właściciel','Notatki'],traitRows,[29,29,18,14,12,14,20,16,16,16,30],'TraitsTable');
const abilityRows=abilities.map(a=>[a[0],a[1],a[2],a[3],a[4],a[5],a[6],a[7],a[8],'Gotowe',a[2]==='passive'?'Do testów':'Szkic','Ty + AI','']);
addDataSheet('Umiejętności','Umiejętności i pasywki','Pasywki ras/klas/specjalizacji oraz aktywne umiejętności.', ['ID','Nazwa','Rodzaj','Moc','Cooldown','Koszt','Zasięg','Trait','Opis','Status danych','Status VFX','Właściciel','Notatki'],abilityRows,[31,28,15,11,12,11,11,30,27,16,16,16,30],'AbilitiesTable');
addDataSheet('Przedmioty','Przedmioty','Bronie, materiały i pozostałe przedmioty gry.', ['ID','Nazwa','Typ','Rzadkość','Model','Wartość','Obrażenia','Pancerz','Umiejętności','Traity','Status danych','Status modelu','Właściciel','Notatki'],[
 ['drewniany_miecz','Drewniany miecz','weapon','common','models/wood_sword.obj',8,5,0,'ciecie','','Gotowe','Szkic','Ty + AI','Broń startowa'],['galaz','Gałąź','material','common','models/branch.obj',1,0,0,'','','Gotowe','Szkic','Ty + AI','Materiał startowy']
],[25,24,15,14,28,11,12,11,22,20,16,16,16,30],'ItemsTable');
addDataSheet('Stworzenia','Stworzenia i NPC','Parametry, zachowanie, biome oraz loot.', ['ID','Nazwa','Rasa','Model','Poziom min','Poziom max','HP','DMG','Zachowanie','Biomy','Umiejętności','Traity','Loot','Status danych','Status modelu','Właściciel','Notatki'],[
 ['lesny_slime','Leśny slime','','models/slime.obj',1,3,30,4,'neutral','zielone_laki','','odporny','slime_loot','Gotowe','Szkic','Ty + AI','Pierwszy przeciwnik testowy']
],[22,22,16,27,12,12,10,10,15,21,23,20,20,16,16,16,30],'CreaturesTable');
addDataSheet('Biomy','Biomy świata','Reguły klimatu, wysokości, palet i populacji.', ['ID','Nazwa','Teren','Temperatura','Wilgotność','Wys. min','Wys. max','Paleta','Rośliny','Stworzenia','Muzyka','Status danych','Status świata','Właściciel','Notatki'],[
 ['zielone_laki','Zielone Łąki','plains',.6,.45,0,35,'#66c95a, #3f8f49','models/tree.obj','lesny_slime','','Gotowe','Szkic','Ty + AI','Biom startowy']
],[22,23,15,14,14,12,12,25,25,23,24,16,16,16,30],'BiomesTable');
addDataSheet('Loot','Tabele łupów','Losowania nagród z wagami i zakresem ilości.', ['ID','Nazwa','Losowania','Wpisy','Status danych','Status balansu','Właściciel','Notatki'],[
 ['slime_loot','Łup slime’a',1,'galaz, 70, 1, 2\ndrewniany_miecz, 5, 1, 1','Gotowe','Do testów','Ty + AI','']
],[22,24,13,42,16,16,16,30],'LootTable').getRange('D4:D20').format.wrapText=true;
addDataSheet('Receptury','Receptury craftingu','Wyniki, stacje i wymagane składniki.', ['ID','Nazwa','Stacja','Wynik','Liczba','Składniki','Wymagany trait','Status danych','Status balansu','Właściciel','Notatki'],[
 ['miecz_z_galezi','Miecz z gałęzi','workbench','drewniany_miecz',1,'galaz, 5','','Gotowe','Do testów','Ty + AI','']
],[25,25,16,25,11,30,21,16,16,16,30],'RecipesTable');
addDataSheet('Questy','Questy','Cele, wymagania, nagrody i powiązania.', ['ID','Tytuł','Typ','Opis','Cel','Liczba','Nagrody','XP','Następny quest','Status danych','Status dialogu','Właściciel','Notatki'],[
 ['pierwsze_kroki','Pierwsze kroki','collect','Zbierz kilka gałęzi na pierwszą broń.','galaz',5,'drewniany_miecz',100,'','Gotowe','Szkic','Ty + AI','Quest startowy']
],[24,25,14,42,20,11,25,11,23,16,16,16,30],'QuestsTable');

const modelRows=[];
for(const r of racesCfg){modelRows.push([`${r[0]}_male`,`Rasa — ${r[1]} male`,r[0],'male',`models/races/${r[0]}_male.obj`,'Szkic','Brak','Ty + AI','Unikalna sylwetka']);modelRows.push([`${r[0]}_female`,`Rasa — ${r[1]} female`,r[0],'female',`models/races/${r[0]}_female.obj`,'Szkic','Brak','Ty + AI','Unikalna sylwetka']);}
modelRows.push(['wood_sword','Drewniany miecz','item','n/a','models/wood_sword.obj','Szkic','Brak','Ty + AI',''],['tree','Drzewo','environment','n/a','models/tree.obj','Szkic','Brak','Ty + AI',''],['slime','Leśny slime','creature','n/a','models/slime.obj','Szkic','Brak','Ty + AI','']);
addDataSheet('Modele','Biblioteka modeli','Śledzenie modeli, wariantów i gotowości eksportu.', ['ID','Nazwa','Kategoria','Wariant','Ścieżka','Status modelu','Status animacji','Właściciel','Notatki'],modelRows,[24,30,18,14,34,17,17,16,34],'ModelsTable');

const appearanceRows=[];
for(const race of racesCfg){
 for(const gender of ['male','female'])for(const bodyType of ['body_type_1','body_type_2'])appearanceRows.push([race[0],'Ciało',gender,bodyType,bodyType==='body_type_1'?1:2,`${race[0]}_body_${gender}_${bodyType}`,bodyType==='body_type_1'?`models/races/${race[0]}_${gender}.obj`:'',bodyType==='body_type_1'?'Szkic':'Brak','Ty + AI','Wspólny pivot przy stopach.']);
 for(let variant=1;variant<=20;variant++)appearanceRows.push([race[0],'Twarz','all','all',variant,`${race[0]}_face_${String(variant).padStart(2,'0')}`,'','Brak','Ty + AI','']),appearanceRows.push([race[0],'Fryzura','all','all',variant,`${race[0]}_hair_${String(variant).padStart(2,'0')}`,'','Brak','Ty + AI','']);
}
addDataSheet('Wyglądy','Biblioteka wyglądu postaci','220 lekkich slotów: 20 twarzy i 20 fryzur na rasę oraz dwa typy ciała male/female.', ['Rasa','Element','Wariant płci','Typ ciała','Numer','ID slotu','Model / referencja','Status modelu','Właściciel','Notatki'],appearanceRows,[16,15,15,17,10,36,38,16,16,31],'CharacterLooksTable');

const matrix=wb.worksheets.add('Macierz postaci'); titleBlock(matrix,'Macierz ras i klas','Kontrola dostępności 35 kombinacji oraz dwóch wariantów wyglądu.','J');
matrix.getRange('A3:J3').values=[['Rasa','Male','Female',...classesCfg.map(c=>c[1])]];
matrix.getRange('A4:J8').values=racesCfg.map(r=>[r[1],'Model wymagany','Model wymagany',...classesCfg.map(()=> 'Dozwolona')]);
matrix.getRange('A3:J3').format={fill:C.green,font:{bold:true,color:C.dark},wrapText:true};matrix.getRange('A4:J8').format={borders:{preset:'all',style:'thin',color:C.line},horizontalAlignment:'center'};matrix.getRange('A:A').format.columnWidth=18;matrix.getRange('B:C').format.columnWidth=18;matrix.getRange('D:J').format.columnWidth=15;matrix.freezePanes.freezeRows(3);matrix.freezePanes.freezeColumns(1);
matrix.getRange('B4:C8').conditionalFormats.add('containsText',{text:'wymagany',format:{fill:'#F7E7C5',font:{color:'#8A5A00'}}});matrix.getRange('D4:J8').conditionalFormats.add('containsText',{text:'Dozwolona',format:{fill:'#DDF4D8',font:{color:'#256B28'}}});

const prog=wb.worksheets.add('Progresja'); titleBlock(prog,'Progresja poziomów','Edytowalne założenia i formula-driven krzywa XP.','H');
prog.getRange('A4:B8').values=[['Założenie','Wartość'],['Maks. poziom',50],['Bazowe XP',100],['Wzrost XP',1.16],['Specjalizacja od',10]];prog.getRange('A4:B4').format={fill:C.green,font:{bold:true,color:C.dark}};prog.getRange('A4:B8').format.borders={preset:'all',style:'thin',color:C.line};prog.getRange('B7').format.numberFormat='0.00';prog.getRange('A:A').format.columnWidth=24;prog.getRange('B:B').format.columnWidth=15;
prog.getRange('D4:H4').values=[['Poziom','XP do poziomu','XP na kolejny','Punkty talentów','Specjalizacja']];const levels=Array.from({length:50},(_,i)=>[i+1]);prog.getRange('D5:D54').values=levels;prog.getRange('E5').formulas=[["=ROUND($B$6*(POWER($B$7,D5-1)-1)/($B$7-1),0)"]];prog.getRange('E5:E54').fillDown();prog.getRange('F5').formulas=[["=IF(D5<$B$5,E6-E5,\"\")"]];prog.getRange('F5:F54').fillDown();prog.getRange('G5').formulas=[["=MAX(0,INT((D5-$B$8)/3))"]];prog.getRange('G5:G54').fillDown();prog.getRange('H5').formulas=[["=IF(D5>=$B$8,\"Odblokowana\",\"Zablokowana\")"]];prog.getRange('H5:H54').fillDown();prog.getRange('D4:H54').format.borders={insideHorizontal:{style:'thin',color:'#E3EBE7'}};prog.getRange('D4:H4').format={fill:C.green,font:{bold:true,color:C.dark}};prog.getRange('D:H').format.columnWidth=18;prog.getRange('E5:F54').format.numberFormat='#,##0';prog.getRange('H5:H54').conditionalFormats.add('containsText',{text:'Odblokowana',format:{fill:'#DDF4D8',font:{color:'#256B28'}}});

const roadmap=wb.worksheets.add('Roadmap'); titleBlock(roadmap,'Roadmap produkcji','Statusy są edytowalne; postęp i dashboard aktualizują się automatycznie.','J');
const tasks=[
 ['T-001','Narzędzia','Centrum danych CubeForge','Wysoka','Gotowe','AI',null,'','', 'Działa lokalnie'],['T-002','Narzędzia','Edytor voxelowy i malowanie','Wysoka','Gotowe','AI',null,'','T-001',''],['T-003','Dane','5 ras i warianty male/female','Wysoka','Gotowe','Ty + AI',null,'','T-001','Modele pozostają do wykonania'],['T-004','Dane','7 klas i 14 specjalizacji','Wysoka','Gotowe','Ty + AI',null,'','T-001',''],['T-005','Dane','Małe drzewka talentów','Średnia','Gotowe','Ty + AI',null,'','T-004',''],['T-006','Integracja','Runtime loader Godot','Krytyczna','Zablokowane','AI',null,'','T-001','Godot nie jest jeszcze zainstalowany'],['T-007','Modele','Modele 5 ras male','Wysoka','Planowane','Ty + AI',null,'','T-003',''],['T-008','Modele','Modele 5 ras female','Wysoka','Planowane','Ty + AI',null,'','T-003',''],['T-009','Animacja','Rig humanoida z części sztywnych','Wysoka','Planowane','Ty + AI',null,'','T-007',''],['T-010','Gameplay','Kontroler postaci TPP','Krytyczna','Planowane','Ty + AI',null,'','T-006',''],['T-011','Gameplay','Pierwsza klasa grywalna','Krytyczna','Planowane','Ty + AI',null,'','T-010','Warrior jako pionowy wycinek'],['T-012','Walka','Walka, obrażenia i trafienia','Krytyczna','Planowane','Ty + AI',null,'','T-011',''],['T-013','Świat','Chunki 16×16×16','Wysoka','Planowane','Ty + AI',null,'','T-010','Compatibility renderer'],['T-014','Świat','Pierwszy biom Zielone Łąki','Wysoka','Planowane','Ty + AI',null,'','T-013',''],['T-015','AI','Leśny slime i zachowanie','Wysoka','Planowane','Ty + AI',null,'','T-012',''],['T-016','Systemy','Loot i ekwipunek','Średnia','Planowane','Ty + AI',null,'','T-012',''],['T-017','Systemy','XP, poziomy i specjalizacja','Wysoka','Planowane','Ty + AI',null,'','T-011',''],['T-018','Systemy','Crafting i receptury','Niska','Planowane','Ty + AI',null,'','T-016',''],['T-019','Content','Pierwszy quest','Średnia','Planowane','Ty + AI',null,'','T-014',''],['T-020','QA','Test wydajności UHD 620','Krytyczna','Planowane','Ty + AI',null,'','T-013','Cel: stabilne 30–60 FPS']
];
tasks.push(['T-021','Dokumentacja','Pełna dokumentacja i instrukcje dla AI','Wysoka','Gotowe','AI',null,'','T-001','README, AGENTS, AI_CONTEXT i dokumenty tematyczne']);
tasks.push(['T-022','Narzędzia','Lekka aplikacja Windows EXE','Wysoka','Gotowe','AI',null,'','T-002','Neutralinojs + WebView2, pojedynczy plik']);
tasks.push(['T-023','Narzędzia','Biblioteka części i kreator wyglądu postaci','Wysoka','Gotowe','AI',null,'','T-002','220 slotów, publikowanie z Modelera i składanie zestawu']);
tasks.push(['T-024','Modele','20 twarzy na każdą z 5 ras','Średnia','Planowane','Ty + AI',null,'','T-023','100 modeli; zacząć od jednej rasy i 3 wariantów']);
tasks.push(['T-025','Modele','20 fryzur na każdą z 5 ras','Średnia','Planowane','Ty + AI',null,'','T-023','100 modeli; warianty mogą współdzielić palety']);
tasks.push(['T-026','Modele','Body type 1 i 2 dla male/female każdej rasy','Wysoka','Planowane','Ty + AI',null,'','T-023','20 modeli ciała; wspólny pivot i skala']);
roadmap.getRange('A3:J3').values=[['ID','Obszar','Zadanie','Priorytet','Status','Właściciel','Termin','Postęp','Zależność','Notatki']];roadmap.getRange(`A4:J${3+tasks.length}`).values=tasks;roadmap.getRange('H4').formulas=[["=IF(E4=\"Gotowe\",1,IF(E4=\"W toku\",0.5,IF(E4=\"Zablokowane\",0.25,0)))"]];roadmap.getRange(`H4:H${3+tasks.length}`).fillDown();roadmap.getRange('H4:H100').format.numberFormat='0%';roadmap.getRange('A3:J3').format={fill:C.green,font:{bold:true,color:C.dark},wrapText:true};roadmap.getRange(`A3:J${3+tasks.length}`).format.borders={insideHorizontal:{style:'thin',color:'#E3EBE7'}};roadmap.tables.add(`A3:J${3+tasks.length}`,true,'RoadmapTable').style='TableStyleMedium4';roadmap.freezePanes.freezeRows(3);['A','B','C','D','E','F','G','H','I','J'].forEach((c,i)=>roadmap.getRange(`${c}:${c}`).format.columnWidth=[12,17,38,15,17,16,14,12,14,34][i]);roadmap.getRange('D4:D100').dataValidation={rule:{type:'list',values:priorities}};roadmap.getRange('E4:E100').dataValidation={rule:{type:'list',values:taskStatuses}};roadmap.getRange('F4:F100').dataValidation={rule:{type:'list',formula1:"'Listy'!$D$2:$D$6"}};addStatusCF(roadmap.getRange('E4:E100'));roadmap.getRange('H4:H100').conditionalFormats.add('dataBar',{color:C.green,gradient:true});roadmap.getRange('J4:J100').format.wrapText=true;

const dash=wb.worksheets.add('Dashboard'); dash.showGridLines=false;dash.mergeCells('A1:L2');dash.getRange('A1').values=[['CUBEFORGE — TRACKER PRODUKCJI']];dash.getRange('A1:L2').format={fill:C.dark,font:{bold:true,color:C.white,size:20},horizontalAlignment:'left',verticalAlignment:'center'};dash.mergeCells('A3:L3');dash.getRange('A3').values=[['Rasy, klasy, modele, balans i roadmapa w jednym miejscu · pola statusów są edytowalne']];dash.getRange('A3:L3').format={fill:C.dark2,font:{color:C.pale,italic:true}};
const cards=[['A5:C5','A6:C7','Elementy danych',"=COUNTA('Rasy'!$A$4:$A$100)+COUNTA('Klasy'!$A$4:$A$100)+COUNTA('Specjalizacje'!$A$4:$A$100)+COUNTA('Drzewka'!$A$4:$A$100)+COUNTA('Traity'!$A$4:$A$100)+COUNTA('Umiejętności'!$A$4:$A$200)+COUNTA('Przedmioty'!$A$4:$A$100)+COUNTA('Stworzenia'!$A$4:$A$100)+COUNTA('Biomy'!$A$4:$A$100)+COUNTA('Loot'!$A$4:$A$100)+COUNTA('Receptury'!$A$4:$A$100)+COUNTA('Questy'!$A$4:$A$100)"],['D5:F5','D6:F7','Postęp roadmapy',"=IFERROR(AVERAGE('Roadmap'!$H$4:$H$100),0)"],['G5:I5','G6:I7','Gotowe zadania',"=COUNTIF('Roadmap'!$E$4:$E$100,\"Gotowe\")"],['J5:L5','J6:L7','Gotowe sloty wyglądu',"=COUNTIF('Wyglądy'!$H$4:$H$223,\"Gotowe\")"]];
for(const [labelR,valueR,label,formula] of cards){dash.mergeCells(labelR);dash.mergeCells(valueR);dash.getRange(labelR.split(':')[0]).values=[[label]];dash.getRange(valueR.split(':')[0]).formulas=[[formula]];dash.getRange(labelR).format={fill:C.dark2,font:{bold:true,color:C.pale},horizontalAlignment:'center',verticalAlignment:'center',borders:{preset:'outside',style:'thin',color:C.line}};dash.getRange(valueR).format={fill:C.white,font:{bold:true,color:C.dark,size:22},horizontalAlignment:'center',verticalAlignment:'center',borders:{preset:'outside',style:'thin',color:C.line}};}
dash.getRange('D6').format.numberFormat='0%';
dash.getRange('A10:B10').values=[['Status roadmapy','Liczba']];dash.getRange('A11:A14').values=taskStatuses.map(x=>[x]);dash.getRange('B11').formulas=[["=COUNTIF('Roadmap'!$E$4:$E$100,A11)"]];dash.getRange('B11:B14').fillDown();dash.getRange('A10:B14').format.borders={preset:'all',style:'thin',color:C.line};dash.getRange('A10:B10').format={fill:C.green,font:{bold:true,color:C.dark}};
const contentSheets=['Rasy','Klasy','Specjalizacje','Drzewka','Traity','Umiejętności','Przedmioty','Stworzenia','Biomy','Loot','Receptury','Questy','Modele','Wyglądy'];dash.getRange('A18:B18').values=[['Kategoria','Liczba']];dash.getRange('A19:A32').values=contentSheets.map(x=>[x]);contentSheets.forEach((s,i)=>dash.getRange(`B${19+i}`).formulas=[[`=COUNTA('${s}'!$A$4:$A$300)`]]);dash.getRange('A18:B32').format.borders={preset:'all',style:'thin',color:C.line};dash.getRange('A18:B18').format={fill:C.green,font:{bold:true,color:C.dark}};
const statusChart=dash.charts.add('doughnut',dash.getRange('A10:B14'));statusChart.title='Status roadmapy';statusChart.hasLegend=true;statusChart.setPosition('D10','H24');
const contentChart=dash.charts.add('bar',dash.getRange('A18:B32'));contentChart.title='Liczba elementów według kategorii';contentChart.hasLegend=false;contentChart.xAxis={axisType:'textAxis',textStyle:{fontSize:9}};contentChart.yAxis={numberFormatCode:'0'};contentChart.setPosition('D25','L47');
for(let i=0;i<12;i++)dash.getRange(`${colLetter(i)}:${colLetter(i)}`).format.columnWidth=12;dash.freezePanes.freezeRows(3);

// Reorder is not required for correctness; Dashboard remains easy to select by tab.
const inspect = await wb.inspect({kind:'table',range:'Dashboard!A1:L32',include:'values,formulas',tableMaxRows:35,tableMaxCols:12});
console.log(inspect.ndjson);
const errors = await wb.inspect({kind:'match',searchTerm:'#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A',options:{useRegex:true,maxResults:300},summary:'formula error scan'});
console.log(errors.ndjson);

const xlsx=await SpreadsheetFile.exportXlsx(wb);await xlsx.save(outputPath);console.log(`SAVED ${outputPath}`);
const drawingCheck=await wb.inspect({kind:'drawing',sheetId:'Dashboard',maxChars:3000});console.log(drawingCheck.ndjson);
console.log('Tracker generated.');
