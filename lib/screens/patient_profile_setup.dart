// lib/screens/patient_profile_setup.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';

class PatientProfileSetup extends StatefulWidget {
  const PatientProfileSetup({super.key});

  @override
  State<PatientProfileSetup> createState() => _PatientProfileSetupState();
}

class _PatientProfileSetupState extends State<PatientProfileSetup> {
  final _formKey = GlobalKey<FormState>();

  // Hospital selection removed; patient profile independent of hospitals

  final _dobController = TextEditingController();
  String? _gender;
  String? _bloodGroup;
  final _addressController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _insuranceController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _chronicController = TextEditingController();

  DateTime? _selectedDate;

  bool _loading = false;
  bool _saving = false;

  final List<String> genders = ['Male', 'Female', 'Other'];
  
  // Blood groups matching your database enum values exactly
  final Map<String, String> bloodGroups = {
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
    // No hospital loading required
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dobController.text = DateFormat('dd MMMM yyyy').format(picked);
      });
    }
  }

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;
    if (_gender == null || _bloodGroup == null || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all required fields")));
      return;
    }

    setState(() => _saving = true);

    try {
      final userId = ApiService.instance.currentUser?['id']?.toString();
      if (userId == null) throw Exception("User not authenticated");

      // Convert display blood group (A+) to database enum value (A_positive)
      final bloodGroupEnum = bloodGroups[_bloodGroup];
      if (bloodGroupEnum == null) throw Exception("Invalid blood group");

      await ApiService.instance.post('/patients', {
        'user_id': userId,
        'date_of_birth': _selectedDate!.toIso8601String(),
        'gender': _gender,
        'blood_group': bloodGroupEnum,
        'address': _addressController.text.trim(),
        'emergency_contact_name': _emergencyNameController.text.trim(),
        'emergency_contact_phone': _emergencyPhoneController.text.trim(),
        // hospital_id removed per new requirements
        'insurance_number': _insuranceController.text.trim().isEmpty ? null : _insuranceController.text.trim(),
        'allergies': _allergiesController.text.trim().isEmpty ? null : _allergiesController.text.trim(),
        'chronic_diseases': _chronicController.text.trim().isEmpty ? null : _chronicController.text.trim(),
        'registration_date': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile created successfully!"), backgroundColor: Colors.green),
      );

      Navigator.pushNamedAndRemoveUntil(context, '/patient_dashboard', (route) => false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            await AuthService.logout();
            if (context.mounted) {
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
            }
          },
        ),
        title: const Text("Complete Your Profile"),
        backgroundColor: const Color(0xFF00ACC1),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Welcome to MediChain HMS", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1))),
                    const SizedBox(height: 8),
                    const Text("Please complete your profile", style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 30),

                    // Date of Birth
                    const Text("Date of Birth *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _dobController,
                      readOnly: true,
                      onTap: _selectDate,
                      decoration: InputDecoration(
                        hintText: "Select date",
                        prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF00ACC1)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      validator: (val) => _selectedDate == null ? "Required" : null,
                    ),
                    const SizedBox(height: 20),

                    // Gender
                    const Text("Gender *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _gender,
                      hint: const Text("Select gender"),
                      items: genders.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                      onChanged: (val) => setState(() => _gender = val),
                      validator: (val) => val == null ? "Required" : null,
                      decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                    ),
                    const SizedBox(height: 20),

                    // Blood Group
                    const Text("Blood Group *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _bloodGroup,
                      hint: const Text("Select blood group"),
                      items: bloodGroups.keys.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                      onChanged: (val) => setState(() => _bloodGroup = val),
                      validator: (val) => val == null ? "Required" : null,
                      decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                    ),
                    const SizedBox(height: 20),

                    // Address
                    const Text("Address *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _addressController,
                      maxLines: 3,
                      decoration: InputDecoration(hintText: "Enter full address", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                      validator: (val) => val?.trim().isEmpty == true ? "Required" : null,
                    ),
                    const SizedBox(height: 20),

                    // Emergency Contact
                    const Text("Emergency Contact Name *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(controller: _emergencyNameController, decoration: InputDecoration(hintText: "Name", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]), validator: (val) => val?.trim().isEmpty == true ? "Required" : null),
                    const SizedBox(height: 20),

                    const Text("Emergency Contact Phone *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(controller: _emergencyPhoneController, keyboardType: TextInputType.phone, decoration: InputDecoration(hintText: "Phone number", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]), validator: (val) => val?.trim().isEmpty == true ? "Required" : null),
                    const SizedBox(height: 20),

                    // Hospital selection removed; patient sees hospitals during booking only

                    // Optional Fields
                    const Text("Insurance Number (Optional)", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(controller: _insuranceController, decoration: InputDecoration(hintText: "Enter if any", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50])),
                    const SizedBox(height: 20),

                    const Text("Allergies (Optional)", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(controller: _allergiesController, maxLines: 3, decoration: InputDecoration(hintText: "List allergies", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50])),
                    const SizedBox(height: 20),

                    const Text("Chronic Diseases (Optional)", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(controller: _chronicController, maxLines: 3, decoration: InputDecoration(hintText: "List diseases", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50])),
                    const SizedBox(height: 40),

                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _saveAndContinue,
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00ACC1), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text("Save & Continue", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                  ),
                ),
              ),
        ),
      );
    }

  @override
  void dispose() {
    _dobController.dispose();
    _addressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _insuranceController.dispose();
    _allergiesController.dispose();
    _chronicController.dispose();
    super.dispose();
  }
}
