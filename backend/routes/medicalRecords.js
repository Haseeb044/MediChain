const express = require('express');
const router = express.Router();
const medicalRecordController = require('../controllers/medicalRecordController');
const auth = require('../middleware/auth');

router.get('/', auth, medicalRecordController.getMedicalRecords);

module.exports = router;
