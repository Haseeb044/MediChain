const mongoose = require('mongoose');

const liveQueueMetricSchema = new mongoose.Schema({
  doctor_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Doctor', required: true },
  current_patient_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Patient' },
  total_waiting_count: { type: Number, default: 0 },
  average_delay_duration_mins: { type: Number, default: 0 },
  last_updated: { type: Date, default: Date.now }
});

liveQueueMetricSchema.index({ last_updated: 1 }, { expireAfterSeconds: 86400 });

module.exports = mongoose.model('LiveQueueMetric', liveQueueMetricSchema);
