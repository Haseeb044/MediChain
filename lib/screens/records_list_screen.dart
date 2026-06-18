import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import '../Model_Classes/medical_record.dart';

class MedicalRecordsScreen extends StatefulWidget {
  const MedicalRecordsScreen({super.key});

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  List<Map<String, dynamic>> _records = [];
  bool _isLoading = true;
  String? _patientId;

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  Future<void> _loadRecords() async {
    setState(() => _isLoading = true);
    try {
      final uid = ApiService.instance.currentUser?['id']?.toString();
      if (uid == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      final role = await ApiService.instance.getUserRole();
      List<dynamic> response = const [];

      if (role == 'patient') {
        final patientRes = await ApiService.instance.get('/patients', queryParams: {
          'select': 'patient_id',
          'user_id': uid,
        });
        final pData = (patientRes is List && patientRes.isNotEmpty)
            ? (patientRes as List).first as Map<String, dynamic>
            : null;
        _patientId = pData?['patient_id']?.toString();

        if (_patientId != null) {
          response = await ApiService.instance.get('/medical-records', queryParams: {
            'select': '''record_id, test_type, sample_date, result_date, test_details,
              results, conducted_by, attachment_urls, notes''',
            'patient_id': _patientId!,
            'order': 'result_date.desc',
          });
        }
      } else if (role == 'doctor') {
        final docRes = await ApiService.instance.get('/doctors', queryParams: {
          'select': 'doctor_id',
          'user_id': uid,
        });
        final dData = (docRes is List && docRes.isNotEmpty)
            ? (docRes as List).first as Map<String, dynamic>
            : null;
        final doctorId = dData?['doctor_id']?.toString();
        if (doctorId != null) {
          final patients = await ApiService.instance.get('/patients', queryParams: {
            'select': 'patient_id',
            'assigned_doctor_id': doctorId,
          });
          final ids = (patients as List<dynamic>)
              .map((e) => e['patient_id']?.toString())
              .where((e) => e != null)
              .toList();
          if (ids.isNotEmpty) {
            response = await ApiService.instance.get('/medical-records', queryParams: {
              'select': '''record_id, test_type, sample_date, result_date, test_details,
                results, conducted_by, attachment_urls, notes''',
              'patient_id.in': ids.join(','),
              'order': 'result_date.desc',
            });
          }
        }
      } else {
        response = await ApiService.instance.get('/medical-records', queryParams: {
          'select': '''record_id, test_type, sample_date, result_date, test_details,
            results, conducted_by, attachment_urls, notes''',
          'order': 'result_date.desc',
          'limit': '100',
        });
      }

      final rawData = response as List<dynamic>? ?? [];

      if (mounted) {
        setState(() {
          _records = List<Map<String, dynamic>>.from(rawData);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching records: $e');
      if (mounted) {
        _showError('Failed to load records: ${e.toString()}');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Medical Records', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF7FCFF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
          : _records.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open, size: 80, color: Colors.grey.shade400),
                      const SizedBox(height: 20),
                      Text('No medical records found.', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadRecords,
                  color: const Color(0xFF00ACC1),
                  child: ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _records.length,
                      itemBuilder: (context, index) {
                        return _RecordCard(record: _records[index]);
                      },
                    ),
                ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final Map<String, dynamic> record;

  const _RecordCard({required this.record});

  Color _getTypeColor(String testType) {
    switch (testType.toLowerCase()) {
      case 'blood_test':
        return Colors.red.shade400;
      case 'xray':
        return Colors.blue.shade400;
      case 'mri':
        return Colors.deepPurple.shade400;
      case 'ct_scan':
        return Colors.indigo.shade400;
      case 'ultrasound':
        return Colors.cyan.shade400;
      case 'ecg':
        return Colors.green.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final testTypeDb = record['test_type']?.toString() ?? 'other';
    final resultDate = DateTime.tryParse(record['result_date'] ?? '') ?? DateTime.now();
    final testDetails = record['test_details'] ?? 'N/A';
    final results = record['results'] ?? 'Pending';
    final conductedBy = record['conducted_by'] ?? 'Unknown Lab';

    final testTypeDisplay = testTypeDb.replaceAll('_', ' ').split(' ').map((word) => word[0].toUpperCase() + word.substring(1)).join(' ');

    final typeColor = _getTypeColor(testTypeDb);

    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Viewing Record Details for ${record['record_id']}')));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border(left: BorderSide(color: typeColor, width: 6)),
          boxShadow: [
            BoxShadow(
              color: typeColor.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  testTypeDisplay,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: typeColor),
                ),
                Text(
                  'Result Date: ${DateFormat('MMM d, y').format(resultDate)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const Divider(height: 16),
            Text(
              'Conducted By: $conductedBy',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              'Details: $testDetails',
              style: const TextStyle(color: Colors.black87, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Results: $results',
                style: TextStyle(fontSize: 14, color: Colors.green.shade800, fontWeight: FontWeight.w600),
              ),
            ),
            if ((record['attachment_urls'] as List<dynamic>?)?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Attachments: ${record['attachment_urls'].length} files',
                  style: TextStyle(fontSize: 14, color: Colors.blue.shade700, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
