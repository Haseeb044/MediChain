const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');
const auth = require('../middleware/auth');

router.post('/register', authController.register);
router.post('/login', authController.login);
router.post('/setup-admin', authController.setupAdmin);
router.get('/me', auth, authController.getMe);
router.put('/me', auth, authController.updateMe);
router.get('/profile-complete', auth, authController.isProfileComplete);

module.exports = router;
