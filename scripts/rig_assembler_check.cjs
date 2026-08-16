const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const root = path.resolve(__dirname, '..');
const source = fs.readFileSync(path.join(root, 'tools', 'model-editor', 'rig-assembler.js'), 'utf8');
const sandbox = { window: {}, console, JSON, Math, Number, Array, Object, String };
vm.createContext(sandbox);
vm.runInContext(source, sandbox, { filename: 'rig-assembler.js' });

const rig = sandbox.window.CubeForgeRigAssembler;
assert.ok(rig, 'Rig assembler API was not exported.');
assert.deepEqual(Array.from(rig.ATTACHMENTS), ['weapon', 'shield', 'sheath_back', 'sheath_hip']);

rig.setModels([
  { id: 'body_even', name: 'Body', voxels: [
    { position: [0, 0, 0] }, { position: [1, 0, 0] }, { position: [2, 0, 0] }, { position: [3, 0, 0] },
  ] },
  { id: 'head_odd', name: 'Head', voxels: [
    { position: [0, 0, 0] }, { position: [1, 0, 0] }, { position: [2, 0, 0] },
  ] },
]);
rig.setRigs([{ id: 'purrianie_male_body_type_1', race_id: 'purrianie' }]);
rig.load({
  id: 'purrianie_male_body_type_1',
  rig_profile: 'humanoid',
  race_id: 'purrianie',
  gender: 'male',
  body_type: 'body_type_1',
  scale: 1.1,
  parts: {
    body: { model: 'body_even', offset: [0, 0, 0] },
    head: { model: 'head_odd', offset: [0.5, 6, 0] },
  },
});

assert.equal(rig.bbox(rig.state.models[0]).size[0], 4, 'Bounding box should preserve even width.');
assert.match(rig.parityNote('head'), /0,5/, 'Parity warning should expose the half-voxel mismatch.');
const record = rig.toRecord();
assert.equal(record.id, 'purrianie_male_body_type_1');
assert.equal(record.scale, 1.1);
assert.deepEqual(Array.from(record.parts.head.offset), [0.5, 6, 0]);
for (const attachment of rig.ATTACHMENTS) {
  assert.ok(record.parts[attachment], `Missing stable attachment anchor: ${attachment}`);
  assert.equal(record.parts[attachment].model, '');
}

const schema = JSON.parse(fs.readFileSync(path.join(root, 'schemas', 'project.schema.json'), 'utf8'));
assert.ok(schema.properties.data.properties.character_rigs, 'Project schema does not expose character_rigs.');
assert.ok(schema.$defs.character_rig && schema.$defs.rig_part, 'Rig schema definitions are missing.');

console.log(`RIG_ASSEMBLER_CHECK_OK parts=${Object.keys(record.parts).length} attachments=${rig.ATTACHMENTS.length}`);
