import 'ApiService.dart';

class EmailService {
  final ApiService _api = ApiService.instance;

  Future<void> sendEmail({
    required String to,
    required String subject,
    required String htmlBody,
  }) async {
    // Placeholder: Email service can be extended via backend endpoint
    // await _api.post('/email/send', {
    //   'to': to,
    //   'subject': subject,
    //   'html': htmlBody,
    // });
  }
}
