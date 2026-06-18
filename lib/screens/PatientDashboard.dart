import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';
import '../widgets/app_drawer.dart';
import 'package:intl/intl.dart';
import '../widgets/dashboard_charts.dart';
import '../widgets/auto_refresh.dart';

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> with AutoRefreshMixin {
  final List<Map<String, dynamic>> _patientServices = [
    {'name': 'Doctors', 'icon': Icons.people, 'color': '81C784', 'route': '/doctors'},
    {'name': 'Appointments', 'icon': Icons.calendar_today, 'color': 'FFB74D', 'route': '/appointments'},
    {'name': 'Prescriptions', 'icon': Icons.receipt_long, 'color': 'F06292', 'route': '/prescriptions'},
    {'name': 'Medical Records', 'icon': Icons.folder_open, 'color': '9575CD', 'route': '/records'},
    {'name': 'Visits', 'icon': Icons.assignment, 'color': '4FC3F7', 'route': '/visits'},
    {'name': 'Profile', 'icon': Icons.person, 'color': 'A1887F', 'route': '/patient_profile'},
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _todayAppointments = 0;
  int _totalPrescriptions = 0;
  int _upcomingVisits = 0;
  int _medicalRecords = 0;
  String _patientName = 'Loading...';
  String? _patientId;
  
  Map<String, dynamic>? _latestAppointment;

  // Charts data (last 7 days)
  final List<String> _dayLabels = [];
  List<int> _appointmentsPerDay = List.filled(7, 0);
  List<int> _prescriptionsPerDay = List.filled(7, 0);
  Map<String, int> _appointmentsStatusDist = {};

  @override
  void initState() {
    super.initState();
    _loadPatientIdentity().then((_) {
      _loadStats();
      _loadLatestAppointment();
      _initChartLabels();
      _loadChartsData();
      startAutoRefresh();
    });
  }

  @override
  Future<void> handleAutoRefresh() async {
    if (_patientId == null) return;
    await _loadStats();
    await _loadLatestAppointment();
    await _loadChartsData();
  }

  Future<void> _refreshDashboard() async {
    await handleAutoRefresh();
  }

  Future<void> _loadPatientIdentity() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _patientName = 'Patient');
        return;
      }

      final fullName = user['full_name']?.toString().trim();
      final patientId = user['patient_id']?.toString();

      if (mounted) {
        setState(() {
          _patientName = (fullName?.isNotEmpty ?? false) ? fullName! : 'Patient';
          _patientId = patientId;
        });
      }

      if (patientId == null) {
        final patientsRes = await ApiService.instance.get('/patients', queryParams: {
          'limit': '1',
        });
        if (patientsRes is List) {
          for (final p in patientsRes) {
            if (p is Map && p['user_id']?.toString() == user['id']?.toString()) {
              if (mounted) setState(() => _patientId = p['patient_id']?.toString());
              break;
            }
          }
        }
      }
    } catch (e) {
      print('Error loading patient identity: $e');
      if (mounted) setState(() => _patientName = 'Patient');
    }
  }

  Future<void> _loadStats() async {
    if (_patientId == null) return;

    try {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      final end = start.add(const Duration(days: 1));

      final apptRes = await ApiService.instance.get('/appointments', queryParams: {
        'patient_id': _patientId!,
        'appointment_date_gte': start.toIso8601String(),
        'appointment_date_lt': end.toIso8601String(),
      });

      final prescRes = await ApiService.instance.get('/prescriptions', queryParams: {
        'patient_id': _patientId!,
      });

      final visitsRes = await ApiService.instance.get('/health-records', queryParams: {
        'type': 'visit',
        'patient_id': _patientId!,
        'visit_date_gte': start.toIso8601String(),
        'visit_date_lt': end.toIso8601String(),
      });

      final recordsRes = await ApiService.instance.get('/health-records', queryParams: {
        'patient_id': _patientId!,
      });

      if (mounted) {
        setState(() {
          _todayAppointments = (apptRes is List) ? apptRes.length : 0;
          _totalPrescriptions = (prescRes is List) ? prescRes.length : 0;
          _upcomingVisits = (visitsRes is List) ? visitsRes.length : 0;
          _medicalRecords = (recordsRes is List) ? recordsRes.length : 0;
        });
      }
    } catch (e) {
      print('Stats error: $e');
    }
  }

  Future<void> _loadLatestAppointment() async {
    if (_patientId == null) return;

    try {
      final response = await ApiService.instance.get('/appointments', queryParams: {
        'patient_id': _patientId!,
        'limit': '50',
      });

      if (response is List) {
        final nonCompleted = response.where((a) {
          if (a is! Map) return false;
          final status = a['status']?.toString().toLowerCase() ?? '';
          return status != 'completed' && status != 'cancelled';
        }).toList();

        nonCompleted.sort((a, b) {
          if (a is! Map || b is! Map) return 0;
          final da = a['appointment_date']?.toString() ?? '';
          final db = b['appointment_date']?.toString() ?? '';
          return db.compareTo(da);
        });

        Map<String, dynamic>? latest;
        if (nonCompleted.isNotEmpty && nonCompleted.first is Map) {
          latest = Map<String, dynamic>.from(nonCompleted.first as Map);
          // The backend now returns doctor name and nested doctor object
          // directly in the appointment response, no extra fetch needed.
        }

        if (mounted) {
          setState(() {
            _latestAppointment = latest;
          });
        }
      }
    } catch (e) {
      print('Error fetching latest appointment: $e');
      if (mounted) setState(() => _latestAppointment = null);
    }
  }

  void _initChartLabels() {
    _dayLabels.clear();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
    for (int i = 0; i < 7; i++) {
      final d = start.add(Duration(days: i));
      const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
      _dayLabels.add(names[d.weekday % 7]);
    }
  }

  Future<void> _loadChartsData() async {
    if (_patientId == null) return;
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
      final endExclusive = start.add(const Duration(days: 7));

      final apptCounts = List<int>.filled(7, 0);
      final prescCounts = List<int>.filled(7, 0);
      final statusCounts = <String, int>{};

      // Appointments trend for this patient
      final apptsRes = await ApiService.instance.get('/appointments', queryParams: {
        'patient_id': _patientId!,
        'appointment_date_gte': start.toIso8601String(),
        'appointment_date_lt': endExclusive.toIso8601String(),
      });

      if (apptsRes is List) {
        for (final row in apptsRes) {
          if (row is Map) {
            final raw = row['appointment_date']?.toString();
            if (raw == null) continue;
            final dt = DateTime.tryParse(raw);
            if (dt == null) continue;
            final local = dt.toLocal();
            final day = DateTime(local.year, local.month, local.day);
            final idx = day.difference(start).inDays;
            if (idx >= 0 && idx < 7) apptCounts[idx]++;
          }
        }
      }

      // Prescriptions trend for this patient by prescription_date
      final prescRes = await ApiService.instance.get('/prescriptions', queryParams: {
        'patient_id': _patientId!,
      });

      if (prescRes is List) {
        for (final row in prescRes) {
          if (row is Map) {
            final rawDate = row['prescription_date']?.toString();
            if (rawDate != null) {
              final dt = DateTime.tryParse(rawDate);
              if (dt != null) {
                final local = dt.toLocal();
                final day = DateTime(local.year, local.month, local.day);
                final idx = day.difference(start).inDays;
                if (idx >= 0 && idx < 7) prescCounts[idx]++;
              }
            }
          }
        }
      }

      // Appointments status distribution for this patient (last 30 days)
      final rangeStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29));
      final apptStatusRes = await ApiService.instance.get('/appointments', queryParams: {
        'patient_id': _patientId!,
        'appointment_date_gte': rangeStart.toIso8601String(),
        'appointment_date_lte': now.toIso8601String(),
      });

      if (apptStatusRes is List) {
        for (final row in apptStatusRes) {
          if (row is Map) {
            var s = row['status']?.toString().trim() ?? 'unknown';
            if (s.isEmpty) s = 'unknown';
            s = s.replaceAll('_', ' ').toLowerCase();
            statusCounts[s] = (statusCounts[s] ?? 0) + 1;
          }
        }
      }

      if (mounted) {
        setState(() {
          _appointmentsPerDay = apptCounts;
          _prescriptionsPerDay = prescCounts;
          _appointmentsStatusDist = statusCounts;
        });
      }
    } catch (e) {
      // ignore silently
    }
  }

  Color _getColor(String hex) => Color(int.parse('FF$hex', radix: 16));
  
  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Logout', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await AuthService.logout();
      } finally {
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }
  
  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':
        return Colors.blue.shade600;
      case 'completed':
        return Colors.green.shade600;
      case 'cancelled':
        return Colors.red.shade600;
      case 'requested': 
        return Colors.orange.shade700;
      case 'no_show':
        return Colors.grey.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 600;
    final isDesktop = width >= 1200;
    final horizontalPadding = isDesktop ? width * 0.08 : (isMobile ? width * 0.04 : width * 0.06);
    final gridCrossAxisCount = isDesktop ? 4 : (isMobile ? 2 : (width < 1000 ? 3 : 4));
    final childAspectRatio = isDesktop ? 1.2 : (isMobile ? 1.3 : 1.45);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF7FCFF),
      drawer: const AppDrawer(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: CustomScrollView(
            slivers: [
          SliverAppBar(
            backgroundColor: const Color(0xFFF7FCFF),
            floating: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.menu_rounded, size: 24),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, size: 24),
                tooltip: 'Refresh',
                onPressed: _refreshDashboard,
              ),
              IconButton(icon: const Icon(Icons.notifications_none, size: 24), onPressed: () {}),
              IconButton(
                icon: const Icon(Icons.logout, size: 24),
                tooltip: 'Logout',
                onPressed: _confirmLogout,
              ),
              SizedBox(width: horizontalPadding),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: isMobile ? 12 : 20),

                    _buildWelcomeCard(isMobile),

                    SizedBox(height: isMobile ? 20 : 32),

                    Text("Quick Actions", 
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 20, 
                        fontWeight: FontWeight.bold
                      )
                    ),
                    SizedBox(height: isMobile ? 12 : 16),
                    Wrap(
                      spacing: isMobile ? 8 : 12,
                      runSpacing: isMobile ? 8 : 12,
                      children: _patientServices.map((service) {
                        return _buildQuickAction(
                          service['name']!,
                          service['icon'] as IconData,
                          _getColor(service['color']!),
                          () async {
                            final res = await Navigator.pushNamed(context, service['route']!);
                            if (res == true) {
                              await _loadLatestAppointment();
                              await _loadStats();
                            }
                          },
                          isMobile,
                        );
                      }).toList(),
                    ),

                    SizedBox(height: isMobile ? 20 : 32),

                    Text("My Health Overview", 
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 20, 
                        fontWeight: FontWeight.bold
                      )
                    ),
                    SizedBox(height: isMobile ? 12 : 16),

                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: gridCrossAxisCount,
                      crossAxisSpacing: isMobile ? 12 : 16,
                      mainAxisSpacing: isMobile ? 12 : 16,
                      childAspectRatio: childAspectRatio,
                      children: [
                        _buildStatCard('Today Appointments', '$_todayAppointments', Icons.calendar_today, const Color(0xFFFFB74D), isMobile),
                        _buildStatCard('Total Prescriptions', '$_totalPrescriptions', Icons.receipt_long, const Color(0xFFF06292), isMobile),
                        _buildStatCard('Today Visits', '$_upcomingVisits', Icons.assignment, const Color(0xFF4FC3F7), isMobile),
                        _buildStatCard('Medical Records', '$_medicalRecords', Icons.folder_open, const Color(0xFF9575CD), isMobile),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Insights
                    Text("Insights", 
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 20, 
                        fontWeight: FontWeight.bold
                      )
                    ),
                    SizedBox(height: isMobile ? 12 : 16),
                    // Line chart: Appointments vs Prescriptions (7 days)
                    Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Appointments vs Prescriptions (7 days)', style: TextStyle(fontSize: isMobile ? 14 : 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          DashboardLineChart(
                            labels: _dayLabels,
                            seriesA: _appointmentsPerDay,
                            seriesAColor: const Color(0xFFFFB74D),
                            seriesALabel: 'Appointments',
                            seriesB: _prescriptionsPerDay,
                            seriesBColor: const Color(0xFFF06292),
                            seriesBLabel: 'Prescriptions',
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: isMobile ? 12 : 16),
                    // Pie chart: Appointments statuses
                    Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('My Appointments by Status', style: TextStyle(fontSize: isMobile ? 14 : 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          DashboardPieChart(data: _appointmentsStatusDist),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
              ),
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }

  Widget _buildWelcomeCard(bool isMobile) {
    final hasLatestAppt = _latestAppointment != null;
    final latestApptDate = hasLatestAppt ? DateTime.tryParse(_latestAppointment!['appointment_date']) : null;
    final doctorData = hasLatestAppt ? _latestAppointment!['doctor'] as Map<String, dynamic>? : null;
    final rawDoctorName = doctorData?['full_name']?.toString()
        ?? doctorData?['users']?['full_name']?.toString()
        ?? (hasLatestAppt ? _latestAppointment!['doctor_name']?.toString() : null)
        ?? '';
    final nameStripped = rawDoctorName.replaceFirst(RegExp(r'^\s*dr\.?\s*', caseSensitive: false), '').trim();
    final displayDoctorName = nameStripped.isEmpty ? 'Unknown' : nameStripped;
    final timeSlot = hasLatestAppt ? _latestAppointment!['time_slot'] ?? '' : '';
    final status = hasLatestAppt ? _latestAppointment!['status']?.toString() ?? 'requested' : '';
    final isPending = status.toLowerCase() == 'requested';
    final isScheduled = status.toLowerCase() == 'scheduled';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Welcome Back,', 
            style: TextStyle(
              fontSize: isMobile ? 13 : 16, 
              color: Colors.white70
            )
          ),
          SizedBox(height: isMobile ? 4 : 8),
          Text(
            _patientName,
            style: TextStyle(
              fontSize: isMobile ? 22 : 28, 
              fontWeight: FontWeight.bold, 
              color: Colors.white
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          
          SizedBox(height: isMobile ? 12 : 16),
          const Divider(color: Colors.white54),
          SizedBox(height: isMobile ? 6 : 8),

          if (_latestAppointment == null)
            Text(
              'No upcoming appointments found.',
              style: TextStyle(
                fontSize: isMobile ? 14 : 16, 
                color: Colors.white
              ),
            )
          else
            InkWell(
              onTap: () => Navigator.pushNamed(context, '/appointments'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Latest Appointment:',
                        style: TextStyle(
                          fontSize: isMobile ? 13 : 16, 
                          color: Colors.white70
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 6 : 8, 
                          vertical: isMobile ? 2 : 4
                        ),
                        decoration: BoxDecoration(
                          color: isPending ? Colors.orange : (isScheduled ? Colors.green : _statusColor(status)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.toUpperCase().replaceAll('_', ' '),
                          style: TextStyle(
                            fontSize: isMobile ? 10 : 11, 
                            fontWeight: FontWeight.bold, 
                            color: Colors.white
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isMobile ? 2 : 4),
                  if (latestApptDate != null)
                    Text(
                      DateFormat('MMM dd, yyyy').format(latestApptDate),
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 20, 
                        fontWeight: FontWeight.w600, 
                        color: Colors.white
                      ),
                    ),
                  if (timeSlot.isNotEmpty)
                    Text(
                      'Time: $timeSlot',
                      style: TextStyle(
                        fontSize: isMobile ? 12 : 14, 
                        color: Colors.white70
                      ),
                    ),
                  SizedBox(height: isMobile ? 2 : 4),
                  Text(
                    'With Dr. $displayDoctorName',
                    style: TextStyle(
                      fontSize: isMobile ? 12 : 14, 
                      color: Colors.white70
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (isPending)
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.yellowAccent, size: isMobile ? 14 : 16),
                          SizedBox(width: isMobile ? 4 : 6),
                          Expanded(
                            child: Text(
                              'Pending staff confirmation. Tap to view details.',
                              style: TextStyle(
                                fontSize: isMobile ? 11 : 12, 
                                color: Colors.yellowAccent
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isScheduled)
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: isMobile ? 14 : 16),
                          SizedBox(width: isMobile ? 4 : 6),
                          Text(
                            'Confirmed by staff. Tap to view details.',
                            style: TextStyle(
                              fontSize: isMobile ? 11 : 12, 
                              color: Colors.greenAccent
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(String title, IconData icon, Color color, VoidCallback onTap, bool isMobile) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(isMobile ? 10 : 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: isMobile ? 16 : 20),
            SizedBox(width: isMobile ? 6 : 8),
            Text(title, 
              style: TextStyle(
                color: color, 
                fontWeight: FontWeight.w600, 
                fontSize: isMobile ? 12 : 14
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircleAvatar(
            radius: isMobile ? 18 : 22, 
            backgroundColor: color.withOpacity(0.15), 
            child: Icon(icon, color: color, size: isMobile ? 20 : 24)
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, 
                style: TextStyle(
                  fontSize: isMobile ? 24 : 32, 
                  fontWeight: FontWeight.bold
                )
              ),
              SizedBox(height: isMobile ? 2 : 4),
              Text(title, 
                style: TextStyle(
                  fontSize: isMobile ? 11 : 13, 
                  color: Colors.grey.shade600
                ), 
                maxLines: 2, 
                overflow: TextOverflow.ellipsis
              ),
            ],
          ),
        ],
      ),
    );
  }
}
