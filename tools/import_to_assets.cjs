const fs = require("node:fs");
const path = require("node:path");
const assimpFactory = require("assimpjs");

const GLB_JSON_CHUNK = 0x4e4f534a;
const ROOT_SCALE = 0.01;


function parseArguments(argv) {
  const result = {};
  for (let index = 0; index < argv.length; index += 1) {
    const argument = argv[index];
    if (!argument.startsWith("--")) continue;
    result[argument.slice(2)] = argv[index + 1];
    index += 1;
  }
  return result;
}


function ensureFile(filePath) {
  if (!fs.existsSync(filePath) || !fs.statSync(filePath).isFile()) {
    throw new Error(`Required source file is missing: ${filePath}`);
  }
}


function copyPreservingSource(sourceRoot, projectRoot, relativePath, runtimeTargets = []) {
  const sourcePath = path.join(sourceRoot, relativePath);
  ensureFile(sourcePath);

  const preservedPath = path.join(projectRoot, "external", "TO-Assets", relativePath);
  fs.mkdirSync(path.dirname(preservedPath), { recursive: true });
  fs.copyFileSync(sourcePath, preservedPath);

  for (const runtimeTarget of runtimeTargets) {
    const targetPath = path.join(projectRoot, runtimeTarget);
    fs.mkdirSync(path.dirname(targetPath), { recursive: true });
    fs.copyFileSync(sourcePath, targetPath);
  }

  return sourcePath;
}


function convertModel(assimp, sourcePath) {
  const fileList = new assimp.FileList();
  fileList.AddFile(path.basename(sourcePath), fs.readFileSync(sourcePath));
  const result = assimp.ConvertFileList(fileList, "glb2");
  if (!result.IsSuccess() || result.FileCount() === 0) {
    throw new Error(
      `Assimp could not convert ${sourcePath}. Error code: ${result.GetErrorCode()}`
    );
  }
  return Buffer.from(result.GetFile(0).GetContent());
}


function readGlbChunks(glb) {
  if (glb.toString("ascii", 0, 4) !== "glTF") {
    throw new Error("Assimp output is not a GLB file.");
  }

  const chunks = [];
  let offset = 12;
  while (offset < glb.length) {
    const length = glb.readUInt32LE(offset);
    const type = glb.readUInt32LE(offset + 4);
    const dataStart = offset + 8;
    chunks.push({ type, data: glb.subarray(dataStart, dataStart + length) });
    offset = dataStart + length;
  }
  return chunks;
}


function writeGlbChunks(chunks) {
  const encodedChunks = chunks.map(({ type, data }) => {
    const header = Buffer.alloc(8);
    header.writeUInt32LE(data.length, 0);
    header.writeUInt32LE(type, 4);
    return Buffer.concat([header, data]);
  });
  const totalLength = 12 + encodedChunks.reduce((sum, chunk) => sum + chunk.length, 0);
  const header = Buffer.alloc(12);
  header.write("glTF", 0, "ascii");
  header.writeUInt32LE(2, 4);
  header.writeUInt32LE(totalLength, 8);
  return Buffer.concat([header, ...encodedChunks]);
}


function padJsonChunk(jsonText) {
  const raw = Buffer.from(jsonText, "utf8");
  const paddingLength = (4 - (raw.length % 4)) % 4;
  return Buffer.concat([raw, Buffer.alloc(paddingLength, 0x20)]);
}


function zeroNodeTranslation(node) {
  if (Array.isArray(node.matrix) && node.matrix.length === 16) {
    node.matrix[12] = 0;
    node.matrix[13] = 0;
    node.matrix[14] = 0;
  }
  if (Array.isArray(node.translation)) {
    node.translation = [0, 0, 0];
  }
}


function scaleRootMatrix(node) {
  if (Array.isArray(node.matrix) && node.matrix.length === 16) {
    for (const index of [0, 1, 2, 4, 5, 6, 8, 9, 10]) {
      node.matrix[index] *= ROOT_SCALE;
    }
    node.matrix[12] = 0;
    node.matrix[13] = 0;
    node.matrix[14] = 0;
    return;
  }
  node.scale = [ROOT_SCALE, ROOT_SCALE, ROOT_SCALE];
  node.translation = [0, 0, 0];
}


function normalizeGlb(glb, modelKind) {
  const chunks = readGlbChunks(glb);
  const jsonChunk = chunks.find((chunk) => chunk.type === GLB_JSON_CHUNK);
  if (!jsonChunk) throw new Error("GLB JSON chunk is missing.");

  const gltf = JSON.parse(jsonChunk.data.toString("utf8").trim());
  const visualName = modelKind === "hull"
    ? "HullVisual"
    : modelKind === "turret"
      ? "TurretVisual"
      : "PropVisual";
  const visualSourceName = modelKind === "hull"
    ? "Hull"
    : modelKind === "turret"
      ? "turret"
      : "box";
  const markerNames = new Map([
    ["mount", "TurretMount"],
    ["muzzle01", "MuzzlePoint"],
    ["muzzle04", "MuzzlePointAlternate"],
    ["fmnt", "FlagMount"],
  ]);

  for (const node of gltf.nodes ?? []) {
    if (node.name?.startsWith("<3DS")) {
      node.name = `${visualName}Root`;
      scaleRootMatrix(node);
    }
    if (node.name?.toLowerCase() === visualSourceName.toLowerCase()) {
      node.name = visualName;
      zeroNodeTranslation(node);
    }
    if (modelKind === "prop" && typeof node.mesh === "number") {
      node.name = visualName;
    }
    if (markerNames.has(node.name)) {
      node.name = markerNames.get(node.name);
      delete node.mesh;
    }
  }

  for (const material of gltf.materials ?? []) {
    const pbr = material.pbrMetallicRoughness ?? {};
    delete pbr.baseColorTexture;
    pbr.baseColorFactor = [1, 1, 1, 1];
    pbr.metallicFactor = 0;
    pbr.roughnessFactor = 0.8;
    material.pbrMetallicRoughness = pbr;
    delete material.normalTexture;
    delete material.occlusionTexture;
    delete material.emissiveTexture;
  }
  delete gltf.textures;
  delete gltf.images;
  delete gltf.samplers;

  jsonChunk.data = padJsonChunk(JSON.stringify(gltf));
  return writeGlbChunks(chunks);
}


function writeRuntimeModel(projectRoot, relativeTarget, buffer) {
  const targetPath = path.join(projectRoot, relativeTarget);
  fs.mkdirSync(path.dirname(targetPath), { recursive: true });
  fs.writeFileSync(targetPath, buffer);
  return targetPath;
}


async function main() {
  const args = parseArguments(process.argv.slice(2));
  if (!args.source) {
    throw new Error(
      'Usage: node import_to_assets.cjs --source "C:\\path\\to\\TO-Assets" --project ".."'
    );
  }

  const sourceRoot = path.resolve(args.source);
  const projectRoot = path.resolve(args.project ?? path.join(__dirname, ".."));
  const assimp = await assimpFactory();

  const hullSource = copyPreservingSource(
    sourceRoot,
    projectRoot,
    path.join("Hulls", "viking", "m0", "hull.3ds")
  );
  const turretSource = copyPreservingSource(
    sourceRoot,
    projectRoot,
    path.join("Turrets", "smoky", "m0", "turret.3ds")
  );

  const copiedFiles = [
    [path.join("Hulls", "viking", "m0", "details.png"), [path.join("assets", "local_generated", "hulls", "viking_m0", "details.png")]],
    [path.join("Hulls", "viking", "m0", "lightmap.jpg"), [path.join("assets", "local_generated", "hulls", "viking_m0", "lightmap.jpg")]],
    [path.join("Turrets", "smoky", "m0", "details.png"), [path.join("assets", "local_generated", "turrets", "smoky_m0", "details.png")]],
    [path.join("Turrets", "smoky", "m0", "lightmap.jpg"), [path.join("assets", "local_generated", "turrets", "smoky_m0", "lightmap.jpg")]],
    [path.join("Turrets", "smoky", "m0", "shot.png"), [path.join("assets", "local_generated", "turrets", "smoky_m0", "shot.png")]],
    [path.join("Turrets", "smoky", "m0", "fire.png"), [path.join("assets", "local_generated", "turrets", "smoky_m0", "fire.png")]],
    [path.join("Turrets", "smoky", "smoky_shot.mp3"), [path.join("assets", "local_generated", "turrets", "smoky_m0", "smoky_shot.mp3")]],
    [path.join("Turrets", "smoky", "smoky_exp.mp3"), [path.join("assets", "local_generated", "turrets", "smoky_m0", "smoky_exp.mp3")]],
    [path.join("Battle", "Sounds", "Ambient", "Ambient.mp3"), [path.join("assets", "local_generated", "audio", "ambient", "ambient.mp3")]],
    [path.join("Battle", "Sounds", "Engines", "LegacyTankEngineIdle.mp3"), [path.join("assets", "local_generated", "audio", "engines", "legacy_idle.mp3")]],
    [path.join("Battle", "Sounds", "Engines", "LegacyTankEngineAcceleration.mp3"), [path.join("assets", "local_generated", "audio", "engines", "legacy_acceleration.mp3")]],
    [path.join("Battle", "Sounds", "Engines", "LegacyTankEngineLoop.mp3"), [path.join("assets", "local_generated", "audio", "engines", "legacy_loop.mp3")]],
    [path.join("Turrets", "TurretRotation.mp3"), [path.join("assets", "local_generated", "audio", "turrets", "rotation.mp3")]],
    [path.join("Battle", "Maps", "terrain", "asph1.jpg"), [path.join("assets", "local_generated", "maps", "test_arena", "asphalt.jpg")]],
    [path.join("Battle", "Maps", "terrain", "concrete_1.jpg"), [path.join("assets", "local_generated", "maps", "test_arena", "concrete.jpg")]],
    [path.join("Battle", "Maps", "terrain", "steel33.jpg"), [path.join("assets", "local_generated", "maps", "test_arena", "steel.jpg")]],
    [path.join("Inventory", "Paints", "green", "image.jpg"), [
      path.join("assets", "local_generated", "hulls", "viking_m0", "paint.jpg"),
      path.join("assets", "local_generated", "turrets", "smoky_m0", "paint.jpg"),
    ]],
  ];

  for (const [source, targets] of copiedFiles) {
    copyPreservingSource(sourceRoot, projectRoot, source, targets);
  }

  const normalizedHull = normalizeGlb(convertModel(assimp, hullSource), "hull");
  const normalizedTurret = normalizeGlb(convertModel(assimp, turretSource), "turret");
  const hullTarget = writeRuntimeModel(
    projectRoot,
    path.join("assets", "local_generated", "hulls", "viking_m0", "hull.glb"),
    normalizedHull
  );
  const turretTarget = writeRuntimeModel(
    projectRoot,
    path.join("assets", "local_generated", "turrets", "smoky_m0", "turret.glb"),
    normalizedTurret
  );

  for (const hull of ["wasp", "viking", "mamoth"]) {
    for (const modification of [0, 1, 2]) {
    if (hull === "viking" && modification === 0) continue;
    const hullName = hull === "mamoth" ? "mammoth" : hull;
    const variant = `${hullName}_m${modification}`;
    const sourceFolder = path.join("Hulls", hull, `m${modification}`);
    const modelSource = copyPreservingSource(
      sourceRoot, projectRoot, path.join(sourceFolder, "hull.3ds")
    );
    for (const filename of ["details.png", "lightmap.jpg"]) {
      copyPreservingSource(sourceRoot, projectRoot, path.join(sourceFolder, filename), [
        path.join("assets", "local_generated", "hulls", variant, filename),
      ]);
    }
    copyPreservingSource(sourceRoot, projectRoot, path.join("Inventory", "Paints", "green", "image.jpg"), [
      path.join("assets", "local_generated", "hulls", variant, "paint.jpg"),
    ]);
    writeRuntimeModel(
      projectRoot,
      path.join("assets", "local_generated", "hulls", variant, "hull.glb"),
      normalizeGlb(convertModel(assimp, modelSource), "hull")
    );
    }
  }

  for (const weapon of ["smoky", "firebird", "twins", "railgun", "thunder"]) {
    for (const modification of [0, 1, 2]) {
      if (weapon === "smoky" && modification === 0) continue;
      const variant = `${weapon}_m${modification}`;
      const sourceFolder = path.join("Turrets", weapon, `m${modification}`);
      const modelSource = copyPreservingSource(
        sourceRoot, projectRoot, path.join(sourceFolder, "turret.3ds")
      );
      for (const filename of ["details.png", "lightmap.jpg"]) {
        copyPreservingSource(sourceRoot, projectRoot, path.join(sourceFolder, filename), [
          path.join("assets", "local_generated", "turrets", variant, filename),
        ]);
      }
      copyPreservingSource(sourceRoot, projectRoot, path.join("Inventory", "Paints", "green", "image.jpg"), [
        path.join("assets", "local_generated", "turrets", variant, "paint.jpg"),
      ]);
      for (const filename of [
        "shot.png", "fire.png", "fireball.png", "explosion.png", "charge.png",
        "charge_part1.png", "charge_part2.png", "charge_part3.png", "railgun.png",
      ]) {
        const optionalSource = path.join(sourceRoot, sourceFolder, filename);
        if (fs.existsSync(optionalSource)) {
          copyPreservingSource(sourceRoot, projectRoot, path.join(sourceFolder, filename), [
            path.join("assets", "local_generated", "turrets", variant, filename),
          ]);
        }
      }
      const soundName = ({
        firebird: "flamethrower.mp3",
        twins: "plazma_shot.mp3",
        railgun: "railgun.mp3",
        thunder: "thunder_shot.mp3",
        smoky: "smoky_shot.mp3",
      })[weapon];
      copyPreservingSource(sourceRoot, projectRoot, path.join("Turrets", weapon, soundName), [
        path.join("assets", "local_generated", "turrets", variant, soundName),
      ]);
      if (weapon === "thunder") {
        copyPreservingSource(
          sourceRoot,
          projectRoot,
          path.join("Turrets", weapon, "thunder_fire.mp3"),
          [path.join("assets", "local_generated", "turrets", variant, "thunder_fire.mp3")]
        );
      }
      writeRuntimeModel(
        projectRoot,
        path.join("assets", "local_generated", "turrets", variant, "turret.glb"),
        normalizeGlb(convertModel(assimp, modelSource), "turret")
      );
    }
  }

  const powerupModelSource = copyPreservingSource(
    sourceRoot, projectRoot, path.join("Battle", "Boxes", "box.3ds")
  );
  writeRuntimeModel(
    projectRoot,
    path.join("assets", "local_generated", "powerups", "box.glb"),
    normalizeGlb(convertModel(assimp, powerupModelSource), "prop")
  );
  for (const [source, target] of [
    [path.join("Battle", "Boxes", "Normal boxes", "box_shot.jpg"), "double_damage.jpg"],
    [path.join("Battle", "Boxes", "Normal boxes", "box_armr.jpg"), "double_armor.jpg"],
    [path.join("Battle", "Boxes", "Normal boxes", "box_nos.jpg"), "speed_boost.jpg"],
    [path.join("Battle", "Boxes", "Normal boxes", "repair.jpg"), "repair.jpg"],
    [path.join("Battle", "Boxes", "Parachute", "para.jpg"), "parachute.jpg"],
    [path.join("Battle", "Boxes", "Parachute", "para_in.jpg"), "parachute_inside.jpg"],
    [path.join("Battle", "Boxes", "Normal boxes", "cords.png"), "cords.png"],
    [path.join("Battle", "Boxes", "bonus.mp3"), "pickup.mp3"],
    [path.join("Battle", "Boxes", "Supply", "Sounds", "DoubleDamageActivation.mp3"), "pickup_double_damage.mp3"],
    [path.join("Battle", "Boxes", "Supply", "Sounds", "DoubleArmourActivation.mp3"), "pickup_double_armor.mp3"],
    [path.join("Battle", "Boxes", "Supply", "Sounds", "SpeedBoostActivation.mp3"), "pickup_speed_boost.mp3"],
    [path.join("Battle", "Boxes", "Supply", "Sounds", "Activate repair.mp3"), "pickup_repair_kit.mp3"],
  ]) {
    copyPreservingSource(sourceRoot, projectRoot, source, [
      path.join("assets", "local_generated", "powerups", target),
    ]);
  }

  for (const [source, target] of [
    [path.join("Battle", "Boxes", "Drop zones", "damage.webp"), "double_damage.webp"],
    [path.join("Battle", "Boxes", "Drop zones", "armor.webp"), "double_armor.webp"],
    [path.join("Battle", "Boxes", "Drop zones", "Speed.webp"), "speed_boost.webp"],
    [path.join("Battle", "Boxes", "Drop zones", "repair.webp"), "repair_kit.webp"],
  ]) {
    copyPreservingSource(sourceRoot, projectRoot, source, [
      path.join("assets", "local_generated", "powerups", "drop_zones", target),
    ]);
  }

  for (const [source, target] of [
    [path.join("Battle", "Boxes", "Supply", "Supply icons", "Damage.webp"), "double_damage.webp"],
    [path.join("Battle", "Boxes", "Supply", "Supply icons", "Armor.webp"), "double_armor.webp"],
    [path.join("Battle", "Boxes", "Supply", "Supply icons", "Speed.webp"), "speed_boost.webp"],
    [path.join("Battle", "Boxes", "Supply", "Supply icons", "Repair.webp"), "repair_kit.webp"],
  ]) {
    copyPreservingSource(sourceRoot, projectRoot, source, [
      path.join("assets", "local_generated", "powerups", "icons", target),
    ]);
  }

	for (const filename of [
		"dead.jpg", "explosion.png", "shock_wave.png", "smoke.png", "explosion-tnk.mp3",
	]) {
		copyPreservingSource(
			sourceRoot,
			projectRoot,
			path.join("Battle", "Death", filename),
			[path.join("assets", "local_generated", "death", filename)]
		);
	}

  console.log("Local-only starter assets imported successfully.");
  console.log(`Hull: ${hullTarget}`);
  console.log(`Turret: ${turretTarget}`);
  console.log("Source files were preserved under external/TO-Assets.");
}


main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
