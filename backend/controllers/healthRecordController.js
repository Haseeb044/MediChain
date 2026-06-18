const HealthRecord = require('../models/HealthRecord');
const Patient = require('../models/Patient');
const Doctor = require('../models/Doctor');
const Appointment = require('../models/Appointment');

const mapRecord = (r) => ({
  record_id: r._id,
  patient_id: r.patient_id,
  doctor_id: r.doctor_id,
  visit_date: r.visit_date,
  appointment_id: r.appointment_id,
  clinical_summary: r.clinical_summary,
  medicines: r.medicines || [],
  lab_tests: r.lab_tests || [],
  financials: r.financials || { consultation_fee: 0, is_paid: false },
  created_at: r.created_at,
  has_medicines: (r.medicines || []).length > 0,
  has_lab_tests: (r.lab_tests || []).length > 0,
  has_visit: !!r.visit_date
});

exports.getRecords = async (req, res) => {
  try {
    const {
      patient_id,
      doctor_id,
      hospital_id,
      type,
      visit_date_gte,
      visit_date_lte,
      visit_date_lt,
      limit = 50,
      offset = 0,
    } = req.query;
    const query = {};

    if (patient_id) query.patient_id = patient_id;
    if (doctor_id) query.doctor_id = doctor_id;

    if (req.user.role === 'patient') {
      const pat = await Patient.findOne({ user_id: req.user._id });
      if (pat) query.patient_id = pat._id;
    }

    if (hospital_id) {
      const doctors = await Doctor.find({ hospital_id }).select('_id');
      const doctorIds = doctors.map(d => d._id);
      const patients = await Patient.find({
        $or: [
          { hospital_id },
          { assigned_doctor_id: { $in: doctorIds } }
        ]
      }).select('_id');
      const patientIds = patients.map(p => p._id);
      if (patientIds.length === 0) {
        return res.json([]);
      }
      query.patient_id = { $in: patientIds };
    }

    // Type-based filtering for unified collection (Option A: separate UIs)
    if (type === 'prescription') {
      query['medicines.0'] = { $exists: true };
    } else if (type === 'lab') {
      query['lab_tests.0'] = { $exists: true };
    } else if (type === 'visit') {
      query.visit_date = { $exists: true };
      query['medicines.0'] = { $exists: false };
      query['lab_tests.0'] = { $exists: false };
    }

    if (visit_date_gte || visit_date_lte || visit_date_lt) {
      const range = {};
      if (visit_date_gte) range.$gte = new Date(visit_date_gte);
      if (visit_date_lte) range.$lte = new Date(visit_date_lte);
      if (visit_date_lt) range.$lt = new Date(visit_date_lt);
      query.visit_date = { ...(query.visit_date || {}), ...range };
    }

    const records = await HealthRecord.find(query)
      .sort({ visit_date: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));

    res.json(records.map(r => mapRecord(r)));
  } catch (error) {
    console.error('Error fetching health records:', error);
    res.status(500).json({ error: 'Failed to fetch health records' });
  }
};

exports.getRecord = async (req, res) => {
  try {
    const record = await HealthRecord.findById(req.params.id);
    if (!record) return res.status(404).json({ error: 'Health record not found' });
    res.json(mapRecord(record));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch health record' });
  }
};

exports.createRecord = async (req, res) => {
  try {
    const {
      patient_id, doctor_id, visit_date, appointment_id,
      clinical_summary, medicines, lab_tests, financials
    } = req.body;

    if (!patient_id || !doctor_id) {
      return res.status(400).json({ error: 'patient_id and doctor_id are required' });
    }

    const record = await HealthRecord.create({
      patient_id,
      doctor_id,
      visit_date: visit_date ? new Date(visit_date) : new Date(),
      appointment_id: appointment_id || null,
      clinical_summary: clinical_summary || {},
      medicines: medicines || [],
      lab_tests: lab_tests || [],
      financials: financials || { consultation_fee: 0, is_paid: false },
      created_at: new Date()
    });

    if (appointment_id) {
      try {
        await Appointment.findByIdAndUpdate(appointment_id, { status: 'completed' });
      } catch (_) {
        // best-effort; do not block visit creation
      }
    }

    res.status(201).json(mapRecord(record));
  } catch (error) {
    console.error('Error creating health record:', error);
    res.status(500).json({ error: 'Failed to create health record' });
  }
};

exports.updateRecord = async (req, res) => {
  try {
    const record = await HealthRecord.findByIdAndUpdate(
      req.params.id,
      { ...req.body },
      { new: true, runValidators: true }
    );
    if (!record) return res.status(404).json({ error: 'Health record not found' });
    res.json(mapRecord(record));
  } catch (error) {
    res.status(500).json({ error: 'Failed to update health record' });
  }
};
