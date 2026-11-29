const express = require('express');
const pool = require('../config/db');
const { requireAuth } = require('../middleware/auth');

const router = express.Router();
router.use(requireAuth);

function toEntity(row) {
  return {
    reminderEnabled: !!row.reminder_enabled,
    reminderTime: String(row.reminder_time).slice(0, 5), // 'HH:mm'
    biometricEnabled: !!row.biometric_enabled,
    themeMode: row.theme_mode,
    favoriteIllustrationStyle: row.favorite_illustration_style,
    dailyIllustrationUsed: row.daily_illustration_used,
    dailyIllustrationLimit: row.daily_illustration_limit,
  };
}

/** GET /api/settings */
router.get('/', async (req, res, next) => {
  try {
    let [rows] = await pool.query('SELECT * FROM user_settings WHERE user_id = ?', [req.userId]);
    if (rows.length === 0) {
      await pool.query('INSERT INTO user_settings (user_id) VALUES (?)', [req.userId]);
      [rows] = await pool.query('SELECT * FROM user_settings WHERE user_id = ?', [req.userId]);
    }
    res.json({ settings: toEntity(rows[0]) });
  } catch (err) {
    next(err);
  }
});

/** PUT /api/settings */
router.put('/', async (req, res, next) => {
  try {
    const b = req.body || {};
    const fields = {
      reminder_enabled: b.reminderEnabled,
      reminder_time: b.reminderTime,
      biometric_enabled: b.biometricEnabled,
      theme_mode: b.themeMode,
      favorite_illustration_style: b.favoriteIllustrationStyle,
      daily_illustration_used: b.dailyIllustrationUsed,
      daily_illustration_limit: b.dailyIllustrationLimit,
    };

    const sets = [];
    const values = [];
    for (const [col, val] of Object.entries(fields)) {
      if (val === undefined) continue;
      sets.push(`${col} = ?`);
      values.push(typeof val === 'boolean' ? (val ? 1 : 0) : val);
    }

    if (sets.length > 0) {
      values.push(req.userId);
      await pool.query(
        `UPDATE user_settings SET ${sets.join(', ')} WHERE user_id = ?`,
        values
      );
    } else {
      // Pastikan baris ada.
      await pool.query(
        'INSERT IGNORE INTO user_settings (user_id) VALUES (?)',
        [req.userId]
      );
    }

    const [rows] = await pool.query('SELECT * FROM user_settings WHERE user_id = ?', [req.userId]);
    res.json({ settings: toEntity(rows[0]) });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
