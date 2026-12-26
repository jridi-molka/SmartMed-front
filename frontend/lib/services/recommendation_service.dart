import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/recommendation.dart';

class RecommendationService {
  final ApiClient _api = ApiClient();

  /// Les médecins recommandés pour un patient à cette position.
  Future<RecommendationList> get({
    required double lat,
    required double lon,
    String? specialty,
    double radiusKm = 25,
  }) async {
    final path = Uri(path: ApiConstants.recommendations, queryParameters: {
      'lat': '$lat',
      'lon': '$lon',
      'radius_km': '$radiusKm',
      if (specialty != null && specialty.isNotEmpty) 'specialty': specialty,
    }).toString();

    final response = await _api.get(path, auth: true);
    if (response.statusCode == 200) {
      return RecommendationList.fromJson(_decode(response));
    }
    throw _error(response);
  }

  // ---------- Aides privées (mêmes que dans ReviewService) ----------

  /// Lit le JSON en gardant les accents (é, è, à...).
  Map<String, dynamic> _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

  /// Construit une erreur lisible à partir du champ "detail" du serveur.
  ApiException _error(http.Response response) {
    String message = 'Erreur ${response.statusCode}';
    try {
      final detail = _decode(response)['detail'];
      if (detail is String) {
        message = detail;
      } else if (detail is List && detail.isNotEmpty) {
        message = 'Données invalides';         // erreurs 422 de Pydantic
      }
    } catch (_) {
      // réponse sans JSON : on garde « Erreur 500 »...
    }
    return ApiException(message);
  }
}