const Patient = require('../models/Patient');
const User = require('../models/User');
const Doctor = require('../models/Doctor');

const mapPatient = (p) => {
  const pat = p.toObject ? p.toObject() : p;
  return {
    patient_id: pat._id,
    user_id: pat.user_id?._id || pat.user_id,
    hospital_id: pat.hospital_id,
    date_of_birth: pat.date_of_birth,
    gender: pat.gender,
    blood_group: pat.blood_group,
    address: pat.address,
    emergency_contact: pat.emergency_contact,
    assigned_doctor_id: pat.assigned_doctor_id,
    registration_date: pat.registration_date,
    insurance_number: pat.insurance_number,
    allergies: pat.allergies || [],
    chronic_diseases: pat.chronic_diseases || [],
    is_profile_complete: pat.is_profile_complete,
    full_name: pat._user?.full_name || '',
    email: pat._user?.email || '',
    phone_number: pat._user?.phone_number || ''
  };
};

exports.getPatients = async (req, res) => {
  try {
    const { hospital_id, search, limit = 50, offset = 0 } = req.query;
    const query = {};

    if (req.user.role === 'patient') {
      const pat = await Patient.findOne({ user_id: req.user._id });
      if (!pat) return res.json([]);
      query._id = pat._id;
    }

    let hospitalClause = null;
    if (hospital_id) {
      const doctors = await Doctor.find({ hospital_id }).select('_id');
      const doctorIds = doctors.map(d => d._id);
      hospitalClause = {
        $or: [
          { hospital_id },
          { assigned_doctor_id: { $in: doctorIds } }
        ]
      };
    }

    if (search) {
      const searchClause = {
        $or: [
          { 'emergency_contact.name': { $regex: search, $options: 'i' } },
          { insurance_number: { $regex: search, $options: 'i' } }
        ]
      };
      if (hospitalClause) {
        query.$and = [hospitalClause, searchClause];
      } else {
        query.$or = searchClause.$or;
      }
    } else if (hospitalClause) {
      Object.assign(query, hospitalClause);
    }

    const patients = await Patient.find(query)
      .populate('user_id', 'full_name email phone_number')
      .sort({ registration_date: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));

    const mapped = patients.map(p => {
      const pat = p.toObject();
      pat._user = pat.user_id;
      pat.user_id = pat.user_id._id;
      return mapPatient(pat);
    });

    res.json(mapped);
  } catch (error) {
    console.error('Error fetching patients:', error);
    res.status(500).json({ error: 'Failed to fetch patients' });
  }
};

exports.getPatient = async (req, res) => {
  try {
    const patient = await Patient.findById(req.params.id)
      .populate('user_id', 'full_name email phone_number')
      .populate('assigned_doctor_id');

    if (!patient) return res.status(404).json({ error: 'Patient not found' });

    const pat = patient.toObject();
    pat._user = pat.user_id;
    pat.user_id = pat.user_id._id;

    res.json(mapPatient(pat));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch patient' });
  }
};

exports.getPatientByUser = async (req, res) => {
  try {
    const patient = await Patient.findOne({ user_id: req.params.userId })
      .populate('user_id', 'full_name email phone_number')
      .populate('assigned_doctor_id');

    if (!patient) return res.status(404).json({ error: 'Patient profile not found' });

    const pat = patient.toObject();
    pat._user = pat.user_id;
    pat.user_id = pat.user_id._id;

    res.json(mapPatient(pat));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch patient' });
  }
};

exports.createPatient = async (req, res) => {
  try {
    const updateData = { ...req.body, is_profile_complete: true };

    // Remove any null fields to prevent MongoDB JSON schema type errors
    // (e.g. insurance_number: null violates bsonType: "string")
    Object.keys(updateData).forEach(key => {
      if (updateData[key] === null) {
        delete updateData[key];
      }
    });

    // Satisfy MongoDB JSON Schema for emergency_contact object
    if (updateData.emergency_contact_name || updateData.emergency_contact_phone) {
      updateData.emergency_contact = {
        name: updateData.emergency_contact_name || undefined,
        phone: updateData.emergency_contact_phone || undefined
      };
      delete updateData.emergency_contact_name;
      delete updateData.emergency_contact_phone;
    }

    // Satisfy MongoDB JSON Schema for allergies and chronic_diseases arrays
    if (typeof updateData.allergies === 'string') {
      updateData.allergies = updateData.allergies ? updateData.allergies.split(',').map(e => e.trim()).filter(e => e) : [];
    } else if (!updateData.allergies) {
      updateData.allergies = [];
    }

    if (typeof updateData.chronic_diseases === 'string') {
      updateData.chronic_diseases = updateData.chronic_diseases ? updateData.chronic_diseases.split(',').map(e => e.trim()).filter(e => e) : [];
    } else if (!updateData.chronic_diseases) {
      updateData.chronic_diseases = [];
    }

    let patient = await Patient.findOne({ user_id: req.body.user_id });
    if (patient) {
      patient = await Patient.findByIdAndUpdate(patient._id, updateData, { new: true, runValidators: true });
      return res.status(200).json(patient);
    }
    patient = await Patient.create(updateData);
    res.status(201).json(patient);
  } catch (error) {
    console.error('Create patient error:', error);
    if (error.code === 11000) {
      return res.status(409).json({ error: 'Patient profile already exists for this user' });
    }
    res.status(500).json({ error: 'Failed to create patient' });
  }
};

exports.updatePatient = async (req, res) => {
  try {
    const updateData = { ...req.body };

    // Remove any null fields to prevent MongoDB JSON schema type errors
    Object.keys(updateData).forEach(key => {
      if (updateData[key] === null) {
        delete updateData[key];
      }
    });

    if (updateData.emergency_contact_name || updateData.emergency_contact_phone) {
      updateData.emergency_contact = {
        name: updateData.emergency_contact_name || undefined,
        phone: updateData.emergency_contact_phone || undefined
      };
      delete updateData.emergency_contact_name;
      delete updateData.emergency_contact_phone;
    }

    // Satisfy MongoDB JSON Schema for allergies and chronic_diseases arrays
    if (typeof updateData.allergies === 'string') {
      updateData.allergies = updateData.allergies ? updateData.allergies.split(',').map(e => e.trim()).filter(e => e) : [];
    }

    if (typeof updateData.chronic_diseases === 'string') {
      updateData.chronic_diseases = updateData.chronic_diseases ? updateData.chronic_diseases.split(',').map(e => e.trim()).filter(e => e) : [];
    }

    const patient = await Patient.findByIdAndUpdate(req.params.id, updateData, { new: true, runValidators: true });
    if (!patient) return res.status(404).json({ error: 'Patient not found' });
    res.json(patient);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update patient' });
  }
};
