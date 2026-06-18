// lib/screens/staff_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';

class StaffProfileScreen extends StatefulWidget {
  const StaffProfileScreen({super.key});

  @override
  State<StaffProfileScreen> createState() => _StaffProfileScreenState();
}

class _StaffProfileScreenState extends State<StaffProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _departmentController = TextEditingController();

  // Dropdown values (editable)
  String? _selectedStaffType;
  String? _selectedShift;

  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  String? _userId;
  String? _hospitalName;
  String? _joiningDate;

  final List<String> staffTypes = ['nurse', 'receptionist', 'technician', 'pharmacist', 'administrator'];
  final List<String> shifts = ['Morning', 'Evening', 'Night'];

  @override
  void initState() {
    super.initState();
    _loadFullProfile();
  }

  Future<void> _loadFullProfile() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      _userId = user['id']?.toString();

      // Load from users table
      final userResponse = await ApiService.instance.get('/auth/me') as Map<String, dynamic>;

      // Load from staff table
      final staffData = await ApiService.instance.get('/staff', queryParams: {'user_id': _userId!});
      final staffResponse = (staffData is List && staffData.isNotEmpty)
          ? staffData[0] as Map<String, dynamic>
          : <String, dynamic>{};

      final hospitalData = staffResponse['hospital'] as Map<String, dynamic>?;

      // Fill controllers
      final userData = userResponse['user'] as Map<String, dynamic>? ?? {};
      _nameController.text = userData['full_name'] ?? 'Staff Member';
      _emailController.text = userData['email'] ?? '';
      _phoneController.text = userData['phone_number'] ?? '';
      _departmentController.text = staffResponse['department'] ?? '';

      // Fill dropdowns
      _selectedStaffType = staffResponse['staff_type'];
      _selectedShift = staffResponse['shift'];

      // Display only
      _hospitalName = hospitalData?['hospital_name'] ?? 'Not Assigned';
      _joiningDate = staffResponse['joining_date'] != null
          ? DateFormat('dd MMMM yyyy').format(DateTime.parse(staffResponse['joining_date']))
          : 'Not Set';

      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load profile: $e')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      // Update users table
      await ApiService.instance.put('/auth/me', {
        'full_name': _nameController.text.trim(),
        'phone_number': _phoneController.text.trim(),
      });

      // Update staff table (all editable fields)
      final staffData = await ApiService.instance.get('/staff', queryParams: {'user_id': _userId!});
      final staffId = (staffData is List && staffData.isNotEmpty)
          ? (staffData[0] as Map)['staff_id']?.toString()
          : null;
      if (staffId != null) {
        await ApiService.instance.put('/staff/$staffId', {
          'staff_type': _selectedStaffType,
          'department': _departmentController.text.trim(),
          'shift': _selectedShift,
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      setState(() => _isEditing = false);
      _loadFullProfile(); // Refresh display
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'S';
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700, fontSize: 14)),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            readOnly: !_isEditing,
            keyboardType: keyboardType,
            validator: validator,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: const Color(0xFF00ACC1)),
              filled: true,
              fillColor: !_isEditing ? Colors.grey.shade100 : Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00ACC1), width: 2)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700, fontSize: 14)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: value,
            items: items.map((item) => DropdownMenuItem(value: item, child: Text(item[0].toUpperCase() + item.substring(1)))).toList(),
            onChanged: _isEditing ? onChanged : null,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: const Color(0xFF00ACC1)),
              filled: true,
              fillColor: !_isEditing ? Colors.grey.shade100 : Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00ACC1), width: 2)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF00ACC1), size: 20),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 15, color: Colors.black87)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _nameController.text.isEmpty ? 'Staff Member' : _nameController.text;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('My Profile', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Profile Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))],
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(radius: 50, backgroundColor: Colors.white, child: Text(_getInitials(name), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1)))),
                        const SizedBox(height: 16),
                        Text(name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(20)),
                          child: const Text('Staff Member', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Personal Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                        const SizedBox(height: 20),

                        _buildEditableField(label: 'Full Name', controller: _nameController, icon: Icons.person, validator: (v) => v?.trim().isEmpty == true ? 'Required' : null),
                        _buildEditableField(label: 'Email Address', controller: _emailController, icon: Icons.email),
                        _buildEditableField(label: 'Phone Number', controller: _phoneController, icon: Icons.phone, keyboardType: TextInputType.phone),

                        const SizedBox(height: 30),
                        const Divider(color: Colors.grey, thickness: 1),
                        const SizedBox(height: 20),

                        const Text('Staff Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                        const SizedBox(height: 20),

                        _buildDropdownField(
                          label: 'Staff Type',
                          value: _selectedStaffType,
                          items: staffTypes,
                          onChanged: (val) => setState(() => _selectedStaffType = val),
                          icon: Icons.badge,
                        ),

                        _buildEditableField(label: 'Department', controller: _departmentController, icon: Icons.business),

                        _buildDropdownField(
                          label: 'Shift',
                          value: _selectedShift,
                          items: shifts,
                          onChanged: (val) => setState(() => _selectedShift = val),
                          icon: Icons.access_time,
                        ),

                        _buildInfoRow('Hospital', _hospitalName ?? 'Not Assigned', Icons.local_hospital),
                        _buildInfoRow('Joining Date', _joiningDate ?? 'Not Set', Icons.calendar_today),

                        const SizedBox(height: 40),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isSaving
                                    ? null
                                    : () {
                                        if (_isEditing) {
                                          _saveProfile();
                                        } else {
                                          setState(() => _isEditing = true);
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00ACC1),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: _isSaving
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : Text(_isEditing ? 'Save Changes' : 'Edit Profile', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                              ),
                            ),
                            if (_isEditing) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isSaving ? null : () => setState(() => _isEditing = false),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    side: const BorderSide(color: Color(0xFF00ACC1), width: 2),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Cancel', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1))),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    super.dispose();
  }
}
