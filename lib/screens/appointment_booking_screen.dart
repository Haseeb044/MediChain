import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AppointmentDBLayer.dart';
import 'package:hospital_management_system/Service/DoctorDBLayer.dart';

class AppointmentBookingScreen extends StatefulWidget {
  final Map<String, dynamic>? doctorData;

  const AppointmentBookingScreen({super.key, this.doctorData});

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
    String? _selectedTimeSlot;
    final List<String> _timeSlots = [
      '09:00-09:30', '09:30-10:00', '10:00-10:30', '10:30-11:00',
      '11:00-11:30', '11:30-12:00', '12:00-12:30', '12:30-13:00',
      '13:00-13:30', '13:30-14:00', '14:00-14:30', '14:30-15:00',
      '15:00-15:30', '15:30-16:00', '16:00-16:30', '16:30-17:00',
    ];
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _notesController = TextEditingController();
  final _dateTimeController = TextEditingController();
  final _symptomsController = TextEditingController();

  String? _selectedDoctorId;
  DateTime? _selectedDateTime;

  String? _patientId;
  String? _selectedHospitalId;
  List<Map<String, dynamic>> _hospitals = [];
  List<Map<String, dynamic>> _doctors = [];

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isAnalyzing = false;

  // AI suggestion state
  Map<String, dynamic>? _aiSuggestion;

  late AppointmentDBLayer _appointmentService;
  late DoctorDBLayer _doctorService;

  @override
  void initState() {
    super.initState();
    _appointmentService = AppointmentDBLayer();
    _doctorService = DoctorDBLayer();
    if (widget.doctorData != null) {
      _selectedDoctorId = widget.doctorData!['doctor_id']?.toString();
    }
    _initializeData();
  }

  Future<void> _initializeData() async {
    final uid = ApiService.instance.userId;
    if (uid == null) {
      _showError('User not logged in.');
      if (mounted) Navigator.pop(context);
      return;
    }

    try {
      final patientRes = await ApiService.instance.get('/patients', queryParams: {'user_id': uid});
      if (patientRes is List && patientRes.isNotEmpty) {
        _patientId = patientRes[0]['patient_id']?.toString();
      }

      if (_patientId == null) {
        _showError('Patient profile not found.');
        if (mounted) Navigator.pop(context);
        return;
      }

      _hospitals = await ApiService.instance.fetchHospitals();

      if (mounted) {
        setState(() => _isLoading = false);
        // If a pre-selected doctor exists, load AI suggestion
        if (widget.doctorData != null && _selectedDoctorId != null) {
        }
      }

    } catch (e) {
      _showError('Failed to load data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _analyzeSymptoms() async {
    final symptoms = _symptomsController.text.trim();
    if (symptoms.isEmpty) {
      _showError('Please describe your symptoms first.');
      return;
    }

    setState(() => _isAnalyzing = true);

    try {
      final res = await ApiService.instance.post('/ai/classify-symptoms', {
        'symptoms': symptoms,
      });

      if (res is Map && res.containsKey('specialty')) {
        setState(() {
          _aiSuggestion = res as Map<String, dynamic>;
        });

        // Auto-fill the reason field
        _reasonController.text = symptoms;

        // Show AI suggestion as a snackbar
        final specialty = res['specialty'] ?? 'General Medicine';
        final urgency = res['urgency'] ?? 'Low';
        _showSuccess('AI suggests: $specialty ($urgency urgency)');

        await _applyAiDoctorFilter(specialty.toString());
      } else {
        _showError('AI analysis failed. Please book manually.');
      }
    } catch (e) {
      _showError('AI analysis failed. Please book manually.');
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  Future<void> _applyAiDoctorFilter(String specialty) async {
    if (specialty.trim().isEmpty) return;
    if (widget.doctorData != null) return;

    List<dynamic> docs;
    if (_selectedHospitalId != null) {
      docs = await _doctorService.fetchDoctorsByHospital(_selectedHospitalId!);
    } else {
      docs = await _doctorService.fetchAllDoctors();
    }

    final matching = docs.where((d) {
      final spec = (d.specialization ?? '').toString();
      return _specialtyMatches(spec, specialty);
    }).toList();

    if (!mounted) return;
    setState(() {
      _doctors = matching
          .map((doc) => {
                'doctor_id': doc.doctorId,
                'specialization': doc.specialization,
                'full_name': doc.fullName,
              })
          .toList();
      _selectedDoctorId = _doctors.isNotEmpty ? _doctors.first['doctor_id']?.toString() : null;
    });
  }

  String _normalizeSpecialty(String value) {
    var normalized = value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (normalized.endsWith('ist')) {
      normalized = normalized.substring(0, normalized.length - 3);
    }
    if (normalized.endsWith('ian')) {
      normalized = normalized.substring(0, normalized.length - 3);
    }
    if (normalized.endsWith('ics')) {
      normalized = normalized.substring(0, normalized.length - 3);
    }
    if (normalized.endsWith('y')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  bool _specialtyMatches(String doctorSpec, String aiSpec) {
    final normalizedDoctor = _normalizeSpecialty(doctorSpec);
    final normalizedAi = _normalizeSpecialty(aiSpec);
    if (normalizedAi.isEmpty) return true;
    if (normalizedDoctor.isEmpty) return false;
    return normalizedDoctor.contains(normalizedAi) ||
        normalizedAi.contains(normalizedDoctor);
  }

  Future<void> _selectDateTime() async {
    final DateTime? datePicked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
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

    if (datePicked != null) {
      if (mounted) {
        final TimeOfDay? timePicked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
        );

        if (timePicked != null) {
          final scheduledDateTime = DateTime(
            datePicked.year,
            datePicked.month,
            datePicked.day,
            timePicked.hour,
            timePicked.minute,
          );
          if (mounted) {
            setState(() {
              _selectedDateTime = scheduledDateTime;
              _dateTimeController.text =
                  DateFormat('MMM dd, yyyy h:mm a').format(scheduledDateTime);
            });
          }
        }
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  Future<void> _submitAppointment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_patientId == null || _selectedDoctorId == null) {
      return _showError('System error: Required data missing.');
    }
    if (_selectedDateTime == null) {
      return _showError('Please select a date and time.');
    }
    if (_selectedTimeSlot == null) {
      return _showError('Please select a time slot.');
    }

    if (_selectedHospitalId == null) {
      if (widget.doctorData != null) {
        final fromData = widget.doctorData!['hospital_id']?.toString();
        if (fromData != null && fromData.isNotEmpty) {
          _selectedHospitalId = fromData;
        } else if (_selectedDoctorId != null) {
          try {
            final doc = await _doctorService.fetchDoctorById(_selectedDoctorId!);
            if (doc != null) {
              _selectedHospitalId = doc.hospitalId;
            }
          } catch (_) {}
        }
      }
    }
    if (_selectedHospitalId == null) {
      return _showError('Please select a hospital.');
    }

    setState(() => _isSubmitting = true);

    try {
      final aiUrgency = _aiSuggestion?['urgency']?.toString();
      final aiSpecialty = _aiSuggestion?['specialty']?.toString();
      final isCritical = aiUrgency?.toLowerCase() == 'high';

      await _appointmentService.createAppointment(
        patientId: _patientId!,
        doctorId: _selectedDoctorId!,
        hospitalId: _selectedHospitalId!,
        scheduledAt: _selectedDateTime!,
        timeSlot: _selectedTimeSlot!,
        reason: _reasonController.text.trim(),
        notes: _notesController.text.trim(),
        rawSymptoms: _symptomsController.text.trim().isNotEmpty
            ? _symptomsController.text.trim()
            : null,
        aiUrgencyLevel: aiUrgency,
        aiSpecialty: aiSpecialty,
        isCritical: _aiSuggestion == null ? null : isCritical,
      );

      if (mounted) {
        _showSuccess('Appointment booked successfully!');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('already booked') || msg.contains('time slot is already booked')) {
          _showError('Already booked: Selected time slot is taken.');
        } else {
          _showError('Failed to book appointment');
        }
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _notesController.dispose();
    _dateTimeController.dispose();
    _symptomsController.dispose();
    super.dispose();
  }

  // --- Builders ---

  Widget _buildAiSymptomCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE0F7FA), Color(0xFFB2EBF2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00ACC1), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFF00ACC1), size: 20),
              const SizedBox(width: 8),
              const Text(
                'AI Smart Symptom Analyzer',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00838F)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _symptomsController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Describe your symptoms in plain language...\ne.g., "Sharp chest pain spreading to left arm"',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 12),

          if (_aiSuggestion != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Suggestion: ${_aiSuggestion!['specialty'] ?? 'N/A'}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _urgencyBadge(_aiSuggestion!['urgency'] ?? 'Low'),
                      const SizedBox(width: 12),
                      Text(
                        'Confidence: ${((_aiSuggestion!['confidence'] ?? 0) * 100).toInt()}%',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isAnalyzing ? null : _analyzeSymptoms,
              icon: _isAnalyzing
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.psychology, size: 18, color: Colors.white),
              label: Text(_isAnalyzing ? 'Analyzing...' : 'Analyze with AI'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00ACC1),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _urgencyBadge(String urgency) {
    Color color;
    switch (urgency.toLowerCase()) {
      case 'high':
        color = Colors.red;
        break;
      case 'medium':
        color = Colors.orange;
        break;
      default:
        color = Colors.green;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        urgency.toUpperCase(),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Book Appointment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                    _buildSectionHeader('AI Symptom Analysis'),
                    _buildAiSymptomCard(),
                    const SizedBox(height: 24),

                    if (widget.doctorData == null) ...[
                      _buildSectionHeader('Select Hospital'),
                      _buildHospitalDropdown(),
                      const SizedBox(height: 16),
                      _buildSectionHeader('Select Doctor'),
                      _buildDoctorDropdown(),
                      const SizedBox(height: 24),
                    ] else ...[
                      _buildSectionHeader('Doctor'),
                      _buildSelectedDoctorCard(),
                      const SizedBox(height: 24),
                    ],

                    _buildSectionHeader('Appointment Time'),
                    _buildDateTimeField(),
                    const SizedBox(height: 16),
                    _buildSectionHeader('Select Time Slot'),
                    _buildTimeSlotDropdown(),
                    const SizedBox(height: 24),

                    _buildSectionHeader('Reason for Visit'),
                    _buildDetailField('Chief Complaint/Reason for Appointment *', _reasonController, maxLines: 3),
                    const SizedBox(height: 16),
                    _buildDetailField('Notes (Optional)', _notesController, maxLines: 3, isRequired: false),

                    const SizedBox(height: 40),
                    _buildSubmitButton(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
    );
  }

  Widget _buildSelectedDoctorCard() {
    final doctorName = widget.doctorData != null
        ? (widget.doctorData!['full_name'] ?? widget.doctorData!['users']?['full_name'] ?? widget.doctorData!['doctor_name'] ?? 'Doctor')
        : 'Doctor';
    final specialization = widget.doctorData != null
        ? (widget.doctorData!['specialization'] ?? '')
        : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00ACC1), width: 2),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFF00ACC1).withOpacity(0.2),
            child: Text(
              doctorName.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dr. $doctorName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(specialization, style: const TextStyle(fontSize: 14, color: Color(0xFF00ACC1), fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorDropdown() {
    if (_selectedHospitalId == null) {
      return const Text('Please select a hospital first.', style: TextStyle(color: Colors.red));
    }
    if (_doctors.isEmpty) {
      return const Text('No doctors available for selected hospital.', style: TextStyle(color: Colors.red));
    }

    return DropdownButtonFormField<String>(
      value: _selectedDoctorId,
      decoration: _inputDecoration.copyWith(
        hintText: 'Select Doctor *',
        prefixIcon: const Icon(Icons.medical_services, color: Color(0xFF00ACC1)),
      ),
      items: _doctors.map((doc) {
        final name = doc['full_name'] ?? 'Unknown';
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

  Widget _buildHospitalDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedHospitalId,
      decoration: _inputDecoration.copyWith(
        hintText: 'Select Hospital *',
        prefixIcon: const Icon(Icons.local_hospital, color: Color(0xFF00ACC1)),
      ),
      items: _hospitals.map((h) {
        return DropdownMenuItem(
          value: h['hospital_id'].toString(),
          child: Text(h['hospital_name'] ?? 'Hospital'),
        );
      }).toList(),
      onChanged: (val) async {
        setState(() {
          _selectedHospitalId = val;
          _selectedDoctorId = null;
          _doctors = [];
        });
        if (val != null) {
          final docs = await _doctorService.fetchDoctorsByHospital(val);
          final specialty = _aiSuggestion?['specialty']?.toString().trim();
            final filtered = (specialty?.isNotEmpty ?? false)
              ? docs.where((doc) => _specialtyMatches(doc.specialization, specialty!)).toList()
              : docs;
          setState(() {
            _doctors = filtered
                .map((doc) => {
                      'doctor_id': doc.doctorId,
                      'specialization': doc.specialization,
                      'full_name': doc.fullName,
                    })
                .toList();
            if (_doctors.isNotEmpty) {
              _selectedDoctorId = _doctors.first['doctor_id']?.toString();
            }
          });
        }
      },
      validator: (val) => val == null ? 'Please select a hospital' : null,
    );
  }

  Widget _buildDateTimeField() {
    return TextFormField(
      controller: _dateTimeController,
      readOnly: true,
      onTap: _selectDateTime,
      decoration: _inputDecoration.copyWith(
        hintText: 'Preferred Date & Time *',
        prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF00ACC1)),
      ),
      validator: (val) => _selectedDateTime == null ? 'Required' : null,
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

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: _isSubmitting ? null : _submitAppointment,
        icon: _isSubmitting ? Container() : const Icon(Icons.send, color: Colors.white),
        label: Text(
          _isSubmitting ? 'Submitting Request...' : 'Request Appointment',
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

  InputDecoration get _inputDecoration {
    return InputDecoration(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      hintStyle: TextStyle(color: Colors.grey.shade500),
    );
  }

  Widget _buildTimeSlotDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedTimeSlot,
      decoration: _inputDecoration.copyWith(
        hintText: 'Select Time Slot *',
        prefixIcon: const Icon(Icons.access_time, color: Color(0xFF00ACC1)),
      ),
      items: _timeSlots.map((slot) {
        return DropdownMenuItem(
          value: slot,
          child: Text(slot),
        );
      }).toList(),
      onChanged: (val) {
        setState(() => _selectedTimeSlot = val);
      },
      validator: (val) => val == null ? 'Please select a time slot' : null,
    );
  }
}
