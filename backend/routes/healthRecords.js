const express = require('express');
const router = express.Router();
const healthRecordController = require('../controllers/healthRecordController');
const auth = require('../middleware/auth');

router.get('/', auth, healthRecordController.getRecords);
router.get('/:id', auth, healthRecordController.getRecord);
router.post('/', auth, healthRecordController.createRecord);
router.put('/:id', auth, healthRecordController.updateRecord);

module.exports = router;
