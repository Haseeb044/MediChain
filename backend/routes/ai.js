const express = require('express');
const router = express.Router();
const aiController = require('../controllers/aiController');
const auth = require('../middleware/auth');

router.post('/classify-symptoms', auth, aiController.classifySymptoms);
router.get('/find-doctors', auth, aiController.findDoctors);
router.post('/book', auth, aiController.bookWithAI);

module.exports = router;
