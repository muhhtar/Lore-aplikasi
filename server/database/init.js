/**
 * Inisialisasi database: buat koneksi tanpa DB, buat DB `lore_db`,
 * lalu jalankan seluruh perintah di schema.sql (split per statement).
 *
 * Pakai: npm run db:init
 */
require('dotenv').config();
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

(async () => {
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST || 'localhost',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    multipleStatements: true,
  });

  const schemaPath = path.join(__dirname, 'schema.sql');
  const sql = fs.readFileSync(schemaPath, 'utf8');

  console.log('Menerapkan schema.sql ...');
  await conn.query(sql);
  console.log('✅ Database lore_db siap.');

  await conn.end();
})().catch((err) => {
  console.error('❌ Gagal inisialisasi database:', err.message);
  process.exit(1);
});
