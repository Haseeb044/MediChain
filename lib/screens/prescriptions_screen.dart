import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';

class PrescriptionsScreen extends StatefulWidget {
  const PrescriptionsScreen({super.key});

  @override
  State<PrescriptionsScreen> createState() => _PrescriptionsScreenState();
}

class _PrescriptionsScreenState extends State<PrescriptionsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _prescriptions = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _limit = 20;
  int _offset = 0;
  String _role = '';
  String? _patientId;
  String? _doctorId;

  @override
  void initState() {
    super.initState();
    _bootstrap().then((_) => _loadPrescriptions(reset: true));
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadPrescriptions();
    }
  }

  Future<void> _bootstrap() async {
    try {
      final uid = ApiService.instance.currentUser?['id']?.toString();
      if (uid == null) return;
      _role = await ApiService.instance.getUserRole() ?? '';
      if (_role == 'patient') {
        final patientRes = await ApiService.instance.get('/patients', queryParams: {
          'select': 'patient_id',
          'user_id': uid,
        });
        final pData = (patientRes is List && patientRes.isNotEmpty)
            ? (patientRes as List).first as Map<String, dynamic>
            : null;
        _patientId = pData?['patient_id']?.toString();
      } else if (_role == 'doctor') {
        final docRes = await ApiService.instance.get('/doctors', queryParams: {
          'select': 'doctor_id',
          'user_id': uid,
        });
        final dData = (docRes is List && docRes.isNotEmpty)
            ? (docRes as List).first as Map<String, dynamic>
            : null;
        _doctorId = dData?['doctor_id']?.toString();
      }
    } catch (e) {
      // ignore bootstrap errors; will surface in loader
    }
  }

  Future<void> _loadPrescriptions({bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _hasMore = true;
        _offset = 0;
        _prescriptions = [];
      });
    } else {
      if (!_hasMore) return;
      setState(() => _isLoadingMore = true);
    }

    try {
      final Map<String, String> queryParams = {
        'select': '''prescription_id, prescription_date, diagnosis,
          doctor:doctor_id(users!inner(full_name)),
          medicines''',
        'order': 'prescription_date.desc',
      };

      if (_role == 'patient' && _patientId != null) {
        queryParams['patient_id'] = _patientId!;
      } else if (_role == 'doctor' && _doctorId != null) {
        queryParams['doctor_id'] = _doctorId!;
      }

      final term = _searchController.text.trim();
      if (term.isNotEmpty) {
        queryParams['diagnosis.ilike'] = '%$term%';
      }

      queryParams['offset'] = _offset.toString();
      queryParams['limit'] = _limit.toString();

      final res = await ApiService.instance.get('/prescriptions', queryParams: queryParams);
      final List<Map<String, dynamic>> page =
          List<Map<String, dynamic>>.from((res as List?)?.map((e) => Map<String, dynamic>.from(e)) ?? []);

      setState(() {
        _prescriptions.addAll(page);
        _offset += page.length;
        _hasMore = page.length == _limit;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (mounted) {
        _showError('Failed to load prescriptions: ${e.toString()}');
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _hasMore = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Prescriptions', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF7FCFF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
          : _prescriptions.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 80, color: Colors.grey.shade400),
                      const SizedBox(height: 20),
                      Text('No prescriptions issued yet.', style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadPrescriptions(reset: true),
                  color: const Color(0xFF00ACC1),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search),
                            hintText: 'Search diagnosis...',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => _loadPrescriptions(reset: true),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: ListView.builder(
                            controller: _scrollController,
                            itemCount: _prescriptions.length + (_isLoadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _prescriptions.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: Center(
                                    child: CircularProgressIndicator(color: Color(0xFF00ACC1)),
                                  ),
                                );
                              }
                              final prescriptionData = _prescriptions[index];
                              final doctorName = prescriptionData['doctor']?['users']?['full_name'] ?? 'Unknown Doctor';
                              return _PrescriptionCard(
                                prescription: prescriptionData,
                                doctorName: doctorName,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _PrescriptionCard extends StatelessWidget {
  final Map<String, dynamic> prescription;
  final String doctorName;

  const _PrescriptionCard({
    required this.prescription,
    required this.doctorName,
  });

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'issued':
        return Colors.green.shade400;
      case 'dispensed':
        return Colors.blue.shade400;
      case 'cancelled':
        return Colors.red.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(prescription['prescription_date'] ?? prescription['created_at'] ?? '') ?? DateTime.now();
    final diagnosis = prescription['diagnosis'] ?? 'N/A';
    final items = (prescription['medicines'] as List<dynamic>? ?? []);
    final status = prescription['status']?.toString() ?? 'issued';
    final statusColor = _getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Status: ${status.toUpperCase()}',
                    style: TextStyle(fontWeight: FontWeight.w600, color: statusColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMM d, y').format(date),
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                ),
              ],
            ),
          ),
          const Divider(height: 0),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Diagnosis: $diagnosis',
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00ACC1)),
                ),
                const SizedBox(height: 10),
                Text('Doctor: Dr. $doctorName', style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 15),
                const Text('Medicines:', style: TextStyle(fontWeight: FontWeight.bold)),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 4.0, left: 8.0),
                    child: Text('No medicines listed.', style: TextStyle(fontSize: 14, color: Colors.black54)),
                  ),
                ...items.map<Widget>((item) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 4.0, left: 8.0),
                    child: Text(
                      '• ${item['medicine_name'] ?? 'Medicine'} (${item['dosage'] ?? ''}, ${item['frequency'] ?? ''}, ${item['duration_days'] != null ? item['duration_days'].toString() + ' days' : ''})',
                      style: const TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                  );
                }).toList(),
                const SizedBox(height: 15),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Print Prescription clicked')));
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('View/Print', style: TextStyle(color: Color(0xFF00ACC1))),
                  SizedBox(width: 4),
                  Icon(Icons.print_outlined, size: 18, color: Color(0xFF00ACC1)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
