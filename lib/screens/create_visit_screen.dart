// lib/screens/create_visit_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/VisitDBLayer.dart';

class CreateVisitScreen extends StatefulWidget {
  // Optional patient data; if not provided, staff can select a patient
  final Map<String, dynamic>? patientData;

  const CreateVisitScreen({super.key, this.patientData});

  @override
  State<CreateVisitScreen> createState() => _CreateVisitScreenState();
}

class _CreateVisitScreenState extends State<CreateVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _feeController = TextEditingController();
  final _visitDateController = TextEditingController();

  // Form State Variables
  String? _selectedDoctorId;
  DateTime? _selectedVisitDate;
  bool _isPaid = false;

  String? _staffId; // The logged-in staff/doctor PK
  String? _patientId; // The selected patient's PK
  List<Map<String, dynamic>> _doctors = []; // List of doctors in the hospital
  List<Map<String, dynamic>> _patients =
      []; // Patients in the hospital (for selection)

  bool _isLoading = true;
  bool _isSaving = false;

  // DB Layer
  final VisitDBLayer _dbLayer = VisitDBLayer();

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final uid = ApiService.instance.userId;
    if (uid == null) {
      _showError('User not logged in.');
      if (mounted) Navigator.pop(context);
      return;
    }

    // 1. Get current user's role and ID (Staff/Doctor)
    String? role = await ApiService.instance.getUserRole();
    String roleTable = (role == 'doctor') ? 'doctors' : 'staff';
    final idKey = role == 'doctor' ? 'doctor_id' : 'staff_id';

    try {
      final userResList = await ApiService.instance.get('/$roleTable', queryParams: {'user_id': uid});
      final userRes = (userResList is List && userResList.isNotEmpty)
          ? userResList[0] as Map<String, dynamic>
          : <String, dynamic>{};

      String? hospitalId = userRes['hospital_id']?.toString();
      _staffId = userRes[idKey]?.toString();

      if (hospitalId == null) {
        _showError('User not assigned to a hospital.');
        if (mounted) Navigator.pop(context);
        return;
      }

      // 2. Get Patient's PK (if passed)
      _patientId = widget.patientData?['patient_id']?.toString();

      // 3. Fetch Doctors in the same hospital
      final doctorsRes = await ApiService.instance.get('/doctors', queryParams: {'hospital_id': hospitalId});

      _doctors = List<Map<String, dynamic>>.from(doctorsRes as List<dynamic>? ?? []);

      // Set default doctor to the first available or null
      if (_doctors.isNotEmpty) {
        _selectedDoctorId = _doctors.first['doctor_id'].toString();
      }

      // 4. Fetch Patients who have booked an appointment (scheduled/requested)
      if (_patientId == null) {
        try {
          final apptList = await _fetchOpenAppointments(
            hospitalId: hospitalId,
            role: role,
            doctorOrStaffId: _staffId,
          );

          final Set<String> patientIds = apptList
              .map((e) => (e as Map)['patient_id']?.toString())
              .where((id) => id != null && id!.isNotEmpty)
              .cast<String>()
              .toSet();

          if (patientIds.isEmpty) {
            _patients = [];
          } else {
            final Map<String, Map<String, dynamic>> byId = {};
            for (final row in apptList) {
              if (row is! Map) continue;
              final pid = row['patient_id']?.toString();
              if (pid == null || pid.isEmpty) continue;
              final patient = row['patient'] is Map ? Map<String, dynamic>.from(row['patient']) : <String, dynamic>{};
              final users = patient['users'] is Map ? Map<String, dynamic>.from(patient['users']) : <String, dynamic>{};
              final fallbackName = row['patient_name']?.toString() ?? '';

              byId[pid] = {
                'patient_id': pid,
                'users': {
                  'full_name': users['full_name'] ?? fallbackName,
                },
                'full_name': users['full_name'] ?? fallbackName,
              };
            }

            _patients = byId.values.toList();
          }
        } catch (_) {
          _patients = [];
        }
      }

      // Set default fee if available from patient data (e.g., if a consultation fee is pre-set)
      // This is complex, so we will default to 100.00 for now.
      _feeController.text = '100.00';

      // Default visit date/time to now
      _selectedVisitDate = DateTime.now();
      _visitDateController.text = DateFormat(
        'MMM dd, yyyy h:mm a',
      ).format(_selectedVisitDate!);

      setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading initial data: $e');
      _showError('Failed to load initial data.');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- Helper Functions ---
  Future<void> _selectVisitDate() async {
    // Auto-set to now; no picker needed
    final now = DateTime.now();
    setState(() {
      _selectedVisitDate = now;
      _visitDateController.text = DateFormat('MMM dd, yyyy h:mm a').format(now);
    });
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Future<void> _saveVisit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_patientId == null || _selectedDoctorId == null) {
      return _showError('Please select both Patient and Doctor.');
    }
    if (_selectedVisitDate == null) {
      return _showError('Please select the visit date and time.');
    }

    setState(() => _isSaving = true);

    try {
      // NOTE: The VisitDBLayer does not have a create method, so we will insert directly here.
      // This is a common pattern when a separate layer is complex (like the Visits layer).

      // Ensure NOT NULL columns always have values
      // Detect optional FK column visits.appointment_id
      String? _appointmentIdForLink;
      try {
        _appointmentIdForLink = await _findLatestOpenAppointmentId(
          patientId: _patientId!,
          doctorId: _selectedDoctorId!,
        );
      } catch (_) {
        _appointmentIdForLink = null;
      }

      final payload = {
        'patient_id': _patientId!,
        'doctor_id': _selectedDoctorId!,
        'visit_date': _selectedVisitDate!.toIso8601String(),
        'financials': {
          'consultation_fee': (double.tryParse(_feeController.text.trim()) ?? 0.0),
          'is_paid': _isPaid,
        },
        if (_appointmentIdForLink != null)
          'appointment_id': _appointmentIdForLink,
        'type': 'visit',
      };

      await ApiService.instance.post('/health-records', payload);

      // If this visit is linked to a specific appointment, mark it completed directly.
      if (_appointmentIdForLink != null && _appointmentIdForLink!.isNotEmpty) {
        try {
          await ApiService.instance.put('/appointments/$_appointmentIdForLink/status', {
            'status': 'completed',
          });
        } catch (_) {
          // ignore and fall back to heuristic below
        }
      }

      // After visit creation, attempt to mark latest scheduled appointment as completed (best-effort)
      await _completeLatestAppointmentForPatient(
        patientId: _patientId!,
        doctorId: _selectedDoctorId!,
        amount: double.tryParse(_feeController.text.trim()) ?? 0.0,
        isPaid: _isPaid,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visit record created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context); // Go back to Patient List
    } catch (e) {
      if (mounted) {
        _showError('Failed to create visit record: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _feeController.dispose();
    _visitDateController.dispose();
    super.dispose();
  }

  String _resolvePatientName() {
    final widgetName = widget.patientData?['users']?['full_name'] ??
        widget.patientData?['full_name'];
    if (widgetName != null && widgetName.toString().trim().isNotEmpty) {
      return widgetName.toString();
    }

    if (_patients.isNotEmpty && _patientId != null) {
      final match = _patients.firstWhere(
        (p) => p['patient_id']?.toString() == _patientId,
        orElse: () => <String, dynamic>{},
      );
      final users = match['users'];
      final listName = (users is Map ? users['full_name'] : null) ?? match['full_name'];
      if (listName != null && listName.toString().trim().isNotEmpty) {
        return listName.toString();
      }
    }

    return 'Patient';
  }

  @override
  Widget build(BuildContext context) {
    final patientName = _resolvePatientName();

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text(
          'Create New Visit',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00ACC1),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF00ACC1)),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Patient Header Card
                    _buildPatientHeader(patientName),
                    const SizedBox(height: 30),

                    // --- Visit Details ---
                    _buildSectionHeader('Visit Appointment'),
                    _buildPatientSelector(),
                    _buildDoctorDropdown(),
                    const SizedBox(height: 16),
                    _buildVisitDateField(),
                    const SizedBox(height: 30),

                    // Clinical text fields removed per new schema

                    // --- Billing ---
                    _buildSectionHeader('Billing & Payment'),
                    Row(
                      children: [
                        Expanded(child: _buildFeeField()),
                        const SizedBox(width: 16),
                        _buildPaymentCheckbox(),
                      ],
                    ),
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
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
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
              const Text(
                'Patient:',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildDoctorDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedDoctorId,
      decoration: _inputDecoration.copyWith(
        hintText: 'Attending Doctor *',
        prefixIcon: const Icon(
          Icons.medical_services,
          color: Color(0xFF00ACC1),
        ),
      ),
      items: _doctors.map((doc) {
        final users = doc['users'];
        final name = (users is Map ? users['full_name'] : null) ??
            doc['full_name'] ??
            'Unknown';
        final spec = doc['specialization'] ?? '';
        return DropdownMenuItem(
          value: doc['doctor_id'].toString(),
          child: Text('Dr. $name ($spec)'),
        );
      }).toList(),
      onChanged: (val) {
        setState(() => _selectedDoctorId = val);
      },
      validator: (val) => val == null ? 'Please select a doctor' : null,
    );
  }

  Widget _buildPatientSelector() {
    return DropdownButtonFormField<String>(
      value: _patientId,
      decoration: _inputDecoration.copyWith(
        hintText: 'Select Patient *',
        prefixIcon: const Icon(Icons.person_search, color: Color(0xFF00ACC1)),
      ),
      items: _patients.map((p) {
        final users = p['users'];
        final name = (users is Map ? users['full_name'] : null) ??
            p['full_name'] ??
            'Unknown';
        return DropdownMenuItem(
          value: p['patient_id'].toString(),
          child: Text(name),
        );
      }).toList(),
      onChanged: (val) {
        setState(() => _patientId = val);
        // When patient changes, auto-select their doctor from latest appointment and set date to now
        _autoSelectDoctorForPatient();
        _selectVisitDate();
      },
      validator: (val) => val == null ? 'Please select a patient' : null,
    );
  }

  Future<void> _autoSelectDoctorForPatient() async {
    if (_patientId == null) return;
    try {
      // Prefer scheduled appointments when auto-selecting doctor
      List<dynamic> appts = (await ApiService.instance.get('/appointments', queryParams: {
        'patient_id': _patientId!,
        'status': 'scheduled',
        'limit': '1',
          })) as List? ??
          [];

      if (appts.isEmpty) {
        appts = (await ApiService.instance.get('/appointments', queryParams: {
          'patient_id': _patientId!,
          'status': 'requested',
          'limit': '1',
        })) as List? ??
        [];
      }

      if (appts.isNotEmpty) {
        final docId = (appts.first as Map)['doctor_id']?.toString();
        if (docId != null && docId.isNotEmpty) {
          setState(() => _selectedDoctorId = docId);
        }
      }
    } catch (_) {
      // ignore; keep doctor dropdown as fallback
    }
  }

  Widget _buildVisitDateField() {
    return TextFormField(
      controller: _visitDateController,
      readOnly: true,
      onTap: _selectVisitDate,
      decoration: _inputDecoration.copyWith(
        hintText: 'Visit Date & Time *',
        prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF00ACC1)),
      ),
      validator: (val) => _selectedVisitDate == null ? 'Required' : null,
    );
  }

  Widget _buildFeeField() {
    return TextFormField(
      controller: _feeController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: _inputDecoration.copyWith(
        hintText: 'Consultation Fee *',
        prefixIcon: const Icon(Icons.attach_money, color: Colors.green),
      ),
      validator: (val) {
        if (val?.trim().isEmpty == true) return 'Fee is required';
        if (double.tryParse(val!) == null) return 'Invalid number';
        return null;
      },
    );
  }

  Widget _buildPaymentCheckbox() {
    return Expanded(
      child: Row(
        children: [
          Checkbox(
            value: _isPaid,
            onChanged: (bool? val) {
              if (mounted) setState(() => _isPaid = val ?? false);
            },
            activeColor: Colors.green,
          ),
          const Text('Paid', style: TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // Detail field builder removed; not needed with simplified schema

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _saveVisit,
        icon: _isSaving
            ? Container()
            : const Icon(Icons.assignment_turned_in, color: Colors.white),
        label: Text(
          _isSaving ? 'Creating Visit...' : 'Create Visit Record',
          style: const TextStyle(
            fontSize: 18,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00ACC1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 5,
        ),
      ),
    );
  }

  // Common InputDecoration Style
  InputDecoration get _inputDecoration {
    return InputDecoration(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      hintStyle: TextStyle(color: Colors.grey.shade500),
    );
  }

  Future<List<dynamic>> _fetchOpenAppointments({
    required String hospitalId,
    required String? role,
    required String? doctorOrStaffId,
  }) async {
    final base = <String, String>{};
    if (role == 'doctor' && doctorOrStaffId != null) {
      base['doctor_id'] = doctorOrStaffId;
    } else {
      base['hospital_id'] = hospitalId;
    }

    final scheduled = await ApiService.instance.get('/appointments', queryParams: {
      ...base,
      'status': 'scheduled',
      'limit': '200',
    });
    final requested = await ApiService.instance.get('/appointments', queryParams: {
      ...base,
      'status': 'requested',
      'limit': '200',
    });

    final List<dynamic> combined = [];
    if (scheduled is List) combined.addAll(scheduled);
    if (requested is List) combined.addAll(requested);
    return combined;
  }

  Future<String?> _findLatestOpenAppointmentId({
    required String patientId,
    required String doctorId,
  }) async {
    List<dynamic> appts = await ApiService.instance.get('/appointments', queryParams: {
          'patient_id': patientId,
          'doctor_id': doctorId,
          'status': 'scheduled',
          'limit': '5',
        }) as List? ??
        [];

    if (appts.isEmpty) {
      appts = await ApiService.instance.get('/appointments', queryParams: {
            'patient_id': patientId,
            'doctor_id': doctorId,
            'status': 'requested',
            'limit': '5',
          }) as List? ??
          [];
    }

    if (appts.isEmpty) return null;
    final a = Map<String, dynamic>.from(appts.first as Map);
    return a['appointment_id']?.toString();
  }

  Future<void> _completeLatestAppointmentForPatient({
    required String patientId,
    required String doctorId,
    required double amount,
    required bool isPaid,
  }) async {
    try {
      // Fetch latest scheduled/requested appointment for this patient (prefer same doctor)
      List<dynamic> appts = await ApiService.instance.get('/appointments', queryParams: {
        'patient_id': patientId,
        'status': 'scheduled',
        'limit': '5',
          }) as List? ??
          [];

      if (appts.isEmpty) {
        appts = await ApiService.instance.get('/appointments', queryParams: {
          'patient_id': patientId,
          'status': 'requested',
          'limit': '5',
        }) as List? ??
        [];
      }

      Map<String, dynamic>? target;
      if (appts is List && appts.isNotEmpty) {
        final mapped = appts
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        target = mapped.firstWhere(
          (m) => m['doctor_id']?.toString() == doctorId,
          orElse: () => mapped.first,
        );
      }

      if (target == null) return;

      final String? apptId = target['appointment_id']?.toString();
      final String? legacyId = target['id']?.toString();

      Future<bool> tryUpdateBy(String column, String id) async {
        try {
          await ApiService.instance.put('/appointments/$id/status', {
            'status': 'completed',
          });
          // Verify
          final verify = await ApiService.instance.get('/appointments/$id') as Map<String, dynamic>;
          final s = verify['status']?.toString().toLowerCase();
          return s == 'completed';
        } catch (_) {
          return false;
        }
      }

      bool ok = false;
      if (apptId != null && apptId.isNotEmpty) {
        ok = await tryUpdateBy('appointment_id', apptId);
      }
      if (!ok && legacyId != null && legacyId.isNotEmpty) {
        ok = await tryUpdateBy('id', legacyId);
      }
      // Best-effort; do not block if update fails
    } catch (_) {
      // ignore
    }
  }
}
