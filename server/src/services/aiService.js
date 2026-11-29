/**
 * Layanan ilustrasi AI.
 *
 * Dua mode:
 *
 * 1. **AI asli** — bila `AI_IMAGE_API_KEY` diisi di `.env`, gambar dibuat oleh
 *    penyedia text-to-image (OpenAI Images / Stability / dsb.) sesuai prompt.
 *    Penyedia dipilih lewat `AI_IMAGE_PROVIDER`.
 * 2. **Cadangan lokal** — tanpa API key, dibuat PNG offline yang menampilkan
 *    teks deskripsi pada latar bergradasi, sehingga hasilnya tetap berkaitan
 *    dengan apa yang diminta (bukan sekadar warna acak).
 *
 * Ganti penyedia cukup lewat .env — tidak perlu ubah kode pemanggil.
 */
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');
const crypto = require('crypto');

const WIDTH = 512;
const HEIGHT = 512;
const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');

// ---------------------------------------------------------------------------
// PNG encoder minimal (tanpa dependency eksternal)
// ---------------------------------------------------------------------------

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  return Buffer.concat([len, body, crc]);
}

// ---------------------------------------------------------------------------
// Palet & penggambaran
// ---------------------------------------------------------------------------

/** hsl → rgb (h,s,l dalam 0..1). */
function hsl(h, s, l) {
  const a = s * Math.min(l, 1 - l);
  const f = (n) => {
    const k = (n + h * 12) % 12;
    return l - a * Math.max(-1, Math.min(k - 3, Math.min(9 - k, 1)));
  };
  return [
    Math.round(f(0) * 255),
    Math.round(f(8) * 255),
    Math.round(f(4) * 255),
  ];
}

/** Dari deskripsi → palet pastel deterministik (warna tetap terkait teks). */
function paletteFromSeed(seedStr) {
  const hash = crypto.createHash('sha256').update(seedStr).digest();
  const hue = hash[0] / 255;
  return {
    top: hsl(hue, 0.45, 0.82),
    bottom: hsl((hue + 0.12) % 1, 0.5, 0.62),
    ink: hsl((hue + 0.6) % 1, 0.55, 0.28),
  };
}

/**
 * Font bitmap 5×7 sederhana (A–Z, 0–9, spasi, beberapa tanda).
 * Cukup untuk menampilkan deskripsi pada gambar cadangan.
 */
const GLYPHS = {
  A: ['01110', '10001', '10001', '11111', '10001', '10001', '10001'],
  B: ['11110', '10001', '11110', '10001', '10001', '10001', '11110'],
  C: ['01111', '10000', '10000', '10000', '10000', '10000', '01111'],
  D: ['11110', '10001', '10001', '10001', '10001', '10001', '11110'],
  E: ['11111', '10000', '11110', '10000', '10000', '10000', '11111'],
  F: ['11111', '10000', '11110', '10000', '10000', '10000', '10000'],
  G: ['01111', '10000', '10000', '10111', '10001', '10001', '01111'],
  H: ['10001', '10001', '11111', '10001', '10001', '10001', '10001'],
  I: ['11111', '00100', '00100', '00100', '00100', '00100', '11111'],
  J: ['00111', '00010', '00010', '00010', '10010', '10010', '01100'],
  K: ['10001', '10010', '11100', '10010', '10001', '10001', '10001'],
  L: ['10000', '10000', '10000', '10000', '10000', '10000', '11111'],
  M: ['10001', '11011', '10101', '10001', '10001', '10001', '10001'],
  N: ['10001', '11001', '10101', '10011', '10001', '10001', '10001'],
  O: ['01110', '10001', '10001', '10001', '10001', '10001', '01110'],
  P: ['11110', '10001', '11110', '10000', '10000', '10000', '10000'],
  Q: ['01110', '10001', '10001', '10001', '10101', '10011', '01111'],
  R: ['11110', '10001', '11110', '10100', '10010', '10001', '10001'],
  S: ['01111', '10000', '01110', '00001', '00001', '10001', '01110'],
  T: ['11111', '00100', '00100', '00100', '00100', '00100', '00100'],
  U: ['10001', '10001', '10001', '10001', '10001', '10001', '01110'],
  V: ['10001', '10001', '10001', '10001', '01010', '01010', '00100'],
  W: ['10001', '10001', '10001', '10101', '10101', '11011', '10001'],
  X: ['10001', '10001', '01010', '00100', '01010', '10001', '10001'],
  Y: ['10001', '10001', '01010', '00100', '00100', '00100', '00100'],
  Z: ['11111', '00001', '00010', '00100', '01000', '10000', '11111'],
  0: ['01110', '10001', '10011', '10101', '11001', '10001', '01110'],
  1: ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
  2: ['01110', '10001', '00001', '00110', '01000', '10000', '11111'],
  3: ['11110', '00001', '01110', '00001', '00001', '10001', '01110'],
  4: ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
  5: ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
  6: ['00110', '01000', '10000', '11110', '10001', '10001', '01110'],
  7: ['11111', '00001', '00010', '00100', '01000', '01000', '01000'],
  8: ['01110', '10001', '01110', '10001', '10001', '10001', '01110'],
  9: ['01110', '10001', '10001', '01111', '00001', '00010', '01100'],
  ' ': ['00000', '00000', '00000', '00000', '00000', '00000', '00000'],
  '.': ['00000', '00000', '00000', '00000', '00000', '01100', '01100'],
  ',': ['00000', '00000', '00000', '00000', '01100', '01100', '11000'],
  '-': ['00000', '00000', '00000', '11111', '00000', '00000', '00000'],
  '?': ['01110', '10001', '00010', '00100', '00100', '00000', '00100'],
};

function drawText(rgb, text, startX, startY, scale, color, maxX) {
  let x = startX;
  const y0 = startY;
  for (const rawChar of text) {
    const ch = rawChar.toUpperCase();
    const glyph = GLYPHS[ch] || GLYPHS['?'];
    if (x + 6 * scale > maxX) break; // hindari keluar kanvas
    for (let gy = 0; gy < 7; gy++) {
      for (let gx = 0; gx < 5; gx++) {
        if (glyph[gy][gx] !== '1') continue;
        for (let sy = 0; sy < scale; sy++) {
          for (let sx = 0; sx < scale; sx++) {
            const px = x + gx * scale + sx;
            const py = y0 + gy * scale + sy;
            if (px < 0 || py < 0 || px >= WIDTH || py >= HEIGHT) continue;
            const i = (py * WIDTH + px) * 3;
            rgb[i] = color[0];
            rgb[i + 1] = color[1];
            rgb[i + 2] = color[2];
          }
        }
      }
    }
    x += 6 * scale;
  }
}

/** Bungkus teks jadi beberapa baris agar muat di gambar. */
function wrapText(text, maxChars) {
  const words = String(text).split(/\s+/).filter(Boolean);
  const lines = [];
  let line = '';
  for (const w of words) {
    if ((line + ' ' + w).trim().length > maxChars) {
      if (line) lines.push(line);
      line = w;
    } else {
      line = (line + ' ' + w).trim();
    }
  }
  if (line) lines.push(line);
  return lines;
}

function buildGradientPng(description) {
  const { top, bottom, ink } = paletteFromSeed(description);
  const rgb = Buffer.alloc(WIDTH * HEIGHT * 3);

  for (let y = 0; y < HEIGHT; y++) {
    const t = y / (HEIGHT - 1);
    const r = Math.round(top[0] * (1 - t) + bottom[0] * t);
    const g = Math.round(top[1] * (1 - t) + bottom[1] * t);
    const b = Math.round(top[2] * (1 - t) + bottom[2] * t);
    for (let x = 0; x < WIDTH; x++) {
      const i = (y * WIDTH + x) * 3;
      rgb[i] = r;
      rgb[i + 1] = g;
      rgb[i + 2] = b;
    }
  }

  // Panel kaca tempat teks deskripsi ditulis.
  const panelTop = Math.round(HEIGHT * 0.6);
  for (let y = panelTop; y < HEIGHT; y++) {
    for (let x = 0; x < WIDTH; x++) {
      const i = (y * WIDTH + x) * 3;
      rgb[i] = Math.round(rgb[i] * 0.72 + 255 * 0.28);
      rgb[i + 1] = Math.round(rgb[i + 1] * 0.72 + 255 * 0.28);
      rgb[i + 2] = Math.round(rgb[i + 2] * 0.72 + 255 * 0.28);
    }
  }

  // Judul kecil + deskripsi yang dibungkus.
  drawText(rgb, 'LORE STUDIO', 24, panelTop + 20, 2, ink, WIDTH - 24);
  const lines = wrapText(description, 26).slice(0, 4);
  lines.forEach((line, idx) => {
    drawText(rgb, line, 24, panelTop + 60 + idx * 26, 2, ink, WIDTH - 24);
  });

  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(WIDTH, 0);
  ihdr.writeUInt32BE(HEIGHT, 4);
  ihdr[8] = 8;
  ihdr[9] = 2;

  // Susun raw scanline (filter byte 0 di tiap baris).
  const raw = Buffer.alloc(HEIGHT * (1 + WIDTH * 3));
  let o = 0;
  for (let y = 0; y < HEIGHT; y++) {
    raw[o++] = 0;
    rgb.copy(raw, o, y * WIDTH * 3, (y + 1) * WIDTH * 3);
    o += WIDTH * 3;
  }

  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(raw)),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

// ---------------------------------------------------------------------------
// Penyedia AI asli
// ---------------------------------------------------------------------------

function saveBuffer(buf, ext) {
  fs.mkdirSync(UPLOAD_DIR, { recursive: true });
  const name = `illus_${Date.now()}_${crypto.randomBytes(4).toString('hex')}${ext}`;
  fs.writeFileSync(path.join(UPLOAD_DIR, name), buf);
  return `/uploads/${name}`;
}

/** OpenAI Images API (gpt-image-1 / dall-e-3). */
async function generateWithOpenAI(description) {
  const base = process.env.AI_IMAGE_BASE_URL || 'https://api.openai.com/v1';
  const model = process.env.AI_IMAGE_MODEL || 'gpt-image-1';
  const res = await fetch(`${base}/images/generations`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${process.env.AI_IMAGE_API_KEY}`,
    },
    body: JSON.stringify({
      model,
      prompt: description,
      size: '1024x1024',
      n: 1,
    }),
  });
  if (!res.ok) {
    throw new Error(`OpenAI Images gagal (${res.status}): ${await res.text()}`);
  }
  const data = await res.json();
  const b64 = data?.data?.[0]?.b64_json;
  const url = data?.data?.[0]?.url;
  if (b64) return saveBuffer(Buffer.from(b64, 'base64'), '.png');
  if (url) {
    const img = await fetch(url);
    return saveBuffer(Buffer.from(await img.arrayBuffer()), '.png');
  }
  throw new Error('OpenAI Images tidak mengembalikan gambar');
}

/** Stability AI (stable-image / SDXL). */
async function generateWithStability(description) {
  const base = process.env.AI_IMAGE_BASE_URL || 'https://api.stability.ai';
  const form = new FormData();
  form.append('prompt', description);
  form.append('output_format', 'png');
  const res = await fetch(`${base}/v2beta/stable-image/generate/core`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${process.env.AI_IMAGE_API_KEY}`,
      Accept: 'image/*',
    },
    body: form,
  });
  if (!res.ok) {
    throw new Error(`Stability gagal (${res.status}): ${await res.text()}`);
  }
  return saveBuffer(Buffer.from(await res.arrayBuffer()), '.png');
}

const PROVIDERS = {
  openai: generateWithOpenAI,
  stability: generateWithStability,
};

// ---------------------------------------------------------------------------
// API publik
// ---------------------------------------------------------------------------

/**
 * Buat ilustrasi dari deskripsi.
 *
 * @param {string} description Prompt dari pengguna.
 * @returns {Promise<string>} URL relatif gambar hasil.
 */
async function generateIllustration(description) {
  const prompt = (description || 'kenangan').toString().trim();

  const key = process.env.AI_IMAGE_API_KEY;
  const providerName = (process.env.AI_IMAGE_PROVIDER || 'openai').toLowerCase();
  const provider = PROVIDERS[providerName];

  if (key && provider) {
    try {
      return await provider(prompt);
    } catch (err) {
      // Jangan gagalkan permintaan pengguna: turun ke cadangan lokal.
      console.error('[aiService] AI asli gagal, memakai cadangan lokal:', err.message);
    }
  }

  return saveBuffer(buildGradientPng(prompt), '.png');
}

module.exports = { generateIllustration };
