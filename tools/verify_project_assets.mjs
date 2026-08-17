import fs from "node:fs";
import path from "node:path";

const projectRoot = path.resolve(process.argv[2] ?? ".");
const textExtensions = new Set([".gd", ".tres", ".tscn", ".godot", ".gdshader"]);

function walk(directory) {
  const result = [];
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    if (entry.name === ".git") continue;
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) result.push(...walk(absolute));
    else if (entry.isFile()) result.push(absolute);
  }
  return result;
}

const allFiles = walk(projectRoot);
const missing = [];
const referenced = new Set();
for (const absolute of allFiles) {
  if (!textExtensions.has(path.extname(absolute))) continue;
  const source = fs.readFileSync(absolute, "utf8");
  for (const match of source.matchAll(/res:\/\/[^"'\s\]\)]+/g)) {
    const resourcePath = match[0].replace(/[,:;]+$/, "");
    if (resourcePath.includes("%") || resourcePath.includes("{")) continue;
    referenced.add(resourcePath);
    const localPath = path.join(projectRoot, resourcePath.slice("res://".length));
    if (!fs.existsSync(localPath)) missing.push({ source: path.relative(projectRoot, absolute), resourcePath });
  }
}

let importProducts = 0;
for (const absolute of allFiles.filter((file) => file.endsWith(".import"))) {
  const importedSource = `res://${path.relative(projectRoot, absolute.slice(0, -".import".length)).split(path.sep).join("/")}`;
  if (!referenced.has(importedSource)) continue;
  const source = fs.readFileSync(absolute, "utf8");
  const products = [...source.matchAll(/res:\/\/.godot\/imported\/[^"\],]+/g)].map((match) => match[0]);
  for (const product of new Set(products)) {
    importProducts += 1;
    const localPath = path.join(projectRoot, product.slice("res://".length));
    if (!fs.existsSync(localPath)) missing.push({ source: path.relative(projectRoot, absolute), resourcePath: product });
  }
}

if (missing.length > 0) {
  throw new Error(`Missing project resources:\n${missing.map((item) => `${item.source}: ${item.resourcePath}`).join("\n")}`);
}
console.log(JSON.stringify({
  project: projectRoot,
  referencedResources: referenced.size,
  importProducts,
  status: "passed",
}));
