const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const Patient = require('../models/Patient');
const Doctor = require('../models/Doctor');
const Staff = require('../models/Staff');

exports.register = async (req, res) => {
  try {
    const { email, password, full_name, phone_number, role } = req.body;

    if (!email || !password || !full_name || !role) {
      return res.status(400).json({ error: 'email, password, full_name, and role are required' });
    }

    if (!['patient', 'doctor', 'staff'].includes(role)) {
      return res.status(400).json({ error: 'Role must be patient, doctor, or staff' });
    }

    const existing = await User.findOne({ email: email.toLowerCase().trim() });
    if (existing) {
      return res.status(409).json({ error: 'Email already registered' });
    }

    const password_hash = await bcrypt.hash(password, 12);

    const user = await User.create({
      email: email.toLowerCase().trim(),
      password_hash,
      full_name: full_name.trim(),
      phone_number: phone_number ? phone_number.trim() : '',
      role,
      is_active: true,
      created_at: new Date()
    });

    // Create skeleton role profile
    if (role === 'patient') {
      await Patient.create({
        user_id: user._id,
        registration_date: new Date(),
        is_profile_complete: false
      });
    } else if (role === 'doctor') {
      await Doctor.create({
        user_id: user._id,
        specialization: '',
        is_profile_complete: false
      });
    } else if (role === 'staff') {
      await Staff.create({
        user_id: user._id,
        joining_date: new Date(),
        is_profile_complete: false
      });
    }

    res.status(201).json({ message: 'Registration successful. Please login.' });
  } catch (error) {
    if (error.code === 11000) {
      return res.status(409).json({ error: 'Email already registered' });
    }
    console.error('Register error:', error);
    res.status(500).json({ error: 'Registration failed' });
  }
};

exports.login = async (req, res) => {
  try {
    const { email, password, role } = req.body;

    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() });
    if (!user) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    if (!user.is_active) {
      return res.status(403).json({ error: 'Account is deactivated' });
    }

    if (role && role !== user.role) {
      return res.status(403).json({ error: `Wrong role selected. You are registered as: ${user.role.toUpperCase()}` });
    }

    const valid = await bcrypt.compare(password, user.password_hash);
    if (!valid) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const token = jwt.sign(
      { userId: user._id, role: user.role, email: user.email },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
    );

    res.json({
      token,
      user: {
        id: user._id,
        email: user.email,
        full_name: user.full_name,
        role: user.role
      }
    });
  } catch (error) {
    console.error('Login error:', error);
    res.status(500).json({ error: 'Login failed' });
  }
};

exports.setupAdmin = async (req, res) => {
  try {
    const { email, password, full_name, phone_number } = req.body;

    const userCount = await User.countDocuments();
    if (userCount > 0) {
      return res.status(403).json({ error: 'Admin setup only available when no users exist' });
    }

    if (!email || !password || !full_name) {
      return res.status(400).json({ error: 'email, password, and full_name are required' });
    }

    const password_hash = await bcrypt.hash(password, 12);

    const admin = await User.create({
      email: email.toLowerCase().trim(),
      password_hash,
      full_name: full_name.trim(),
      phone_number: phone_number ? phone_number.trim() : '',
      role: 'admin',
      is_active: true,
      created_at: new Date()
    });

    res.status(201).json({ message: 'Admin created successfully', adminId: admin._id });
  } catch (error) {
    console.error('Setup admin error:', error);
    res.status(500).json({ error: 'Failed to create admin' });
  }
};

exports.getMe = async (req, res) => {
  try {
    const user = await User.findById(req.user._id).select('-password_hash');
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    let profile = null;
    if (user.role === 'patient') {
      profile = await Patient.findOne({ user_id: user._id }).populate('assigned_doctor_id');
    } else if (user.role === 'doctor') {
      profile = await Doctor.findOne({ user_id: user._id }).populate('hospital_id');
    } else if (user.role === 'staff') {
      profile = await Staff.findOne({ user_id: user._id }).populate('hospital_id');
    }

    res.json({ user, profile });
  } catch (error) {
    console.error('GetMe error:', error);
    res.status(500).json({ error: 'Failed to fetch profile' });
  }
};

exports.isProfileComplete = async (req, res) => {
  try {
    const { role } = req.user;
    let profile = null;

    if (role === 'patient') {
      profile = await Patient.findOne({ user_id: req.user._id });
    } else if (role === 'doctor') {
      profile = await Doctor.findOne({ user_id: req.user._id });
    } else if (role === 'staff') {
      profile = await Staff.findOne({ user_id: req.user._id });
    } else if (role === 'admin') {
      return res.json({ complete: true });
    }

    if (!profile) {
      return res.json({ complete: false });
    }

    return res.json({ complete: !!profile.is_profile_complete });
  } catch (error) {
    console.error('Profile check error:', error);
    res.status(500).json({ error: 'Failed to check profile' });
  }
};

exports.updateMe = async (req, res) => {
  try {
    const { full_name, phone_number } = req.body;

    const updateData = {};
    if (full_name !== undefined) updateData.full_name = full_name;
    if (phone_number !== undefined) updateData.phone_number = phone_number;

    const user = await User.findByIdAndUpdate(
      req.user._id,
      { $set: updateData },
      { new: true, runValidators: true }
    ).select('-password_hash');

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    res.json(user);
  } catch (error) {
    console.error('UpdateMe error:', error);
    res.status(500).json({ error: 'Failed to update user' });
  }
};
