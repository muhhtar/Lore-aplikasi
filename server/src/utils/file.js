/** Util: hapus file upload bila operasi terkait gagal. */
const fs = require('fs');
const path = require('path');

const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');

/** Hapus file berdasarkan nama (aman bila tidak ada). */
function removeUploadedFile(url) {
  if (!url) return;
  const name = url.split('/').pop();
  if (!name) return;
  fs.rm(path.join(UPLOAD_DIR, name), { force: true }, () => {});
}

module.exports = { removeUploadedFile };
