#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

function readArgs(argv) {
  const result = {};
  for (let index = 2; index < argv.length; index += 2) {
    const key = argv[index];
    const value = argv[index + 1];
    if (!key?.startsWith("--") || value === undefined) {
      throw new Error(`Nieprawidłowy argument: ${key ?? ""}`);
    }
    result[key.slice(2)] = value;
  }
  return result;
}

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function toModel(source) {
  if (source.format === "cubeforge-model" && Array.isArray(source.voxels)) {
    const model = structuredClone(source);
    const runtimeMesh = buildGreedyRuntimeMesh(model.voxels);
    model.voxel_count = model.voxels.length;
    model.bounds = runtimeMesh.bounds;
    model.greedy_quads = runtimeMesh.quads;
    model.ref ||= `cubeforge://models/${model.id}`;
    return model;
  }
  if (!source.modelMeta || !Array.isArray(source.voxels)) {
    throw new Error("Źródło nie jest modelem CubeForge ani autosave Modelera.");
  }
  const voxels = source.voxels.map((entry) => {
    const [key, color] = entry;
    const position = String(key).split(",").map(Number);
    if (position.length !== 3 || position.some((value) => !Number.isFinite(value))) {
      throw new Error(`Nieprawidłowa pozycja voxela: ${key}`);
    }
    return { position, color };
  });
  const layers = (source.layers ?? []).map(([y, definition]) => ({ y: Number(y), ...definition }));
  const meta = source.modelMeta;
  const id = String(meta.id ?? "").trim();
  if (!id) throw new Error("Model nie ma ID.");
  const runtimeMesh = buildGreedyRuntimeMesh(voxels);
  return {
    format: "cubeforge-model",
    version: 5,
    id,
    name: String(meta.name || id),
    category: String(meta.category || "other"),
    race_id: String(meta.race_id || ""),
    part_type: String(meta.part_type || "complete"),
    gender: String(meta.gender || "all"),
    body_type: String(meta.body_type || "all"),
    variant: Number(meta.variant || 1),
    grid_size: Number(source.gridSize || 32),
    max_y: Number(source.maxY || 64),
    voxel_scale: Number(source.voxelScale || 0.1),
    layers,
    voxels,
    voxel_count: voxels.length,
    bounds: runtimeMesh.bounds,
    greedy_quads: runtimeMesh.quads,
    ref: `cubeforge://models/${id}`,
    updated_at: new Date().toISOString(),
  };
}

function buildGreedyRuntimeMesh(voxels) {
  const occupied = new Map();
  const minimum = [Infinity, Infinity, Infinity];
  const maximum = [-Infinity, -Infinity, -Infinity];
  for (const voxel of voxels) {
    const [x, y, z] = voxel.position;
    occupied.set(`${x},${y},${z}`, voxel.color);
    for (let axis = 0; axis < 3; axis += 1) {
      minimum[axis] = Math.min(minimum[axis], voxel.position[axis]);
      maximum[axis] = Math.max(maximum[axis], voxel.position[axis]);
    }
  }
  const directions = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
  const groups = new Map();
  for (const voxel of voxels) {
    const [x, y, z] = voxel.position;
    for (let face = 0; face < 6; face += 1) {
      const direction = directions[face];
      if (occupied.has(`${x + direction[0]},${y + direction[1]},${z + direction[2]}`)) continue;
      let plane; let u; let v;
      if (face < 2) { plane = x + (face === 0 ? 1 : 0); u = z; v = y; }
      else if (face < 4) { plane = y + (face === 2 ? 1 : 0); u = x; v = z; }
      else { plane = z + (face === 4 ? 1 : 0); u = x; v = y; }
      const groupKey = `${face}|${plane}|${voxel.color}`;
      if (!groups.has(groupKey)) groups.set(groupKey, { face, plane, color: voxel.color, cells: new Set() });
      groups.get(groupKey).cells.add(`${u},${v}`);
    }
  }
  const quads = [];
  const orderedGroups = [...groups.values()].sort((a, b) => a.face - b.face || a.plane - b.plane || a.color.localeCompare(b.color));
  for (const group of orderedGroups) {
    const orderedCells = [...group.cells].map((key) => key.split(",").map(Number)).sort((a, b) => a[1] - b[1] || a[0] - b[0]);
    for (const [u, v] of orderedCells) {
      if (!group.cells.has(`${u},${v}`)) continue;
      let width = 1;
      while (group.cells.has(`${u + width},${v}`)) width += 1;
      let height = 1;
      while (true) {
        let complete = true;
        for (let offset = 0; offset < width; offset += 1) {
          if (!group.cells.has(`${u + offset},${v + height}`)) { complete = false; break; }
        }
        if (!complete) break;
        height += 1;
      }
      for (let du = 0; du < width; du += 1) {
        for (let dv = 0; dv < height; dv += 1) group.cells.delete(`${u + du},${v + dv}`);
      }
      quads.push([group.face, group.plane, u, v, width, height, group.color]);
    }
  }
  return { bounds: { min: minimum, max: maximum }, quads };
}

function writeJson(filePath, value) {
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  fs.writeFileSync(filePath, `${JSON.stringify(value, null, 2)}\n`, "utf8");
}

const args = readArgs(process.argv);
if (!args.source || !args.target) {
  throw new Error("Użycie: --source <model/autosave.json> --target <cubeforge_game_data.json> [--asset-output <model.json>] [--biome <id>]");
}

const model = toModel(readJson(args.source));
const project = readJson(args.target);
if (project.format !== "kostka-forge-project") {
  throw new Error("Plik docelowy nie jest projektem CubeForge.");
}
project.assets ??= {};
project.assets.models ??= [];
const existingIndex = project.assets.models.findIndex((entry) => entry?.id === model.id);
if (existingIndex >= 0) project.assets.models[existingIndex] = model;
else project.assets.models.push(model);

if (args.biome) {
  const biome = (project.data?.biomes ?? []).find((entry) => entry?.id === args.biome);
  if (!biome) throw new Error(`Nie znaleziono biomu: ${args.biome}`);
  biome.tree_models = model.ref;
}
project.meta ??= {};
project.meta.updated = new Date().toISOString();
writeJson(args.target, project);
if (args["asset-output"]) writeJson(args["asset-output"], model);

console.log(`Zaimportowano ${model.name} (${model.id}): ${model.voxel_count} voxeli, skala ${model.voxel_scale}.`);
console.log(`Referencja runtime: ${model.ref}`);
