import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/doctor.dart';
import '../models/schedule_slot.dart';

class DoctorService {
  final ApiClient _client = ApiClient();

  Future<DoctorPage> getDoctors({
    String? specialty,
    String? city,
    String? name,
    double? minRating, // Sprint 4
    String sort = 'name',
    int skip = 0,
    int limit = 20,
  }) async {
    // On n'envoie que les filtres réellement remplis.
    final params = <String, String>{
      'skip': '$skip',
      'limit': '$limit',
      'sort': sort,
    };
    if (specialty != null && specialty.isNotEmpty) params['specialty'] = specialty;
    if (city != null && city.isNotEmpty) params['city'] = city;
    if (name != null && name.isNotEmpty) params['name'] = name;
    if (minRating != null) params['min_rating'] = '$minRating'; // Sprint 4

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

  /// Renvoie null si le médecin n'a pas encore de profil (le backend répond 404).
  Future<Doctor?> getMyProfile() async {
    final response = await _client.get(ApiConstants.doctorsMe, auth: true);
    if (response.statusCode == 200) {
      return Doctor.fromJson(jsonDecode(response.body));
    }
    if (response.statusCode == 404) return null;
    throw ApiException(_errorMessage(response));
  }

  /// Crée le profil (POST) s'il n'existe pas, sinon le modifie (PUT).
  Future<Doctor> saveMyProfile({
    required bool exists,
    required String specialty,
    required int durationMin,
    String? city,
    String? address,
    String? bio,
  }) async {
    final body = {
      'specialty': specialty,
      'consultation_duration_min': durationMin,
      'city': (city == null || city.isEmpty) ? null : city,
      'address': (address == null || address.isEmpty) ? null : address,
      'bio': (bio == null || bio.isEmpty) ? null : bio,
    };

    final response = exists
        ? await _client.put(ApiConstants.doctorsMe, body: body, auth: true)
        : await _client.post(ApiConstants.doctorsMe, body: body, auth: true);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Doctor.fromJson(jsonDecode(response.body));
    }
    throw ApiException(_errorMessage(response));
  }

  /// Sprint 4 : enregistre la position du cabinet du médecin connecté.
  Future<Doctor> updateMyLocation(double latitude, double longitude) async {
    final response = await _client.put(
      ApiConstants.doctorMyLocation,
      body: {'latitude': latitude, 'longitude': longitude},
      auth: true,
    );
    if (response.statusCode == 200) {
      return Doctor.fromJson(jsonDecode(response.body));
    }
    throw ApiException(_errorMessage(response));
  }

  Future<List<ScheduleSlot>> getMySchedule() async {
    final response =
        await _client.get(ApiConstants.doctorsMeSchedule, auth: true);
    if (response.statusCode == 200) return _parseSchedule(response.body);
    throw ApiException(_errorMessage(response));
  }

  /// Remplace toute la semaine d'un coup.
  Future<List<ScheduleSlot>> saveMySchedule(List<ScheduleSlot> slots) async {
    final response = await _client.put(
      ApiConstants.doctorsMeSchedule,
      body: {'days': slots.map((s) => s.toJson()).toList()},
      auth: true,
    );
    if (response.statusCode == 200) return _parseSchedule(response.body);
    throw ApiException(_errorMessage(response));
  }

  List<ScheduleSlot> _parseSchedule(String body) {
    final days = jsonDecode(body)['days'] as List;
    return days
        .map((e) => ScheduleSlot.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ScheduleSlot>> getDoctorSchedule(int id) async {
    final response =
        await _client.get(ApiConstants.doctorSchedule(id), auth: true);
    if (response.statusCode == 200) return _parseSchedule(response.body);
    throw ApiException(_errorMessage(response));
  }

  /// Médecins proches du patient, triés du plus proche au plus loin.
  Future<DoctorPage> getNearby({
    required double lat,
    required double lon,
    double radiusKm = 10,
    String? specialty,
  }) async {
    final params = <String, String>{
      'lat': '$lat',
      'lon': '$lon',
      'radius_km': '$radiusKm',
    };
    if (specialty != null && specialty.isNotEmpty) params['specialty'] = specialty;

    final path = Uri(path: ApiConstants.doctorsNearby, queryParameters: params)
        .toString();

    final response = await _client.get(path, auth: true);
    if (response.statusCode == 200) {
      return DoctorPage.fromJson(jsonDecode(response.body));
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