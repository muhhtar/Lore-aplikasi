const express = require('express');
const {
  register,
  login,
  me,
  updateProfile,
  updatePassword,
  updateAvatar,
  searchUsers,
  deleteAccount,
} = require('../controllers/authController');
const { requireAuth } = require('../middleware/auth');
const { upload } = require('../middleware/upload');

const router = express.Router();

router.post('/register', register);
router.post('/login', login);
router.get('/me', requireAuth, me);

// Edit profil: nama, kata sandi, foto profil.
router.put('/profile', requireAuth, updateProfile);
router.put('/password', requireAuth, updatePassword);
router.post(
  '/avatar',
  requireAuth,
  upload.fields([{ name: 'avatar', maxCount: 1 }]),
  updateAvatar
);

// Cari pengguna lain (untuk menambah teman).
router.get('/search', requireAuth, searchUsers);

router.delete('/account', requireAuth, deleteAccount);

module.exports = router;
