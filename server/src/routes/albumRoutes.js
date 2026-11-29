const express = require('express');
const { v4: uuid } = require('uuid');
const pool = require('../config/db');
const { requireAuth } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth);

function toEntity(row) {
  return {
    id: row.id,
    name: row.name,
    coverUrl: row.cover_url,
    memoryCount: row.memory_count,
  };
}

/** GET /api/albums */
router.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM albums WHERE user_id = ? ORDER BY name',
      [req.userId]
    );
    res.json({ albums: rows.map(toEntity) });
  } catch (err) {
    next(err);
  }
});

/** POST /api/albums */
router.post('/', async (req, res, next) => {
  try {
    const { name, coverUrl } = req.body || {};
    if (!name) return res.status(400).json({ error: 'Nama album wajib diisi' });

    const id = uuid();
    await pool.query(
      'INSERT INTO albums (id, user_id, name, cover_url) VALUES (?, ?, ?, ?)',
      [id, req.userId, name, coverUrl || null]
    );
    const [rows] = await pool.query('SELECT * FROM albums WHERE id = ?', [id]);
    res.status(201).json({ album: toEntity(rows[0]) });
  } catch (err) {
    next(err);
  }
});

/** PUT /api/albums/:id */
router.put('/:id', async (req, res, next) => {
  try {
    const [existing] = await pool.query(
      'SELECT * FROM albums WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (existing.length === 0) return res.status(404).json({ error: 'Album tidak ditemukan' });

    const { name, coverUrl } = req.body || {};
    await pool.query(
      'UPDATE albums SET name = ?, cover_url = ? WHERE id = ? AND user_id = ?',
      [name ?? existing[0].name, coverUrl ?? existing[0].cover_url, req.params.id, req.userId]
    );
    const [rows] = await pool.query('SELECT * FROM albums WHERE id = ?', [req.params.id]);
    res.json({ album: toEntity(rows[0]) });
  } catch (err) {
    next(err);
  }
});

/** DELETE /api/albums/:id */
router.delete('/:id', async (req, res, next) => {
  try {
    const [result] = await pool.query(
      'DELETE FROM albums WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Album tidak ditemukan' });
    }
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
