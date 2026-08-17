const fs = require("node:fs");
const path = require("node:path");
const assimpFactory = require("assimpjs");

const GLB_JSON_CHUNK = 0x4e4f534a;
const ROOT_SCALE = 0.01;

function ensureFile(filePath) {
  if (!fs.existsSync(filePath) || !fs.statSync(filePath).isFile()) {
    throw new Error(`Missing M22 source asset: ${filePath}`);
  }
}

function copyFile(sourceRoot, projectRoot, relativePath, runtimePath) {
  const sourcePath = path.join(sourceRoot, relativePath);
  ensureFile(sourcePath);
  const preservedPath = path.join(projectRoot, "external", "TO-Assets", relativePath);
  fs.mkdirSync(path.dirname(preservedPath), { recursive: true });
  fs.copyFileSync(sourcePath, preservedPath);
  if (runtimePath) {
    const target = path.join(projectRoot, runtimePath);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.copyFileSync(sourcePath, target);
  }
  return sourcePath;
}

function convertModel(assimp, sourcePath) {
  const files = new assimp.FileList();
  files.AddFile(path.basename(sourcePath), fs.readFileSync(sourcePath));
  const result = assimp.ConvertFileList(files, "glb2");
  if (!result.IsSuccess() || result.FileCount() === 0) {
    throw new Error(`Assimp failed for ${sourcePath}: ${result.GetErrorCode()}`);
  }
  return Buffer.from(result.GetFile(0).GetContent());
}

function align4(buffer, fill = 0x20) {
  const padding = (4 - (buffer.length % 4)) % 4;
  return padding === 0 ? buffer : Buffer.concat([buffer, Buffer.alloc(padding, fill)]);
}

function normalizeGlb(glb) {
  if (glb.toString("ascii", 0, 4) !== "glTF") throw new Error("Invalid GLB");
  const chunks = [];
  let cursor = 12;
  while (cursor < glb.length) {
    const length = glb.readUInt32LE(cursor);
    const type = glb.readUInt32LE(cursor + 4);
    chunks.push({ type, data: glb.subarray(cursor + 8, cursor + 8 + length) });
    cursor += 8 + length;
  }
  const jsonChunk = chunks.find((chunk) => chunk.type === GLB_JSON_CHUNK);
  if (!jsonChunk) throw new Error("GLB JSON chunk missing");
  const document = JSON.parse(jsonChunk.data.toString("utf8").trim());
  const roots = new Set();
  for (const scene of document.scenes ?? []) {
    for (const nodeIndex of scene.nodes ?? []) roots.add(nodeIndex);
  }
  for (const nodeIndex of roots) {
    const node = document.nodes[nodeIndex];
    node.scale = [ROOT_SCALE, ROOT_SCALE, ROOT_SCALE];
    node.translation = [0, 0, 0];
    delete node.matrix;
  }
  for (const material of document.materials ?? []) {
    material.pbrMetallicRoughness = {
      baseColorFactor: [1, 1, 1, 1], metallicFactor: 0, roughnessFactor: 0.86,
    };
    delete material.normalTexture;
    delete material.occlusionTexture;
    delete material.emissiveTexture;
  }
  delete document.textures;
  delete document.images;
  delete document.samplers;
  jsonChunk.data = align4(Buffer.from(JSON.stringify(document), "utf8"));
  const encoded = chunks.map(({ type, data }) => {
    const header = Buffer.alloc(8);
    header.writeUInt32LE(data.length, 0);
    header.writeUInt32LE(type, 4);
    return Buffer.concat([header, data]);
  });
  const header = Buffer.alloc(12);
  header.write("glTF", 0, "ascii");
  header.writeUInt32LE(2, 4);
  header.writeUInt32LE(12 + encoded.reduce((sum, item) => sum + item.length, 0), 8);
  return Buffer.concat([header, ...encoded]);
}

async function main() {
  const sourceRoot = path.resolve(process.argv[2]);
  const projectRoot = path.resolve(process.argv[3] ?? path.join(__dirname, ".."));
  const assimp = await assimpFactory();
  const copies = [
    ["Battle/Modes/CTF/flag_blue.png", "assets/local_generated/modes/ctf/flag_blue.png"],
    ["Battle/Modes/CTF/flag_red.png", "assets/local_generated/modes/ctf/flag_red.png"],
    ["Battle/Modes/CTF/pedestal/blue_pedestal/fs_blue.jpg", "assets/local_generated/modes/ctf/fs_blue.jpg"],
    ["Battle/Modes/CTF/pedestal/red_pedestal/fs_red.jpg", "assets/local_generated/modes/ctf/fs_red.jpg"],
    ["Battle/Modes/CTF/Sounds/FlagTaken.mp3", "assets/local_generated/modes/ctf/flag_taken.mp3"],
    ["Battle/Modes/CTF/Sounds/FlagDropped.mp3", "assets/local_generated/modes/ctf/flag_dropped.mp3"],
    ["Battle/Modes/CTF/Sounds/FlagReturned.mp3", "assets/local_generated/modes/ctf/flag_returned.mp3"],
    ["Battle/Modes/CTF/Sounds/FlagCaptured.mp3", "assets/local_generated/modes/ctf/flag_captured.mp3"],
    ["Battle/Modes/CP/Circle_blue.png", "assets/local_generated/modes/cp/circle_blue.png"],
    ["Battle/Modes/CP/Circle_neutral.png", "assets/local_generated/modes/cp/circle_neutral.png"],
    ["Battle/Modes/CP/Circle_red.png", "assets/local_generated/modes/cp/circle_red.png"],
    ["Battle/Modes/CP/Ped_blue.jpg", "assets/local_generated/modes/cp/ped_blue.jpg"],
    ["Battle/Modes/CP/Ped_neutral.jpg", "assets/local_generated/modes/cp/ped_neutral.jpg"],
    ["Battle/Modes/CP/Ped_red.jpg", "assets/local_generated/modes/cp/ped_red.jpg"],
    ["Battle/Modes/CP/Sounds/ControlPointAllyConnectionInitiated.mp3", "assets/local_generated/modes/cp/ally_connection.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointEnemyConnectionInitiated.mp3", "assets/local_generated/modes/cp/enemy_connection.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointAllyConnectionDisrupted.mp3", "assets/local_generated/modes/cp/ally_disrupted.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointEnemyConnectionDisrupted.mp3", "assets/local_generated/modes/cp/enemy_disrupted.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointAllyNeutralization.mp3", "assets/local_generated/modes/cp/ally_neutralized.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointEnemyNeutralization.mp3", "assets/local_generated/modes/cp/enemy_neutralized.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointAllyCapture.mp3", "assets/local_generated/modes/cp/ally_captured.mp3"],
    ["Battle/Modes/CP/Sounds/ControlPointEnemyCapture.mp3", "assets/local_generated/modes/cp/enemy_captured.mp3"],
    ["Battle/Boxes/Sirens/NY__Siren.mp3", "assets/local_generated/powerups/gold/gold_alarm.mp3"],
    ["Battle/Boxes/Drop zones/gold.webp", "assets/local_generated/powerups/drop_zones/gold_box.webp"],
    ["Battle/Boxes/Special boxes/Gold_box.jpg", "assets/local_generated/powerups/gold/gold_box.jpg"],
    ["Battle/Boxes/Supply/Supply icons/Gold.webp", "assets/local_generated/powerups/gold/gold_icon.webp"],
    ["Battle/Maps/terrain/big_rock.3ds", null],
    ["Battle/Maps/terrain/bg_rock.jpg", "assets/local_generated/maps/m22/bg_rock.jpg"],
    ["Battle/Maps/exterior/ant1.3ds", null],
    ["Battle/Maps/exterior/ant1.png", "assets/local_generated/maps/m22/antenna.png"],
    ["Battle/Maps/defense/point.3ds", null],
    ["Battle/Maps/defense/elmvv512.jpg", "assets/local_generated/maps/m22/defense.jpg"],
    ["Battle/Maps/passage/brid_1.3ds", null],
    ["Battle/Maps/passage/brid_1.jpg", "assets/local_generated/maps/m22/bridge.jpg"],
  ];
  for (const [source, target] of copies) copyFile(sourceRoot, projectRoot, source, target);
  const models = [
    ["Battle/Modes/CTF/pedestal/blue_pedestal/flag_stand_blue.3ds", "assets/local_generated/modes/ctf/flag_stand_blue.glb"],
    ["Battle/Modes/CTF/pedestal/red_pedestal/flag_stand_red.3ds", "assets/local_generated/modes/ctf/flag_stand_red.glb"],
    ["Battle/Maps/terrain/big_rock.3ds", "assets/local_generated/maps/m22/big_rock.glb"],
    ["Battle/Maps/exterior/ant1.3ds", "assets/local_generated/maps/m22/antenna.glb"],
    ["Battle/Maps/defense/point.3ds", "assets/local_generated/maps/m22/defense_point.glb"],
    ["Battle/Maps/passage/brid_1.3ds", "assets/local_generated/maps/m22/bridge.glb"],
  ];
  for (const [source, target] of models) {
    const sourcePath = copyFile(sourceRoot, projectRoot, source, null);
    const outputPath = path.join(projectRoot, target);
    fs.mkdirSync(path.dirname(outputPath), { recursive: true });
    fs.writeFileSync(outputPath, normalizeGlb(convertModel(assimp, sourcePath)));
  }
  console.log(`Imported ${copies.length} source assets and ${models.length} converted models.`);
}

main().catch((error) => {
  console.error(error.stack ?? error);
  process.exitCode = 1;
});
