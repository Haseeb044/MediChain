const express = require('express');
const router = express.Router();
const liveQueueController = require('../controllers/liveQueueController');
const auth = require('../middleware/auth');

router.get('/', auth, liveQueueController.getQueue);
router.post('/', auth, liveQueueController.updateQueue);

module.exports = router;
