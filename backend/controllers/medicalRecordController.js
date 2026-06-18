const HealthRecord = require('../models/HealthRecord');
const Patient = require('../models/Patient');
const Doctor = require('../models/Doctor');

exports.getMedicalRecords = async (req, res) => {
  try {
    const { patient_id, doctor_id, limit = 100, offset = 0 } = req.query;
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

    // Only get records that have lab tests
    query['lab_tests.0'] = { $exists: true };

    const records = await HealthRecord.find(query)
      .sort({ visit_date: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));

    // Flatten lab_tests array so each test is a separate record
    const flatRecords = [];
    
    for (const r of records) {
      if (r.lab_tests && r.lab_tests.length > 0) {
        for (const test of r.lab_tests) {
          flatRecords.push({
            record_id: test._id || r._id,
            test_type: test.test_type || 'other',
            sample_date: test.sample_date || r.visit_date,
            result_date: test.result_date || r.visit_date,
            test_details: test.test_details || r.clinical_summary?.notes || '',
            results: test.results || 'Pending',
            conducted_by: test.conducted_by || 'Unknown Lab',
            attachment_urls: test.attachment_urls || [],
            notes: r.clinical_summary?.notes || '',
            status: test.status || 'completed'
          });
        }
      }
    }

    res.json(flatRecords);
  } catch (error) {
    console.error('Error fetching medical records:', error);
    res.status(500).json({ error: 'Failed to fetch medical records' });
  }
};
