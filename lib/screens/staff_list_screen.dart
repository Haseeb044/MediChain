import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import '../Model_Classes/staff.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  List<Staff> _staffList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStaff();
  }

  Future<void> _fetchStaff() async {
    try {
      final response = await ApiService.instance.get('/staff', queryParams: {
        'select': '*, users!inner(*), hospitals(*)',
        'order': 'full_name.asc',
      });
      final List<Map<String, dynamic>> rawData = List<Map<String, dynamic>>.from(response as List);

      final List<Staff> loadedStaff = rawData.map((staffMap) {
        final userData = staffMap['users'] as Map<String, dynamic>? ?? {};
        final hospitalData = staffMap['hospitals'] as Map<String, dynamic>? ?? {};

        final mergedData = {
          ...staffMap,
          ...userData,
          'userId': staffMap['user_id'],
          'staffType': staffMap['staff_type'],
          'department': staffMap['department'],
          'shift': staffMap['shift'],
          'hospital': hospitalData,
        };
        mergedData['role'] = 'UserRole.${mergedData['role']}';

        return Staff.fromJson(mergedData);
      }).toList();

      if (mounted) {
        setState(() {
          _staffList = loadedStaff;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching staff: $e');
      if (mounted) setState(() => _isLoading = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load staff list: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Staff Directory', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF7FCFF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
          : _staffList.isEmpty
              ? const Center(child: Text('No staff found in the system.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _staffList.length,
                  itemBuilder: (context, index) {
                    return _StaffListCard(staff: _staffList[index]);
                  },
                ),
    );
  }
}

class _StaffListCard extends StatelessWidget {
  final Staff staff;

  const _StaffListCard({required this.staff});

  IconData _getIconForStaffType() {
    switch (staff.staffType) {
      case 'nurse':
        return Icons.local_hospital;
      case 'receptionist':
        return Icons.phone_in_talk;
      case 'technician':
        return Icons.build;
      case 'pharmacist':
        return Icons.medication;
      case 'administrator':
        return Icons.admin_panel_settings;
      default:
        return Icons.person;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Viewing Profile for ${staff.fullName}')));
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
              child: Icon(_getIconForStaffType(), color: const Color(0xFF00ACC1), size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    staff.fullName,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${staff.department} - ${staff.staffType}',
                    style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                staff.shift,
                style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
