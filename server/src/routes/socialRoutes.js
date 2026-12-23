const express = require('express');
const {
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
} = require('../controllers/socialController');
const { requireAuth } = require('../middleware/auth');
const { upload } = require('../middleware/upload');

const router = express.Router();
router.use(requireAuth);

// ── Teman ───────────────────────────────────────────────────
router.get('/friends', listFriends);
router.get('/friends/requests', listRequests);
router.post('/friends/request', sendRequest);
router.post('/friends/respond', respondRequest);
router.delete('/friends/:id', removeFriend);

// ── Cerita ──────────────────────────────────────────────────
router.get('/social/feed', feed);
router.post(
  '/social/stories',
  upload.fields([{ name: 'image', maxCount: 1 }]),
  createStory
);
router.delete('/social/stories/:id', deleteStory);
router.post('/social/stories/:id/like', toggleLike);
router.post('/social/stories/:id/comments', addComment);

module.exports = router;
