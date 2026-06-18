// lib/screens/create_medical_record_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/MedicalRecordDBLayer2.dart';

class CreateMedicalRecordScreen extends StatefulWidget {
  const CreateMedicalRecordScreen({super.key});

  @override
  State<CreateMedicalRecordScreen> createState() => _CreateMedicalRecordScreenState();
}

class _CreateMedicalRecordScreenState extends State<CreateMedicalRecordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _detailsController = TextEditingController();
  final _resultsController = TextEditingController();
  final _conductedByController = TextEditingController();
  final _notesController = TextEditingController();
  
  // Date controllers for display
  final _sampleDateController = TextEditingController();
  final _resultDateController = TextEditingController();

  // Form State Variables
  String? _selectedTestType;
  DateTime? _sampleDate;
  DateTime? _resultDate;
  
  String? _doctorId; // The logged-in doctor's PK
  String? _doctorFullName;
  String? _patientId; // The selected patient's PK

  // Doctor's patients for dropdown
  List<Map<String, dynamic>> _myPatients = [];

  bool _isLoading = true;
  bool _isSaving = false;
  
  // NOTE: For simplicity, attachment URLs will be managed as a single text field initially.
  // We will assume a list of URLs is generated in the future. For now, it's an empty list.

  final MedicalRecordDBLayer2 _dbLayer = MedicalRecordDBLayer2();

  // List of Test Types from your DB ENUM
  final List<String> _testTypes = [
    'blood_test', 'xray', 'mri', 'ct_scan', 'ultrasound', 'ecg', 'other'
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final uid = ApiService.instance.userId;
    if (uid == null) {
      _showError('Doctor not logged in.');
      if (mounted) Navigator.pop(context);
      return;
    }
    
    // 1. Get Doctor's PK and Name
    try {
      final doctorsList = await ApiService.instance.get('/doctors', queryParams: {'user_id': uid});
      Map<String, dynamic> doctorRes;
      if (doctorsList is List && doctorsList.isNotEmpty) {
        doctorRes = doctorsList[0] as Map<String, dynamic>;
      } else {
        doctorRes = <String, dynamic>{};
      }
      
      _doctorId = doctorRes['doctor_id']?.toString();
      _doctorFullName = doctorRes['full_name']?.toString();

      if (_doctorId == null) {
        _showError('Doctor profile not found.');
        if (mounted) Navigator.pop(context);
        return;
      }

      // 2. Load patients who booked appointments with this doctor
      try {
        final resp = await ApiService.instance.get('/appointments/by-doctor/$_doctorId');
        final appointments = List<Map<String, dynamic>>.from(resp as List<dynamic>? ?? []);

        const excludedStatuses = {'cancelled', 'noShow'};
        final seen = <String>{};
        final patients = <Map<String, dynamic>>[];

        for (final apt in appointments) {
          final status = apt['status']?.toString() ?? '';
          if (excludedStatuses.contains(status)) continue;

          final patientId = apt['patient_id']?.toString();
          if (patientId == null || patientId.isEmpty) continue;
          if (seen.contains(patientId)) continue;

          final patientName = apt['patient_name']?.toString()
              ?? apt['patient']?['users']?['full_name']?.toString();

          patients.add({
            'patient_id': patientId,
            'users': {'full_name': patientName ?? 'Unknown Patient'}
          });
          seen.add(patientId);
        }

        _myPatients = patients;
      } catch (e) {
        _myPatients = [];
      }

      // Default conducted by to the logged-in doctor
      _conductedByController.text = 'Dr. $_doctorFullName';

      setState(() => _isLoading = false);

    } catch (e) {
      print('Error loading doctor info: $e');
      _showError('Failed to load doctor details.');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- Helper Functions ---
  String _formatTestType(String type) {
    return type.replaceAll('_', ' ').split(' ').map((word) => word[0].toUpperCase() + word.substring(1)).join(' ');
  }

  Future<void> _selectDate(TextEditingController controller, Function(DateTime) setter) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF00ACC1)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      if (mounted) {
        setState(() {
          setter(picked);
          controller.text = DateFormat('dd MMMM yyyy').format(picked);
        });
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  Future<void> _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;
    if (_patientId == null || _doctorId == null) {
      return _showError('System error: User or patient details missing.');
    }
    if (_sampleDate == null || _resultDate == null) {
      return _showError('Please select both sample and result dates.');
    }
    
    setState(() => _isSaving = true);
    
    try {
      await _dbLayer.createRecord(
        patientId: _patientId!,
        doctorId: _doctorId!, // Doctor ID passed as a separate argument
        // hospitalId removed as it's not in medical_records schema
        // visitId removed as it's not in medical_records schema
        // title removed as it's not in medical_records schema
        testType: _selectedTestType!,
        sampleDate: _sampleDate!,
        resultDate: _resultDate!,
        testDetails: _detailsController.text.trim(),
        results: _resultsController.text.trim(),
        conductedBy: _conductedByController.text.trim(), // Name of conductor
        attachmentUrls: [], // Assuming no file upload for now
        notes: _notesController.text.trim(),
      );
      
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medical Record created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // Go back to Patient Detail Screen
      
    } catch (e) {
      if (mounted) {
        _showError('Failed to create record: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
  
  @override
  void dispose() {
    _detailsController.dispose();
    _resultsController.dispose();
    _conductedByController.dispose();
    _notesController.dispose();
    _sampleDateController.dispose();
    _resultDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedPatientName = _selectedPatientName;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('New Medical Record', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF00ACC1),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                   children: [
                    // Patient selection
                    _buildSectionHeader('Patient') ,
                    _buildPatientDropdown(),
                    const SizedBox(height: 8),
                    _buildPatientHeader(selectedPatientName),
                    const SizedBox(height: 30),

                    // --- Test Type and Conductor ---
                    _buildSectionHeader('Record Details'),
                    _buildTestTypeDropdown(),
                    const SizedBox(height: 16),
                    _buildConductedByField(),
                    const SizedBox(height: 30),

                    // --- Dates ---
                    _buildSectionHeader('Date Information'),
                    Row(
                      children: [
                        Expanded(child: _buildDateField('Sample Date *', _sampleDateController, (date) => _sampleDate = date)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildDateField('Result Date *', _resultDateController, (date) => _resultDate = date)),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // --- Test Details & Results ---
                    _buildSectionHeader('Clinical Information'),
                    _buildDetailField('Test Details *', _detailsController, maxLines: 3),
                    const SizedBox(height: 16),
                    _buildDetailField('Results/Findings *', _resultsController, maxLines: 4),
                    const SizedBox(height: 16),
                    _buildDetailField('Notes (Optional)', _notesController, maxLines: 3, isRequired: false),
                    
                    // NOTE: Attachment URLs field omitted for now, as it requires file upload logic.

                    const SizedBox(height: 40),

                    // --- Save Button ---
                    _buildSaveButton(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
      ),
    );
  }

  // --- Widget Builders ---

  Widget _buildPatientHeader(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF00ACC1).withOpacity(0.1),
            child: const Icon(Icons.person_pin, color: Color(0xFF00ACC1)),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Patient:', style: TextStyle(fontSize: 12, color: Colors.grey)),
              Text(
                name,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String get _selectedPatientName {
    final p = _myPatients.firstWhere(
      (e) => e['patient_id']?.toString() == _patientId,
      orElse: () => {},
    );
    final dynamic name = p['users']?['full_name'] ?? p['full_name'];
    return (name ?? _patientId ?? 'Select a patient').toString();
  }

  Widget _buildPatientDropdown() {
    return DropdownButtonFormField<String>(
      value: _patientId,
      items: _myPatients.map((p) {
        final id = p['patient_id']?.toString() ?? '';
        final name = p['users']?['full_name']?.toString() ?? 'Unknown Patient';
        return DropdownMenuItem<String>(
          value: id,
          child: Text(name)
        );
      }).toList(),
      onChanged: (val) => setState(() => _patientId = val),
      validator: (val) => val == null || val.isEmpty ? 'Please select a patient' : null,
      decoration: _inputDecoration.copyWith(
        hintText: 'Select Patient *',
        prefixIcon: const Icon(Icons.people, color: Color(0xFF00ACC1)),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }

  Widget _buildTestTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedTestType,
      decoration: _inputDecoration.copyWith(
        hintText: 'Select Test Type *',
        prefixIcon: const Icon(Icons.science, color: Color(0xFF00ACC1)),
      ),
      items: _testTypes.map((type) {
        return DropdownMenuItem(
          value: type,
          child: Text(_formatTestType(type)),
        );
      }).toList(),
      onChanged: (val) {
        setState(() => _selectedTestType = val);
      },
      validator: (val) => val == null ? 'Please select a test type' : null,
    );
  }

  Widget _buildConductedByField() {
    return TextFormField(
      controller: _conductedByController,
      decoration: _inputDecoration.copyWith(
        hintText: 'Conducted By (e.g., Dr. Smith, Lab XYZ) *',
        prefixIcon: const Icon(Icons.person_search, color: Color(0xFF00ACC1)),
      ),
      validator: (val) => val?.trim().isEmpty == true ? 'Please enter who conducted the test' : null,
    );
  }

  Widget _buildDateField(String label, TextEditingController controller, Function(DateTime) setter) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _selectDate(controller, setter),
      decoration: _inputDecoration.copyWith(
        hintText: label,
        prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF00ACC1)),
      ),
      validator: (val) => val?.trim().isEmpty == true ? 'Required' : null,
    );
  }

  Widget _buildDetailField(String label, TextEditingController controller, {int maxLines = 1, bool isRequired = true}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: _inputDecoration.copyWith(
        hintText: label,
        prefixIcon: maxLines > 1 ? null : const Icon(Icons.edit_note, color: Color(0xFF00ACC1)),
        contentPadding: maxLines > 1 ? const EdgeInsets.all(16) : null,
      ),
      validator: (val) {
        if (isRequired && val?.trim().isEmpty == true) {
          return 'This field is required';
        }
        return null;
      },
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _saveRecord,
        icon: _isSaving ? Container() : const Icon(Icons.save, color: Colors.white),
        label: Text(
          _isSaving ? 'Saving Record...' : 'Create Medical Record',
          style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00ACC1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 5,
        ),
      ),
    );
  }

  // Common InputDecoration Style
  InputDecoration get _inputDecoration {
    return InputDecoration(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      hintStyle: TextStyle(color: Colors.grey.shade500),
    );
  }
}
