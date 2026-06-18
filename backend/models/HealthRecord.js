const mongoose = require('mongoose');

const healthRecordSchema = new mongoose.Schema({
  patient_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Patient', required: true },
  doctor_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Doctor', required: true },
  visit_date: { type: Date, required: true, default: Date.now },
  appointment_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Appointment' },
  clinical_summary: {
    diagnosis: { type: String, trim: true },
    notes: { type: String, trim: true }
  },
  medicines: [{
    name: { type: String, trim: true },
    dosage: { type: String, trim: true },
    frequency: { type: String, trim: true },
    duration_days: { type: Number },
    instructions: { type: String, trim: true }
  }],
  lab_tests: [{
    test_type: { type: String, trim: true },
    sample_date: { type: Date },
    result_date: { type: Date },
    test_details: { type: String, trim: true },
    results: { type: String, trim: true },
    conducted_by: { type: String, trim: true },
    attachment_urls: { type: [String], default: [] },
    status: { type: String, trim: true }
  }],
  financials: {
    consultation_fee: { type: Number, default: 0 },
    is_paid: { type: Boolean, default: false }
  },
  created_at: { type: Date, default: Date.now }
});

healthRecordSchema.index({ patient_id: 1, visit_date: -1 });
healthRecordSchema.index({ doctor_id: 1, visit_date: -1 });

module.exports = mongoose.model('HealthRecord', healthRecordSchema);
