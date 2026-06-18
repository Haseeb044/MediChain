const Hospital = require('../models/Hospital');

exports.getHospitals = async (req, res) => {
  try {
    const hospitals = await Hospital.find().sort({ hospital_name: 1 });
    const mapped = hospitals.map(h => ({
      hospital_id: h._id,
      hospital_name: h.hospital_name,
      address: h.address,
      city: h.city,
      phone_number: h.phone_number,
      email: h.email,
      license_number: h.license_number
    }));
    res.json(mapped);
  } catch (error) {
    console.error('Error fetching hospitals:', error);
    res.status(500).json({ error: 'Failed to fetch hospitals' });
  }
};

exports.getHospital = async (req, res) => {
  try {
    const hospital = await Hospital.findById(req.params.id);
    if (!hospital) return res.status(404).json({ error: 'Hospital not found' });
    res.json(hospital);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch hospital' });
  }
};

exports.createHospital = async (req, res) => {
  try {
    const { hospital_name, address, city, phone_number, email, license_number } = req.body;
    if (!hospital_name) {
      return res.status(400).json({ error: 'Hospital name is required' });
    }
    const hospital = await Hospital.create({ hospital_name, address, city, phone_number, email, license_number });
    res.status(201).json(hospital);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create hospital' });
  }
};

exports.updateHospital = async (req, res) => {
  try {
    const hospital = await Hospital.findByIdAndUpdate(req.params.id, req.body, { new: true, runValidators: true });
    if (!hospital) return res.status(404).json({ error: 'Hospital not found' });
    res.json(hospital);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update hospital' });
  }
};

exports.deleteHospital = async (req, res) => {
  try {
    const hospital = await Hospital.findByIdAndDelete(req.params.id);
    if (!hospital) return res.status(404).json({ error: 'Hospital not found' });
    res.json({ message: 'Hospital deleted' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete hospital' });
  }
};
