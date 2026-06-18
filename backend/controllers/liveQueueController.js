const LiveQueueMetric = require('../models/LiveQueueMetric');
const Doctor = require('../models/Doctor');

exports.getQueue = async (req, res) => {
  try {
    const { doctor_id } = req.query;
    const query = {};
    if (doctor_id) query.doctor_id = doctor_id;

    const metrics = await LiveQueueMetric.find(query)
      .populate('doctor_id', 'user_id')
      .sort({ last_updated: -1 })
      .limit(50);

    res.json(metrics);
  } catch (error) {
    console.error('Error fetching queue metrics:', error);
    res.status(500).json({ error: 'Failed to fetch queue metrics' });
  }
};

exports.updateQueue = async (req, res) => {
  try {
    const { doctor_id, current_patient_id, total_waiting_count, average_delay_duration_mins } = req.body;

    if (!doctor_id) {
      return res.status(400).json({ error: 'doctor_id is required' });
    }

    const metric = await LiveQueueMetric.findOneAndUpdate(
      { doctor_id },
      {
        doctor_id,
        current_patient_id: current_patient_id || null,
        total_waiting_count: total_waiting_count || 0,
        average_delay_duration_mins: average_delay_duration_mins || 0,
        last_updated: new Date()
      },
      { upsert: true, new: true }
    );

    res.json(metric);
  } catch (error) {
    console.error('Error updating queue metric:', error);
    res.status(500).json({ error: 'Failed to update queue metric' });
  }
};
