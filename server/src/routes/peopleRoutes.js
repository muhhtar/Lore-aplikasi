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
    avatarUrl: row.avatar_url,
    memoryCount: row.memory_count,
  };
}

/** GET /api/people */
router.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM people WHERE user_id = ? ORDER BY name',
      [req.userId]
    );
    res.json({ people: rows.map(toEntity) });
  } catch (err) {
    next(err);
  }
});

/** POST /api/people */
router.post('/', async (req, res, next) => {
  try {
    const { name, avatarUrl } = req.body || {};
    if (!name) return res.status(400).json({ error: 'Nama orang wajib diisi' });

    const id = uuid();
    await pool.query(
      'INSERT INTO people (id, user_id, name, avatar_url) VALUES (?, ?, ?, ?)',
      [id, req.userId, name, avatarUrl || null]
    );
    const [rows] = await pool.query('SELECT * FROM people WHERE id = ?', [id]);
    res.status(201).json({ person: toEntity(rows[0]) });
  } catch (err) {
    next(err);
  }
});

/** PUT /api/people/:id */
router.put('/:id', async (req, res, next) => {
  try {
    const [existing] = await pool.query(
      'SELECT * FROM people WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (existing.length === 0) return res.status(404).json({ error: 'Orang tidak ditemukan' });

    const { name, avatarUrl } = req.body || {};
    await pool.query(
      'UPDATE people SET name = ?, avatar_url = ? WHERE id = ? AND user_id = ?',
      [name ?? existing[0].name, avatarUrl ?? existing[0].avatar_url, req.params.id, req.userId]
    );
    const [rows] = await pool.query('SELECT * FROM people WHERE id = ?', [req.params.id]);
    res.json({ person: toEntity(rows[0]) });
  } catch (err) {
    next(err);
  }
});

/** DELETE /api/people/:id */
router.delete('/:id', async (req, res, next) => {
  try {
    const [result] = await pool.query(
      'DELETE FROM people WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Orang tidak ditemukan' });
    }
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
