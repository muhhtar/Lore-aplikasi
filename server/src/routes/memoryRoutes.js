const express = require('express');
const {
  listMemories,
  getMemory,
  createMemory,
  updateMemory,
  deleteMemory,
} = require('../controllers/memoryController');
const { requireAuth } = require('../middleware/auth');
const { upload } = require('../middleware/upload');

const router = express.Router();

router.use(requireAuth);

router.get('/', listMemories);
router.get('/:id', getMemory);
router.post('/', upload.fields([{ name: 'image', maxCount: 1 }, { name: 'audio', maxCount: 1 }]), createMemory);
router.put('/:id', upload.fields([{ name: 'image', maxCount: 1 }, { name: 'audio', maxCount: 1 }]), updateMemory);
router.delete('/:id', deleteMemory);

module.exports = router;
