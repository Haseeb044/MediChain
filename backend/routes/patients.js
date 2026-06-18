const express = require('express');
const router = express.Router();
const patientController = require('../controllers/patientController');
const auth = require('../middleware/auth');

router.get('/', auth, patientController.getPatients);
router.get('/by-user/:userId', auth, patientController.getPatientByUser);
router.get('/:id', auth, patientController.getPatient);
router.post('/', auth, patientController.createPatient);
router.put('/:id', auth, patientController.updatePatient);

module.exports = router;
