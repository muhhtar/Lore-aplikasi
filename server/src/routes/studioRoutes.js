const express = require('express');
const pool = require('../config/db');
const { requireAuth } = require('../middleware/auth');
const { generateIllustration } = require('../services/aiService');

const router = express.Router();
router.use(requireAuth);

/**
 * POST /api/studio/illustration
 * Body: { description: string }
 * → { illustrationUrl, imageSource: 'ilustrasi_ai', remaining }
 *
 * Mock: gambar PNG lokal dibuat dari deskripsi (seed warna).
 * Ganti isi generateIllustration() dengan API AI asli nanti.
 */
router.post('/illustration', async (req, res, next) => {
  try {
    const { description } = req.body || {};
    if (!description || !String(description).trim()) {
      return res.status(400).json({ error: 'Deskripsi ilustrasi wajib diisi' });
    }

    // Cek kuota harian dari settings user.
    const [rows] = await pool.query(
      'SELECT daily_illustration_used, daily_illustration_limit FROM user_settings WHERE user_id = ?',
      [req.userId]
    );
    const used = rows[0]?.daily_illustration_used ?? 0;
    const limit = rows[0]?.daily_illustration_limit ?? 5;
    if (used >= limit) {
      return res.status(429).json({ error: 'Kuota ilustrasi hari ini habis' });
    }

    const url = await generateIllustration(String(description));

    await pool.query(
      'UPDATE user_settings SET daily_illustration_used = daily_illustration_used + 1 WHERE user_id = ?',
      [req.userId]
    );

    res.status(201).json({
      illustrationUrl: url,
      imageSource: 'ilustrasi_ai',
      remaining: limit - used - 1,
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
