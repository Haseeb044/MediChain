import '../Model_Classes/appointment.dart';
import 'ApiService.dart';

class AppointmentDBLayer {
  final ApiService _api = ApiService.instance;

  Future<void> createAppointment({
    required String patientId,
    required String doctorId,
    required String hospitalId,
    required DateTime scheduledAt,
    required String timeSlot,
    required String reason,
    String? notes,
    String? rawSymptoms,
    String? aiUrgencyLevel,
    String? aiSpecialty,
    bool? isCritical,
  }) async {
    try {
      final body = {
        'patient_id': patientId,
        'doctor_id': doctorId,
        'hospital_id': hospitalId,
        'appointment_date': scheduledAt.toIso8601String(),
        'time_slot': timeSlot,
        'reason': reason,
        if (notes != null) 'notes': notes,
        if (rawSymptoms != null) 'raw_symptoms': rawSymptoms,
        if (aiUrgencyLevel != null) 'ai_urgency_level': aiUrgencyLevel,
        if (aiSpecialty != null) 'ai_classified_specialty': aiSpecialty,
        if (isCritical != null) 'is_critical': isCritical,
      };

      await _api.post('/appointments', body);
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('already booked') || msg.contains('time slot is already booked')) {
        throw StateError('This time slot is already booked for the doctor.');
      }
      if (msg.contains('duplicate') || msg.contains('already exists')) {
        throw StateError('You already booked this doctor for the selected time.');
      }
      rethrow;
    }
  }

  Future<void> updateStatus(String appointmentId, String newStatus) async {
    try {
      await _api.put('/appointments/$appointmentId/status', {'status': newStatus});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> approveAppointment(String appointmentId) async {
    await updateStatus(appointmentId, 'scheduled');
  }

  Future<void> rejectAppointment(String appointmentId) async {
    await updateStatus(appointmentId, 'cancelled');
  }

  Future<List<Appointment>> fetchAppointmentsByPatient(String patientId) async {
    try {
      final res = await _api.get('/appointments/by-patient/$patientId');
      if (res is List) {
        return res.map((apt) => Appointment.fromJson(apt as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Appointment>> fetchAppointmentsByDoctor(String doctorId) async {
    try {
      final res = await _api.get('/appointments/by-doctor/$doctorId');
      if (res is List) {
        return res.map((apt) => Appointment.fromJson(apt as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchAllAppointments() async {
    try {
      final res = await _api.get('/appointments');
      if (res is List) {
        return res.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}
