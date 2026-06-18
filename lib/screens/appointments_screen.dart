// lib/screens/appointments_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AppointmentDBLayer.dart';
import 'package:hospital_management_system/Service/DoctorDBLayer.dart';
import '../widgets/auto_refresh.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> with AutoRefreshMixin {
  late final AppointmentDBLayer _apptDB;
  late final DoctorDBLayer _doctorDB;

  bool _loading = true;
  String? _currentUserRole;
  String? _currentUserHospitalId;
  String? _doctorId;
  String? _patientId;
  List<Map<String, dynamic>> _appts = [];

  final List<String> _staffFilters = [
    'All',
    'Requested',
    'Scheduled',
    'Completed',
    'Cancelled',
    'No Show'
  ];
  String _currentStaffFilter = 'All';

  @override
  void initState() {
    super.initState();
    _apptDB = AppointmentDBLayer();
    _doctorDB = DoctorDBLayer();
    _loadUserAndAppointments().then((_) => startAutoRefresh());
  }

  @override
  Future<void> handleAutoRefresh() async {
    if (_currentUserRole == null) return;
    await _fetchAppointments();
  }

  Future<void> _loadUserAndAppointments() async {
    setState(() => _loading = true);
    final uid = ApiService.instance.currentUser?['id']?.toString();
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final role = await ApiService.instance.getUserRole();

      if (role == 'patient') {
        final pRes = await ApiService.instance.get('/patients', queryParams: {'select': 'patient_id', 'user_id': uid});
        final pData = (pRes is List && pRes.isNotEmpty) ? (pRes as List).first as Map<String, dynamic>? : null;
        _patientId = pData?['patient_id']?.toString();
      } else if (role == 'doctor') {
        final dRes = await ApiService.instance.get('/doctors', queryParams: {'select': 'doctor_id, hospital_id', 'user_id': uid});
        final dData = (dRes is List && dRes.isNotEmpty) ? (dRes as List).first as Map<String, dynamic>? : null;
        _doctorId = dData?['doctor_id']?.toString();
        _currentUserHospitalId = dData?['hospital_id']?.toString();
      } else if (role == 'staff') {
        final sRes = await ApiService.instance.get('/staff', queryParams: {'select': 'hospital_id', 'user_id': uid});
        final sData = (sRes is List && sRes.isNotEmpty) ? (sRes as List).first as Map<String, dynamic>? : null;
        _currentUserHospitalId = sData?['hospital_id']?.toString();
      }

      _currentUserRole = role;
      await _fetchAppointments();
    } catch (e) {
      print('Error loading user: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchAppointments() async {
    if (_currentUserRole == null) return;

    try {
      const selectJoined = '*, doctor:doctor_id(doctor_id, hospital_id, specialization, users(full_name)), patient:patient_id(users(full_name))';
      const selectSimple = '*';

      Map<String, String> _baseParams(String select) => {'select': select, 'order': 'appointment_date.desc'};

      dynamic response;
      if (_currentUserRole == 'patient') {
        try {
          response = await ApiService.instance.get('/appointments', queryParams: {
            ..._baseParams(selectJoined),
            'patient_id': _patientId!,
          });
        } catch (e) {
          print('Patient joined select failed: $e');
          response = await ApiService.instance.get('/appointments', queryParams: {
            ..._baseParams(selectSimple),
            'patient_id': _patientId!,
          });
        }
      } else if (_currentUserRole == 'admin') {
        try {
          response = await ApiService.instance.get('/appointments', queryParams: _baseParams(selectJoined));
        } catch (e) {
          print('Admin joined select failed: $e');
          response = await ApiService.instance.get('/appointments', queryParams: _baseParams(selectSimple));
        }
      } else if (_currentUserRole == 'doctor' && _doctorId != null) {
        try {
          response = await ApiService.instance.get('/appointments', queryParams: {
            ..._baseParams(selectJoined),
            'doctor_id': _doctorId!,
          });
        } catch (e) {
          print('Doctor own-appointments joined select failed: $e');
          response = await ApiService.instance.get('/appointments', queryParams: {
            ..._baseParams(selectSimple),
            'doctor_id': _doctorId!,
          });
        }
      } else if (_currentUserRole == 'staff' && _currentUserHospitalId != null) {
        try {
          response = await ApiService.instance.get('/appointments', queryParams: {
            ..._baseParams(selectJoined),
            'hospital_id': _currentUserHospitalId!,
          });
        } catch (e1) {
          print('Filter by appointments.hospital_id failed: $e1');
          try {
            response = await ApiService.instance.get('/appointments', queryParams: {
              ..._baseParams(selectJoined),
              'doctor.hospital_id': _currentUserHospitalId!,
            });
          } catch (e2) {
            print('Filter by doctor.hospital_id failed: $e2');
            try {
              response = await ApiService.instance.get('/appointments', queryParams: {
                ..._baseParams(selectSimple),
                'hospital_id': _currentUserHospitalId!,
              });
            } catch (e3) {
              print('Simple select with hospital filter failed: $e3');
              final raw = await ApiService.instance.get('/appointments', queryParams: _baseParams(selectJoined));
              final List<dynamic> temp = (raw is List) ? raw : [];
              response = temp.where((row) {
                final d = (row as Map<String, dynamic>)['doctor'] as Map<String, dynamic>?;
                final hid = d?['hospital_id']?.toString();
                return hid == _currentUserHospitalId;
              }).toList();
            }
          }
        }
      } else {
        response = [];
      }

      final List<dynamic> rawData = (response is List) ? response : [];

      if (mounted) {
        setState(() {
          _appts = List<Map<String, dynamic>>.from(rawData);
          _loading = false;
        });
      }
    } catch (e) {
      print('Error fetching appointments: $e');
      if (mounted) {
        _showError('Failed to load appointments');
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _updateAppointmentStatus(
      String appointmentId, String newStatus) async {
    if (_currentUserRole != 'staff' && _currentUserRole != 'doctor') return;

    setState(() => _loading = true);

    try {
      await _apptDB.updateStatus(appointmentId, newStatus);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Appointment ${newStatus == 'scheduled' ? 'confirmed' : newStatus}'),
            backgroundColor:
                newStatus == 'scheduled' ? Colors.green : Colors.red,
          ),
        );
      }
      await _fetchAppointments();
    } catch (e) {
      print('Error updating status: $e');
      if (mounted) {
        _showError('Failed to update status');
        setState(() => _loading = false);
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  Future<void> _bookWithDoctor(Map<String, dynamic> appt) async {
    try {
      Map<String, dynamic>? doctorData;

      if (appt['doctor'] != null) {
        final d = appt['doctor'];
        doctorData = {
          'doctor_id': d['doctor_id']?.toString() ?? d['id']?.toString(),
          'full_name': d['users']?['full_name'] ?? d['full_name'],
          'specialization': d['specialization'] ?? ''
        };
      } else if (appt['doctor_id'] != null) {
        final did = appt['doctor_id'].toString();
        if (mounted) setState(() => _loading = true);
        final doc = await _doctorDB.fetchDoctorById(did);
        if (mounted) setState(() => _loading = false);
        if (doc != null) {
          doctorData = {
            'doctor_id': doc.doctorId,
            'full_name': doc.fullName,
            'specialization': doc.specialization
          };
        }
      }

      if (doctorData == null) return _showError('Doctor details not available');

      if (mounted) {
        await Navigator.pushNamed(context, '/appointment_booking', arguments: doctorData);
        await _loadUserAndAppointments();
      }
    } catch (e) {
      print('Error navigating to booking: $e');
      _showError('Failed to open booking');
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'requested':
        return Colors.orange.shade700;
      case 'scheduled':
        return Colors.blue.shade600;
      case 'completed':
        return Colors.green.shade600;
      case 'cancelled':
        return Colors.red.shade600;
      case 'no_show':
      case 'no show':
        return Colors.purple.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  List<Map<String, dynamic>> get _filteredAppts {
    if (_currentUserRole != 'staff' && _currentUserRole != 'doctor') {
      return _appts;
    }

    if (_currentStaffFilter == 'All') return _appts;

    String targetStatus = _currentStaffFilter.toLowerCase().replaceAll(' ', '_');
    if (_currentStaffFilter == 'No Show') targetStatus = 'no_show';

    return _appts.where((appt) {
      String apptStatus =
          (appt['status']?.toString() ?? 'requested').toLowerCase();
      return apptStatus == targetStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isStaffOrDoctor =
      _currentUserRole == 'staff' || _currentUserRole == 'doctor' || _currentUserRole == 'admin';
    final isPatient = _currentUserRole == 'patient';

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: Text(
          isStaffOrDoctor ? 'Hospital Appointments' : 'My Appointments',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00ACC1),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
        floatingActionButton: (isPatient)
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.pushNamed(context, '/appointment_booking')
                  .then((_) => _loadUserAndAppointments()),
              backgroundColor: const Color(0xFF00ACC1),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Book New',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
      body: Column(
        children: [
          if (isStaffOrDoctor) _buildStaffFilterChips(),

          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
                : _filteredAppts.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadUserAndAppointments,
                        color: const Color(0xFF00ACC1),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredAppts.length,
                          itemBuilder: (context, i) {
                            return _buildAppointmentCard(
                                _filteredAppts[i], isStaffOrDoctor);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_today_outlined,
              size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 20),
          Text(
            'No appointments found',
            style: TextStyle(
                fontSize: 18,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _staffFilters.map((filter) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: FilterChip(
                label: Text(filter),
                selected: _currentStaffFilter == filter,
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _currentStaffFilter = filter);
                  }
                },
                selectedColor: const Color(0xFF00ACC1).withOpacity(0.2),
                checkmarkColor: const Color(0xFF00ACC1),
                labelStyle: TextStyle(
                  color: _currentStaffFilter == filter
                      ? const Color(0xFF00ACC1)
                      : Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
                side: BorderSide(
                  color: _currentStaffFilter == filter
                      ? const Color(0xFF00ACC1)
                      : Colors.grey.shade300,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(
      Map<String, dynamic> a, bool isStaffOrDoctor) {
    final String id = (a['appointment_id'] ?? a['id'])?.toString() ?? '';
    final String? dateStr = (a['appointment_date'] ?? a['scheduled_at'])?.toString();
    final DateTime? date = dateStr != null ? DateTime.tryParse(dateStr) : null;
    final String timeSlot = a['time_slot'] ?? 'Not specified';
    final String status = (a['status']?.toString() ?? 'requested').toLowerCase();

    String doctorName = 'Unknown Doctor';
    String specialization = 'General';
    if (a['doctor'] != null) {
      final d = a['doctor'];
      doctorName = d['users']?['full_name'] ?? d['full_name'] ?? d['doctor_name'] ?? doctorName;
      specialization = d['specialization'] ?? specialization;
    } else if (a['doctor_name'] != null && a['doctor_name'].toString().isNotEmpty) {
      doctorName = a['doctor_name'].toString();
    }

    String patientName = 'Unknown Patient';
    if (a['patient'] != null) {
      final p = a['patient'];
      patientName = p['users']?['full_name'] ?? p['full_name'] ?? p['patient_name'] ?? patientName;
    } else if (a['patient_name'] != null && a['patient_name'].toString().isNotEmpty) {
      patientName = a['patient_name'].toString();
    }

    final Color statusColor = _statusColor(status);
    final bool isRequested = status == 'requested';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        date != null
                            ? DateFormat('EEEE, MMMM d, yyyy').format(date)
                            : 'Date not set',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        timeSlot,
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase().replaceAll('_', ' '),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor:
                          const Color(0xFF00ACC1).withOpacity(0.1),
                      child: Text(
                        (isStaffOrDoctor ? patientName : doctorName)
                            .split(' ')
                            .map((n) => n.isNotEmpty ? n[0] : '')
                            .take(2)
                            .join()
                            .toUpperCase(),
                        style: const TextStyle(
                            color: Color(0xFF00ACC1),
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isStaffOrDoctor
                                ? patientName
                                : 'Dr. $doctorName',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87),
                          ),
                            Text(
                            isStaffOrDoctor
                              ? 'Reason: ${a['reason'] ?? 'Not specified'}'
                              : specialization,
                            style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade600),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (isStaffOrDoctor) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Doctor: Dr. $doctorName ($specialization)',
                    style:
                        TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                ],

                const Divider(height: 32),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.note_alt_outlined,
                        color: Color(0xFF00ACC1), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        a['reason'] ?? 'No reason provided',
                        style: const TextStyle(
                            fontSize: 14, color: Colors.black87),
                      ),
                    ),
                  ],
                ),

                if (!isStaffOrDoctor) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _bookWithDoctor(a),
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('Book with this doctor'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00ACC1),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          if (isStaffOrDoctor && isRequested)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () =>
                        _updateAppointmentStatus(id, 'cancelled'),
                    child: const Text('Reject',
                        style: TextStyle(
                            color: Colors.red, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () =>
                        _updateAppointmentStatus(id, 'scheduled'),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Confirm'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
