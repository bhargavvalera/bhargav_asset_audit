import 'dart:convert';
import 'package:http/http.dart' as http;

import '../model/asset_model.dart';

class ApiService {
  static const String baseUrl = 'https://6b24c6cf2182f670b7834467.mockapi.io/api';

  // GET /api/assets
  Future<List<AssetModel>> fetchAssets() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/assets'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => AssetModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load assets (Status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Network error: Unable to reach server.');
    }
  }

  // POST /api/audits
  Future<bool> submitAudit(AssetModel asset) async {
    try {
      final response = await http
          .post(
        Uri.parse('$baseUrl/audits'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(asset.toAuditJson()),
      )
          .timeout(const Duration(seconds: 10));

      // MockAPI POST success par 201 (ya 200) return karta hai
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
