import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";

const projectRoot = path.resolve(process.argv[2] ?? ".");
const analyzerModules = path.resolve(process.argv[3] ?? "/tmp/recoil_m23_analyzer/node_modules");
const require = createRequire(import.meta.url);
const { AnalysisHandle } = require(
  path.join(analyzerModules, "@gdscript-analyzer/core")
);

function collectScripts(directory) {
  const scripts = [];
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    if ([".godot", "node_modules", "build"].includes(entry.name)) continue;
    const fullPath = path.join(directory, entry.name);
    if (entry.isDirectory()) scripts.push(...collectScripts(fullPath));
    else if (entry.isFile() && entry.name.endsWith(".gd")) scripts.push(fullPath);
  }
  return scripts;
}

function byteOffsetToLocation(source, offset) {
  const prefix = Buffer.from(source, "utf8").subarray(0, offset).toString("utf8");
  const lines = prefix.split("\n");
  return `${lines.length}:${lines.at(-1).length + 1}`;
}

const analyzer = new AnalysisHandle();
const projectConfigPath = path.join(projectRoot, "project.godot");
if (fs.existsSync(projectConfigPath)) {
  analyzer.setProjectConfig(fs.readFileSync(projectConfigPath, "utf8"));
}

let failures = 0;
const scripts = collectScripts(projectRoot).sort();
const documents = [];
for (const script of scripts) {
  const source = fs.readFileSync(script, "utf8");
  const relative = path.relative(projectRoot, script).replaceAll(path.sep, "/");
  const uri = `file://${script}`;
  analyzer.openDocument(uri, source, `res://${relative}`);
  documents.push({ relative, source, uri });
}

// Godot accepts these pre-existing strict warnings. They are reported as errors
// only because the project deliberately enables warnings-as-errors.
const acceptedStrictWarnings = new Set(["INFERENCE_ON_VARIANT"]);
let acceptedWarnings = 0;
for (const document of documents) {
  for (const diagnostic of analyzer.diagnostics(document.uri)) {
    if (acceptedStrictWarnings.has(diagnostic.code)) {
      acceptedWarnings += 1;
      continue;
    }
    if (diagnostic.severity !== "error") continue;
    failures += 1;
    console.error(
      `${document.relative}:${byteOffsetToLocation(document.source, diagnostic.range.start)} ` +
      `[${diagnostic.code}] ${diagnostic.message}`
    );
  }
}

if (failures > 0) {
  console.error(`GDScript validation failed with ${failures} error(s).`);
  process.exit(1);
}
console.log(
  `GDScript validation passed: ${scripts.length} files; ` +
  `${acceptedWarnings} accepted strict-inference warning(s).`
);
