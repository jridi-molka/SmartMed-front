import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';
import '../models/queue_status.dart';

class QueueService {
  final ApiClient _api = ApiClient();

  Future<QueueStatus> checkIn(int appointmentId) async {
    final response = await _api.post(
      ApiConstants.queueCheckIn,
      body: {'appointment_id': appointmentId},
      auth: true,
    );

    if (response.statusCode == 201) {
      return QueueStatus.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  /// Renvoie null si le patient n'est dans aucune file aujourd'hui (404).
  Future<QueueStatus?> getMyQueue() async {
    final response = await _api.get(ApiConstants.queueMe, auth: true);

    if (response.statusCode == 200) {
      return QueueStatus.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    if (response.statusCode == 404) return null;
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }
}