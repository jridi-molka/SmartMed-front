import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/network/api_exception.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/review.dart';
// + l'import de ton ApiException (le même que dans DoctorService)

class ReviewService {
  final ApiClient _api = ApiClient();

  /// Publier un avis sur un rendez-vous terminé.
  Future<Review> create(int appointmentId, int rating, String? comment) async {
    final response = await _api.post(
      ApiConstants.appointmentReview(appointmentId),
      body: {'rating': rating, 'comment': comment},
      auth: true,
    );
    if (response.statusCode == 201) {
      return Review.fromJson(_decode(response));
    }
    throw _error(response);
  }

  /// Les derniers avis visibles d'un médecin.
  Future<List<Review>> forDoctor(int doctorId, {int limit = 5}) async {
    final path = Uri(
      path: ApiConstants.doctorReviews(doctorId),
      queryParameters: {'limit': '$limit'},
    ).toString();
    final response = await _api.get(path, auth: true);
    if (response.statusCode == 200) {
      return _items(response);
    }
    throw _error(response);
  }

  /// Les avis publiés par le patient connecté.
  Future<List<Review>> mine() async {
    final response = await _api.get(ApiConstants.myReviews, auth: true);
    if (response.statusCode == 200) {
      return _items(response);
    }
    throw _error(response);
  }

  // ---------- Aides privées ----------

  /// Lit le JSON en gardant les accents (é, è, à...).
  Map<String, dynamic> _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

  /// Transforme {"items": [...]} en liste de Review.
  List<Review> _items(http.Response response) {
    final items = _decode(response)['items'] as List;
    return items.map((e) => Review.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Construit une erreur lisible à partir du champ "detail" du serveur.
  ApiException _error(http.Response response) {
    String message = 'Erreur ${response.statusCode}';
    try {
      final detail = _decode(response)['detail'];
      if (detail is String) {
        message = detail;                      // ex. « Vous avez déjà noté ce rendez-vous »
      } else if (detail is List && detail.isNotEmpty) {
        message = 'Données invalides';         // erreurs 422 de Pydantic
      }
    } catch (_) {
      // réponse sans JSON : on garde « Erreur 500 »...
    }
    return ApiException(message);
  }
}