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

  // GET /api/audits -> latest audit record mapped by assetId
Future< Map< String, Map< String, dynamic > > > fetchAuditsMap() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/audits'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final Map<String, Map<String, dynamic>> auditMap = {};

        for (final item in data) {
          if (item is! Map) continue;
          final record = Map<String, dynamic>.from(item);
          final assetId = record['assetId']?.toString();
          if (assetId == null || assetId.isEmpty) continue;

          if (!auditMap.containsKey(assetId)) {
            auditMap[assetId] = record;
          } else {
            final existingTime = DateTime.tryParse(
              auditMap[assetId]!['auditedAt']?.toString() ?? '',
            );
            final newTime = DateTime.tryParse(
              record['auditedAt']?.toString() ?? '',
            );
            if (newTime != null &&
                (existingTime == null || newTime.isAfter(existingTime))) {
              auditMap[assetId] = record;
            }
          }
        }
        return auditMap;
      } else {
        throw Exception('Failed to load audits (Status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Network error: Unable to load audits.');
    }
  }

  // GET /api/assets + GET /api/audits merged in parallel
  Future<List<AssetModel>> fetchAssetsWithAudits() async {
    final results = await Future.wait<dynamic>([
      fetchAssets(),
      fetchAuditsMap(),
    ]);

    final assets = results[0] as List<AssetModel>;
    final auditsMap = results[1] as Map<String, Map<String, dynamic>>;

    for (final asset in assets) {
      final audit = auditsMap[asset.assetId];
      if (audit != null) {
        asset.applyServerAudit(audit);
      }
    }

    return assets;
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
