const mongoose = require('mongoose');

const appointmentSchema = new mongoose.Schema({
  patient_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Patient', required: true },
  doctor_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Doctor', required: true },
  hospital_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Hospital' },
  appointment_date: { type: Date, required: true },
  time_slot: { type: String, trim: true },
  raw_symptoms: { type: String, trim: true },
  ai_classified_specialty: { type: String, trim: true },
  ai_urgency_level: { type: String, enum: ['Low', 'Medium', 'High'] },
  is_critical: { type: Boolean, default: false },
  predicted_wait_time_mins: { type: Number, default: 0 },
  status: {
    type: String,
    required: true,
    enum: ['requested', 'scheduled', 'completed', 'cancelled', 'noShow'],
    default: 'requested'
  },
  reason: { type: String, trim: true },
  notes: { type: String, trim: true },
  created_at: { type: Date, default: Date.now }
});

appointmentSchema.index({ doctor_id: 1, appointment_date: 1, ai_urgency_level: -1 });
appointmentSchema.index({ patient_id: 1, appointment_date: -1 });
appointmentSchema.index({ status: 1 });
appointmentSchema.index({ is_critical: 1 }, { sparse: true });

module.exports = mongoose.model('Appointment', appointmentSchema);
