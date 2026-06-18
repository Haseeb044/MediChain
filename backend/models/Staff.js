const mongoose = require('mongoose');

const staffSchema = new mongoose.Schema({
  user_id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, unique: true },
  hospital_id: { type: mongoose.Schema.Types.ObjectId, ref: 'Hospital' },
  staff_type: { type: String, trim: true },
  department: { type: String, trim: true },
  shift: { type: String, enum: ['Morning', 'Evening', 'Night'] },
  joining_date: { type: Date, default: Date.now },
  is_profile_complete: { type: Boolean, default: false }
});

staffSchema.index({ hospital_id: 1 });

module.exports = mongoose.model('Staff', staffSchema);
