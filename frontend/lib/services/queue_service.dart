import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';
import '../models/queue_entry.dart';
import '../models/queue_status.dart';

class QueueService {
  final ApiClient _api = ApiClient();

  // ---------- Patient (Q01, Q02) ----------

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

  // ---------- Médecin (Q03 à Q06) ----------

  Future<List<QueueEntry>> getDoctorQueue() async {
    final response = await _api.get(ApiConstants.queueDoctor, auth: true);

    if (response.statusCode == 200) {
      final list = decodeJson(response) as List;
      return list
          .map((e) => QueueEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  /// Renvoie null si personne n'attend (404 « Queue is empty »).
  Future<QueueEntry?> callNext() async {
    final response = await _api.post(ApiConstants.queueCallNext, auth: true);

    if (response.statusCode == 200) {
      return QueueEntry.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    if (response.statusCode == 404) return null;
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  /// [entryId] est l'identifiant de l'entrée de file, pas du rendez-vous.
  Future<QueueEntry> start(int entryId) async {
    final response = await _api.post(
      ApiConstants.queueStart(entryId),
      auth: true,
    );

    if (response.statusCode == 200) {
      return QueueEntry.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  Future<QueueEntry> finish(int entryId) async {
    final response = await _api.post(
      ApiConstants.queueFinish(entryId),
      auth: true,
    );

    if (response.statusCode == 200) {
      return QueueEntry.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }
}