import 'dart:convert';
import 'package:http/http.dart' as http;

dynamic decodeJson(http.Response response) =>
    jsonDecode(utf8.decode(response.bodyBytes));

String errorMessage(http.Response response) {
  try {
    final body = decodeJson(response);
    final detail = body is Map ? body['detail'] : null;
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map && first['msg'] != null) return first['msg'].toString();
      return 'Données invalides';
    }
  } catch (_) {}
  return 'Erreur inattendue (code ${response.statusCode})';
}