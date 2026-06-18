// lib/screens/create_prescription_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/PrescriptionDBLayer.dart';
import 'package:uuid/uuid.dart'; // FIX: Missing UUID import added

class CreatePrescriptionScreen extends StatefulWidget {
  const CreatePrescriptionScreen({super.key});

  @override
  State<CreatePrescriptionScreen> createState() => _CreatePrescriptionScreenState();
}

class _CreatePrescriptionScreenState extends State<CreatePrescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _diagnosisController = TextEditingController();
  final _notesController = TextEditingController();
  final _followUpDateController = TextEditingController();
  
  // State Variables
  DateTime? _followUpDate;
  String? _doctorId; 
  String? _patientId; 
  bool _isLoading = true;
  bool _isSaving = false;
  // Doctor's patients for dropdown
  List<Map<String, dynamic>> _myPatients = [];

  // Dynamic List for Medicines (Using a unique key for each medicine form)
  List<Map<String, dynamic>> _medicines = [];
  final Uuid uuid = const Uuid(); // Now correctly initialized
  
  // DB Layer
  final PrescriptionDBLayer _dbLayer = PrescriptionDBLayer();


  @override
  void initState() {
    super.initState();
    _initializeData();
    // Start with one empty medicine row
    _addMedicineRow();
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
      // Prefer a non-inner join for resilience
      Map<String, dynamic> doctorRes;
      try {
        final doctorsList = await ApiService.instance.get('/doctors', queryParams: {'user_id': uid});
        doctorRes = (doctorsList is List && doctorsList.isNotEmpty)
            ? doctorsList[0] as Map<String, dynamic>
            : <String, dynamic>{};
      } catch (e) {
        final doctorsList = await ApiService.instance.get('/doctors', queryParams: {'user_id': uid});
        doctorRes = (doctorsList is List && doctorsList.isNotEmpty)
            ? doctorsList[0] as Map<String, dynamic>
            : <String, dynamic>{};
      }
      _doctorId = doctorRes['doctor_id']?.toString();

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

      setState(() => _isLoading = false);

    } catch (e) {
      print('Error loading doctor info: $e');
      _showError('Failed to load doctor details.');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- Dynamic Medicine Form Management ---
  void _addMedicineRow() {
    setState(() {
      _medicines.add({
        'key': uuid.v4(), // Unique key for widget identity
        'nameController': TextEditingController(),
        'dosageController': TextEditingController(),
        'frequencyController': TextEditingController(),
        'durationController': TextEditingController(),
        'instructionsController': TextEditingController(),
      });
    });
  }

  void _removeMedicineRow(String key) {
    if (_medicines.length > 1) {
      setState(() {
        _medicines.removeWhere((item) => item['key'] == key);
      });
    } else {
      _showError('Prescription must contain at least one medicine.');
    }
  }

  Future<void> _selectFollowUpDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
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
          _followUpDate = picked;
          _followUpDateController.text = DateFormat('dd MMMM yyyy').format(picked);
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

  Future<void> _savePrescription() async {
    if (!_formKey.currentState!.validate()) return;
    if (_patientId == null || _doctorId == null) {
      return _showError('System error: User or patient details missing.');
    }
    if (_medicines.isEmpty) {
      return _showError('Please add at least one medicine.');
    }
    
    setState(() => _isSaving = true);

    try {
      // 1. Prepare Medicine List (JSONB Array Structure)
      final medicineListJson = _medicines.map((med) {
        return {
          'medicine_name': (med['nameController'] as TextEditingController).text.trim(),
          'dosage': (med['dosageController'] as TextEditingController).text.trim(),
          'frequency': (med['frequencyController'] as TextEditingController).text.trim(),
          'duration_days': int.tryParse((med['durationController'] as TextEditingController).text.trim() == '' ? '0' : (med['durationController'] as TextEditingController).text.trim()),
          'instructions': (med['instructionsController'] as TextEditingController).text.trim(),
        };
      }).toList();

      // 2. Perform DB Insert
      await _dbLayer.createPrescription(
        patientId: _patientId!,
        doctorId: _doctorId!,
        medicines: medicineListJson, // This is the JSONB array for medicines
        diagnosis: _diagnosisController.text.trim(),
        additionalNotes: _notesController.text.trim(),
        followUpDate: _followUpDate?.toIso8601String(),
      );
      
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescription issued successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // Go back to Patient Detail Screen
      
    } catch (e) {
      if (mounted) {
        _showError('Failed to issue prescription: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _diagnosisController.dispose();
    _notesController.dispose();
    _followUpDateController.dispose();
    for (var med in _medicines) {
      (med['nameController'] as TextEditingController).dispose();
      (med['dosageController'] as TextEditingController).dispose();
      (med['frequencyController'] as TextEditingController).dispose();
      (med['durationController'] as TextEditingController).dispose();
      (med['instructionsController'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patientName = _selectedPatientName;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Write Prescription', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                    // Patient selection + header
                    _buildSectionHeader('Patient'),
                    _buildPatientDropdown(),
                    const SizedBox(height: 8),
                    _buildPatientHeader(patientName),
                    const SizedBox(height: 30),

                    // --- Clinical Details ---
                    _buildSectionHeader('Clinical Details'),
                    _buildDetailField('Diagnosis (ICD-10) *', _diagnosisController, maxLines: 3),
                    const SizedBox(height: 16),
                    _buildDetailField('Additional Notes', _notesController, maxLines: 3, isRequired: false),
                    const SizedBox(height: 16),
                    _buildDateField('Follow-up Date (Optional)', _followUpDateController, _selectFollowUpDate, isRequired: false),
                    const SizedBox(height: 30),

                    // --- Medicines ---
                    _buildMedicinesSection(),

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

  Widget _buildSectionHeader(String title, {Widget? action}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  Widget _buildMedicinesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          'Medication List',
          action: ElevatedButton.icon(
            onPressed: _addMedicineRow,
            icon: const Icon(Icons.add, size: 18, color: Colors.white),
            label: const Text('Add Drug', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ),
        
        ..._medicines.map((med) {
          return _buildMedicineForm(med);
        }).toList(),
      ],
    );
  }

  Widget _buildMedicineForm(Map<String, dynamic> med) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.pink.shade100, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Medicine Details', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)),
              if (_medicines.length > 1)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _removeMedicineRow(med['key']),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _buildDrugNameField(med['nameController']),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildSimpleField('Dosage (e.g., 500mg)', med['dosageController'], isRequired: true)),
              const SizedBox(width: 10),
              Expanded(child: _buildSimpleField('Frequency (e.g., BID)', med['frequencyController'], isRequired: true)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildSimpleField('Duration (Days)', med['durationController'], keyboardType: TextInputType.number, isRequired: true)),
              const SizedBox(width: 10),
              Expanded(child: _buildSimpleField('Instructions', med['instructionsController'], isRequired: false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDrugNameField(TextEditingController controller) {
    return TextFormField(
      controller: controller,
      decoration: _inputDecoration.copyWith(
        hintText: 'Medicine Name *',
        prefixIcon: const Icon(Icons.medical_information, color: Colors.pink),
      ),
      validator: (val) => val?.trim().isEmpty == true ? 'Medicine name is required' : null,
    );
  }

  Widget _buildSimpleField(String hintText, TextEditingController controller, {TextInputType keyboardType = TextInputType.text, bool isRequired = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _inputDecoration.copyWith(
        hintText: hintText + (isRequired ? ' *' : ''),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      validator: (val) {
        if (isRequired && val?.trim().isEmpty == true) {
          return 'Required';
        }
        if (keyboardType == TextInputType.number && val?.isNotEmpty == true && int.tryParse(val!) == null) {
          return 'Must be a number';
        }
        return null;
      },
    );
  }

  Widget _buildDateField(String label, TextEditingController controller, Function onTap, {bool isRequired = true}) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => onTap(),
      decoration: _inputDecoration.copyWith(
        hintText: label,
        prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF00ACC1)),
      ),
      validator: (val) {
        if (isRequired && val?.trim().isEmpty == true) {
          return 'Required';
        }
        return null;
      },
    );
  }

  Widget _buildDetailField(String label, TextEditingController controller, {int maxLines = 1, bool isRequired = true}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: _inputDecoration.copyWith(
        hintText: label + (isRequired ? ' *' : ''),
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
        onPressed: _isSaving ? null : _savePrescription,
        icon: _isSaving ? Container() : const Icon(Icons.receipt_long, color: Colors.white),
        label: Text(
          _isSaving ? 'Issuing Prescription...' : 'Issue Prescription',
          style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.pink,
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
