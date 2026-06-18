const mongoose = require('mongoose');

const patientSchema = new mongoose.Schema({
  user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, unique: true },
  hospital_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Hospital' },
  date_of_birth: { type: Date },
  gender: { type: String, trim: true },
  blood_group: { type: String, trim: true },
  address: { type: String, trim: true },
  emergency_contact: {
    name: { type: String, trim: true },
    phone: { type: String, trim: true }
  },
  assigned_doctor_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Doctor' },
  registration_date: { type: Date, default: Date.now },
  insurance_number: { type: String, trim: true },
  allergies: { type: [String], default: [] },
  chronic_diseases: { type: [String], default: [] },
  is_profile_complete: { type: Boolean, default: false }
});

patientSchema.index({ allergies: 1 });
patientSchema.index({ hospital_id: 1 });

module.exports = mongoose.model('Patient', patientSchema);
