// lib/screens/patient_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _insuranceController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _chronicController = TextEditingController();

  String? _gender;
  String? _bloodGroup;
  String? _hospitalName;
  String? _dobDisplay;

  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  String? _userId;

  final List<String> genders = ['Male', 'Female', 'Other'];
  final List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  // Map to convert database enum to display format
  final Map<String, String> bloodGroupEnumToDisplay = {
    'A_positive': 'A+',
    'A_negative': 'A-',
    'B_positive': 'B+',
    'B_negative': 'B-',
    'AB_positive': 'AB+',
    'AB_negative': 'AB-',
    'O_positive': 'O+',
    'O_negative': 'O-',
  };

  // Map to convert display format to database enum
  final Map<String, String> bloodGroupDisplayToEnum = {
    'A+': 'A_positive',
    'A-': 'A_negative',
    'B+': 'B_positive',
    'B-': 'B_negative',
    'AB+': 'AB_positive',
    'AB-': 'AB_negative',
    'O+': 'O_positive',
    'O-': 'O_negative',
  };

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

      // Load from users table
      final userRes =
          await ApiService.instance.get('/auth/me') as Map<String, dynamic>;

      // Load from patients table
      final patientsData = await ApiService.instance.get(
        '/patients',
        queryParams: {'user_id': _userId!},
      );
      final patientRes = (patientsData is List && patientsData.isNotEmpty)
          ? patientsData[0] as Map<String, dynamic>
          : <String, dynamic>{};

      // Fill data
      final userData = userRes['user'] as Map<String, dynamic>? ?? {};
      _nameController.text = userData['full_name'] ?? 'Patient';
      _emailController.text = userData['email'] ?? '';
      _phoneController.text = userData['phone_number'] ?? '';

      _gender = patientRes['gender'];

      // Convert blood group from database enum to display format
      final dbBloodGroup = patientRes['blood_group'] as String?;
      _bloodGroup = dbBloodGroup != null
          ? bloodGroupEnumToDisplay[dbBloodGroup]
          : null;

      _addressController.text = patientRes['address'] ?? '';
      final emergency =
          patientRes['emergency_contact'] as Map<String, dynamic>? ?? {};
      _emergencyNameController.text = emergency['name'] ?? '';
      _emergencyPhoneController.text = emergency['phone'] ?? '';
      _insuranceController.text = patientRes['insurance_number'] ?? '';

      final allergiesList = patientRes['allergies'] as List<dynamic>? ?? [];
      _allergiesController.text = allergiesList.join(', ');

      final chronicList =
          patientRes['chronic_diseases'] as List<dynamic>? ?? [];
      _chronicController.text = chronicList.join(', ');

      _hospitalName = null; // Hospital not part of patient profile
      _dobDisplay = patientRes['date_of_birth'] != null
          ? DateFormat(
              'dd MMMM yyyy',
            ).format(DateTime.parse(patientRes['date_of_birth']))
          : 'Not Set';

      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading patient profile: $e');
      if (mounted) setState(() => _isLoading = false);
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

      // Convert blood group from display format to database enum
      final bloodGroupEnum = _bloodGroup != null
          ? bloodGroupDisplayToEnum[_bloodGroup]
          : null;

      // Update patients table
      final patientsData = await ApiService.instance.get(
        '/patients',
        queryParams: {'user_id': _userId!},
      );
      final patientId = (patientsData is List && patientsData.isNotEmpty)
          ? (patientsData[0] as Map)['patient_id']?.toString()
          : null;
      if (patientId != null) {
        await ApiService.instance.put('/patients/$patientId', {
          'blood_group': bloodGroupEnum,
          'gender': _gender,
          'address': _addressController.text.trim(),
          'emergency_contact_name': _emergencyNameController.text.trim(),
          'emergency_contact_phone': _emergencyPhoneController.text.trim(),
          'insurance_number': _insuranceController.text.trim().isEmpty
              ? null
              : _insuranceController.text.trim(),
          'allergies': _allergiesController.text.trim().isEmpty
              ? []
              : _allergiesController.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList(),
          'chronic_diseases': _chronicController.text.trim().isEmpty
              ? []
              : _chronicController.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      setState(() => _isEditing = false);
      _loadProfile(); // Refresh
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
    return name.isNotEmpty ? name[0].toUpperCase() : 'P';
  }

  Widget _buildEditableField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            readOnly: !_isEditing,
            keyboardType: keyboardType,
            maxLines:
                label == 'Address' ||
                    label.contains('Allergies') ||
                    label.contains('Chronic')
                ? 3
                : 1,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: const Color(0xFF00ACC1)),
              filled: true,
              fillColor: !_isEditing ? Colors.grey.shade100 : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF00ACC1),
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: value,
            items: items
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: _isEditing ? onChanged : null,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: const Color(0xFF00ACC1)),
              filled: true,
              fillColor: !_isEditing ? Colors.grey.shade100 : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF00ACC1),
                  width: 2,
                ),
              ),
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
    final name = _nameController.text.isEmpty
        ? 'Patient'
        : _nameController.text;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF00ACC1)),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
                        ),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(30),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 10,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            child: Text(
                              _getInitials(name),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00ACC1),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Patient',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
                          const Text(
                            'Personal Information',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),

                          _buildEditableField(
                            label: 'Full Name',
                            controller: _nameController,
                            icon: Icons.person,
                          ),
                          _buildEditableField(
                            label: 'Email Address',
                            controller: _emailController,
                            icon: Icons.email,
                          ),
                          _buildEditableField(
                            label: 'Phone Number',
                            controller: _phoneController,
                            icon: Icons.phone,
                            keyboardType: TextInputType.phone,
                          ),

                          const SizedBox(height: 30),
                          const Divider(thickness: 1),
                          const SizedBox(height: 20),

                          const Text(
                            'Medical Information',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),

                          _buildDropdown(
                            label: 'Gender',
                            value: _gender,
                            items: genders,
                            onChanged: (val) => setState(() => _gender = val),
                            icon: Icons.person_outline,
                          ),
                          _buildDropdown(
                            label: 'Blood Group',
                            value: _bloodGroup,
                            items: bloodGroups,
                            onChanged: (val) =>
                                setState(() => _bloodGroup = val),
                            icon: Icons.bloodtype,
                          ),

                          _buildInfoRow(
                            'Date of Birth',
                            _dobDisplay ?? 'Not Set',
                            Icons.calendar_today,
                          ),

                          // Hospital row removed; selection occurs during appointment booking
                          _buildEditableField(
                            label: 'Address',
                            controller: _addressController,
                            icon: Icons.home,
                          ),

                          _buildEditableField(
                            label: 'Emergency Contact Name',
                            controller: _emergencyNameController,
                            icon: Icons.contact_emergency,
                          ),
                          _buildEditableField(
                            label: 'Emergency Contact Phone',
                            controller: _emergencyPhoneController,
                            icon: Icons.contact_phone,
                            keyboardType: TextInputType.phone,
                          ),

                          _buildEditableField(
                            label: 'Insurance Number (Optional)',
                            controller: _insuranceController,
                            icon: Icons.credit_card,
                          ),
                          _buildEditableField(
                            label: 'Allergies (Optional)',
                            controller: _allergiesController,
                            icon: Icons.warning,
                          ),
                          _buildEditableField(
                            label: 'Chronic Diseases (Optional)',
                            controller: _chronicController,
                            icon: Icons.healing,
                          ),

                          const SizedBox(height: 40),

                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _isSaving
                                      ? null
                                      : () {
                                          if (_isEditing)
                                            _saveProfile();
                                          else
                                            setState(() => _isEditing = true);
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF00ACC1),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isSaving
                                      ? const CircularProgressIndicator(
                                          color: Colors.white,
                                        )
                                      : Text(
                                          _isEditing
                                              ? 'Save Changes'
                                              : 'Edit Profile',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                ),
                              ),
                              if (_isEditing) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      setState(() => _isEditing = false);
                                      _loadProfile(); // Reload to cancel changes
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      side: const BorderSide(
                                        color: Color(0xFF00ACC1),
                                        width: 2,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Cancel',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF00ACC1),
                                      ),
                                    ),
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
    _addressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _insuranceController.dispose();
    _allergiesController.dispose();
    _chronicController.dispose();
    super.dispose();
  }
}
