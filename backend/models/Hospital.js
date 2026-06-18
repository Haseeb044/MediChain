const mongoose = require('mongoose');

const hospitalSchema = new mongoose.Schema({
  hospital_name: { type: String, required: true, trim: true },
  address: { type: String, trim: true },
  city: { type: String, trim: true },
  phone_number: { type: String, trim: true },
  email: { type: String, trim: true },
  license_number: { type: String, trim: true }
});

module.exports = mongoose.model('Hospital', hospitalSchema);
