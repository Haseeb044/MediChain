const Doctor = require('../models/Doctor');
const User = require('../models/User');

const mapDoctor = (doc) => ({
  doctor_id: doc._id,
  user_id: doc.user_id,
  hospital_id: doc.hospital_id,
  specialization: doc.specialization,
  qualification: doc.qualification,
  experience_years: doc.experience_years,
  license_number: doc.license_number,
  consultation_fee: doc.consultation_fee ? doc.consultation_fee.toString() : '0',
  available_days: doc.available_days,
  is_profile_complete: doc.is_profile_complete,
  full_name: doc._user ? doc._user.full_name : '',
  email: doc._user ? doc._user.email : '',
  phone_number: doc._user ? doc._user.phone_number : ''
});

exports.getDoctors = async (req, res) => {
  try {
    const { hospital_id, search, limit = 20, offset = 0 } = req.query;
    const query = {};

    if (hospital_id) query.hospital_id = hospital_id;
    if (search) {
      query.specialization = { $regex: search, $options: 'i' };
    }

    const doctors = await Doctor.find(query)
      .populate('user_id', 'full_name email phone_number')
      .sort({ experience_years: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));

    const mapped = doctors.map(d => {
      const doc = d.toObject();
      doc._user = doc.user_id;
      doc.user_id = doc.user_id._id;
      return mapDoctor(doc);
    });

    res.json(mapped);
  } catch (error) {
    console.error('Error fetching doctors:', error);
    res.status(500).json({ error: 'Failed to fetch doctors' });
  }
};

exports.getDoctor = async (req, res) => {
  try {
    const doctor = await Doctor.findById(req.params.id)
      .populate('user_id', 'full_name email phone_number')
      .populate('hospital_id', 'hospital_name');

    if (!doctor) return res.status(404).json({ error: 'Doctor not found' });

    const doc = doctor.toObject();
    doc._user = doc.user_id;
    doc.user_id = doc.user_id._id;

    res.json(mapDoctor(doc));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch doctor' });
  }
};

exports.getDoctorByUser = async (req, res) => {
  try {
    const doctor = await Doctor.findOne({ user_id: req.params.userId })
      .populate('user_id', 'full_name email phone_number')
      .populate('hospital_id', 'hospital_name');

    if (!doctor) return res.status(404).json({ error: 'Doctor profile not found' });

    const doc = doctor.toObject();
    doc._user = doc.user_id;
    doc.user_id = doc.user_id._id;

    res.json(mapDoctor(doc));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch doctor' });
  }
};

exports.getAvailableDoctors = async (req, res) => {
  try {
    const { specialization, date } = req.query;
    if (!specialization) {
      return res.status(400).json({ error: 'specialization query param is required' });
    }

    const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    let targetDay = null;
    if (date) {
      targetDay = dayNames[new Date(date).getDay()];
    }

    const query = { specialization: { $regex: specialization, $options: 'i' } };
    if (targetDay) {
      query.available_days = targetDay;
    }

    const doctors = await Doctor.find(query)
      .populate('user_id', 'full_name email phone_number')
      .sort({ experience_years: -1 });

    const mapped = doctors.map(d => {
      const doc = d.toObject();
      doc._user = doc.user_id;
      doc.user_id = doc.user_id._id;
      return mapDoctor(doc);
    });

    res.json(mapped);
  } catch (error) {
    console.error('Error fetching available doctors:', error);
    res.status(500).json({ error: 'Failed to fetch available doctors' });
  }
};

exports.createDoctor = async (req, res) => {
  try {
    const updateData = { ...req.body, is_profile_complete: true };
    
    // Explicitly cast to Number to satisfy MongoDB JSON Schema validator
    if (updateData.consultation_fee !== undefined) {
      updateData.consultation_fee = Number(updateData.consultation_fee) || 0;
    }
    if (updateData.experience_years !== undefined) {
      updateData.experience_years = Number(updateData.experience_years) || 0;
    }

    let doctor = await Doctor.findOne({ user_id: req.body.user_id });
    if (doctor) {
      doctor = await Doctor.findByIdAndUpdate(doctor._id, updateData, { new: true, runValidators: true });
      return res.status(200).json(doctor);
    }
    doctor = await Doctor.create(updateData);
    res.status(201).json(doctor);
  } catch (error) {
    console.error('Create doctor error:', error);
    if (error.code === 11000) {
      return res.status(409).json({ error: 'Doctor profile already exists for this user' });
    }
    res.status(500).json({ error: 'Failed to create doctor' });
  }
};

exports.updateDoctor = async (req, res) => {
  try {
    const doctor = await Doctor.findByIdAndUpdate(req.params.id, req.body, { new: true, runValidators: true });
    if (!doctor) return res.status(404).json({ error: 'Doctor not found' });
    res.json(doctor);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update doctor' });
  }
};
