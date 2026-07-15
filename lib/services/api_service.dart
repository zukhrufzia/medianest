import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:medianest/config/app-config.dart';

class ApiService {
  // 👈 Purani hardcoded IP hata kar apna dynamic config variable laga dein
  static const String baseUrl = AppConfig.baseUrl; 

  static Future<String?> startDownload(String url) async {
    final response = await http.post(
      Uri.parse("$baseUrl/api/download"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"url": url}),
    );

    final data = jsonDecode(response.body);

    if (data["success"] == true) {
      return data["jobId"];
    }

    return null;
  }
}