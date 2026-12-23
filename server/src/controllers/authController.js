const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { v4: uuid } = require('uuid');
const pool = require('../config/db');
const { removeUploadedFile } = require('../utils/file');

function signToken(userId) {
  return jwt.sign({ sub: userId }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });
}

function toUserRow(row) {
  return {
    id: row.id,
    email: row.email,
    displayName: row.display_name,
    avatarUrl: row.avatar_url,
  };
}

/** Bentuk user publik (untuk pencarian teman) — tanpa email lengkap. */
function toPublicUser(row) {
  return {
    id: row.id,
    email: row.email,
    displayName: row.display_name,
    avatarUrl: row.avatar_url,
  };
}

/** POST /api/auth/register */
async function register(req, res, next) {
  try {
    const { email, password, displayName } = req.body || {};

    if (!email || !password) {
      return res.status(400).json({ error: 'Email dan password wajib diisi' });
    }
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
      return res.status(400).json({ error: 'Format email tidak valid' });
    }
    if (String(password).length < 6) {
      return res.status(400).json({ error: 'Kata sandi minimal 6 karakter' });
    }

    const normalized = String(email).trim().toLowerCase();

    const [existing] = await pool.query('SELECT id FROM users WHERE email = ?', [normalized]);
    if (existing.length > 0) {
      return res.status(409).json({ error: 'Email sudah terdaftar' });
    }

    const id = uuid();
    const hash = await bcrypt.hash(String(password), 10);

    await pool.query(
      'INSERT INTO users (id, email, password_hash, display_name) VALUES (?, ?, ?, ?)',
      [id, normalized, hash, displayName || null]
    );

    // Buat baris settings default + sesi.
    await pool.query('INSERT INTO user_settings (user_id) VALUES (?)', [id]);

    const token = signToken(id);
    res.status(201).json({
      token,
      user: { id, email: normalized, displayName: displayName || null },
    });
  } catch (err) {
    next(err);
  }
}

/** POST /api/auth/login */
async function login(req, res, next) {
  try {
    const { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ error: 'Email dan password wajib diisi' });
    }

    const normalized = String(email).trim().toLowerCase();
    const [rows] = await pool.query('SELECT * FROM users WHERE email = ?', [normalized]);

    if (rows.length === 0) {
      return res.status(401).json({ error: 'Email belum terdaftar' });
    }

    const user = rows[0];
    const match = await bcrypt.compare(String(password), user.password_hash);
    if (!match) {
      return res.status(401).json({ error: 'Kata sandi salah' });
    }

    const token = signToken(user.id);
    res.json({ token, user: toUserRow(user) });
  } catch (err) {
    next(err);
  }
}

/** GET /api/auth/me */
async function me(req, res, next) {
  try {
    const [rows] = await pool.query(
      'SELECT id, email, display_name, avatar_url FROM users WHERE id = ?',
      [req.userId]
    );
    if (rows.length === 0) return res.status(404).json({ error: 'User tidak ditemukan' });
    res.json({ user: toUserRow(rows[0]) });
  } catch (err) {
    next(err);
  }
}

/** PUT /api/auth/profile — ubah nama tampilan. */
async function updateProfile(req, res, next) {
  try {
    const { displayName } = req.body || {};
    const name = displayName == null ? null : String(displayName).trim();

    if (name != null && name.length > 120) {
      return res.status(400).json({ error: 'Nama maksimal 120 karakter' });
    }

    await pool.query('UPDATE users SET display_name = ? WHERE id = ?', [
      name || null,
      req.userId,
    ]);

    const [rows] = await pool.query(
      'SELECT id, email, display_name, avatar_url FROM users WHERE id = ?',
      [req.userId]
    );
    res.json({ user: toUserRow(rows[0]) });
  } catch (err) {
    next(err);
  }
}

/** PUT /api/auth/password — ganti kata sandi (wajib sandi lama). */
async function updatePassword(req, res, next) {
  try {
    const { currentPassword, newPassword } = req.body || {};

    if (!currentPassword || !newPassword) {
      return res
        .status(400)
        .json({ error: 'Kata sandi lama dan baru wajib diisi' });
    }
    if (String(newPassword).length < 6) {
      return res.status(400).json({ error: 'Kata sandi baru minimal 6 karakter' });
    }

    const [rows] = await pool.query(
      'SELECT password_hash FROM users WHERE id = ?',
      [req.userId]
    );
    if (rows.length === 0) {
      return res.status(404).json({ error: 'User tidak ditemukan' });
    }

    const match = await bcrypt.compare(
      String(currentPassword),
      rows[0].password_hash
    );
    if (!match) {
      return res.status(401).json({ error: 'Kata sandi lama salah' });
    }

    const hash = await bcrypt.hash(String(newPassword), 10);
    await pool.query('UPDATE users SET password_hash = ? WHERE id = ?', [
      hash,
      req.userId,
    ]);

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}

/** POST /api/auth/avatar — unggah/ganti foto profil (multipart `avatar`). */
async function updateAvatar(req, res, next) {
  try {
    if (!req.files?.avatar?.[0]) {
      return res.status(400).json({ error: 'File foto tidak ditemukan' });
    }

    // Hapus avatar lama bila ada.
    const [rows] = await pool.query(
      'SELECT avatar_url FROM users WHERE id = ?',
      [req.userId]
    );
    const oldUrl = rows[0]?.avatar_url;

    const url = `/uploads/${req.files.avatar[0].filename}`;
    await pool.query('UPDATE users SET avatar_url = ? WHERE id = ?', [
      url,
      req.userId,
    ]);
    if (oldUrl) removeUploadedFile(oldUrl);

    const [updated] = await pool.query(
      'SELECT id, email, display_name, avatar_url FROM users WHERE id = ?',
      [req.userId]
    );
    res.json({ user: toUserRow(updated[0]) });
  } catch (err) {
    next(err);
  }
}

/** GET /api/auth/search?q= — cari pengguna lain untuk diajak berteman. */
async function searchUsers(req, res, next) {
  try {
    const q = String(req.query.q || '').trim();
    if (q.length < 2) {
      return res.json({ users: [] });
    }

    const like = `%${q}%`;
    const [rows] = await pool.query(
      `SELECT id, email, display_name, avatar_url
         FROM users
        WHERE id <> ?
          AND (email LIKE ? OR display_name LIKE ?)
        ORDER BY display_name IS NULL, display_name, email
        LIMIT 20`,
      [req.userId, like, like]
    );
    res.json({ users: rows.map(toPublicUser) });
  } catch (err) {
    next(err);
  }
}

/**
 * DELETE /api/auth/account
 * Hapus akun beserta seluruh data (FK ON DELETE CASCADE) + file upload.
 */
async function deleteAccount(req, res, next) {
  try {
    const userId = req.userId;

    // Kumpulkan file milik user sebelum barisnya dihapus.
    const [memories] = await pool.query(
      'SELECT image_url, audio_url FROM memories WHERE user_id = ?',
      [userId]
    );
    const [albums] = await pool.query(
      'SELECT cover_url FROM albums WHERE user_id = ?',
      [userId]
    );
    const [people] = await pool.query(
      'SELECT avatar_url FROM people WHERE user_id = ?',
      [userId]
    );

    const urls = [
      ...memories.flatMap((m) => [m.image_url, m.audio_url]),
      ...albums.map((a) => a.cover_url),
      ...people.map((p) => p.avatar_url),
    ];

    await pool.query('DELETE FROM users WHERE id = ?', [userId]);

    // File dihapus setelah DB sukses (gagal hapus file tidak fatal).
    urls.forEach(removeUploadedFile);

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  register,
  login,
  me,
  updateProfile,
  updatePassword,
  updateAvatar,
  searchUsers,
  deleteAccount,
};
