// lib/screens/profile_setup_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedHospitalId;
  List<Map<String, dynamic>> _hospitals = [];

  String? _staffType;
  final _departmentController = TextEditingController();
  String? _shift;

  bool _loading = true;
  bool _saving = false;

  final List<String> staffTypes = [
    'nurse',
    'receptionist',
    'technician',
    'pharmacist',
    'administrator'
  ];

  final List<String> shifts = ['Morning', 'Evening', 'Night'];

  @override
  void initState() {
    super.initState();
    _enforceNoAdminAccess();
    _loadHospitals();
  }

  Future<void> _enforceNoAdminAccess() async {
    try {
      final role = await ApiService.instance.getUserRole();
      if (role != null && role.toLowerCase() == 'admin') {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Admins do not need to complete a profile.')),
        );
        Navigator.pushNamedAndRemoveUntil(context, '/admin_dashboard', (route) => false);
      }
    } catch (_) {}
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load hospitals: $e")),
        );
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedHospitalId == null || _staffType == null || _shift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields")),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final userId = ApiService.instance.currentUser?['id']?.toString();
      if (userId == null) throw Exception("User not authenticated");

      // INSERT into staff table (staff_id will be auto-generated)
      await ApiService.instance.post('/staff', {
        'user_id': userId,
        'staff_type': _staffType,
        'department': _departmentController.text.trim(),
        'hospital_id': _selectedHospitalId,
        'shift': _shift,
        'joining_date': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Profile created successfully! Welcome aboard!"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );

      // Go to Staff Dashboard
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/staff_dashboard',
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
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
        title: const Text("Complete Your Staff Profile"),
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
                    const Text(
                      "Welcome to MediChain HMS",
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1)),
                    ),
                    const SizedBox(height: 8),
                    const Text("Please complete your profile to get started", style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 30),

                    // Staff Type
                    const Text("Staff Type *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _staffType,
                      hint: const Text("Select your role"),
                      items: staffTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(type[0].toUpperCase() + type.substring(1)),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _staffType = val),
                      validator: (val) => val == null ? "Please select staff type" : null,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Department
                    const Text("Department *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _departmentController,
                      decoration: InputDecoration(
                        hintText: "e.g. Cardiology, Pharmacy, Reception",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      validator: (val) => val?.trim().isEmpty == true ? "Enter department" : null,
                    ),
                    const SizedBox(height: 20),

                    // Hospital
                    const Text("Hospital *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedHospitalId,
                      hint: const Text("Choose your hospital"),
                      items: _hospitals.map((h) {
                        return DropdownMenuItem(
                          value: h['hospital_id'].toString(),
                          child: Text(h['hospital_name']),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedHospitalId = val),
                      validator: (val) => val == null ? "Please select hospital" : null,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Shift
                    const Text("Shift *", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _shift,
                      hint: const Text("Select shift"),
                      items: shifts.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (val) => setState(() => _shift = val),
                      validator: (val) => val == null ? "Please select shift" : null,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Joining Date (Auto-filled)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00ACC1).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF00ACC1)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, color: Color(0xFF00ACC1)),
                          const SizedBox(width: 12),
                          Text(
                            "Joining Date: ${DateFormat('dd MMMM yyyy').format(DateTime.now())}",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _saveAndContinue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00ACC1),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _saving
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                                "Save & Continue",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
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
    _departmentController.dispose();
    super.dispose();
  }
}
