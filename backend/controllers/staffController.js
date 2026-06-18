const Staff = require('../models/Staff');
const User = require('../models/User');

const mapStaff = (s) => {
  const staff = s.toObject ? s.toObject() : s;
  return {
    staff_id: staff._id,
    user_id: staff.user_id?._id || staff.user_id,
    hospital_id: staff.hospital_id,
    staff_type: staff.staff_type,
    department: staff.department,
    shift: staff.shift,
    joining_date: staff.joining_date,
    is_profile_complete: staff.is_profile_complete,
    full_name: staff._user?.full_name || '',
    email: staff._user?.email || '',
    phone_number: staff._user?.phone_number || ''
  };
};

exports.getStaff = async (req, res) => {
  try {
    const { hospital_id } = req.query;
    const query = {};
    if (hospital_id) query.hospital_id = hospital_id;

    const staffList = await Staff.find(query)
      .populate('user_id', 'full_name email phone_number')
      .sort({ joining_date: -1 });

    const mapped = staffList.map(s => {
      const st = s.toObject();
      st._user = st.user_id;
      st.user_id = st.user_id._id;
      return mapStaff(st);
    });

    res.json(mapped);
  } catch (error) {
    console.error('Error fetching staff:', error);
    res.status(500).json({ error: 'Failed to fetch staff' });
  }
};

exports.getStaffByUser = async (req, res) => {
  try {
    const staff = await Staff.findOne({ user_id: req.params.userId })
      .populate('user_id', 'full_name email phone_number')
      .populate('hospital_id', 'hospital_name');

    if (!staff) return res.status(404).json({ error: 'Staff profile not found' });

    const st = staff.toObject();
    st._user = st.user_id;
    st.user_id = st.user_id._id;

    res.json(mapStaff(st));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch staff' });
  }
};

exports.createStaff = async (req, res) => {
  try {
    const updateData = { ...req.body, is_profile_complete: true };
    let staff = await Staff.findOne({ user_id: req.body.user_id });
    if (staff) {
      staff = await Staff.findByIdAndUpdate(staff._id, updateData, { new: true, runValidators: true });
      return res.status(200).json(staff);
    }
    staff = await Staff.create(updateData);
    res.status(201).json(staff);
  } catch (error) {
    console.error('Create staff error:', error);
    if (error.code === 11000) {
      return res.status(409).json({ error: 'Staff profile already exists for this user' });
    }
    res.status(500).json({ error: 'Failed to create staff' });
  }
};

exports.updateStaff = async (req, res) => {
  try {
    const staff = await Staff.findByIdAndUpdate(req.params.id, req.body, { new: true, runValidators: true });
    if (!staff) return res.status(404).json({ error: 'Staff not found' });
    res.json(staff);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update staff' });
  }
};
