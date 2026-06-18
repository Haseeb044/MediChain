const express = require('express');
const router = express.Router();
const hospitalController = require('../controllers/hospitalController');
const auth = require('../middleware/auth');
const requireRole = require('../middleware/roleCheck');

router.get('/', auth, hospitalController.getHospitals);
router.get('/:id', auth, hospitalController.getHospital);
router.post('/', auth, requireRole('admin'), hospitalController.createHospital);
router.put('/:id', auth, requireRole('admin'), hospitalController.updateHospital);
router.delete('/:id', auth, requireRole('admin'), hospitalController.deleteHospital);

module.exports = router;
