// Generate placeholder launcher/logo PNGs for MUSEGS when the binary
// icon assets are not present in the repo (they are generated here at
// build time instead of being committed as binaries).
// Pure Node.js (zlib only) - no dependencies, no font rendering.
// Skips any file that already exists, so real artwork is never overwritten.
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync } from "node:zlib";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");

// CRC32 (PNG chunk checksums)
const CRC_TABLE = (() => {
  const table = new Int32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c;
  }
  return table;
})();
function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body), 0);
  return Buffer.concat([len, body, crc]);
}

// MUSEGS blue background, white centred block, teal accent block.
function pixel(x, y, w, h) {
  const cx = w / 2, cy = h / 2;
  const s = w * 0.52;
  if (Math.abs(x - cx) < s / 2 && Math.abs(y - cy) < s / 2) {
    // white block with a blue dot in the middle
    if (Math.hypot(x - cx, y - cy) < w * 0.09) return [21, 86, 232, 255];
    return [247, 250, 255, 255];
  }
  return [21, 86, 232, 255];
}

function writePng(path, w, h, px = pixel) {
  if (existsSync(path)) return false;
  mkdirSync(dirname(path), { recursive: true });
  const raw = Buffer.alloc(h * (1 + w * 4));
  for (let y = 0; y < h; y++) {
    raw[y * (1 + w * 4)] = 0; // filter: none
    for (let x = 0; x < w; x++) {
      const [r, g, b, a] = px(x, y, w, h);
      const off = y * (1 + w * 4) + 1 + x * 4;
      raw[off] = r; raw[off + 1] = g; raw[off + 2] = b; raw[off + 3] = a;
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // color type RGBA
  const png = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk("IHDR", ihdr),
    chunk("IDAT", deflateSync(raw)),
    chunk("IEND", Buffer.alloc(0)),
  ]);
  writeFileSync(path, png);
  return true;
}

const targets = [
  ["src-tauri/icons/icon.png", 512],
  ["src-tauri/icons/32x32.png", 32],
  ["src-tauri/icons/64x64.png", 64],
  ["src-tauri/icons/128x128.png", 128],
  ["src-tauri/icons/128x128@2x.png", 256],
];
for (const [rel, size] of targets) {
  if (writePng(join(root, rel), size, size)) console.log("generated", rel);
}
for (const [dir, size] of [
  ["mipmap-mdpi", 48], ["mipmap-hdpi", 72], ["mipmap-xhdpi", 96],
  ["mipmap-xxhdpi", 144], ["mipmap-xxxhdpi", 192],
]) {
  for (const name of ["ic_launcher.png", "ic_launcher_round.png", "ic_launcher_foreground.png"]) {
    const rel = `src-tauri/icons/android/${dir}/${name}`;
    if (writePng(join(root, rel), size, size)) console.log("generated", rel);
  }
}
// Provider logo placeholders (solid brand-ish colours, white block).
const logoColors = { muse: [16, 163, 127], cue: [7, 193, 96], dot: [21, 86, 232], xiaodou: [224, 90, 43] };
for (const [name, [r, g, b]] of Object.entries(logoColors)) {
  const rel = `public/logos/${name}.png`;
  if (writePng(join(root, rel), 128, 128, (x, y, w, h) => {
    const cx = w / 2, cy = h / 2, s = w * 0.5;
    if (Math.abs(x - cx) < s / 2 && Math.abs(y - cy) < s / 2) return [255, 255, 255, 255];
    return [r, g, b, 255];
  })) console.log("generated", rel);
}
console.log("MUSEGS placeholder icons ready.");
