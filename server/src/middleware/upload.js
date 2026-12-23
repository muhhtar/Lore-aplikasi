/** Konfigurasi multer: upload foto & audio ke /uploads dengan nama unik. */
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const multer = require('multer');

const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');
fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const IMAGE_TYPES = {
  'image/jpeg': '.jpg',
  'image/png': '.png',
  'image/webp': '.webp',
};

const AUDIO_TYPES = {
  'audio/mp4': '.m4a',
  'audio/m4a': '.m4a',
  'audio/x-m4a': '.m4a',
  'audio/aac': '.m4a',
  'audio/mpeg': '.mp3',
  'audio/mp3': '.mp3',
  'audio/webm': '.webm',
  'audio/ogg': '.ogg',
  'audio/wav': '.wav',
  'audio/x-wav': '.wav',
};

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, UPLOAD_DIR),
  filename: (req, file, cb) => {
    const ext =
      IMAGE_TYPES[file.mimetype] ||
      AUDIO_TYPES[file.mimetype] ||
      path.extname(file.originalname || '') ||
      (file.fieldname === 'audio' ? '.m4a' : '.bin');
    const name = `${Date.now()}_${crypto.randomBytes(6).toString('hex')}${ext}`;
    cb(null, name);
  },
});

/**
 * Terima field `image` (foto/ilustrasi) dan `audio` (rekaman) sekaligus.
 *
 * Untuk field `audio`, klien mobile kadang mengirim mimetype generik
 * (`application/octet-stream`) karena encoder AAC tidak selalu melaporkan
 * `audio/mp4`. Kita terima berdasarkan nama field + ekstensi agar rekaman
 * tetap bisa diunggah.
 */
function fileFilter(req, file, cb) {
  const ext = path.extname(file.originalname || '').toLowerCase();
  const audioExts = ['.m4a', '.mp3', '.aac', '.webm', '.ogg', '.wav'];

  if (IMAGE_TYPES[file.mimetype]) return cb(null, true);
  if (AUDIO_TYPES[file.mimetype]) return cb(null, true);

  // Toleransi: rekaman dari perangkat sering datang tanpa mimetype yang tepat.
  if (file.fieldname === 'audio' && audioExts.includes(ext)) return cb(null, true);
  if (
    file.fieldname === 'audio' &&
    (file.mimetype === 'application/octet-stream' || !file.mimetype)
  ) {
    return cb(null, true);
  }

  cb(new Error(`Tipe file tidak didukung: ${file.mimetype}`));
}

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 60 * 1024 * 1024 }, // 60 MB total per file
});

module.exports = { upload, IMAGE_TYPES, AUDIO_TYPES };
