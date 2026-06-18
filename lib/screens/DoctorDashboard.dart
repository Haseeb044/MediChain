// lib/screens/DoctorDashboard.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/app_drawer.dart';
import '../widgets/dashboard_charts.dart';

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> with AutoRefreshMixin {
  final List<Map<String, dynamic>> _doctorServices = [
    {'name': 'Patients', 'icon': Icons.people, 'color': '81C784', 'route': '/patients'},
    {'name': 'Appointments', 'icon': Icons.calendar_today, 'color': 'FFB74D', 'route': '/appointments'},
    {'name': 'Medical Records', 'icon': Icons.folder_open, 'color': '9575CD', 'route': '/create_medical_record'},
    {'name': 'Prescriptions', 'icon': Icons.receipt_long, 'color': 'F06292', 'route': '/create_prescription'},
    {'name': 'Profile', 'icon': Icons.person, 'color': 'A1887F', 'route': '/doctor_profile'},
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _todayAppointments = 0;
  int _totalPatients = 0;
  int _pendingPrescriptions = 0;
  int _activeVisits = 0;
  String _doctorName = 'Loading...';
  String? _doctorId; 

  final List<String> _dayLabels = [];
  List<int> _appointmentsPerDay = List.filled(7, 0);
  List<int> _prescriptionsPerDay = List.filled(7, 0);
  Map<String, int> _appointmentsStatusDist = {};

  @override
  void initState() {
    super.initState();
    _initChartLabels();
    _loadDoctorIdentity().then((_) {
      _loadStats();
      _loadChartsData();
      startAutoRefresh();
    });
  }

  @override
  Future<void> handleAutoRefresh() async {
    if (_doctorId == null) return;
    await _loadStats();
    await _loadChartsData();
  }

  Future<void> _refreshDashboard() async {
    await handleAutoRefresh();
  }

  Future<void> _loadDoctorIdentity() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _doctorName = 'Doctor');
        return;
      }

      final fullName = user['full_name']?.toString().trim();
      final doctorId = user['doctor_id']?.toString();

      if (mounted) {
        setState(() {
          _doctorName = (fullName?.isNotEmpty ?? false) ? fullName! : 'Doctor';
          _doctorId = doctorId;
        });
      }

      if (doctorId == null) {
        final doctorsRes = await ApiService.instance.get('/doctors', queryParams: {
          'limit': '1',
        });
        if (doctorsRes is List) {
          for (final d in doctorsRes) {
            if (d is Map && d['user_id']?.toString() == user['id']?.toString()) {
              if (mounted) setState(() => _doctorId = d['doctor_id']?.toString());
              break;
            }
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _doctorName = 'Doctor');
    }
  }

  Future<void> _loadStats() async {
    if (_doctorId == null) return;
    try {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      final end = start.add(const Duration(days: 1));

      final apptRes = await ApiService.instance.get('/appointments', queryParams: {
        'doctor_id': _doctorId!,
        'status': 'scheduled',
        'appointment_date_gte': start.toIso8601String(),
        'appointment_date_lt': end.toIso8601String(),
      });

      final patRes = await ApiService.instance.get('/patients');

      int assignedCount = 0;
      if (patRes is List) {
        for (final p in patRes) {
          if (p is Map && p['assigned_doctor_id']?.toString() == _doctorId) {
            assignedCount++;
          }
        }
      }

      final prescRes = await ApiService.instance.get('/prescriptions', queryParams: {
        'doctor_id': _doctorId!,
        'status': 'issued',
      });
      if (prescRes is! List) {
        _pendingPrescriptions = 0;
      }

      final visitsRes = await ApiService.instance.get('/health-records', queryParams: {
        'type': 'visit',
        'doctor_id': _doctorId!,
        'visit_date_gte': start.toIso8601String(),
        'visit_date_lt': end.toIso8601String(),
      });

      if (mounted) {
        setState(() {
          _todayAppointments = (apptRes is List) ? apptRes.length : 0;
          _totalPatients = assignedCount;
          _pendingPrescriptions = (prescRes is List) ? prescRes.length : 0;
          _activeVisits = (visitsRes is List) ? visitsRes.length : 0;
        });
      }
    } catch (_) {}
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
    if (_doctorId == null) return;
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
      final endExclusive = start.add(const Duration(days: 7));

      final apptCounts = List<int>.filled(7, 0);
      final prescCounts = List<int>.filled(7, 0);
      final statusCounts = <String, int>{};

      final apptsRes = await ApiService.instance.get('/appointments', queryParams: {
        'doctor_id': _doctorId!,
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

      final prescRes = await ApiService.instance.get('/prescriptions', queryParams: {
        'doctor_id': _doctorId!,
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

      final rangeStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29));
      final apptStatusRes = await ApiService.instance.get('/appointments', queryParams: {
        'doctor_id': _doctorId!,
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
    } catch (_) {}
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
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(isMobile ? 16 : 20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)]),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Welcome Back,', style: TextStyle(fontSize: isMobile ? 13 : 16, color: Colors.white70)),
                          SizedBox(height: isMobile ? 4 : 8),
                          Text(_doctorName,
                            style: TextStyle(fontSize: isMobile ? 22 : 28, fontWeight: FontWeight.bold, color: Colors.white),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 20 : 32),
                    Text("Quick Actions", style: TextStyle(fontSize: isMobile ? 16 : 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: isMobile ? 12 : 16),
                    Wrap(
                      spacing: isMobile ? 8 : 12, runSpacing: isMobile ? 8 : 12,
                      children: _doctorServices.map((service) {
                        return _buildQuickAction(
                          service['name']!,
                          service['icon'] as IconData,
                          _getColor(service['color']!),
                          () => Navigator.pushNamed(context, service['route']!),
                          isMobile,
                        );
                      }).toList(),
                    ),
                    SizedBox(height: isMobile ? 20 : 32),
                    Text("Today's Overview", style: TextStyle(fontSize: isMobile ? 16 : 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: isMobile ? 12 : 16),
                    GridView.count(
                      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: gridCrossAxisCount, crossAxisSpacing: isMobile ? 12 : 16,
                      mainAxisSpacing: isMobile ? 12 : 16, childAspectRatio: childAspectRatio,
                      children: [
                        _buildStatCard('Today Appointments', '$_todayAppointments', Icons.calendar_today, const Color(0xFFFFB74D), isMobile),
                        _buildStatCard('Total Patients', '$_totalPatients', Icons.people, const Color(0xFF81C784), isMobile),
                        _buildStatCard('Issued Prescriptions', '$_pendingPrescriptions', Icons.receipt_long, const Color(0xFFF06292), isMobile),
                        _buildStatCard('Today Visits', '$_activeVisits', Icons.assignment, const Color(0xFF4FC3F7), isMobile),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Text("Insights", style: TextStyle(fontSize: isMobile ? 16 : 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: isMobile ? 12 : 16),
                    Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Appointments vs Prescriptions (7 days)', style: TextStyle(fontSize: isMobile ? 14 : 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          DashboardLineChart(
                            labels: _dayLabels, seriesA: _appointmentsPerDay, seriesAColor: const Color(0xFFFFB74D),
                            seriesALabel: 'Appointments', seriesB: _prescriptionsPerDay, seriesBColor: const Color(0xFFF06292),
                            seriesBLabel: 'Prescriptions',
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 12 : 16),
                    Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Appointments by Status', style: TextStyle(fontSize: isMobile ? 14 : 16, fontWeight: FontWeight.w600)),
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

  Widget _buildQuickAction(String title, IconData icon, Color color, VoidCallback onTap, bool isMobile) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(isMobile ? 10 : 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: isMobile ? 16 : 20),
            SizedBox(width: isMobile ? 6 : 8),
            Text(title, 
              style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: isMobile ? 12 : 14),
              maxLines: 1, overflow: TextOverflow.ellipsis,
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
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircleAvatar(
            radius: isMobile ? 18 : 22, backgroundColor: color.withOpacity(0.15), 
            child: Icon(icon, color: color, size: isMobile ? 20 : 24)
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: isMobile ? 24 : 32, fontWeight: FontWeight.bold)),
              SizedBox(height: isMobile ? 2 : 4),
              Text(title, 
                style: TextStyle(fontSize: isMobile ? 11 : 13, color: Colors.grey.shade600), 
                maxLines: 2, overflow: TextOverflow.ellipsis
              ),
            ],
          ),
        ],
      ),
    );
  }
}
