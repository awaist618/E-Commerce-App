import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

import '../config.dart';

class EmailService {
  // To receive real emails, you need to sign up at https://www.emailjs.com/ (It's free)
  // After signing up, create a Email Service and a Template, then paste the IDs here:
  
  static const String _serviceId = AppConfig.emailServiceId;   // Updated from your EmailJS dashboard
  static const String _templateId = AppConfig.emailTemplateId; // Updated from your screenshot
  static const String _publicKey = AppConfig.emailPublicKey;   // Final corrected Public Key from user text

  static Future<bool> sendRecoveryCode(String email, String code) async {
    // 1. Log to console for development
    debugPrint("------------------------------------------");
    debugPrint("REAL EMAIL SIMULATION");
    debugPrint("To: $email");
    debugPrint("Subject: Admin Recovery Code");
    debugPrint("Body: Your 4-digit security code is: $code");
    debugPrint("------------------------------------------");

    // 2. If you haven't set up EmailJS yet, it will return true but only show in console
    if (_serviceId == 'YOUR_SERVICE_ID') {
      return true; 
    }

    try {
      final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'origin': 'http://localhost',
        },
        body: json.encode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'email': email,
            'passcode': code,
            'time': '15 minutes',
            'reply_to': 'support@shopsphere.com',
          },
        }),
      );

      if (response.statusCode == 200) {
        debugPrint("Email successfully sent via EmailJS!");
        return true;
      } else {
        debugPrint("Failed to send email: ${response.body}");
        return false;
      }
    } catch (e) {
      debugPrint("Error sending email: $e");
      return false;
    }
  }
}
