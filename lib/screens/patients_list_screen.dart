import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/screens/create_medical_record_screen.dart';
import 'package:hospital_management_system/screens/create_prescription_screen.dart';
import 'package:hospital_management_system/screens/create_visit_screen.dart';

class PatientsListScreen extends StatefulWidget {
  const PatientsListScreen({super.key});

  @override
  State<PatientsListScreen> createState() => _PatientsListScreenState();
}

class _PatientsListScreenState extends State<PatientsListScreen> {
  List<Map<String, dynamic>> _patients = [];
  List<Map<String, dynamic>> _filteredPatients = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _currentUserHospitalId;
  String? _currentUserRole;
  String? _doctorId;

  final Map<String, String> bloodGroupEnumToDisplay = {
    'A_positive': 'A+', 'A_negative': 'A-',
    'B_positive': 'B+', 'B_negative': 'B-',
    'O_positive': 'O+', 'O_negative': 'O-',
    'AB_positive': 'AB+', 'AB_negative': 'AB-',
  };

  @override
  void initState() {
    super.initState();
    _fetchPatients();
  }

  Future<void> _fetchPatients() async {
    setState(() => _isLoading = true);
    try {
      final uid = ApiService.instance.currentUser?['id']?.toString();
      if (uid == null) {
        _showError('User not logged in.');
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      _currentUserRole = await ApiService.instance.getUserRole();
      final roleTable = switch (_currentUserRole) {
        'doctor' => 'doctors',
        'staff' => 'staff',
        'admin' => null,
        _ => null,
      };

      if (roleTable == null && _currentUserRole != 'admin') {
        _showError('Access Denied. Invalid role for this screen.');
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      Map<String, dynamic>? identityRes;
      if (roleTable != null) {
        final identityData = await ApiService.instance.get('/$roleTable', queryParams: {
          'select': roleTable == 'doctors' ? 'hospital_id, doctor_id' : 'hospital_id',
          'user_id': uid,
        });
        identityRes = (identityData is List && identityData.isNotEmpty)
            ? (identityData as List).first as Map<String, dynamic>
            : null;
        _currentUserHospitalId = identityRes?['hospital_id']?.toString();
        if (_currentUserRole == 'doctor') {
          _doctorId = identityRes?['doctor_id']?.toString();
        }
      }

      if (_currentUserRole != 'admin') {
        if (_currentUserHospitalId == null && _currentUserRole != 'doctor') {
          _showError('User is not assigned to a hospital.');
          if (mounted) setState(() => _isLoading = false);
          return;
        }
      }

      dynamic response;
      if (_currentUserRole == 'doctor') {
        if (_doctorId == null) {
          _showError('Doctor profile not linked.');
          if (mounted) setState(() => _isLoading = false);
          return;
        }
        try {
          response = await ApiService.instance.get('/appointments/by-doctor/$_doctorId');
        } catch (e) {
          response = [];
        }
      } else if (_currentUserRole == 'staff') {
        try {
          response = await ApiService.instance.get('/patients', queryParams: {
            'select': 'patient_id, user_id, blood_group, assigned_doctor_id, users(full_name)',
          });
        } catch (e) {
          response = await ApiService.instance.get('/patients', queryParams: {
            'select': 'patient_id, user_id, blood_group, assigned_doctor_id',
          });
        }
      } else if (_currentUserRole == 'admin') {
        try {
          response = await ApiService.instance.get('/patients', queryParams: {
            'select': 'patient_id, user_id, blood_group, assigned_doctor_id, users(full_name)',
          });
        } catch (e) {
          response = await ApiService.instance.get('/patients', queryParams: {
            'select': 'patient_id, user_id, blood_group, assigned_doctor_id',
          });
        }
      }

      final rawData = response as List<dynamic>? ?? [];

      List<Map<String, dynamic>> patients;
      if (_currentUserRole == 'doctor') {
        const excludedStatuses = {'cancelled', 'noShow'};
        final seen = <String>{};
        final items = <Map<String, dynamic>>[];

        for (final apt in rawData) {
          if (apt is! Map) continue;
          final status = apt['status']?.toString() ?? '';
          if (excludedStatuses.contains(status)) continue;

          final patientId = apt['patient_id']?.toString();
          if (patientId == null || patientId.isEmpty) continue;
          if (seen.contains(patientId)) continue;

          final patientName = apt['patient_name']?.toString()
              ?? apt['patient']?['users']?['full_name']?.toString();

          items.add({
            'patient_id': patientId,
            'users': {'full_name': patientName ?? 'Unknown Patient'}
          });
          seen.add(patientId);
        }

        patients = items;
      } else {
        patients = List<Map<String, dynamic>>.from(rawData);
      }

      if (mounted) {
        setState(() {
          _patients = patients;
            _patients.sort((a, b) {
            final an = (a['users']?['full_name'] ?? a['full_name'] ?? '')
              .toString()
              .toLowerCase();
            final bn = (b['users']?['full_name'] ?? b['full_name'] ?? '')
              .toString()
              .toLowerCase();
            return an.compareTo(bn);
          });
          _filteredPatients = _patients;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching patients: $e');
      if (mounted) {
        _showError('Failed to load patient list: ${e.toString()}');
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredPatients = _patients;
      } else {
        _filteredPatients = _patients.where((p) {
          final name = (p['users']?['full_name'] ?? '')
              .toString()
              .toLowerCase();
          final id = (p['patient_id'] ?? '').toString().toLowerCase();
          return name.contains(query.toLowerCase()) || id.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Patient Directory', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF7FCFF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildSearchBar(context),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
                : _filteredPatients.isEmpty
                    ? Center(child: Text(_searchQuery.isEmpty ? 'No patients found in your hospital.' : 'No patients match your search.', style: TextStyle(color: Colors.grey.shade600)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        itemCount: _filteredPatients.length,
                        itemBuilder: (context, index) {
                          final patientData = _filteredPatients[index];
                            final fullName = (patientData['users']?['full_name'] ??
                                patientData['full_name'] ??
                                'Unknown Patient')
                              .toString();
                          final bloodGroup = patientData['blood_group'] as String?;

                          return _PatientListCard(
                            patientData: patientData,
                            fullName: fullName,
                            bloodGroupDisplay: bloodGroup != null
                                ? bloodGroupEnumToDisplay[bloodGroup] ?? 'N/A'
                                : 'N/A',
                            currentUserRole: _currentUserRole,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        onChanged: _onSearch,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search, color: Colors.grey),
          hintText: 'Search by Name or ID',
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        ),
      ),
    );
  }
}

class _PatientListCard extends StatelessWidget {
  final Map<String, dynamic> patientData;
  final String fullName;
  final String bloodGroupDisplay;
  final String? currentUserRole;

  const _PatientListCard({
    required this.patientData,
    required this.fullName,
    required this.bloodGroupDisplay,
    this.currentUserRole,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (currentUserRole == 'doctor' || currentUserRole == 'staff') {
           _showActionSheet(context, patientData, fullName, currentUserRole!);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Viewing Details for $fullName')));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00ACC1).withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF4DD0E1).withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.face_retouching_natural, color: Color(0xFF00ACC1), size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fullName,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Patient record',
                    style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                bloodGroupDisplay,
                style: TextStyle(color: Colors.blueGrey.shade700, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showActionSheet(BuildContext context, Map<String, dynamic> patientData, String patientName, String role) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Actions for $patientName', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const Divider(height: 1),

              if (role == 'doctor')
                ListTile(
                  leading: const Icon(Icons.folder_open, color: Color(0xFF00ACC1)),
                  title: const Text('Create Medical Record'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreateMedicalRecordScreen(),
                      ),
                    );
                  },
                ),

              if (role == 'doctor')
                ListTile(
                  leading: const Icon(Icons.receipt_long, color: Colors.pink),
                  title: const Text('Write New Prescription'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreatePrescriptionScreen(),
                      ),
                    );
                  },
                ),

              if (role == 'staff')
                ListTile(
                  leading: const Icon(Icons.assignment, color: Colors.blueGrey),
                  title: const Text('Create/Finalize Visit'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CreateVisitScreen(patientData: patientData),
                      ),
                    );
                  },
                ),

              ListTile(
                leading: const Icon(Icons.calendar_today, color: Colors.orange),
                title: const Text('View/Manage Appointments'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/appointments');
                },
              ),

              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.close),
                title: const Text('Close'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}
