// lib/widgets/AppDrawer.dart
import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/AuthService.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  String _name = 'User';
  String _email = '';
  String _role = 'staff';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        setState(() => _loading = false);
        return;
      }

      final res = await ApiService.instance.get('/auth/me') as Map<String, dynamic>;

      setState(() {
        _name = res['full_name'] ?? 'User';
        _email = res['email'] ?? '';
        _role = (res['role'] as String?)?.toLowerCase() ?? 'staff';
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return parts.map((p) => p[0].toUpperCase()).take(2).join();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }

  void _openProfile() {
    if (_role == 'admin') {
      Navigator.pop(context);
      _showSnackBar('Admins do not have a profile.');
      return;
    }
    Navigator.pop(context);
    final profileRoute = switch (_role) {
      'patient' => '/patient_profile',
      'doctor' => '/doctor_profile',
      'staff' => '/staff_profile',
      _ => '/staff_profile',
    };
    Navigator.pushNamed(context, profileRoute);
  }

  void _logout() async {
    // Show confirmation; do NOT pop here — the calling code (menu item) already closes the drawer.
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // Use the shared service wrapper to sign out consistently
        await AuthService.logout();
      } finally {
        if (context.mounted) {
          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        }
      }
    }
  }

  List<Widget> _buildMenuItems() {
    final List<Widget> items = [];

    // Dashboard for all
    items.add(_menuItem(Icons.dashboard, 'Dashboard', () {
      final dashboardRoute = switch (_role) {
        'patient' => '/patient_dashboard',
        'doctor' => '/doctor_dashboard',
        'staff' => '/staff_dashboard',
        'admin' => '/admin_dashboard',
        _ => '/staff_dashboard',
      };
      Navigator.pushReplacementNamed(context, dashboardRoute);
    }));

    // Role-specific menu
    if (_role == 'patient') {
      items.addAll([
        _menuItem(Icons.people, 'Doctors', () => Navigator.pushNamed(context, '/doctors')),
        _menuItem(Icons.receipt_long, 'Prescriptions', () => Navigator.pushNamed(context, '/prescriptions')),
        _menuItem(Icons.folder_open, 'Medical Records', () => Navigator.pushNamed(context, '/records')),
        _menuItem(Icons.assignment, 'Visits', () => Navigator.pushNamed(context, '/visits')), // ← ADDED FOR PATIENT
      ]);
    } else if (_role == 'doctor') {
      items.addAll([
        _menuItem(Icons.people, 'Patients', () => Navigator.pushNamed(context, '/patients')),
        _menuItem(Icons.calendar_today, 'Appointments', () => Navigator.pushNamed(context, '/appointments')),
        _menuItem(Icons.folder_open, 'Medical Records', () => Navigator.pushNamed(context, '/records')),
        _menuItem(Icons.receipt_long, 'Write Prescription', () => Navigator.pushNamed(context, '/prescriptions')),
        _menuItem(Icons.assignment, 'Visits', () => Navigator.pushNamed(context, '/visits')),
      ]);
    } else if (_role == 'staff') {
      items.addAll([
        _menuItem(Icons.people, 'Patients', () => Navigator.pushNamed(context, '/patients')),
        _menuItem(Icons.calendar_today, 'Appointments', () => Navigator.pushNamed(context, '/appointments')),
        _menuItem(Icons.folder_open, 'Medical Records', () => Navigator.pushNamed(context, '/records')),
        _menuItem(Icons.receipt_long, 'Prescriptions', () => Navigator.pushNamed(context, '/prescriptions')),
        _menuItem(Icons.assignment, 'Visits', () => Navigator.pushNamed(context, '/visits')),
      ]);
    } else if (_role == 'admin') {
      items.addAll([
        _menuItem(Icons.local_hospital, 'Add Hospital', () => Navigator.pushNamed(context, '/add_hospital')),
        _menuItem(Icons.medical_services, 'Doctors', () => Navigator.pushNamed(context, '/doctors')),
        _menuItem(Icons.people, 'Patients', () => Navigator.pushNamed(context, '/patients')),
        _menuItem(Icons.calendar_today, 'Appointments', () => Navigator.pushNamed(context, '/appointments')),
        _menuItem(Icons.folder_open, 'Medical Records', () => Navigator.pushNamed(context, '/records')),
        _menuItem(Icons.receipt_long, 'Prescriptions', () => Navigator.pushNamed(context, '/prescriptions')),
        _menuItem(Icons.assignment, 'Visits', () => Navigator.pushNamed(context, '/visits')),
      ]);
    }

    items.add(const Divider(height: 40, thickness: 1));

    // Profile entry not shown for admin
    if (_role != 'admin') {
      items.add(_menuItem(Icons.person, 'Profile', _openProfile));
    }
    items.addAll([
      _menuItem(Icons.settings, 'Settings', () => _showSnackBar('Settings coming soon!')),
      _menuItem(Icons.help_outline, 'Help & Support', () => _showSnackBar('Support coming soon!')),
      const Divider(height: 40, thickness: 1),
      _menuItem(Icons.logout, 'Logout', _logout, iconColor: Colors.red, textColor: Colors.red),
    ]);

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final double drawerWidth = MediaQuery.of(context).size.width * 0.78;

    return Drawer(
      width: drawerWidth.clamp(280, 340),
      child: Column(
        children: [
          GestureDetector(
            onTap: _openProfile,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 20, 20, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : Row(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white,
                          child: Text(
                            _getInitials(_name),
                            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _name,
                                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _email,
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 18),
                      ],
                    ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: _buildMenuItems(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    Color? iconColor,
    Color? textColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? const Color(0xFF00ACC1), size: 24),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15.5,
          color: textColor ?? Colors.black87,
          fontWeight: textColor != null ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
