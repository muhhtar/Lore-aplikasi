/** Entry point: koneksi DB + start Express. */
require('dotenv').config();
const app = require('./app');
const pool = require('./config/db');

const PORT = process.env.PORT || 3000;

(async () => {
  try {
    // Verifikasi koneksi DB sebelum listen.
    const conn = await pool.getConnection();
    await conn.ping();
    conn.release();
    console.log('✅ Terhubung ke MySQL:', process.env.DB_NAME || 'lore_db');
  } catch (err) {
    console.error('❌ Gagal terhubung ke MySQL:', err.message);
    process.exit(1);
  }

  app.listen(PORT, () => {
    console.log(`🚀 Lore API berjalan di http://localhost:${PORT}`);
  });
})();
