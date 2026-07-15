import fs from 'node:fs';

const path = new URL('../godot/game/data/cubeforge_game_data.json', import.meta.url);
const project = JSON.parse(fs.readFileSync(path, 'utf8'));
const encounters = project.data?.rest_encounters ?? [];

const defaults = {
  tactic_profile: 'none',
  patrol_loadouts: '',
  focus_range: 18,
  retreat_health_ratio: 0.28,
  retreat_member_count: 1,
  retreat_timeout_seconds: 8
};

for (const encounter of encounters) {
  for (const [key, value] of Object.entries(defaults)) {
    if (encounter[key] === undefined || encounter[key] === null) encounter[key] = value;
  }
}

const patrol = encounters.find(row => row.id === 'wandering_class_patrol');
if (!patrol) throw new Error('Missing wandering_class_patrol definition');
Object.assign(patrol, {
  tactic_profile: 'coordinated_patrol',
  patrol_loadouts: [
    'warrior, vanguard, shield_wall|power_strike',
    'hunter, skirmisher, pinning_shot|quick_volley',
    'mage, artillery, arc_burst|frost_nova'
  ].join('\n'),
  focus_range: 18,
  retreat_health_ratio: 0.28,
  retreat_member_count: 1,
  retreat_timeout_seconds: 8,
  tags: 'rest, patrol, classed_ai, coordinated'
});

project.meta.updated = new Date().toISOString();
fs.writeFileSync(path, JSON.stringify(project, null, 2) + '\n');
console.log('Updated patrol tactics for Mythbounds 0.34');
