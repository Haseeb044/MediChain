const express = require('express');
const router = express.Router();
const staffController = require('../controllers/staffController');
const auth = require('../middleware/auth');

router.get('/', auth, staffController.getStaff);
router.get('/by-user/:userId', auth, staffController.getStaffByUser);
router.post('/', auth, staffController.createStaff);
router.put('/:id', auth, staffController.updateStaff);

module.exports = router;
