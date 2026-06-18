const Appointment = require('../models/Appointment');
const Patient = require('../models/Patient');
const User = require('../models/User');
const LiveQueueMetric = require('../models/LiveQueueMetric');

const mapAppointment = (a) => {
  const apt = a.toObject ? a.toObject() : a;
  return {
    appointment_id: apt._id,
    patient_id: apt.patient_id?._id || apt.patient_id,
    doctor_id: apt.doctor_id?._id || apt.doctor_id,
    hospital_id: apt.hospital_id,
    appointment_date: apt.appointment_date,
    time_slot: apt.time_slot,
    raw_symptoms: apt.raw_symptoms,
    ai_classified_specialty: apt.ai_classified_specialty,
    ai_urgency_level: apt.ai_urgency_level,
    is_critical: apt.is_critical,
    predicted_wait_time_mins: apt.predicted_wait_time_mins,
    status: apt.status,
    reason: apt.reason,
    notes: apt.notes,
    created_at: apt.created_at,
    patient_name: apt._patient_name || '',
    doctor_name: apt._doctor_name || ''
  };
};

const populateAppointmentDetails = async (apt) => {
  const a = mapAppointment(apt);
  try {
    const pat = await Patient.findById(apt.patient_id).populate('user_id', 'full_name');
    if (pat && pat.user_id) {
      a.patient_name = pat.user_id.full_name || 'Unknown';
      a.patient = {
        patient_id: pat._id,
        users: { full_name: a.patient_name }
      };
    }
    const doc = await require('../models/Doctor').findById(apt.doctor_id).populate('user_id', 'full_name');
    if (doc && doc.user_id) {
      a.doctor_name = doc.user_id.full_name || 'Unknown';
      a.doctor = {
        doctor_id: doc._id,
        specialization: doc.specialization || 'General',
        users: { full_name: a.doctor_name }
      };
    }
  } catch (_) {}
  return a;
};

const updateLiveQueueMetricForDoctor = async (doctorId) => {
  if (!doctorId) return;

  const waitingStatuses = ['requested', 'scheduled'];

  const [waitingCount, nextScheduled] = await Promise.all([
    Appointment.countDocuments({ doctor_id: doctorId, status: { $in: waitingStatuses } }),
    Appointment.findOne({ doctor_id: doctorId, status: 'scheduled' })
      .sort({ appointment_date: 1, time_slot: 1, created_at: 1 })
      .select('patient_id')
  ]);

  await LiveQueueMetric.findOneAndUpdate(
    { doctor_id: doctorId },
    {
      doctor_id: doctorId,
      current_patient_id: nextScheduled ? nextScheduled.patient_id : null,
      total_waiting_count: waitingCount || 0,
      average_delay_duration_mins: 0,
      last_updated: new Date()
    },
    { upsert: true, new: true }
  );
};

exports.getAppointments = async (req, res) => {
  try {
    const { status, patient_id, doctor_id, hospital_id, limit = 50, offset = 0 } = req.query;
    const query = {};

    if (status) query.status = status;
    if (patient_id) query.patient_id = patient_id;
    if (doctor_id) query.doctor_id = doctor_id;
    if (hospital_id) query.hospital_id = hospital_id;

    if (req.user.role === 'patient') {
      const pat = await Patient.findOne({ user_id: req.user._id });
      if (pat) query.patient_id = pat._id;
    }

    const appointments = await Appointment.find(query)
      .sort({ appointment_date: -1 })
      .skip(parseInt(offset))
      .limit(parseInt(limit));

    const mapped = await Promise.all(appointments.map(apt => populateAppointmentDetails(apt)));

    res.json(mapped);
  } catch (error) {
    console.error('Error fetching appointments:', error);
    res.status(500).json({ error: 'Failed to fetch appointments' });
  }
};

exports.getAppointment = async (req, res) => {
  try {
    const appointment = await Appointment.findById(req.params.id);
    if (!appointment) return res.status(404).json({ error: 'Appointment not found' });
    res.json(await populateAppointmentDetails(appointment));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch appointment' });
  }
};

exports.createAppointment = async (req, res) => {
  try {
    const {
      patient_id,
      doctor_id,
      hospital_id,
      appointment_date,
      time_slot,
      reason,
      notes,
      raw_symptoms,
      ai_classified_specialty,
      ai_urgency_level,
      is_critical
    } = req.body;

    if (!patient_id || !doctor_id || !appointment_date) {
      return res.status(400).json({ error: 'patient_id, doctor_id, and appointment_date are required' });
    }

    // Conflict check: same doctor + same date + same time slot
    const conflict = await Appointment.findOne({
      doctor_id,
      appointment_date: new Date(appointment_date),
      time_slot,
      status: { $nin: ['cancelled', 'noShow'] }
    });

    if (conflict) {
      return res.status(409).json({ error: 'This time slot is already booked for the doctor.' });
    }

    // Prevent duplicate by same patient
    const dup = await Appointment.findOne({
      patient_id,
      doctor_id,
      appointment_date: new Date(appointment_date),
      time_slot,
      status: { $nin: ['cancelled', 'noShow'] }
    });

    if (dup) {
      return res.status(409).json({ error: 'You already booked this doctor for the selected time.' });
    }

    const derivedCritical = typeof is_critical === 'boolean'
      ? is_critical
      : ai_urgency_level === 'High';

    const appointment = await Appointment.create({
      patient_id,
      doctor_id,
      hospital_id: hospital_id || null,
      appointment_date: new Date(appointment_date),
      time_slot: time_slot || '',
      raw_symptoms: raw_symptoms || '',
      ai_classified_specialty: ai_classified_specialty || undefined,
      ai_urgency_level: ai_urgency_level || undefined,
      is_critical: derivedCritical,
      status: 'requested',
      reason: reason || '',
      notes: notes || '',
      created_at: new Date()
    });

    try {
      await updateLiveQueueMetricForDoctor(doctor_id);
    } catch (error) {
      console.error('Failed to update live queue metric:', error);
    }

    res.status(201).json(await populateAppointmentDetails(appointment));
  } catch (error) {
    console.error('Error creating appointment:', error);
    res.status(500).json({ error: 'Failed to create appointment' });
  }
};

exports.updateStatus = async (req, res) => {
  try {
    const { status } = req.body;
    if (!status) {
      return res.status(400).json({ error: 'Status is required' });
    }

    const validStatuses = ['requested', 'scheduled', 'completed', 'cancelled', 'noShow'];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({ error: `Status must be one of: ${validStatuses.join(', ')}` });
    }

    const appointment = await Appointment.findByIdAndUpdate(
      req.params.id,
      { status },
      { new: true }
    );

    if (!appointment) return res.status(404).json({ error: 'Appointment not found' });

    // If scheduled, auto-assign doctor to patient if not already assigned
    if (status === 'scheduled') {
      try {
        const patient = await Patient.findById(appointment.patient_id);
        if (patient && !patient.assigned_doctor_id) {
          patient.assigned_doctor_id = appointment.doctor_id;
          await patient.save();
        }
      } catch (_) {}
    }

    try {
      await updateLiveQueueMetricForDoctor(appointment.doctor_id);
    } catch (error) {
      console.error('Failed to update live queue metric:', error);
    }

    res.json(await populateAppointmentDetails(appointment));
  } catch (error) {
    console.error('Error updating appointment status:', error);
    res.status(500).json({ error: 'Failed to update status' });
  }
};

exports.getAppointmentsByPatient = async (req, res) => {
  try {
    const appointments = await Appointment.find({ patient_id: req.params.patientId })
      .sort({ appointment_date: -1 });
    const mapped = await Promise.all(appointments.map(apt => populateAppointmentDetails(apt)));
    res.json(mapped);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch appointments' });
  }
};

exports.getAppointmentsByDoctor = async (req, res) => {
  try {
    const appointments = await Appointment.find({ doctor_id: req.params.doctorId })
      .sort({ appointment_date: -1 });
    const mapped = await Promise.all(appointments.map(apt => populateAppointmentDetails(apt)));
    res.json(mapped);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch appointments' });
  }
};
