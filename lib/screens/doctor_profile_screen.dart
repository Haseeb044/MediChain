// lib/screens/doctor_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _specializationController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _licenseController = TextEditingController();
  final _feeController = TextEditingController();

  List<String> _availableDays = [];
  String? _hospitalName;

  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  String? _userId;

  final List<String> days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      _userId = user['id']?.toString();

      final userRes = await ApiService.instance.get('/auth/me') as Map<String, dynamic>;

      final doctorsData = await ApiService.instance.get('/doctors', queryParams: {'user_id': _userId!});
      final doctorRes = (doctorsData is List && doctorsData.isNotEmpty)
          ? doctorsData[0] as Map<String, dynamic>
          : <String, dynamic>{};

      final hospitalData = doctorRes['hospital'] as Map<String, dynamic>?;

      final userData = userRes['user'] as Map<String, dynamic>? ?? {};

      _nameController.text = userData['full_name'] ?? 'Doctor';
      _emailController.text = userData['email'] ?? '';
      _phoneController.text = userData['phone_number'] ?? '';

      _specializationController.text = doctorRes['specialization'] ?? '';
      _qualificationController.text = doctorRes['qualification'] ?? '';
      _experienceController.text = doctorRes['experience_years']?.toString() ?? '';
      _licenseController.text = doctorRes['license_number'] ?? '';
      _feeController.text = doctorRes['consultation_fee'] ?? '';
      _availableDays = List<String>.from(doctorRes['available_days'] ?? []);

      _hospitalName = hospitalData?['hospital_name'] ?? 'Not Assigned';

      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading doctor profile: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await ApiService.instance.put('/auth/me', {
        'full_name': _nameController.text.trim(),
        'phone_number': _phoneController.text.trim(),
      });

      final doctorsData = await ApiService.instance.get('/doctors', queryParams: {'user_id': _userId!});
      final doctorId = (doctorsData is List && doctorsData.isNotEmpty)
          ? (doctorsData[0] as Map)['doctor_id']?.toString()
          : null;
      if (doctorId != null) {
        await ApiService.instance.put('/doctors/$doctorId', {
          'specialization': _specializationController.text.trim(),
          'qualification': _qualificationController.text.trim(),
          'experience_years': int.tryParse(_experienceController.text.trim()) ?? 0,
          'license_number': _licenseController.text.trim(),
          'consultation_fee': _feeController.text.trim(),
          'available_days': _availableDays,
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
      );

      setState(() => _isEditing = false);
      _loadProfile();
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
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : 'D';
  }

  Widget _buildEditableField({required String label, required TextEditingController controller, required IconData icon, TextInputType? keyboardType}) {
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
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: const Color(0xFF00ACC1)),
              filled: true,
              fillColor: !_isEditing ? Colors.grey.shade100 : Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00ACC1), width: 2)),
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
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _nameController.text.isEmpty ? 'Doctor' : _nameController.text;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.of(context).pop()),
        title: const Text('My Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)]))),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)]),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))],
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(radius: 50, backgroundColor: Colors.white, child: Text(_getInitials(name), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1)))),
                        const SizedBox(height: 16),
                        Text(name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 8),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(20)), child: const Text('Doctor', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Personal Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),

                        _buildEditableField(label: 'Full Name', controller: _nameController, icon: Icons.person),
                        _buildEditableField(label: 'Email Address', controller: _emailController, icon: Icons.email),
                        _buildEditableField(label: 'Phone Number', controller: _phoneController, icon: Icons.phone, keyboardType: TextInputType.phone),

                        const SizedBox(height: 30),
                        const Divider(thickness: 1),
                        const SizedBox(height: 20),

                        const Text('Professional Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),

                        _buildEditableField(label: 'Specialization', controller: _specializationController, icon: Icons.medical_services),
                        _buildEditableField(label: 'Qualification', controller: _qualificationController, icon: Icons.school),
                        _buildEditableField(label: 'Experience (Years)', controller: _experienceController, icon: Icons.work_history, keyboardType: TextInputType.number),
                        _buildEditableField(label: 'License Number', controller: _licenseController, icon: Icons.badge),
                        _buildEditableField(label: 'Consultation Fee', controller: _feeController, icon: Icons.attach_money, keyboardType: TextInputType.number),

                        _buildInfoRow('Hospital', _hospitalName ?? 'Not Assigned', Icons.local_hospital),

                        // Available Days (chips)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                               Text('Available Days', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700, fontSize: 14)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: days.map((day) {
                                  final selected = _availableDays.contains(day);
                                  return ChoiceChip(
                                    label: Text(day),
                                    selected: selected,
                                    onSelected: _isEditing ? (val) {
                                      setState(() {
                                        if (val) _availableDays.add(day);
                                        else _availableDays.remove(day);
                                      });
                                    } : null,
                                    selectedColor: const Color(0xFF00ACC1),
                                    labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 40),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isSaving ? null : () {
                                  if (_isEditing) _saveProfile();
                                  else setState(() => _isEditing = true);
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00ACC1), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : Text(_isEditing ? 'Save Changes' : 'Edit Profile', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                              ),
                            ),
                            if (_isEditing) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => setState(() => _isEditing = false),
                                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: const BorderSide(color: Color(0xFF00ACC1), width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
    _specializationController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    _licenseController.dispose();
    _feeController.dispose();
    super.dispose();
  }
}
