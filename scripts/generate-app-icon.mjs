// Regenerates ios/App/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
// from source, so the icon never has to be committed as a binary.
// Usage: node scripts/generate-app-icon.mjs
import { deflateSync } from 'node:zlib';
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const SIZE = 1024;
const outPath = fileURLToPath(
  new URL('../ios/App/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png', import.meta.url),
);

// CRC32 for PNG chunks.
const crcTable = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
function crc32(buffer) {
  let c = 0xffffffff;
  for (const byte of buffer) c = crcTable[(c ^ byte) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  return Buffer.concat([length, body, crc]);
}

function lerp(a, b, t) {
  return Math.round(a + (b - a) * t);
}

// Pixel art: diagonal pink-to-purple gradient with a white heart.
// Heart implicit curve: (x^2 + y^2 - 1)^3 - x^2*y^3 <= 0.
const raw = Buffer.alloc(SIZE * (1 + SIZE * 3));
for (let y = 0; y < SIZE; y += 1) {
  const rowStart = y * (1 + SIZE * 3);
  raw[rowStart] = 0; // filter: none
  for (let x = 0; x < SIZE; x += 1) {
    const t = (x + y) / (2 * SIZE);
    let r = lerp(0xff, 0x7c, t);
    let g = lerp(0x5c, 0x3a, t);
    let b = lerp(0x8a, 0xed, t);

    const hx = (x / SIZE - 0.5) * 2.6;
    const hy = (0.52 - y / SIZE) * 2.6;
    const heart = (hx * hx + hy * hy - 1) ** 3 - hx * hx * hy ** 3;
    if (heart <= 0) {
      r = 0xff;
      g = 0xff;
      b = 0xff;
    }

    const offset = rowStart + 1 + x * 3;
    raw[offset] = r;
    raw[offset + 1] = g;
    raw[offset + 2] = b;
  }
}

const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(SIZE, 0);
ihdr.writeUInt32BE(SIZE, 4);
ihdr[8] = 8; // bit depth
ihdr[9] = 2; // color type: RGB
const png = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  chunk('IHDR', ihdr),
  chunk('IDAT', deflateSync(raw, { level: 9 })),
  chunk('IEND', Buffer.alloc(0)),
]);

mkdirSync(dirname(outPath), { recursive: true });
writeFileSync(outPath, png);
console.log(`Wrote ${outPath} (${png.length} bytes)`);
