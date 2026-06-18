const express = require('express');
const router = express.Router();
const prescriptionController = require('../controllers/prescriptionController');
const auth = require('../middleware/auth');

router.get('/', auth, prescriptionController.getPrescriptions);

module.exports = router;
