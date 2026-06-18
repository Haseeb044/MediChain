const express = require('express');
const router = express.Router();
const appointmentController = require('../controllers/appointmentController');
const auth = require('../middleware/auth');

router.get('/', auth, appointmentController.getAppointments);
router.get('/by-doctor/:doctorId', auth, appointmentController.getAppointmentsByDoctor);
router.get('/by-patient/:patientId', auth, appointmentController.getAppointmentsByPatient);
router.get('/:id', auth, appointmentController.getAppointment);
router.post('/', auth, appointmentController.createAppointment);
router.put('/:id/status', auth, appointmentController.updateStatus);

module.exports = router;
