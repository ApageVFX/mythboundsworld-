const fs = require('fs');
const path = require('path');
const assert = require('assert');

const root = path.resolve(__dirname, '..');
const generator = require(path.join(root, 'tools', 'item-generator', 'item-generator.js'));

const project = {
  format: 'kostka-forge-project',
  assets: {models: [{
    id: 'rekawice_testowe', ref: 'cubeforge://models/rekawice_testowe', format: 'cubeforge-model',
    voxels: [
      {position: [0, 0, 0], color: '#181818'},
      {position: [1, 0, 0], color: '#555555'},
      {position: [0, 1, 0], color: '#aaaaaa'},
      {position: [1, 1, 0], color: '#eeeeee'}
    ]
  }]},
  data: {items: [{id: 'rekawice_testowe', name: 'Rękawice testowe', kind: 'armor', slot: 'hands', rarity: 'common', item_level: 2, model: 'cubeforge://models/rekawice_testowe', tags: 'armor, hands'}]}
};

assert.equal(generator.ensureProject(project), true, 'seed palettes should be added once');
assert.equal(generator.ensureProject(project), false, 'palette migration must be idempotent');
assert.equal(project.data.item_palettes.length, 9, 'expected curated starter palette count');

for (const palette of project.data.item_palettes) {
  const colors = generator.parseColors(palette.colors);
  assert(colors.length >= 5, `${palette.id} needs a complete shade ramp`);
  for (const color of colors) assert(/^#[0-9a-f]{6}$/.test(color), `${palette.id} contains invalid HEX`);
}

const assetBefore = JSON.stringify(project.assets.models[0]);
const variant = generator.createVariant(project, {baseId:'rekawice_testowe', paletteId:'glebinowa_stal', rarity:'rare', itemLevel:7, seed:991});
const colorMap = generator.colorMapFromItem(variant);
assert.equal(variant.model, 'cubeforge://models/rekawice_testowe', 'variant must reuse base geometry');
assert.equal(variant.base_item, 'rekawice_testowe');
assert.equal(variant.palette, 'glebinowa_stal');
assert.equal(variant.rarity, 'rare');
assert.equal(variant.item_level, 7);
assert.equal(Object.keys(colorMap).length, 4, 'every source color must receive a controlled replacement');
assert.equal(JSON.stringify(project.assets.models[0]), assetBefore, 'generator must never edit the source model');

const firstMap = generator.buildColorMap(['#eeeeee','#181818','#555555'], ['#91bac0','#111b22','#31536b']);
const secondMap = generator.buildColorMap(['#555555','#181818','#eeeeee'], ['#31536b','#91bac0','#111b22']);
assert.deepEqual(firstMap, secondMap, 'mapping must be deterministic regardless of input order');

const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
for (const token of ['tools/item-generator/item-generator.js', "activeType==='item_generator'", "CubeForgeItemGenerator.ensureProject(project)", "ref:item_palettes"]) {
  assert(html.includes(token), `CubeForge integration is missing: ${token}`);
}

const addonA = fs.readFileSync(path.join(root, 'godot', 'addons', 'kostka_forge', 'kostka_database.gd'), 'utf8');
const addonB = fs.readFileSync(path.join(root, 'godot', 'game', 'addons', 'kostka_forge', 'kostka_database.gd'), 'utf8');
assert.equal(addonA, addonB, 'both KostkaDatabase copies must stay byte-identical');
assert(addonA.includes('parse_item_color_map') && addonA.includes('_color_map_cache_key'), 'runtime palette mapping is missing');

console.log('ITEM_GENERATOR_CHECK_OK palettes=9 mapped_colors=4 runtime_parity=ok');
