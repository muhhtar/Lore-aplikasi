const { v4: uuid } = require('uuid');
const pool = require('../config/db');
const { removeUploadedFile } = require('../utils/file');

/** Bentuk ringkas user untuk daftar teman / penulis cerita. */
function toUserBrief(row) {
  return {
    id: row.id,
    email: row.email,
    displayName: row.display_name,
    avatarUrl: row.avatar_url,
  };
}

/**
 * Pastikan dua user berteman (status accepted).
 * @returns {Promise<boolean>}
 */
async function areFriends(userA, userB) {
  const [rows] = await pool.query(
    `SELECT 1 FROM friendships
      WHERE status = 'accepted'
        AND ((requester_id = ? AND addressee_id = ?)
          OR (requester_id = ? AND addressee_id = ?))
      LIMIT 1`,
    [userA, userB, userB, userA]
  );
  return rows.length > 0;
}

/** Ambil id semua teman yang sudah accepted. */
async function friendIdsOf(userId) {
  const [rows] = await pool.query(
    `SELECT IF(requester_id = ?, addressee_id, requester_id) AS friend_id
       FROM friendships
      WHERE status = 'accepted'
        AND (requester_id = ? OR addressee_id = ?)`,
    [userId, userId, userId]
  );
  return rows.map((r) => r.friend_id);
}

// ── Endpoint: teman ─────────────────────────────────────────

/** GET /api/friends — daftar teman yang sudah berteman. */
async function listFriends(req, res, next) {
  try {
    const [rows] = await pool.query(
      `SELECT u.id, u.email, u.display_name, u.avatar_url, f.created_at
         FROM friendships f
         JOIN users u
           ON u.id = IF(f.requester_id = ?, f.addressee_id, f.requester_id)
        WHERE f.status = 'accepted'
          AND (f.requester_id = ? OR f.addressee_id = ?)
        ORDER BY u.display_name IS NULL, u.display_name, u.email`,
      [req.userId, req.userId, req.userId]
    );
    res.json({ friends: rows.map(toUserBrief) });
  } catch (err) {
    next(err);
  }
}

/** GET /api/friends/requests — permintaan masuk & keluar yang masih pending. */
async function listRequests(req, res, next) {
  try {
    const [incoming] = await pool.query(
      `SELECT f.id AS request_id, f.created_at,
              u.id, u.email, u.display_name, u.avatar_url
         FROM friendships f
         JOIN users u ON u.id = f.requester_id
        WHERE f.addressee_id = ? AND f.status = 'pending'
        ORDER BY f.created_at DESC`,
      [req.userId]
    );
    const [outgoing] = await pool.query(
      `SELECT f.id AS request_id, f.created_at,
              u.id, u.email, u.display_name, u.avatar_url
         FROM friendships f
         JOIN users u ON u.id = f.addressee_id
        WHERE f.requester_id = ? AND f.status = 'pending'
        ORDER BY f.created_at DESC`,
      [req.userId]
    );

    res.json({
      incoming: incoming.map((r) => ({
        requestId: r.request_id,
        user: toUserBrief(r),
        createdAt: r.created_at,
      })),
      outgoing: outgoing.map((r) => ({
        requestId: r.request_id,
        user: toUserBrief(r),
        createdAt: r.created_at,
      })),
    });
  } catch (err) {
    next(err);
  }
}

/** POST /api/friends/request — kirim permintaan berteman (body: { email }). */
async function sendRequest(req, res, next) {
  try {
    const email = String(req.body?.email || '').trim().toLowerCase();
    if (!email) return res.status(400).json({ error: 'Email wajib diisi' });

    const [targets] = await pool.query('SELECT id FROM users WHERE email = ?', [
      email,
    ]);
    if (targets.length === 0) {
      return res.status(404).json({ error: 'Pengguna dengan email itu tidak ditemukan' });
    }
    const targetId = targets[0].id;
    if (targetId === req.userId) {
      return res.status(400).json({ error: 'Tidak bisa menambahkan diri sendiri' });
    }

    // Sudah ada relasi? Periksa kedua arah.
    const [existing] = await pool.query(
      `SELECT id, status, requester_id FROM friendships
        WHERE (requester_id = ? AND addressee_id = ?)
           OR (requester_id = ? AND addressee_id = ?)`,
      [req.userId, targetId, targetId, req.userId]
    );

    if (existing.length > 0) {
      const rel = existing[0];
      if (rel.status === 'accepted') {
        return res.status(409).json({ error: 'Kalian sudah berteman' });
      }
      if (rel.status === 'pending') {
        return res.status(409).json({
          error:
            rel.requester_id === req.userId
              ? 'Permintaan sudah dikirim, menunggu jawaban'
              : 'Orang ini sudah mengirim permintaan kepadamu — terima di daftar permintaan',
        });
      }
      // Sebelumnya ditolak → izinkan kirim ulang dengan memperbarui baris.
      await pool.query(
        `UPDATE friendships SET requester_id = ?, addressee_id = ?, status = 'pending'
          WHERE id = ?`,
        [req.userId, targetId, rel.id]
      );
      return res.status(201).json({ requestId: rel.id, status: 'pending' });
    }

    const id = uuid();
    await pool.query(
      `INSERT INTO friendships (id, requester_id, addressee_id, status)
       VALUES (?, ?, ?, 'pending')`,
      [id, req.userId, targetId]
    );
    res.status(201).json({ requestId: id, status: 'pending' });
  } catch (err) {
    next(err);
  }
}

/** POST /api/friends/respond — terima/tolak permintaan (body: { requestId, accept }). */
async function respondRequest(req, res, next) {
  try {
    const { requestId, accept } = req.body || {};
    if (!requestId) return res.status(400).json({ error: 'requestId wajib diisi' });

    const [rows] = await pool.query(
      `SELECT id FROM friendships
        WHERE id = ? AND addressee_id = ? AND status = 'pending'`,
      [requestId, req.userId]
    );
    if (rows.length === 0) {
      return res.status(404).json({ error: 'Permintaan tidak ditemukan' });
    }

    await pool.query('UPDATE friendships SET status = ? WHERE id = ?', [
      accept ? 'accepted' : 'rejected',
      requestId,
    ]);
    res.json({ success: true, status: accept ? 'accepted' : 'rejected' });
  } catch (err) {
    next(err);
  }
}

/** DELETE /api/friends/:id — hapus teman atau batalkan permintaan. */
async function removeFriend(req, res, next) {
  try {
    const otherId = req.params.id;
    const [result] = await pool.query(
      `DELETE FROM friendships
        WHERE (requester_id = ? AND addressee_id = ?)
           OR (requester_id = ? AND addressee_id = ?)`,
      [req.userId, otherId, otherId, req.userId]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Relasi tidak ditemukan' });
    }
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}

// ── Endpoint: cerita (stories) ──────────────────────────────

/** Susun cerita + penulis + jumlah suka + komentar. */
async function buildStories(rows, viewerId) {
  if (rows.length === 0) return [];
  const ids = rows.map((r) => r.id);

  const [likes] = await pool.query(
    `SELECT story_id, COUNT(*) AS n,
            MAX(user_id = ?) AS liked_by_me
       FROM story_likes
      WHERE story_id IN (?)
      GROUP BY story_id`,
    [viewerId, ids]
  );
  const likeMap = new Map(
    likes.map((l) => [l.story_id, { count: l.n, likedByMe: !!l.liked_by_me }])
  );

  const [comments] = await pool.query(
    `SELECT c.id, c.story_id, c.body, c.created_at,
            u.id AS user_id, u.email, u.display_name, u.avatar_url
       FROM story_comments c
       JOIN users u ON u.id = c.user_id
      WHERE c.story_id IN (?)
      ORDER BY c.created_at ASC`,
    [ids]
  );
  const commentMap = new Map();
  for (const c of comments) {
    if (!commentMap.has(c.story_id)) commentMap.set(c.story_id, []);
    commentMap.get(c.story_id).push({
      id: c.id,
      body: c.body,
      createdAt: c.created_at,
      author: {
        id: c.user_id,
        email: c.email,
        displayName: c.display_name,
        avatarUrl: c.avatar_url,
      },
    });
  }

  return rows.map((r) => ({
    id: r.id,
    body: r.body,
    imageUrl: r.image_url,
    createdAt: r.created_at,
    author: {
      id: r.author_id,
      email: r.author_email,
      displayName: r.author_name,
      avatarUrl: r.author_avatar,
    },
    likeCount: likeMap.get(r.id)?.count ?? 0,
    likedByMe: likeMap.get(r.id)?.likedByMe ?? false,
    comments: commentMap.get(r.id) ?? [],
  }));
}

/** GET /api/social/feed — cerita dari diri sendiri + teman. */
async function feed(req, res, next) {
  try {
    const friends = await friendIdsOf(req.userId);
    const visible = [req.userId, ...friends];

    const [rows] = await pool.query(
      `SELECT s.id, s.body, s.image_url, s.created_at,
              u.id AS author_id, u.email AS author_email,
              u.display_name AS author_name, u.avatar_url AS author_avatar
         FROM shared_stories s
         JOIN users u ON u.id = s.user_id
        WHERE s.user_id IN (?)
        ORDER BY s.created_at DESC
        LIMIT 100`,
      [visible]
    );

    res.json({ stories: await buildStories(rows, req.userId) });
  } catch (err) {
    next(err);
  }
}

/** POST /api/social/stories — bagikan cerita (multipart `image` opsional). */
async function createStory(req, res, next) {
  try {
    const body = String(req.body?.body || '').trim();
    const file = req.files?.image?.[0] || null;

    if (!body && !file) {
      return res.status(400).json({ error: 'Cerita atau foto wajib diisi' });
    }

    const id = uuid();
    await pool.query(
      `INSERT INTO shared_stories (id, user_id, body, image_url)
       VALUES (?, ?, ?, ?)`,
      [id, req.userId, body || '', file ? `/uploads/${file.filename}` : null]
    );

    const [rows] = await pool.query(
      `SELECT s.id, s.body, s.image_url, s.created_at,
              u.id AS author_id, u.email AS author_email,
              u.display_name AS author_name, u.avatar_url AS author_avatar
         FROM shared_stories s
         JOIN users u ON u.id = s.user_id
        WHERE s.id = ?`,
      [id]
    );
    const [story] = await buildStories(rows, req.userId);
    res.status(201).json({ story });
  } catch (err) {
    next(err);
  }
}

/** DELETE /api/social/stories/:id — hapus cerita milik sendiri. */
async function deleteStory(req, res, next) {
  try {
    const [rows] = await pool.query(
      'SELECT image_url FROM shared_stories WHERE id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );
    if (rows.length === 0) {
      return res.status(404).json({ error: 'Cerita tidak ditemukan' });
    }

    await pool.query('DELETE FROM shared_stories WHERE id = ?', [req.params.id]);
    if (rows[0].image_url) removeUploadedFile(rows[0].image_url);

    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}

/**
 * Pastikan pemirsa boleh berinteraksi dengan cerita:
 * cerita milik sendiri, atau milik teman.
 */
async function canAccessStory(storyId, userId) {
  const [rows] = await pool.query(
    'SELECT user_id FROM shared_stories WHERE id = ?',
    [storyId]
  );
  if (rows.length === 0) return { ok: false, code: 404 };
  const owner = rows[0].user_id;
  if (owner === userId) return { ok: true, owner };
  if (await areFriends(userId, owner)) return { ok: true, owner };
  return { ok: false, code: 403 };
}

/** POST /api/social/stories/:id/like — toggle suka. */
async function toggleLike(req, res, next) {
  try {
    const access = await canAccessStory(req.params.id, req.userId);
    if (!access.ok) {
      return res
        .status(access.code)
        .json({ error: access.code === 404 ? 'Cerita tidak ditemukan' : 'Bukan temanmu' });
    }

    const [existing] = await pool.query(
      'SELECT 1 FROM story_likes WHERE story_id = ? AND user_id = ?',
      [req.params.id, req.userId]
    );

    let liked;
    if (existing.length > 0) {
      await pool.query(
        'DELETE FROM story_likes WHERE story_id = ? AND user_id = ?',
        [req.params.id, req.userId]
      );
      liked = false;
    } else {
      await pool.query(
        'INSERT INTO story_likes (story_id, user_id) VALUES (?, ?)',
        [req.params.id, req.userId]
      );
      liked = true;
    }

    const [count] = await pool.query(
      'SELECT COUNT(*) AS n FROM story_likes WHERE story_id = ?',
      [req.params.id]
    );
    res.json({ liked, likeCount: count[0].n });
  } catch (err) {
    next(err);
  }
}

/** POST /api/social/stories/:id/comments — tambah komentar. */
async function addComment(req, res, next) {
  try {
    const body = String(req.body?.body || '').trim();
    if (!body) return res.status(400).json({ error: 'Komentar wajib diisi' });

    const access = await canAccessStory(req.params.id, req.userId);
    if (!access.ok) {
      return res
        .status(access.code)
        .json({ error: access.code === 404 ? 'Cerita tidak ditemukan' : 'Bukan temanmu' });
    }

    const id = uuid();
    await pool.query(
      'INSERT INTO story_comments (id, story_id, user_id, body) VALUES (?, ?, ?, ?)',
      [id, req.params.id, req.userId, body]
    );

    const [rows] = await pool.query(
      `SELECT c.id, c.body, c.created_at,
              u.id AS user_id, u.email, u.display_name, u.avatar_url
         FROM story_comments c
         JOIN users u ON u.id = c.user_id
        WHERE c.id = ?`,
      [id]
    );
    const c = rows[0];
    res.status(201).json({
      comment: {
        id: c.id,
        body: c.body,
        createdAt: c.created_at,
        author: {
          id: c.user_id,
          email: c.email,
          displayName: c.display_name,
          avatarUrl: c.avatar_url,
        },
      },
    });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  listFriends,
  listRequests,
  sendRequest,
  respondRequest,
  removeFriend,
  feed,
  createStory,
  deleteStory,
  toggleLike,
  addComment,
};
