const HealthRecord = require('../models/HealthRecord');
const Patient = require('../models/Patient');
const Doctor = require('../models/Doctor');

exports.getPrescriptions = async (req, res) => {
  try {
    const { patient_id, doctor_id, search, limit = 50, offset = 0 } = req.query;
    const query = {};

    if (patient_id) query.patient_id = patient_id;
    if (doctor_id) query.doctor_id = doctor_id;

    if (req.user.role === 'patient') {
      const pat = await Patient.findOne({ user_id: req.user._id });
      if (pat) query.patient_id = pat._id;
    } else if (req.user.role === 'doctor') {
      const doc = await Doctor.findOne({ user_id: req.user._id });
      if (doc) query.doctor_id = doc._id;
    }

    // Only get records that have medicines
    query['medicines.0'] = { $exists: true };

    const records = await HealthRecord.find(query)
      .sort({ visit_date: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));

    const mapped = await Promise.all(records.map(async r => {
      let doctorName = 'Unknown Doctor';
      try {
        const doc = await Doctor.findById(r.doctor_id).populate('user_id', 'full_name');
        if (doc && doc.user_id) doctorName = doc.user_id.full_name;
      } catch (e) {}
      
      return {
        prescription_id: r._id,
        prescription_date: r.visit_date,
        diagnosis: r.clinical_summary?.diagnosis || 'N/A',
        doctor: { users: { full_name: doctorName } },
        medicines: r.medicines || [],
        status: 'issued'
      };
    }));
    
    res.json(mapped);
  } catch (error) {
    console.error('Error fetching prescriptions:', error);
    res.status(500).json({ error: 'Failed to fetch prescriptions' });
  }
};
