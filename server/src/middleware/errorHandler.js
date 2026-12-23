/** Error handler global — selalu response JSON { error }. */
const multer = require('multer');

function errorHandler(err, req, res, next) {
  // Error multer (file terlalu besar, tipe salah).
  if (err.code === 'LIMIT_FILE_SIZE') {
    return res.status(413).json({ error: 'Ukuran file melebihi batas' });
  }
  if (err instanceof multer.MulterError) {
    return res.status(400).json({ error: err.message });
  }

  console.error('[ERROR]', err);
  const status = err.status || 500;
  res.status(status).json({
    error: status === 500 ? 'Terjadi kesalahan pada server' : err.message,
  });
}

module.exports = errorHandler;
