import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/VisitDBLayer.dart';
import '../widgets/auto_refresh.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key});

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> with AutoRefreshMixin {
  List<Map<String, dynamic>> _visits = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _patientId;

  String _resolveName(Map<String, dynamic> visit, String key, String fallback) {
    final direct = visit['${key}_name'];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString();
    }

    final nested = visit[key];
    if (nested is Map) {
      final users = nested['users'];
      if (users is Map && users['full_name'] != null) {
        return users['full_name'].toString();
      }
      final full = nested['full_name'];
      if (full != null) {
        return full.toString();
      }
    }

    return fallback;
  }

  @override
  void initState() {
    super.initState();
    _loadVisits();
    startAutoRefresh();
  }

  @override
  Future<void> handleAutoRefresh() async {
    await _loadVisits(showLoading: false);
  }

  Future<void> _loadVisits({bool showLoading = true}) async {
    if (showLoading) {
      setState(() => _isLoading = true);
    }

    try {
      final uid = ApiService.instance.currentUser?['id']?.toString();
      if (uid == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final role = await ApiService.instance.getUserRole();
      final visitDbLayer = VisitDBLayer();
      List<Map<String, dynamic>> visits = [];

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
          visits = await visitDbLayer.fetchVisitsForPatient(_patientId!);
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
          visits = await visitDbLayer.fetchVisitsForDoctor(doctorId);
        }
      } else {
        visits = await visitDbLayer.getAllVisits();
      }

      if (mounted) {
        setState(() {
          _visits = visits;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading visits: $e');
      if (mounted) {
        _showError('Error loading visits: ${e.toString()}');
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  List<Map<String, dynamic>> get _filteredVisits {
    var filtered = _visits;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((visit) {
        final patientName = _resolveName(visit, 'patient', 'Unknown Patient')
            .toLowerCase();
        final doctorName = _resolveName(visit, 'doctor', 'Unknown Doctor')
            .toLowerCase();
        final query = _searchQuery.toLowerCase();
        return patientName.contains(query) || doctorName.contains(query);
      }).toList();
    }

    return filtered;
  }

  Widget _buildVisitCard(Map<String, dynamic> visit) {
    final patientName = _resolveName(visit, 'patient', 'Unknown Patient');
    final doctorName = _resolveName(visit, 'doctor', 'Unknown Doctor');

    final financials = visit['financials'];
    final feeValue = (financials is Map) ? financials['consultation_fee'] : null;
    final feeNum = feeValue is num ? feeValue : double.tryParse(feeValue?.toString() ?? '');

    final visitDateRaw = visit['visit_date'] != null
        ? DateTime.tryParse(visit['visit_date'])
        : null;
    final visitDate = visitDateRaw ?? DateTime.now();

    final consultationFee = (feeNum ?? 0).toStringAsFixed(2);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          _showVisitDetails(visit);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00ACC1).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.medical_services,
                            color: Color(0xFF00ACC1),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patientName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Dr. $doctorName',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox.shrink(),
                ],
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('MMM dd, yyyy').format(visitDate),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Icon(
                          Icons.access_time,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('hh:mm a').format(visitDate),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.attach_money,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Fee: \$$consultationFee',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVisitDetails(Map<String, dynamic> visit) {
    final patientName = _resolveName(visit, 'patient', 'Unknown Patient');
    final doctorName = _resolveName(visit, 'doctor', 'Unknown Doctor');

    final financials = visit['financials'];
    final feeValue = (financials is Map) ? financials['consultation_fee'] : null;
    final feeNum = feeValue is num ? feeValue : double.tryParse(feeValue?.toString() ?? '');
    final isPaid = (financials is Map) ? financials['is_paid'] == true : false;

    final visitDateRaw = visit['visit_date'] != null
        ? DateTime.tryParse(visit['visit_date'])
        : null;
    final visitDate = visitDateRaw ?? DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00ACC1).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.medical_services,
                            color: Color(0xFF00ACC1),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Visit Details',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    _buildDetailSection('Visit Overview', [
                      _buildDetailRow(Icons.person, 'Patient', patientName),
                      _buildDetailRow(
                        Icons.medical_services,
                        'Doctor',
                        'Dr. $doctorName',
                      ),
                      _buildDetailRow(
                        Icons.calendar_today,
                        'Date & Time',
                        DateFormat('MMM dd, yyyy | hh:mm a').format(visitDate),
                      ),
                      _buildDetailRow(
                        Icons.attach_money,
                        'Consultation Fee',
                        '\$${(feeNum ?? 0).toStringAsFixed(2)}',
                      ),
                      _buildDetailRow(
                        Icons.payment,
                        'Payment',
                        isPaid ? 'Paid' : 'Pending',
                      ),
                    ]),

                    const SizedBox(height: 20),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF00ACC1)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Visits', style: TextStyle(color: Colors.white)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by patient or doctor name...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF00ACC1),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredVisits.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No visits found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadVisits,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredVisits.length,
                      itemBuilder: (context, index) {
                        return _buildVisitCard(_filteredVisits[index]);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
