import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';
import '../widgets/auto_refresh.dart';
import '../widgets/app_drawer.dart';

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> with AutoRefreshMixin {
  final List<Map<String, dynamic>> _staffServices = [
    {'name': 'Patients', 'icon': Icons.people, 'color': '81C784', 'route': '/patients'},
    {'name': 'Appointments', 'icon': Icons.calendar_today, 'color': 'FFB74D', 'route': '/appointments'},
    {'name': 'Medical Records', 'icon': Icons.folder_open, 'color': '9575CD', 'route': '/records'},
    {'name': 'Prescriptions', 'icon': Icons.receipt_long, 'color': 'F06292', 'route': '/prescriptions'},
    {'name': 'Visits', 'icon': Icons.assignment, 'color': '4FC3F7', 'route': '/create_visit'},
    {'name': 'Profile', 'icon': Icons.person, 'color': 'A1887F', 'route': '/staff_profile'},
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _todayAppointments = 0;
  int _totalPatients = 0;
  int _pendingRecords = 0;
  int _activeVisits = 0;
  String _staffName = 'Loading...';
  String? _hospitalId;
  List<Map<String, dynamic>> _pendingAppointments = [];

  @override
  void initState() {
    super.initState();
    _loadStaffIdentity().then((_) {
      _loadStats();
      _loadPendingAppointments();
      startAutoRefresh();
    });
  }

  @override
  Future<void> handleAutoRefresh() async {
    if (_hospitalId == null) return;
    await _loadStats();
    await _loadPendingAppointments();
  }

  Future<void> _refreshDashboard() async {
    await handleAutoRefresh();
  }

  Future<void> _loadStaffIdentity() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _staffName = 'Staff Member');
        return;
      }

      final fullName = user['full_name']?.toString().trim();
      final staffHospitalId = user['hospital_id']?.toString();

      if (mounted) {
        setState(() {
          _staffName = (fullName?.isNotEmpty ?? false) ? fullName! : 'Staff Member';
          _hospitalId = staffHospitalId;
        });
      }

      if (staffHospitalId == null) {
        final staffRes = await ApiService.instance.get('/staff');
        if (staffRes is List && staffRes.isNotEmpty) {
          for (final s in staffRes) {
            if (s is Map && s['user_id']?.toString() == user['id']?.toString()) {
              if (mounted) setState(() => _hospitalId = s['hospital_id']?.toString());
              break;
            }
          }
        }
      }
    } catch (e) {
      print('Error loading staff identity: $e');
      if (mounted) setState(() => _staffName = 'Staff Member');
    }
  }

  Future<void> _loadStats() async {
    if (_hospitalId == null) return;

    try {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      final end = start.add(const Duration(days: 1));

      final apptRes = await ApiService.instance.get('/appointments', queryParams: {
        'hospital_id': _hospitalId!,
        'status': 'scheduled',
        'appointment_date_gte': start.toIso8601String(),
        'appointment_date_lt': end.toIso8601String(),
      });

      final patRes = await ApiService.instance.get('/patients', queryParams: {
        'hospital_id': _hospitalId!,
      });

      final recRes = await ApiService.instance.get('/health-records', queryParams: {
        'hospital_id': _hospitalId!,
      });

      final visitsRes = await ApiService.instance.get('/health-records', queryParams: {
        'hospital_id': _hospitalId!,
        'type': 'visit',
        'visit_date_gte': start.toIso8601String(),
        'visit_date_lt': end.toIso8601String(),
      });

      if (mounted) {
        setState(() {
          _todayAppointments = (apptRes is List) ? apptRes.length : 0;
          _totalPatients = (patRes is List) ? patRes.length : 0;
          _pendingRecords = (recRes is List) ? recRes.length : 0;
          _activeVisits = (visitsRes is List) ? visitsRes.length : 0;
        });
      }
    } catch (e) {
      print('Stats error: $e');
    }
  }

  Future<void> _loadPendingAppointments() async {
    if (_hospitalId == null) return;

    try {
      final response = await ApiService.instance.get('/appointments', queryParams: {
        'hospital_id': _hospitalId!,
        'status': 'requested',
        'limit': '50',
      });

      if (mounted) {
        final List<dynamic> data = response is List ? response : [];
        final enriched = <Map<String, dynamic>>[];

        for (final item in data) {
          if (item is! Map) continue;
          final appt = Map<String, dynamic>.from(item);

          final patientId = appt['patient_id']?.toString();
          final doctorId = appt['doctor_id']?.toString();

          if (patientId != null) {
            try {
              final patientRes = await ApiService.instance.get('/patients', queryParams: {'limit': '1'});
              if (patientRes is List && patientRes.isNotEmpty) {
                final match = patientRes.firstWhere(
                  (p) => p is Map && p['patient_id']?.toString() == patientId,
                  orElse: () => null,
                );
                if (match != null) {
                  appt['patient'] = match;
                }
              }
            } catch (_) {}
          }

          if (doctorId != null) {
            try {
              final doctorRes = await ApiService.instance.get('/doctors', queryParams: {'limit': '1'});
              if (doctorRes is List && doctorRes.isNotEmpty) {
                final match = doctorRes.firstWhere(
                  (d) => d is Map && d['doctor_id']?.toString() == doctorId,
                  orElse: () => null,
                );
                if (match != null) {
                  appt['doctor'] = match;
                }
              }
            } catch (_) {}
          }

          enriched.add(appt);
        }

        setState(() {
          _pendingAppointments = enriched;
        });
      }
    } catch (e) {
      print('Error loading pending appointments: $e');
    }
  }

  Future<void> _approveAppointment(String appointmentId) async {
    try {
      final userId = ApiService.instance.userId;

      await ApiService.instance.patch('/appointments/$appointmentId', {
        'status': 'scheduled',
        'appointment_approved_by': userId,
      });

      _loadPendingAppointments();
      _loadStats();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment approved'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _rejectAppointment(String appointmentId) async {
    try {
      await ApiService.instance.patch('/appointments/$appointmentId', {
        'status': 'cancelled',
      });

      _loadPendingAppointments();
      _loadStats();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment rejected'), backgroundColor: Colors.orange),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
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
    final isMobile = width < 600;
    final isDesktop = width >= 1200;
    final horizontalPadding = isDesktop ? width * 0.08 : (isMobile ? width * 0.04 : width * 0.06);
    final gridCrossAxisCount = isDesktop ? 4 : (isMobile ? 2 : (width < 1000 ? 3 : 4));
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
                            style: TextStyle(
                              fontSize: isMobile ? 13 : 16, 
                              color: Colors.white70
                            )
                          ),
                          SizedBox(height: isMobile ? 4 : 8),
                          Text(
                            _staffName,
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

                    // Quick Actions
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
                      children: _staffServices.map((service) {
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

                    // Today's Overview
                    Text("Today's Overview", 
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
                        _buildStatCard('Total Patients', '$_totalPatients', Icons.people, const Color(0xFF81C784), isMobile),
                        _buildStatCard('Total Records', '$_pendingRecords', Icons.pending_actions, const Color(0xFF9575CD), isMobile),
                        _buildStatCard('Today Visits', '$_activeVisits', Icons.assignment, const Color(0xFF4FC3F7), isMobile),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Pending Appointments Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Pending Appointments", 
                          style: TextStyle(
                            fontSize: isMobile ? 16 : 20, 
                            fontWeight: FontWeight.bold
                          )
                        ),
                        if (_pendingAppointments.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 10 : 12, 
                              vertical: isMobile ? 4 : 6
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '${_pendingAppointments.length}',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                                fontSize: isMobile ? 12 : 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: isMobile ? 12 : 16),
                    if (_pendingAppointments.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(isMobile ? 12 : 16),
                        child: Text('No pending appointments', 
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: isMobile ? 13 : 15
                          )
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                      itemCount: _pendingAppointments.length,
                      itemBuilder: (ctx, idx) => _buildPendingAppointmentCard(_pendingAppointments[idx]),
                    ),

                  const SizedBox(height: 40),
                ],
            ),
          ),
          )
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

  Widget _buildPendingAppointmentCard(Map<String, dynamic> appt) {
    final id = appt['appointment_id'] ?? '';

    // Extract patient name
    final patientData = appt['patient'] as Map<String, dynamic>?;
    final patientName = patientData?['full_name']?.toString() ?? patientData?['users']?['full_name']?.toString() ?? 'Unknown Patient';

    // Extract doctor name
    final doctorData = appt['doctor'] as Map<String, dynamic>?;
    final doctorName = doctorData?['full_name']?.toString() ?? doctorData?['users']?['full_name']?.toString() ?? 'Unknown Doctor';
    final specialization = doctorData?['specialization']?.toString() ?? 'N/A';

    final scheduledAt = appt['appointment_date'] != null ? DateTime.tryParse(appt['appointment_date']) : null;
    final timeSlot = appt['time_slot'] ?? '';
    final reason = appt['reason'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(patientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text('Dr. $doctorName', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                    Text(specialization, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'PENDING',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (scheduledAt != null)
            Text(
              '${scheduledAt.toString().split(' ')[0]} at $timeSlot',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Reason: $reason', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _rejectAppointment(id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.withOpacity(0.1),
                    foregroundColor: Colors.red,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _approveAppointment(id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
