// lib/screens/admin_dashboard.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/app_drawer.dart';
import '../widgets/dashboard_charts.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with AutoRefreshMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Quick actions for admin
  final List<Map<String, dynamic>> _adminActions = [
    {'name': 'Add Hospital', 'icon': Icons.local_hospital, 'color': '26A69A', 'route': '/add_hospital'},
    {'name': 'Doctors', 'icon': Icons.medical_services, 'color': '42A5F5', 'route': '/doctors'},
    {'name': 'Patients', 'icon': Icons.people, 'color': '81C784', 'route': '/patients'},
    {'name': 'Appointments', 'icon': Icons.calendar_today, 'color': 'FFB74D', 'route': '/appointments'},
    {'name': 'Medical Records', 'icon': Icons.folder_open, 'color': '9575CD', 'route': '/records'},
    {'name': 'Prescriptions', 'icon': Icons.receipt_long, 'color': 'F06292', 'route': '/prescriptions'},
    {'name': 'Visits', 'icon': Icons.assignment, 'color': '4FC3F7', 'route': '/visits'},
  ];

  String _adminName = 'Admin';
  int _totalHospitals = 0;
  int _totalDoctors = 0;
  int _totalPatients = 0;
  int _pendingAppointments = 0;
  int _todayVisits = 0;

  // Charts data (last 7 days)
  final List<String> _dayLabels = [];
  List<int> _appointmentsPerDay = List.filled(7, 0);
  List<int> _visitsPerDay = List.filled(7, 0);
  Map<String, int> _appointmentsStatusDist = {};

  @override
  void initState() {
    super.initState();
    _loadAdminIdentity();
    _loadGlobalStats();
    _initChartLabels();
    _loadChartsData();
    startAutoRefresh();
  }

  @override
  Future<void> handleAutoRefresh() async {
    await _loadGlobalStats();
    await _loadChartsData();
  }

  Future<void> _refreshDashboard() async {
    await handleAutoRefresh();
  }

  Future<void> _loadAdminIdentity() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) return;
      final fullName = user['full_name']?.toString().trim();
      if (mounted) setState(() => _adminName = (fullName?.isNotEmpty ?? false) ? fullName! : 'Admin');
    } catch (_) {}
  }

  Future<void> _loadGlobalStats() async {
    try {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      final end = start.add(const Duration(days: 1));

      final hospitalsRes = await ApiService.instance.get('/hospitals');
      final doctorsRes = await ApiService.instance.get('/doctors');
      final patientsRes = await ApiService.instance.get('/patients');
      final appointmentsRes = await ApiService.instance.get('/appointments');
      final visitsRes = await ApiService.instance.get('/health-records', queryParams: {
        'type': 'visit',
        'visit_date_gte': start.toIso8601String(),
        'visit_date_lt': end.toIso8601String(),
      });

      if (mounted) {
        setState(() {
          _totalHospitals = (hospitalsRes is List) ? hospitalsRes.length : 0;
          _totalDoctors = (doctorsRes is List) ? doctorsRes.length : 0;
          _totalPatients = (patientsRes is List) ? patientsRes.length : 0;
          _pendingAppointments = (appointmentsRes is List) ? appointmentsRes.length : 0;
          _todayVisits = (visitsRes is List) ? visitsRes.length : 0;
        });
      }
    } catch (e) {
      // ignore silently, dashboard still renders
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
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
      final endExclusive = start.add(const Duration(days: 7));

      // Reset
      final apptCounts = List<int>.filled(7, 0);
      final visitCounts = List<int>.filled(7, 0);
      final statusCounts = <String, int>{};

      // Fetch appointments within range
      final apptsRes = await ApiService.instance.get('/appointments', queryParams: {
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

      // Fetch visits within range
      final visitsRes = await ApiService.instance.get('/health-records', queryParams: {
        'type': 'visit',
        'visit_date_gte': start.toIso8601String(),
        'visit_date_lt': endExclusive.toIso8601String(),
      });

      if (visitsRes is List) {
        for (final row in visitsRes) {
          if (row is Map) {
            final raw = row['visit_date']?.toString();
            if (raw == null) continue;
            final dt = DateTime.tryParse(raw);
            if (dt == null) continue;
            final local = dt.toLocal();
            final day = DateTime(local.year, local.month, local.day);
            final idx = day.difference(start).inDays;
            if (idx >= 0 && idx < 7) visitCounts[idx]++;
          }
        }
      }

      // Appointments status distribution (last 30 days)
      final rangeStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29));
      final apptStatusRes = await ApiService.instance.get('/appointments', queryParams: {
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
          _visitsPerDay = visitCounts;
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final isMobile = width < 600;
    final isDesktop = width >= 1200;
    final horizontalPadding = isDesktop ? width * 0.08 : (isMobile ? width * 0.04 : width * 0.06);
    final gridCrossAxisCount = isDesktop ? 5 : (isMobile ? 2 : (width < 1000 ? 3 : 4));
    final childAspectRatio = isDesktop ? 1.2 : (isMobile ? 1.6 : 1.45);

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
              icon: const Icon(Icons.menu_rounded, size: 28),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, size: 24),
                tooltip: 'Refresh',
                onPressed: _refreshDashboard,
              ),
              IconButton(icon: const Icon(Icons.notifications_none, size: 24), onPressed: () {}),
              IconButton(icon: const Icon(Icons.logout, size: 24), tooltip: 'Logout', onPressed: _confirmLogout),
              SizedBox(width: horizontalPadding),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // Welcome Card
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
                          Text('Welcome Back,', 
                            style: TextStyle(fontSize: isMobile ? 13 : 16, color: Colors.white70)),
                          const SizedBox(height: 4),
                          Text(_adminName, 
                            style: TextStyle(
                              fontSize: isMobile ? 22 : 28, 
                              fontWeight: FontWeight.bold, 
                              color: Colors.white
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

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
                      children: _adminActions.map((a) {
                        return _buildQuickAction(
                          a['name'] as String,
                          a['icon'] as IconData,
                          _getColor(a['color'] as String),
                          () => Navigator.pushNamed(context, a['route'] as String),
                          isMobile,
                        );
                      }).toList(),
                    ),

                    SizedBox(height: isMobile ? 20 : 32),

                    Text("Platform Overview", 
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
                        _buildStatCard('Hospitals', '$_totalHospitals', Icons.local_hospital, const Color(0xFF26A69A), isMobile),
                        _buildStatCard('Doctors', '$_totalDoctors', Icons.medical_services, const Color(0xFF42A5F5), isMobile),
                        _buildStatCard('Patients', '$_totalPatients', Icons.people, const Color(0xFF81C784), isMobile),
                        _buildStatCard('Appointments', '$_pendingAppointments', Icons.hourglass_empty, const Color(0xFFFFB74D), isMobile),
                        _buildStatCard('Visits', '$_todayVisits', Icons.assignment, const Color(0xFF4FC3F7), isMobile),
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
                    // Line chart: Appointments vs Visits (last 7 days)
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
                          Text('Appointments vs Visits (7 days)', style: TextStyle(fontSize: isMobile ? 14 : 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          DashboardLineChart(
                            labels: _dayLabels,
                            seriesA: _appointmentsPerDay,
                            seriesAColor: const Color(0xFFFFB74D),
                            seriesALabel: 'Appointments',
                            seriesB: _visitsPerDay,
                            seriesBColor: const Color(0xFF4FC3F7),
                            seriesBLabel: 'Visits',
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
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: isMobile ? 16 : 20, 
            backgroundColor: color.withOpacity(0.15), 
            child: Icon(icon, color: color, size: isMobile ? 18 : 22)
          ),
          SizedBox(height: isMobile ? 6 : 8),
          Text(value, 
            style: TextStyle(
              fontSize: isMobile ? 20 : 28, 
              fontWeight: FontWeight.bold
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
    );
  }
}
