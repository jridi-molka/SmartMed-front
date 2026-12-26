import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';

String dayKey(DateTime date) => date.toIso8601String().split('T').first;

List<DateTime> statsPeriod(DateTime end, int days) => List.generate(
  days,
  (i) => DateTime(end.year, end.month, end.day - days + 1 + i),
);

class AdminStats {
  final Map<String, int> users, statuses, daily;
  final List<({String name, int count})> specialties;
  final num rate;
  final num? rating, model, formula;
  final int pairs;
  AdminStats.fromJson(Map<String, dynamic> json)
    : users = Map<String, int>.from(json['users_by_role']),
      statuses = Map<String, int>.from(json['appointments_by_status']),
      daily = {
        for (final row in json['appointments_per_day'])
          row['date'] as String: row['count'] as int,
      },
      specialties = [
        for (final row in json['top_specialties'])
          (name: row['specialty'] as String, count: row['count'] as int),
      ],
      rate = json['no_show_rate'],
      rating = json['avg_rating'],
      pairs = json['wait_prediction']['pairs'],
      model = json['wait_prediction']['mae_model'],
      formula = json['wait_prediction']['mae_formula'];
}

Future<AdminStats> fetchStats(List<DateTime> period) async {
  final path = Uri(
    path: ApiConstants.adminStats,
    queryParameters: {'from': dayKey(period.first), 'to': dayKey(period.last)},
  ).toString();
  final response = await ApiClient()
      .get(path, auth: true)
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) {
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }
  return AdminStats.fromJson(decodeJson(response) as Map<String, dynamic>);
}
