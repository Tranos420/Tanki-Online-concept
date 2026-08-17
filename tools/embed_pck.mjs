import fs from "node:fs/promises";

const [templatePath, pckPath, outputPath] = process.argv.slice(2);
if (!templatePath || !pckPath || !outputPath) {
  throw new Error("usage: node embed_pck.mjs TEMPLATE_EXE PACK.pck OUTPUT.exe");
}

const template = await fs.readFile(templatePath);
const pack = await fs.readFile(pckPath);
let executablePrefix = template;
if (template.length >= 12 && template.toString("ascii", template.length - 4) === "GDPC") {
  const embeddedSize = Number(template.readBigUInt64LE(template.length - 12));
  const embeddedStart = template.length - 12 - embeddedSize;
  if (embeddedStart > 0 && template.toString("ascii", embeddedStart, embeddedStart + 4) === "GDPC") {
    executablePrefix = template.subarray(0, embeddedStart);
  }
}
const footer = Buffer.alloc(12);
footer.writeBigUInt64LE(BigInt(pack.length), 0);
footer.write("GDPC", 8, "ascii");
await fs.writeFile(outputPath, Buffer.concat([executablePrefix, pack, footer]));
console.log(JSON.stringify({
  templateBytes: executablePrefix.length,
  packBytes: pack.length,
  outputBytes: executablePrefix.length + pack.length + footer.length,
  output: outputPath,
}));
