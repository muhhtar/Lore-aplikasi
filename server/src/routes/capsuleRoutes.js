const express = require('express');
const { v4: uuid } = require('uuid');
const pool = require('../config/db');
const { requireAuth } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth);

async function loadMemoryIds(capsuleId) {
  const [rows] = await pool.query(
    'SELECT memory_id FROM capsule_memories WHERE capsule_id = ?',
    [capsuleId]
  );
  return rows.map((r) => r.memory_id);
}

function toEntity(row, memoryIds) {
  return {
    id: row.id,
    title: row.title,
    openDate: row.open_date,
    isLocked: !!row.is_locked,
    memoryIds,
    letterText: row.letter_text || '',
  };
}

/** GET /api/capsules */
router.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM capsules WHERE user_id = ? ORDER BY open_date',
      [req.userId]
    );
    const capsules = [];
    for (const row of rows) {
      capsules.push(toEntity(row, await loadMemoryIds(row.id)));
    }
    res.json({ capsules });
  } catch (err) {
    next(err);
  }
});

/** POST /api/capsules */
router.post('/', async (req, res, next) => {
  try {
    const { title, openDate, letterText, memoryIds } = req.body || {};
    if (!title || !openDate) {
      return res.status(400).json({ error: 'Judul dan tanggal buka wajib diisi' });
    }

    const id = uuid();
    await pool.query(
      'INSERT INTO capsules (id, user_id, title, open_date, letter_text) VALUES (?, ?, ?, ?, ?)',
      [id, req.userId, title, openDate, letterText || null]
    );

    if (Array.isArray(memoryIds) && memoryIds.length > 0) {
      await pool.query(
        'INSERT INTO capsule_memories (capsule_id, memory_id) VALUES ?',
        [memoryIds.map((mid) => [id, String(mid)])]
      );
    }

    const [rows] = await pool.query('SELECT * FROM capsules WHERE id = ?', [id]);
    res.status(201).json({ capsule: toEntity(rows[0], (memoryIds || []).map(String)) });
  } catch (err) {
    next(err);
  }
});

/** PUT /api/capsules/:id — buka kapsul / ubah isi. */
router.put('/:id', async (req, res, next) => {
  try {
    const [existing] = await pool.query(
      'SELECT * FROM capsules WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ error: 'Kapsul tidak ditemukan' });
    }
    const old = existing[0];
    const { title, openDate, isLocked, letterText, memoryIds } = req.body || {};

    await pool.query(
      'UPDATE capsules SET title = ?, open_date = ?, is_locked = ?, letter_text = ? WHERE id = ? AND user_id = ?',
      [
        title ?? old.title,
        openDate ?? old.open_date,
        isLocked !== undefined ? (isLocked ? 1 : 0) : old.is_locked,
        letterText ?? old.letter_text,
        req.params.id,
        req.userId,
      ]
    );

    let ids;
    if (Array.isArray(memoryIds)) {
      await pool.query('DELETE FROM capsule_memories WHERE capsule_id = ?', [req.params.id]);
      if (memoryIds.length > 0) {
        await pool.query(
          'INSERT INTO capsule_memories (capsule_id, memory_id) VALUES ?',
          [memoryIds.map((mid) => [req.params.id, String(mid)])]
        );
      }
      ids = memoryIds.map(String);
    } else {
      ids = await loadMemoryIds(req.params.id);
    }

    const [rows] = await pool.query('SELECT * FROM capsules WHERE id = ?', [req.params.id]);
    res.json({ capsule: toEntity(rows[0], ids) });
  } catch (err) {
    next(err);
  }
});

/** DELETE /api/capsules/:id */
router.delete('/:id', async (req, res, next) => {
  try {
    const [result] = await pool.query(
      'DELETE FROM capsules WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Kapsul tidak ditemukan' });
    }
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
