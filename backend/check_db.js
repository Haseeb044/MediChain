const mongoose = require('mongoose');
const dotenv = require('dotenv');
dotenv.config({ path: 'e:/Flutter Projects/hospital_management_system/backend/.env' });

const Appointment = require('e:/Flutter Projects/hospital_management_system/backend/models/Appointment.js');
const Patient = require('e:/Flutter Projects/hospital_management_system/backend/models/Patient.js');

mongoose.connect(process.env.MONGO_URI, { useNewUrlParser: true, useUnifiedTopology: true })
  .then(async () => {
    console.log('Connected to MongoDB');
    const appts = await Appointment.find({});
    console.log('All appointments:', JSON.stringify(appts, null, 2));
    mongoose.disconnect();
  })
  .catch(err => {
    console.error(err);
    mongoose.disconnect();
  });
