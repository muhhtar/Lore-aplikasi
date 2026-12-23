/**
 * Migrasi fitur: edit profil (avatar) + mutualan (teman & cerita).
 *
 * Aman dijalankan berulang kali (idempotent):
 * - Kolom & tabel baru hanya dibuat bila belum ada.
 * - Data lama tidak dihapus.
 *
 * Pakai: npm run db:migrate
 */
require('dotenv').config();
const mysql = require('mysql2/promise');

/** Cek apakah kolom sudah ada di tabel. */
async function hasColumn(conn, table, column, dbName) {
  const [rows] = await conn.query(
    `SELECT COUNT(*) AS n FROM information_schema.columns
     WHERE table_schema = ? AND table_name = ? AND column_name = ?`,
    [dbName, table, column]
  );
  return rows[0].n > 0;
}

(async () => {
  const dbName = process.env.DB_NAME || 'lore_db';
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST || 'localhost',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: dbName,
    multipleStatements: true,
  });

  console.log(`Migrasi database ${dbName} ...`);

  // ── Kolom avatar pada users ───────────────────────────────
  if (!(await hasColumn(conn, 'users', 'avatar_url', dbName))) {
    await conn.query('ALTER TABLE users ADD COLUMN avatar_url VARCHAR(512) NULL');
    console.log('✓ users.avatar_url ditambahkan');
  } else {
    console.log('· users.avatar_url sudah ada');
  }

  // ── Tabel-tabel sosial ────────────────────────────────────
  const statements = [
    `CREATE TABLE IF NOT EXISTS friendships (
       id           CHAR(36) PRIMARY KEY,
       requester_id CHAR(36) NOT NULL,
       addressee_id CHAR(36) NOT NULL,
       status       ENUM('pending','accepted','rejected') NOT NULL DEFAULT 'pending',
       created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
       updated_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
                    ON UPDATE CURRENT_TIMESTAMP,
       UNIQUE KEY uq_friendship_pair (requester_id, addressee_id),
       INDEX idx_friendship_addressee (addressee_id, status),
       CONSTRAINT fk_friend_requester FOREIGN KEY (requester_id)
         REFERENCES users(id) ON DELETE CASCADE,
       CONSTRAINT fk_friend_addressee FOREIGN KEY (addressee_id)
         REFERENCES users(id) ON DELETE CASCADE
     )`,
    `CREATE TABLE IF NOT EXISTS shared_stories (
       id         CHAR(36)     PRIMARY KEY,
       user_id    CHAR(36)     NOT NULL,
       body       TEXT         NOT NULL,
       image_url  VARCHAR(512) NULL,
       created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
       INDEX idx_stories_user_created (user_id, created_at DESC),
       CONSTRAINT fk_story_user FOREIGN KEY (user_id)
         REFERENCES users(id) ON DELETE CASCADE
     )`,
    `CREATE TABLE IF NOT EXISTS story_likes (
       story_id   CHAR(36) NOT NULL,
       user_id    CHAR(36) NOT NULL,
       created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
       PRIMARY KEY (story_id, user_id),
       CONSTRAINT fk_like_story FOREIGN KEY (story_id)
         REFERENCES shared_stories(id) ON DELETE CASCADE,
       CONSTRAINT fk_like_user FOREIGN KEY (user_id)
         REFERENCES users(id) ON DELETE CASCADE
     )`,
    `CREATE TABLE IF NOT EXISTS story_comments (
       id         CHAR(36)  PRIMARY KEY,
       story_id   CHAR(36)  NOT NULL,
       user_id    CHAR(36)  NOT NULL,
       body       TEXT      NOT NULL,
       created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
       INDEX idx_comments_story (story_id, created_at),
       CONSTRAINT fk_comment_story FOREIGN KEY (story_id)
         REFERENCES shared_stories(id) ON DELETE CASCADE,
       CONSTRAINT fk_comment_user FOREIGN KEY (user_id)
         REFERENCES users(id) ON DELETE CASCADE
     )`,
  ];

  for (const sql of statements) {
    await conn.query(sql);
  }
  console.log('✓ Tabel friendships, shared_stories, story_likes, story_comments siap');

  await conn.end();
  console.log('✅ Migrasi selesai.');
})().catch((err) => {
  console.error('❌ Migrasi gagal:', err.message);
  process.exit(1);
});
