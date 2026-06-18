const express = require('express');
const router = express.Router();
const doctorController = require('../controllers/doctorController');
const auth = require('../middleware/auth');

router.get('/', auth, doctorController.getDoctors);
router.get('/available', auth, doctorController.getAvailableDoctors);
router.get('/by-user/:userId', auth, doctorController.getDoctorByUser);
router.get('/:id', auth, doctorController.getDoctor);
router.post('/', auth, doctorController.createDoctor);
router.put('/:id', auth, doctorController.updateDoctor);

module.exports = router;
