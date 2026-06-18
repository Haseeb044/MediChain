// lib/screens/doctor_profile_setup.dart
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';

class DoctorProfileSetup extends StatefulWidget {
  const DoctorProfileSetup({super.key});

  @override
  State<DoctorProfileSetup> createState() => _DoctorProfileSetupState();
}

class _DoctorProfileSetupState extends State<DoctorProfileSetup> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedHospitalId;
  List<Map<String, dynamic>> _hospitals = [];

  final _specializationController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();
  final _licenseController = TextEditingController();
  final _feeController = TextEditingController();

  List<String> _selectedDays = [];

  bool _loading = true;
  bool _saving = false;

  final List<String> days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  void initState() {
    super.initState();
    _loadHospitals();
  }

  Future<void> _loadHospitals() async {
    try {
      final hospitals = await ApiService.instance.fetchHospitals();
      if (mounted) {
        setState(() {
          _hospitals = hospitals;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to load hospitals: $e")));
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedHospitalId == null || _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all required fields")));
      return;
    }

    setState(() => _saving = true);

    try {
      final userId = ApiService.instance.currentUser?['id']?.toString();
      if (userId == null) throw Exception("User not authenticated");

      await ApiService.instance.post('/doctors', {
        'user_id': userId,
        'specialization': _specializationController.text.trim(),
        'qualification': _qualificationController.text.trim(),
        'experience_years': int.tryParse(_experienceController.text.trim()) ?? 0,
        'license_number': _licenseController.text.trim(),
        'hospital_id': _selectedHospitalId,
        'available_days': _selectedDays,
        'consultation_fee': _feeController.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Doctor profile created successfully!"), backgroundColor: Colors.green),
      );

      Navigator.pushNamedAndRemoveUntil(context, '/doctor_dashboard', (route) => false);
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
        title: const Text("Complete Doctor Profile"),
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
                    const Text("Welcome Doctor", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1))),
                    const SizedBox(height: 8),
                    const Text("Please complete your profile", style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 30),

                    // Specialization
                    const Text("Specialization *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _specializationController,
                      decoration: InputDecoration(hintText: "e.g. Cardiologist", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                      validator: (val) => val?.trim().isEmpty == true ? "Required" : null,
                    ),
                    const SizedBox(height: 20),

                    // Qualification
                    const Text("Qualification *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _qualificationController,
                      decoration: InputDecoration(hintText: "e.g. MBBS, MD", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                      validator: (val) => val?.trim().isEmpty == true ? "Required" : null,
                    ),
                    const SizedBox(height: 20),

                    // Experience
                    const Text("Experience Years *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _experienceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(hintText: "e.g. 10", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                      validator: (val) => val?.trim().isEmpty == true ? "Required" : null,
                    ),
                    const SizedBox(height: 20),

                    // License Number
                    const Text("License Number *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _licenseController,
                      decoration: InputDecoration(hintText: "Enter license", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                      validator: (val) => val?.trim().isEmpty == true ? "Required" : null,
                    ),
                    const SizedBox(height: 20),

                    // Hospital
                    const Text("Hospital *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedHospitalId,
                      hint: const Text("Choose hospital"),
                      items: _hospitals.map((h) => DropdownMenuItem(value: h['hospital_id'].toString(), child: Text(h['hospital_name']))).toList(),
                      onChanged: (val) => setState(() => _selectedHospitalId = val),
                      validator: (val) => val == null ? "Required" : null,
                      decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                    ),
                    const SizedBox(height: 20),

                    // Available Days
                    const Text("Available Days *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: days.map((day) {
                        final selected = _selectedDays.contains(day);
                        return ChoiceChip(
                          label: Text(day),
                          selected: selected,
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _selectedDays.add(day);
                              } else {
                                _selectedDays.remove(day);
                              }
                            });
                          },
                          selectedColor: const Color(0xFF00ACC1),
                          labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Consultation Fee
                    const Text("Consultation Fee *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _feeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(hintText: "e.g. 1500", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey[50]),
                      validator: (val) => val?.trim().isEmpty == true ? "Required" : null,
                    ),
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
    _specializationController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    _licenseController.dispose();
    _feeController.dispose();
    super.dispose();
  }
}
