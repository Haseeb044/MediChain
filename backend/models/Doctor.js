const mongoose = require('mongoose');

const doctorSchema = new mongoose.Schema({
  user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, unique: true },
  hospital_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Hospital' },
  specialization: { type: String, default: '', trim: true },
  qualification: { type: String, trim: true },
  experience_years: { type: Number, default: 0 },
  license_number: { type: String, trim: true },
  consultation_fee: { type: Number, default: 0 },
  available_days: { type: [String], default: [] },
  is_profile_complete: { type: Boolean, default: false }
});

doctorSchema.index({ specialization: 1, available_days: 1 });
doctorSchema.index({ hospital_id: 1 });

module.exports = mongoose.model('Doctor', doctorSchema);
