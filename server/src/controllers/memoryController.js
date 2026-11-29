const { v4: uuid } = require('uuid');
const pool = require('../config/db');
const { removeUploadedFile } = require('../utils/file');

const IMAGE_SOURCES = ['foto_asli', 'ilustrasi_ai'];

/**
 * Normalisasi `imageSource` dari klien.
 *
 * Flutter mengirim nama enum Dart (`fotoAsli` / `ilustrasiAi`), sedangkan
 * kolom DB memakai snake_case (`foto_asli` / `ilustrasi_ai`). Tanpa ini,
 * INSERT gagal: "Data truncated for column 'image_source'".
 */
function normalizeImageSource(value) {
  if (!value) return 'foto_asli';
  if (IMAGE_SOURCES.includes(value)) return value;
  const snake = String(value)
    .replace(/([a-z0-9])([A-Z])/g, '$1_$2')
    .toLowerCase();
  return IMAGE_SOURCES.includes(snake) ? snake : 'foto_asli';
}

/**
 * Ambil file dari request.
 *
 * Route memakai `upload.fields([{name:'image'},{name:'audio'}])`, sehingga
 * file berada di `req.files` (bukan `req.file`). `req.file` tetap didukung
 * bila suatu saat route berubah ke `upload.single()`.
 */
function getUploadedFiles(req) {
  const files = req.files || {};
  const image = (files.image && files.image[0]) || req.file || null;
  const audio = (files.audio && files.audio[0]) || null;
  return { image, audio };
}

/** Ubah baris memory + pivot ter-load menjadi bentuk entity Flutter. */
function toMemoryEntity(row, personIds, albumIds) {
  return {
    id: row.id,
    title: row.title,
    content: row.content,
    audioUrl: row.audio_url,
    audioDurationSec: row.audio_duration_sec,
    date: row.memory_date, // 'YYYY-MM-DD'
    isApproximate: !!row.is_approximate,
    mood: row.mood,
    imageSource: row.image_source,
    imageUrl: row.image_url,
    personIds,
    albumIds,
    place: row.place,
    isDraft: !!row.is_draft,
    createdAt: row.created_at,
  };
}

/** Load personIds & albumIds untuk sekumpulan memory. */
async function loadPivots(memoryIds) {
  const personMap = new Map();
  const albumMap = new Map();
  if (memoryIds.length === 0) return { personMap, albumMap };

  const [mp] = await pool.query(
    'SELECT memory_id, person_id FROM memory_people WHERE memory_id IN (?)',
    [memoryIds]
  );
  const [ma] = await pool.query(
    'SELECT memory_id, album_id FROM memory_albums WHERE memory_id IN (?)',
    [memoryIds]
  );
  for (const r of mp) {
    if (!personMap.has(r.memory_id)) personMap.set(r.memory_id, []);
    personMap.get(r.memory_id).push(r.person_id);
  }
  for (const r of ma) {
    if (!albumMap.has(r.memory_id)) albumMap.set(r.memory_id, []);
    albumMap.get(r.memory_id).push(r.album_id);
  }
  return { personMap, albumMap };
}

/** Tulis ulang pivot many-to-many + sinkronkan memory_count. */
async function savePivots(memoryId, userId, personIds, albumIds) {
  await pool.query('DELETE FROM memory_people WHERE memory_id = ?', [memoryId]);
  await pool.query('DELETE FROM memory_albums WHERE memory_id = ?', [memoryId]);

  if (personIds.length > 0) {
    await pool.query(
      'INSERT INTO memory_people (memory_id, person_id) VALUES ?',
      [personIds.map((pid) => [memoryId, pid])]
    );
  }
  if (albumIds.length > 0) {
    await pool.query(
      'INSERT INTO memory_albums (memory_id, album_id) VALUES ?',
      [albumIds.map((aid) => [memoryId, aid])]
    );
  }

  // Pertahankan counter denormalisasi.
  await pool.query(
    `UPDATE people SET memory_count =
       (SELECT COUNT(*) FROM memory_people WHERE person_id = people.id)
     WHERE user_id = ?`,
    [userId]
  );
  await pool.query(
    `UPDATE albums SET memory_count =
       (SELECT COUNT(*) FROM memory_albums WHERE album_id = albums.id)
     WHERE user_id = ?`,
    [userId]
  );
}

/** Parse field JSON/array dari body multipart. */
function parseList(value) {
  if (!value) return [];
  if (Array.isArray(value)) return value.map(String);
  try {
    const parsed = JSON.parse(value);
    return Array.isArray(parsed) ? parsed.map(String) : [];
  } catch {
    return [];
  }
}

/** GET /api/memories?albumId=&mood= */
async function listMemories(req, res, next) {
  try {
    const { albumId, mood } = req.query;
    let rows;

    if (albumId) {
      [rows] = await pool.query(
        `SELECT m.* FROM memories m
         JOIN memory_albums ma ON ma.memory_id = m.id
         WHERE m.user_id = ? AND ma.album_id = ?
         ORDER BY m.memory_date DESC`,
        [req.userId, String(albumId)]
      );
    } else if (mood) {
      [rows] = await pool.query(
        'SELECT * FROM memories WHERE user_id = ? AND mood = ? ORDER BY memory_date DESC',
        [req.userId, String(mood)]
      );
    } else {
      [rows] = await pool.query(
        'SELECT * FROM memories WHERE user_id = ? ORDER BY memory_date DESC',
        [req.userId]
      );
    }

    const { personMap, albumMap } = await loadPivots(rows.map((r) => r.id));
    res.json({
      memories: rows.map((r) =>
        toMemoryEntity(r, personMap.get(r.id) || [], albumMap.get(r.id) || [])
      ),
    });
  } catch (err) {
    next(err);
  }
}

/** GET /api/memories/:id */
async function getMemory(req, res, next) {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM memories WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (rows.length === 0) return res.status(404).json({ error: 'Kenangan tidak ditemukan' });

    const { personMap, albumMap } = await loadPivots([rows[0].id]);
    res.json({
      memory: toMemoryEntity(
        rows[0],
        personMap.get(rows[0].id) || [],
        albumMap.get(rows[0].id) || []
      ),
    });
  } catch (err) {
    next(err);
  }
}

/** POST /api/memories (multipart: fields + file `image` + file `audio`) */
async function createMemory(req, res, next) {
  try {
    const b = req.body || {};
    if (!b.title || !b.content) {
      return res.status(400).json({ error: 'Judul dan isi kenangan wajib diisi' });
    }

    const id = uuid();
    const { image, audio } = getUploadedFiles(req);
    const imageUrl = image ? `/uploads/${image.filename}` : b.imageUrl || null;
    // Rekaman yang diunggah menjadi file; URL dari klien dipakai sebagai cadangan.
    const audioUrl = audio ? `/uploads/${audio.filename}` : b.audioUrl || null;

    await pool.query(
      `INSERT INTO memories
         (id, user_id, title, content, audio_url, audio_duration_sec,
          memory_date, is_approximate, mood, image_source, image_url,
          place, is_draft)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        id,
        req.userId,
        b.title,
        b.content,
        audioUrl,
        b.audioDurationSec ? Number(b.audioDurationSec) : null,
        b.date || new Date().toISOString().slice(0, 10),
        b.isApproximate === 'true' || b.isApproximate === true ? 1 : 0,
        b.mood || 'hangat',
        normalizeImageSource(b.imageSource),
        imageUrl,
        b.place || null,
        b.isDraft === 'true' || b.isDraft === true ? 1 : 0,
      ]
    );

    await savePivots(id, req.userId, parseList(b.personIds), parseList(b.albumIds));

    const [rows] = await pool.query('SELECT * FROM memories WHERE id = ?', [id]);
    const { personMap, albumMap } = await loadPivots([id]);
    res.status(201).json({
      memory: toMemoryEntity(rows[0], personMap.get(id) || [], albumMap.get(id) || []),
    });
  } catch (err) {
    next(err);
  }
}

/** PUT /api/memories/:id (juga bisa multipart bila ada file baru) */
async function updateMemory(req, res, next) {
  try {
    const [existing] = await pool.query(
      'SELECT * FROM memories WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (existing.length === 0) {
      return res.status(404).json({ error: 'Kenangan tidak ditemukan' });
    }

    const old = existing[0];
    const b = req.body || {};
    const { image, audio } = getUploadedFiles(req);

    // File baru menggantikan yang lama (lama dihapus dari disk).
    const imageUrl = image ? `/uploads/${image.filename}` : b.imageUrl ?? old.image_url;
    if (image && old.image_url) removeUploadedFile(old.image_url);

    const audioUrl = audio ? `/uploads/${audio.filename}` : b.audioUrl ?? old.audio_url;
    if (audio && old.audio_url) removeUploadedFile(old.audio_url);

    await pool.query(
      `UPDATE memories SET
         title = ?, content = ?, audio_url = ?, audio_duration_sec = ?,
         memory_date = ?, is_approximate = ?, mood = ?, image_source = ?,
         image_url = ?, place = ?, is_draft = ?
       WHERE id = ? AND user_id = ?`,
      [
        b.title ?? old.title,
        b.content ?? old.content,
        audioUrl,
        b.audioDurationSec ? Number(b.audioDurationSec) : old.audio_duration_sec,
        b.date ?? old.memory_date,
        b.isApproximate !== undefined
          ? b.isApproximate === 'true' || b.isApproximate === true
          : old.is_approximate,
        b.mood ?? old.mood,
        b.imageSource !== undefined
          ? normalizeImageSource(b.imageSource)
          : old.image_source,
        imageUrl,
        b.place ?? old.place,
        b.isDraft !== undefined
          ? b.isDraft === 'true' || b.isDraft === true
          : old.is_draft,
        req.params.id,
        req.userId,
      ]
    );

    // Pivot hanya diubah bila field-nya dikirim.
    let personIds;
    let albumIds;
    if (b.personIds !== undefined || b.albumIds !== undefined) {
      const [cur] = await pool.query(
        'SELECT person_id FROM memory_people WHERE memory_id = ?',
        [req.params.id]
      );
      const [curA] = await pool.query(
        'SELECT album_id FROM memory_albums WHERE memory_id = ?',
        [req.params.id]
      );
      personIds =
        b.personIds !== undefined ? parseList(b.personIds) : cur.map((r) => r.person_id);
      albumIds =
        b.albumIds !== undefined ? parseList(b.albumIds) : curA.map((r) => r.album_id);
      await savePivots(req.params.id, req.userId, personIds, albumIds);
    } else {
      const { personMap, albumMap } = await loadPivots([req.params.id]);
      personIds = personMap.get(req.params.id) || [];
      albumIds = albumMap.get(req.params.id) || [];
    }

    const [rows] = await pool.query('SELECT * FROM memories WHERE id = ?', [req.params.id]);
    res.json({
      memory: toMemoryEntity(rows[0], personIds, albumIds),
    });
  } catch (err) {
    next(err);
  }
}

/** DELETE /api/memories/:id */
async function deleteMemory(req, res, next) {
  try {
    const [rows] = await pool.query(
      'SELECT image_url FROM memories WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (rows.length === 0) return res.status(404).json({ error: 'Kenangan tidak ditemukan' });

    await pool.query('DELETE FROM memories WHERE id = ? AND user_id = ?', [
      req.params.id,
      req.userId,
    ]);
    removeUploadedFile(rows[0].image_url);

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  listMemories,
  getMemory,
  createMemory,
  updateMemory,
  deleteMemory,
};
