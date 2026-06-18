const { classifySymptoms } = require('../utils/geminiService');
const Doctor = require('../models/Doctor');
const Appointment = require('../models/Appointment');
const Patient = require('../models/Patient');

exports.classifySymptoms = async (req, res) => {
  try {
    const { symptoms } = req.body;
    if (!symptoms || !symptoms.trim()) {
      return res.status(400).json({ error: 'Symptoms text is required' });
    }

    const result = await classifySymptoms(symptoms);
    res.json(result);
  } catch (error) {
    console.error('AI classification error:', error);
    res.status(500).json({ error: 'Failed to classify symptoms' });
  }
};

exports.findDoctors = async (req, res) => {
  try {
    const { specialty, date } = req.query;
    if (!specialty) {
      return res.status(400).json({ error: 'specialty query param is required' });
    }

    const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    let targetDay = null;
    if (date) {
      targetDay = dayNames[new Date(date).getDay()];
    }

    const query = { specialization: { $regex: specialty, $options: 'i' } };
    if (targetDay) {
      query.available_days = targetDay;
    }

    const doctors = await Doctor.find(query)
      .populate('user_id', 'full_name email phone_number')
      .sort({ experience_years: -1 });

    const mapped = await Promise.all(doctors.map(async (d) => {
      const doc = d.toObject();
      doc._user = doc.user_id;
      doc.user_id = doc.user_id._id;

      const today = new Date();
      today.setHours(0, 0, 0, 0);
      const todayAppts = await Appointment.countDocuments({
        doctor_id: d._id,
        appointment_date: { $gte: today, $lt: new Date(today.getTime() + 86400000) },
        status: { $in: ['scheduled', 'requested'] }
      });

      return {
        doctor_id: d._id,
        user_id: d.user_id,
        full_name: doc._user?.full_name || '',
        email: doc._user?.email || '',
        phone_number: doc._user?.phone_number || '',
        specialization: d.specialization,
        qualification: d.qualification,
        experience_years: d.experience_years,
        consultation_fee: d.consultation_fee ? d.consultation_fee.toString() : '0',
        available_days: d.available_days,
        current_waiting: todayAppts,
        estimated_wait_mins: todayAppts * 15
      };
    }));

    res.json(mapped);
  } catch (error) {
    console.error('Error finding doctors:', error);
    res.status(500).json({ error: 'Failed to find doctors' });
  }
};

exports.bookWithAI = async (req, res) => {
  try {
    const { symptoms, patient_id, doctor_id, hospital_id, appointment_date, time_slot } = req.body;

    if (!patient_id || !doctor_id || !appointment_date || !time_slot) {
      return res.status(400).json({ error: 'patient_id, doctor_id, appointment_date, and time_slot are required' });
    }

    // Classify symptoms
    const classification = await classifySymptoms(symptoms || '');

    // Calculate predicted wait time
    const today = new Date(appointment_date);
    today.setHours(0, 0, 0, 0);
    const todayAppts = await Appointment.countDocuments({
      doctor_id,
      appointment_date: { $gte: today, $lt: new Date(today.getTime() + 86400000) },
      status: { $in: ['scheduled', 'requested'] }
    });
    const predictedWait = todayAppts * 15;

    // Create appointment
    const appointment = await Appointment.create({
      patient_id,
      doctor_id,
      hospital_id: hospital_id || null,
      appointment_date: new Date(appointment_date),
      time_slot,
      raw_symptoms: symptoms || '',
      ai_classified_specialty: classification.specialty,
      ai_urgency_level: classification.urgency,
      is_critical: classification.urgency === 'High',
      predicted_wait_time_mins: predictedWait,
      status: 'requested',
      reason: symptoms || '',
      notes: `Auto-routed: ${classification.specialty} (${classification.urgency} urgency)`,
      created_at: new Date()
    });

    res.status(201).json({
      appointment: {
        appointment_id: appointment._id,
        status: appointment.status,
        ai_classified_specialty: classification.specialty,
        ai_urgency_level: classification.urgency,
        predicted_wait_time_mins: predictedWait
      },
      ai_classification: classification
    });
  } catch (error) {
    console.error('AI booking error:', error);
    res.status(500).json({ error: 'Failed to complete AI-assisted booking' });
  }
};
