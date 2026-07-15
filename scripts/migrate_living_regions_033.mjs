import fs from 'node:fs';

const path = new URL('../godot/game/data/cubeforge_game_data.json', import.meta.url);
const project = JSON.parse(fs.readFileSync(path, 'utf8'));
const data = project.data;

data.danger_regions = [
  {id:'trailhead_green',display_name:'Trailhead Green',description:'Safe paths near the first camp.',distance_min:0,distance_max:31.99,level_min:1,level_max:2,player_correction:1,enabled:'yes',tags:'starter, meadow'},
  {id:'amber_wilds',display_name:'Amber Wilds',description:'The roaming grounds around First Hearth.',distance_min:32,distance_max:63.99,level_min:2,level_max:4,player_correction:1,enabled:'yes',tags:'village, meadow'},
  {id:'whispering_verge',display_name:'Whispering Verge',description:'A dangerous border where rare moonleaf grows.',distance_min:64,distance_max:95.99,level_min:4,level_max:6,player_correction:1,enabled:'yes',tags:'frontier'},
  {id:'deepwild',display_name:'Deepwild',description:'Remote wilderness for veteran gatherers.',distance_min:96,distance_max:100000,level_min:6,level_max:8,player_correction:1,enabled:'yes',tags:'endless, dangerous'}
];

data.world_resources = [
  {id:'meadow_silverleaf',display_name:'Meadow Silverleaf',placement:'chunk',visual_kind:'meadow_herb',danger_regions:'trailhead_green',biomes:'zielone_laki',required_profession:'herbalism',required_skill:1,required_items:'',consume_required_items:false,yields:'srebrnik_lakowy, 1, 3, 1',spawn_chance:.7,interaction_radius:2.2,harvest_time:1.35,respawn_seconds:55,enabled:'yes',tags:'herb, tier_1'},
  {id:'ember_bloom',display_name:'Ember Bloom',placement:'chunk',visual_kind:'ember_bloom',danger_regions:'amber_wilds',biomes:'zielone_laki',required_profession:'herbalism',required_skill:15,required_items:'',consume_required_items:false,yields:'ognisty_kwiat, 1, 2, 1',spawn_chance:.62,interaction_radius:2.2,harvest_time:1.6,respawn_seconds:75,enabled:'yes',tags:'herb, tier_2'},
  {id:'moonleaf',display_name:'Moonleaf',placement:'chunk',visual_kind:'moonleaf',danger_regions:'whispering_verge',biomes:'zielone_laki',required_profession:'herbalism',required_skill:30,required_items:'',consume_required_items:false,yields:'nocny_lisc, 1, 2, 1',spawn_chance:.52,interaction_radius:2.2,harvest_time:1.9,respawn_seconds:105,enabled:'yes',tags:'herb, tier_3'},
  {id:'heartwood_bloom',display_name:'Heartwood Bloom',placement:'chunk',visual_kind:'heartwood_bloom',danger_regions:'deepwild',biomes:'zielone_laki',required_profession:'herbalism',required_skill:50,required_items:'',consume_required_items:false,yields:'serce_puszczy, 1, 1, 1',spawn_chance:.42,interaction_radius:2.3,harvest_time:2.2,respawn_seconds:150,enabled:'yes',tags:'herb, tier_4'},
  {id:'natural_spring',display_name:'Clear Spring',placement:'chunk',visual_kind:'natural_spring',danger_regions:'trailhead_green, amber_wilds, whispering_verge, deepwild',biomes:'zielone_laki',required_profession:'',required_skill:0,required_items:'pusta_fiolka, 1',consume_required_items:true,yields:'fiolka_wody, 1, 1, 1',spawn_chance:.18,interaction_radius:2.8,harvest_time:1.4,respawn_seconds:45,enabled:'yes',tags:'water, source'},
  {id:'first_hearth_well',display_name:'First Hearth Well',placement:'settlement_well',visual_kind:'village_well',danger_regions:'',biomes:'zielone_laki',fixed_chunk_x:-3,fixed_chunk_z:2,required_profession:'',required_skill:0,required_items:'pusta_fiolka, 1',consume_required_items:true,yields:'fiolka_wody, 1, 1, 1',spawn_chance:1,interaction_radius:3.4,harvest_time:1.1,respawn_seconds:8,enabled:'yes',tags:'water, settlement, well'}
];

const items = [
  {id:'pusta_fiolka',name:'Empty Flask',description:'A reusable container for water from wells and springs.',kind:'material',slot:'none',armor_type:'none',rarity:'common',item_level:1,stack_size:20,random_mode:'fixed',value:1,tags:'material, alchemy, container'},
  {id:'ognisty_kwiat',name:'Ember Bloom',kind:'material',slot:'none',armor_type:'none',rarity:'uncommon',item_level:3,stack_size:99,random_mode:'fixed',value:8,tags:'material, herb, tier_2'},
  {id:'nocny_lisc',name:'Moonleaf',kind:'material',slot:'none',armor_type:'none',rarity:'rare',item_level:5,stack_size:99,random_mode:'fixed',value:18,tags:'material, herb, tier_3'},
  {id:'serce_puszczy',name:'Heartwood Bloom',kind:'material',slot:'none',armor_type:'none',rarity:'epic',item_level:8,stack_size:99,random_mode:'fixed',value:40,tags:'material, herb, tier_4'}
];
for (const item of items) {
  const index = data.items.findIndex(row => row.id === item.id);
  if (index >= 0) data.items[index] = {...data.items[index], ...item}; else data.items.push(item);
}
const merchant = data.settlement_npcs?.find(row => row.id === 'first_hearth_general_merchant');
if (merchant) {
  const offers = new Set(String(merchant.offer_items || '').split(',').map(value => value.trim()).filter(Boolean));
  offers.add('pusta_fiolka');
  merchant.offer_items = [...offers].join(', ');
}
project.meta.updated = new Date().toISOString();
fs.writeFileSync(path, JSON.stringify(project, null, 2) + '\n');
