import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

const [executablePath, ...requiredEntries] = process.argv.slice(2);
if (!executablePath) {
  throw new Error("usage: node verify_embedded_pck.mjs GAME.exe [required-entry ...]");
}
const executable = fs.readFileSync(executablePath);
if (executable.subarray(0, 2).toString("ascii") !== "MZ") {
  throw new Error("output is not a Windows PE executable");
}
if (executable.subarray(-4).toString("ascii") !== "GDPC") {
  throw new Error("Godot embedded-pack footer is missing");
}
const packSize = Number(executable.readBigUInt64LE(executable.length - 12));
const packStart = executable.length - 12 - packSize;
const pack = executable.subarray(packStart, packStart + packSize);
if (pack.subarray(0, 4).toString("ascii") !== "GDPC") {
  throw new Error("embedded-pack start does not match footer size");
}
const dataOffset = Number(pack.readBigUInt64LE(24));
const indexOffset = Number(pack.readBigUInt64LE(32));
if (dataOffset < 112 || indexOffset <= dataOffset || indexOffset >= pack.length) {
  throw new Error("embedded-pack offsets are invalid");
}
let cursor = indexOffset;
const entryCount = pack.readUInt32LE(cursor);
cursor += 4;
const entries = new Map();
for (let entryIndex = 0; entryIndex < entryCount; entryIndex += 1) {
  const pathLength = pack.readUInt32LE(cursor);
  cursor += 4;
  if (pathLength <= 0 || cursor + pathLength + 36 > pack.length) {
    throw new Error(`pack index is truncated at entry ${entryIndex}`);
  }
  const rawPath = pack.subarray(cursor, cursor + pathLength);
  const nullIndex = rawPath.indexOf(0);
  const entryPath = rawPath.subarray(0, nullIndex < 0 ? pathLength : nullIndex).toString("utf8");
  cursor += pathLength;
  const relativeOffset = Number(pack.readBigUInt64LE(cursor));
  cursor += 8;
  const size = Number(pack.readBigUInt64LE(cursor));
  cursor += 8;
  const expectedMd5 = pack.subarray(cursor, cursor + 16).toString("hex");
  cursor += 16;
  const flags = pack.readUInt32LE(cursor);
  cursor += 4;
  if (flags !== 0) throw new Error(`unsupported encrypted/compressed entry: ${entryPath}`);
  const start = dataOffset + relativeOffset;
  const end = start + size;
  if (start < dataOffset || end > indexOffset) throw new Error(`entry bounds invalid: ${entryPath}`);
  const actualMd5 = crypto.createHash("md5").update(pack.subarray(start, end)).digest("hex");
  if (actualMd5 !== expectedMd5) throw new Error(`entry checksum mismatch: ${entryPath}`);
  entries.set(entryPath, { start, size });
}
for (const required of requiredEntries) {
  if (!entries.has(required)) throw new Error(`required pack entry is missing: ${required}`);
}
const milestoneSource = entries.get("scripts/gameplay/game_mode_manager.gd");
if (milestoneSource != null) {
  const source = pack.subarray(milestoneSource.start, milestoneSource.start + milestoneSource.size).toString("utf8");
  if (!source.includes("const ENEMY_ROSTER") || !source.includes("_get_map_respawn_transform")) {
    throw new Error("embedded game-mode source is not Milestone 23");
  }
}
console.log(JSON.stringify({
  executable: path.resolve(executablePath),
  executableBytes: executable.length,
  packBytes: packSize,
  entryCount,
  verifiedMd5Entries: entries.size,
  requiredEntries: requiredEntries.length,
}));
