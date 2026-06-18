// lib/screens/doctor_detail_screen.dart
import 'package:flutter/material.dart';
// Note: Model_Classes/doctor.dart import removed as we use Map directly
import 'appointment_booking_screen.dart'; 

class DoctorDetailScreen extends StatelessWidget {
  final Map<String, dynamic> doctorData;
  
  const DoctorDetailScreen({super.key, required this.doctorData});
  
  @override
  Widget build(BuildContext context) {
    // Extracting nested and primary data from the combined map
    final user = doctorData['users'] ?? {};
    final rawFullName = (user['full_name']?.toString() ?? '').trim();
    final nameStripped = rawFullName.replaceFirst(RegExp(r'^\s*dr\.?\s*', caseSensitive: false), '').trim();
    final displayName = nameStripped.isEmpty ? 'Unknown' : nameStripped;
    final specialization = doctorData['specialization'] ?? 'Not specified';
    final qualification = doctorData['qualification'] ?? 'N/A';
    final experience = doctorData['experience_years'] ?? 0;
    final fee = doctorData['consultation_fee']?.toString() ?? 'N/A';
    // Available days is stored as a TEXT[] in DB, fetched as a List<String> or string
    final availableDaysList = doctorData['available_days'] as List<dynamic>?; 
    final availableDays = availableDaysList?.join(', ') ?? 'Weekdays';
    
    // --- Helper function for detail rows ---
    Widget _buildDetailRow(IconData icon, String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF00ACC1), size: 20),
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
                    style: const TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        title: const Text('Doctor Profile', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF00ACC1),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Doctor Header Card ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: const Color(0xFF00ACC1).withOpacity(0.1),
                    child: Text(
                      displayName.split(' ').where((s) => s.isNotEmpty).map((e) => e[0]).take(2).join().toUpperCase(),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF00ACC1)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dr. $displayName', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                        const SizedBox(height: 4),
                        Text(specialization, style: const TextStyle(color: Color(0xFF00ACC1), fontWeight: FontWeight.w600, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('License: ${doctorData['license_number'] ?? 'N/A'}', style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            
            // --- Details Section ---
            const Text('Professional Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            const Divider(color: Colors.grey),
            
            _buildDetailRow(Icons.star, 'Qualification', qualification),
            _buildDetailRow(Icons.work_history, 'Experience', '$experience years'),
            _buildDetailRow(Icons.attach_money, 'Consultation Fee', '\$$fee'),

            const SizedBox(height: 20),
            
            // --- Availability Section ---
            const Text('Availability', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            const Divider(color: Colors.grey),
            
            _buildDetailRow(
              Icons.schedule,
              'Available Days',
              availableDays,
            ),
            
            const SizedBox(height: 40),

            // --- Book Appointment Button ---
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () async {
                  // Navigate to the AppointmentBookingScreen, passing the doctorData Map
                  final result = await Navigator.pushNamed(
                    context,
                    '/appointment_booking',
                    arguments: doctorData,
                  );
                  // If booking succeeded, bubble the success up so parent screens can react
                  if (result == true) {
                    if (context.mounted) Navigator.pop(context, true);
                  }
                },
                icon: const Icon(Icons.calendar_today, color: Colors.white),
                label: const Text('Book Appointment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00ACC1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 5,
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}