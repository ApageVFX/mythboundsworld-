import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const indexSource = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const match = indexSource.match(/ const A=([\s\S]*?)\n const statProfiles=/);
if (!match) throw new Error('Could not find canonical class roster in index.html');
const classes = Function(`${match[0].replace(/\n const statProfiles=$/, '')}; return classes;`)();
const targets = [
  path.join(root, 'godot', 'game', 'data', 'cubeforge_game_data.json'),
  path.join(root, 'godot', 'data', 'cubeforge_game_data.json'),
].filter(fs.existsSync);

const profileByClass = {
  warrior: ['strength', 1, .35, .05, 'plate', 'cloth, leather, mail, plate'],
  shaman: ['intellect', .2, .25, .8, 'mail', 'cloth, leather, mail'],
  priest: ['intellect', .1, .15, 1, 'cloth', 'cloth'],
  mage: ['intellect', .05, .15, 1.05, 'cloth', 'cloth'],
  ninja: ['agility', .25, 1.05, .15, 'leather', 'cloth, leather'],
  hunter: ['agility', .2, 1, .2, 'mail', 'cloth, leather, mail'],
};
const keepAbilityIds = new Set(['ciecie', 'pocisk_ducha', 'totem_odnowy', 'echo_przodkow', 'lancuch_blyskawic', 'warrior_power_strike', 'warrior_battle_cry']);

for (const target of targets) {
  const project = JSON.parse(fs.readFileSync(target, 'utf8'));
  const data = project.data;
  const raceIds = (data.races ?? []).map(entry => entry.id).join(', ');
  data.abilities = (data.abilities ?? []).filter(entry => {
    const tags = String(entry.effect_tags ?? '');
    return keepAbilityIds.has(entry.id) || (!tags.includes('class:') && !tags.includes('specialization:') && !entry.id.startsWith('klasa_'));
  });
  data.traits = (data.traits ?? []).filter(entry => !String(entry.tags ?? '').includes('specialization') && !String(entry.tags ?? '').includes('class'));
  data.classes = [];
  data.specializations = [];
  data.talent_trees = (data.talent_trees ?? []).filter(entry => !entry.id.startsWith('drzewko_'));
  data.stat_profiles = [];
  const upsertAbility = entry => {
    const existing = data.abilities.findIndex(item => item.id === entry.id);
    if (existing >= 0) data.abilities[existing] = entry;
    else data.abilities.push(entry);
  };
  for (const cls of classes) {
    const traitId = `klasa_${cls.id}`;
    const passiveId = `${cls.id}_pasywka`;
    data.traits.push({id: traitId, name: `Instinct: ${cls.name}`, description: `Permanent passive of ${cls.name}.`, rarity: 'rare', stat: cls.stat, operation: cls.op, value: cls.value, tags: 'class, passive', incompatible_traits: ''});
    upsertAbility({id: passiveId, name: `Instinct: ${cls.name}`, description: `Class passive for ${cls.name}.`, kind: 'passive', input_role: 'passive', damage: 0, cooldown: 0, resource_cost: 0, resource_gain: 0, stamina_cost: 0, range: 0, unlock_tier: 0, max_charges: 1, charge_recovery: 0, granted_trait: traitId, effect_tags: 'class, passive'});
    upsertAbility({...cls.basic, input_role: 'lmb', resource_gain: 10, description: 'LMB basic attack. Resource is granted only after a host-confirmed hit.', granted_trait: ''});
    upsertAbility({...cls.spender, input_role: 'rmb', description: 'Charged RMB action. Resource cost scales from 25 to 100.', granted_trait: ''});
    const specIds = [];
    const pool = [];
    for (const spec of cls.specs) {
      specIds.push(spec.id);
      const passiveAbilityId = `${spec.id}_pasywka`;
      const trait = `talent_${spec.id}`;
      data.traits.push({id: trait, name: spec.passive, description: `Core passive of ${spec.name}.`, rarity: 'epic', stat: cls.stat, operation: cls.op, value: cls.op === 'multiply' ? Math.max(cls.value, 1.08) : cls.value, tags: 'specialization', incompatible_traits: ''});
      upsertAbility({id: passiveAbilityId, name: spec.passive, description: `Specialization passive for ${spec.name}.`, kind: 'passive', input_role: 'passive', damage: 0, cooldown: 0, resource_cost: 0, resource_gain: 0, stamina_cost: 0, range: 0, unlock_tier: 0, max_charges: 1, charge_recovery: 0, granted_trait: trait, effect_tags: `specialization:${spec.id}, passive`});
      for (const ability of spec.abilities) {
        upsertAbility({...ability, input_role: ability.unlock_tier === 4 ? 'ultimate' : 'active', description: `Ability of ${spec.name}. Canonical behavior: docs/CLASS_COMBAT_DESIGN.md.`, granted_trait: ''});
        pool.push(ability.id);
      }
      const treeId = `drzewko_${spec.id}`;
      data.talent_trees.push({id: treeId, name: `Talents — ${spec.name}`, description: 'Small tree with meaningful unlocks and variants.', max_points: 8, nodes: 'foundation | 1 | 1 | Unlocks the first ability pair\nchoice_a | 2 | 2 | Safer mechanic variant\nchoice_b | 2 | 2 | Riskier offensive variant\nmastery | 4 | 3 | Unlocks and improves the ultimate'});
      data.specializations.push({id: spec.id, name: spec.name, description: `${cls.name} specialization.`, class_id: cls.id, unlock_level: 1, passive_ability: passiveAbilityId, signature_ability: spec.abilities[5].id, abilities: spec.abilities.map(item => item.id).join(', '), talent_tree: treeId, tags: `class:${cls.id}`});
    }
    const [primary, strength, agility, intellect, preferred, allowed] = profileByClass[cls.id];
    const profileId = `profil_${cls.id}`;
    data.stat_profiles.push({id: profileId, name: `Stat profile — ${cls.name}`, class_id: cls.id, primary_stat: primary, strength_weight: strength, agility_weight: agility, intellect_weight: intellect, stamina_health: 5, spirit_regen: .08, notes: `${primary} is primary; every stat keeps its universal effect.`});
    data.classes.push({id: cls.id, name: cls.name, description: `${cls.name}: LMB builds ${cls.resource}; RMB spends 25–100.`, resource: cls.resource, basic_attack: cls.basic.id, right_mouse_ability: cls.spender.id, active_slot_count: 4, ability_pool: pool.join(', '), stat_profile: profileId, preferred_armor: preferred, allowed_armor: allowed, passive_ability: passiveId, starting_abilities: `${cls.basic.id}, ${cls.spender.id}`, allowed_races: raceIds, base_health_bonus: cls.id === 'warrior' ? 20 : 0, base_damage_bonus: cls.id === 'mage' ? 3 : 1, base_armor_bonus: cls.id === 'warrior' ? 5 : 0, specializations: specIds.join(', '), tags: 'playable, six_families'});
  }
  const sword = (data.items ?? []).find(entry => entry.id === 'drewniany_miecz');
  if (sword) sword.allowed_classes = 'warrior, ninja, hunter';
  const weaponSkills = [['sztylety','Daggers','dagger'],['pazury','Claws','claw'],['katany','Katanas','katana'],['kusze','Crossbows','crossbow'],['rozdzki','Wands','wand'],['instrumenty','Instruments','instrument']];
  for (const [id, name, tag] of weaponSkills) if (!(data.weapon_skills ?? []).some(entry => entry.id === id)) data.weapon_skills.push({id, name, description: `Proficiency gained by successful use of ${name.toLowerCase()}.`, weapon_tags: tag, max_skill: 300, xp_per_use: 1, xp_per_level: 10, damage_per_point: .04, accuracy_per_point: .04});
  project.meta.updated = new Date().toISOString();
  fs.writeFileSync(target, `${JSON.stringify(project, null, 2)}\n`, 'utf8');
  console.log(`Synced ${path.relative(root, target)}: ${data.classes.length} classes, ${data.specializations.length} specializations, ${data.abilities.length} abilities`);
}
