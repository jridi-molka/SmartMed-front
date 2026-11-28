import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/doctor.dart';

class DoctorService {
  final ApiClient _client = ApiClient();

  Future<DoctorPage> getDoctors({
    String? specialty,
    String? city,
    String? name,
    int skip = 0,
    int limit = 20,
  }) async {
    // On n'envoie que les filtres réellement remplis.
    final params = <String, String>{'skip': '$skip', 'limit': '$limit'};
    if (specialty != null && specialty.isNotEmpty) params['specialty'] = specialty;
    if (city != null && city.isNotEmpty) params['city'] = city;
    if (name != null && name.isNotEmpty) params['name'] = name;

    // Uri(...) ajoute "?specialty=...&city=..." et encode les accents et espaces.
    final path =
        Uri(path: ApiConstants.doctors, queryParameters: params).toString();

    final response = await _client.get(path, auth: true);
    if (response.statusCode == 200) {
      return DoctorPage.fromJson(jsonDecode(response.body));
    }
    throw ApiException(_errorMessage(response));
  }

  Future<List<String>> getSpecialties() async {
    final response = await _client.get(ApiConstants.specialties, auth: true);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List;
      return data.map((e) => e.toString()).toList();
    }
    throw ApiException(_errorMessage(response));
  }

  Future<Doctor> getDoctor(int id) async {
    final response = await _client.get(ApiConstants.doctor(id), auth: true);
    if (response.statusCode == 200) {
      return Doctor.fromJson(jsonDecode(response.body));
    }
    throw ApiException(_errorMessage(response));
  }

  // Même logique que dans AuthService.
  String _errorMessage(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      final detail = json['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) {
        return detail.first['msg'] as String;
      }
    } catch (_) {}
    return 'Erreur serveur (${response.statusCode})';
  }
}