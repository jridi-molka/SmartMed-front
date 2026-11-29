import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';
import '../core/utils/time_utils.dart';
import '../models/agenda_item.dart';

class AgendaService {
  final ApiClient _api = ApiClient();

  Future<List<AgendaItem>> getAgenda(DateTime day) async {
    final response = await _api.get(
      '${ApiConstants.doctorAgenda}?date=${apiDate(day)}',
      auth: true,
    );

    if (response.statusCode == 200) {
      final list = decodeJson(response) as List;
      return list
          .map((a) => AgendaItem.fromJson(a as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  /// [status] vaut 'completed' (terminé) ou 'no_show' (absent).
  Future<AgendaItem> setStatus(int appointmentId, String status) async {
    final response = await _api.put(
      ApiConstants.appointmentStatus(appointmentId),
      body: {'status': status},
      auth: true,
    );

    if (response.statusCode == 200) {
      return AgendaItem.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }
}