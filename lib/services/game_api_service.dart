import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/biodata_model.dart';

class GameApiService {
  final http.Client _client;

  GameApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<BiodataModel>> getBiodataList({String? category}) async {
    final uri = category != null && category.isNotEmpty
        ? Uri.parse('${ApiConfig.baseUrl}/biodata?category=$category')
        : Uri.parse('${ApiConfig.baseUrl}/biodata');

    final response = await _client.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['status'] != 'ok') {
      throw Exception(body['message'] ?? 'Gagal memuat biodata');
    }

    final list = (body['data'] as List<dynamic>? ?? []);
    return list
        .map((item) => BiodataModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<BiodataModel> createBiodata(Map<String, dynamic> payload) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/biodata');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if ((response.statusCode != 200 && response.statusCode != 201) ||
        body['status'] != 'ok') {
      throw Exception(body['message'] ?? 'Gagal membuat biodata');
    }

    return BiodataModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<BiodataModel> updateBiodata(int id, Map<String, dynamic> payload) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/biodata/$id');
    final response = await _client.put(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 || body['status'] != 'ok') {
      throw Exception(body['message'] ?? 'Gagal memperbarui biodata');
    }

    return BiodataModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}
