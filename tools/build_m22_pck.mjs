import crypto from "node:crypto";
import fs from "node:fs/promises";
import path from "node:path";

const [basePckPath, projectDir, outputPckPath] = process.argv.slice(2);
if (!basePckPath || !projectDir || !outputPckPath) {
  throw new Error("usage: node build_m22_pck.mjs BASE.pck-or-embedded.exe PROJECT_DIR OUTPUT.pck");
}

const HEADER_SIZE = 112;
const ALIGNMENT = 16;
const align = (value, alignment = ALIGNMENT) => Math.ceil(value / alignment) * alignment;

function paddedPath(value) {
  const source = Buffer.from(`${value}\0`, "utf8");
  const result = Buffer.alloc(align(source.length, 4));
  source.copy(result);
  return result;
}

function extractPck(input) {
  if (input.toString("ascii", 0, 4) === "GDPC") return input;
  if (input.length >= 12 && input.toString("ascii", input.length - 4) === "GDPC") {
    const embeddedSize = Number(input.readBigUInt64LE(input.length - 12));
    const embeddedStart = input.length - 12 - embeddedSize;
    if (
      embeddedStart > 0
      && embeddedSize > HEADER_SIZE
      && input.toString("ascii", embeddedStart, embeddedStart + 4) === "GDPC"
    ) return input.subarray(embeddedStart, embeddedStart + embeddedSize);
  }
  throw new Error("base file is neither a raw Godot PCK nor an executable with an embedded PCK");
}

function parsePck(input) {
  const buffer = extractPck(input);
  const dataOffset = Number(buffer.readBigUInt64LE(24));
  const indexOffset = Number(buffer.readBigUInt64LE(32));
  let cursor = indexOffset;
  const count = buffer.readUInt32LE(cursor);
  cursor += 4;
  const entries = new Map();
  for (let index = 0; index < count; index += 1) {
    const pathLength = buffer.readUInt32LE(cursor);
    cursor += 4;
    const rawPath = buffer.subarray(cursor, cursor + pathLength);
    const nullIndex = rawPath.indexOf(0);
    const entryPath = rawPath.subarray(0, nullIndex < 0 ? pathLength : nullIndex).toString("utf8");
    cursor += pathLength;
    const relativeOffset = Number(buffer.readBigUInt64LE(cursor));
    cursor += 8;
    const size = Number(buffer.readBigUInt64LE(cursor));
    cursor += 8 + 16 + 4;
    entries.set(entryPath, Buffer.from(buffer.subarray(dataOffset + relativeOffset, dataOffset + relativeOffset + size)));
  }
  return entries;
}

async function walk(directory, root = directory) {
  const output = [];
  for (const item of await fs.readdir(directory, { withFileTypes: true })) {
    const absolute = path.join(directory, item.name);
    if (item.isDirectory()) output.push(...await walk(absolute, root));
    else if (item.isFile()) output.push({
      absolute,
      relative: path.relative(root, absolute).split(path.sep).join("/"),
    });
  }
  return output;
}

function isRuntimeAsset(relative) {
  if (relative.startsWith("assets/local_generated/maps/internet/")) return true;
  if (relative.startsWith("assets/local_generated/modes/ctf/")) {
    return relative.endsWith(".png") || relative.endsWith(".mp3");
  }
  if (relative.startsWith("assets/local_generated/modes/cp/")) {
    return relative.endsWith(".mp3");
  }
  return relative === "assets/local_generated/powerups/gold/gold_alarm.mp3";
}

function includeProjectFile(relative) {
  if (relative === "project.godot" || relative === "default_bus_layout.tres") return true;
  if (relative.startsWith("config/") && relative.endsWith(".tres")) return true;
  if (relative.startsWith("scenes/") && relative.endsWith(".tscn")) return true;
  if (relative.startsWith("scripts/") && (relative.endsWith(".gd") || relative.endsWith(".gd.uid"))) return true;
  if (relative.startsWith("shaders/") && (relative.endsWith(".gdshader") || relative.endsWith(".gdshader.uid"))) return true;
  if (relative.startsWith("assets/") && relative.endsWith(".import")) return true;
  if (relative.startsWith("assets/local_generated/audio/voice/") && relative.endsWith(".wav")) return true;
  return isRuntimeAsset(relative);
}

async function buildGlobalScriptClassCache(projectFiles) {
  const classes = [];
  for (const file of projectFiles) {
    if (!file.relative.endsWith(".gd")) continue;
    const source = await fs.readFile(file.absolute, "utf8");
    const classMatch = source.match(/^class_name\s+([A-Za-z_][A-Za-z0-9_]*)/m);
    const baseMatch = source.match(/^extends\s+([A-Za-z_][A-Za-z0-9_]*)/m);
    if (!classMatch || !baseMatch) continue;
    classes.push({
      base: baseMatch[1],
      className: classMatch[1],
      isAbstract: /^@abstract\b/m.test(source),
      isTool: /^@tool\b/m.test(source),
      path: `res://${file.relative}`,
    });
  }
  classes.sort((a, b) => a.className.localeCompare(b.className, "en"));
  const blocks = classes.map((item) => [
    "{",
    `"base": &"${item.base}",`,
    `"class": &"${item.className}",`,
    '"icon": "",',
    `"is_abstract": ${item.isAbstract},`,
    `"is_tool": ${item.isTool},`,
    '"language": &"GDScript",',
    `"path": "${item.path}"`,
    "}",
  ].join("\n"));
  return Buffer.from(`list=[${blocks.join(", ")}]\n`, "utf8");
}

const baseEntries = parsePck(await fs.readFile(basePckPath));
const entries = new Map();
for (const [entryPath, content] of baseEntries) {
  if (
    entryPath.startsWith(".godot/imported/")
    || entryPath === ".godot/global_script_class_cache.cfg"
    || entryPath === ".godot/uid_cache.bin"
  ) entries.set(entryPath, content);
}
const projectFiles = await walk(projectDir);
for (const file of projectFiles) {
  if (includeProjectFile(file.relative)) entries.set(file.relative, await fs.readFile(file.absolute));
}
// Generate class_name metadata from the current source. This keeps an embedded
// export valid when it is rebuilt from an older executable and new classes were
// added after that export.
entries.set(
  ".godot/global_script_class_cache.cfg",
  await buildGlobalScriptClassCache(projectFiles),
);

const ordered = [...entries.entries()].sort(([a], [b]) => a.localeCompare(b, "en"));
let dataCursor = HEADER_SIZE;
const metadata = [];
const chunks = [];
for (const [entryPath, content] of ordered) {
  const alignedCursor = align(dataCursor);
  if (alignedCursor > dataCursor) chunks.push(Buffer.alloc(alignedCursor - dataCursor));
  dataCursor = alignedCursor;
  metadata.push({
    path: entryPath,
    relativeOffset: dataCursor - HEADER_SIZE,
    size: content.length,
    md5: crypto.createHash("md5").update(content).digest(),
  });
  chunks.push(content);
  dataCursor += content.length;
}

const indexOffset = align(dataCursor);
if (indexOffset > dataCursor) chunks.push(Buffer.alloc(indexOffset - dataCursor));
const indexParts = [];
const countBuffer = Buffer.alloc(4);
countBuffer.writeUInt32LE(metadata.length);
indexParts.push(countBuffer);
for (const item of metadata) {
  const pathBuffer = paddedPath(item.path);
  const fixed = Buffer.alloc(4 + pathBuffer.length + 8 + 8 + 16 + 4);
  let cursor = 0;
  fixed.writeUInt32LE(pathBuffer.length, cursor);
  cursor += 4;
  pathBuffer.copy(fixed, cursor);
  cursor += pathBuffer.length;
  fixed.writeBigUInt64LE(BigInt(item.relativeOffset), cursor);
  cursor += 8;
  fixed.writeBigUInt64LE(BigInt(item.size), cursor);
  cursor += 8;
  item.md5.copy(fixed, cursor);
  cursor += 16;
  fixed.writeUInt32LE(0, cursor);
  indexParts.push(fixed);
}

const header = Buffer.alloc(HEADER_SIZE);
header.write("GDPC", 0, 4, "ascii");
header.writeUInt32LE(4, 4);
header.writeUInt32LE(4, 8);
header.writeUInt32LE(7, 12);
header.writeUInt32LE(1, 16);
header.writeUInt32LE(2, 20);
header.writeBigUInt64LE(BigInt(HEADER_SIZE), 24);
header.writeBigUInt64LE(BigInt(indexOffset), 32);

await fs.writeFile(outputPckPath, Buffer.concat([header, ...chunks, ...indexParts]));
const result = await fs.stat(outputPckPath);
console.log(JSON.stringify({
  output: outputPckPath,
  entries: metadata.length,
  importedProducts: metadata.filter((item) => item.path.startsWith(".godot/imported/")).length,
  sourceScripts: metadata.filter((item) => item.path.endsWith(".gd")).length,
  rawRuntimeAssets: metadata.filter((item) => isRuntimeAsset(item.path)).length,
  bytes: result.size,
}));
