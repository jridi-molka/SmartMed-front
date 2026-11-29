import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';
import '../core/utils/time_utils.dart';
import '../models/appointment.dart';
import '../models/time_slots.dart';

class AppointmentService {
  final ApiClient _api = ApiClient();

  Future<List<TimeSlot>> getSlots(int doctorId, DateTime day) async {
    final response = await _api.get(
      ApiConstants.doctorSlots(doctorId, apiDate(day)),
      auth: true,
    );
    if (response.statusCode == 200) {
      final body = decodeJson(response) as Map<String, dynamic>;
      return (body['slots'] as List)
          .map((s) => TimeSlot.fromJson(s as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  Future<Appointment> book({
    required int doctorId,
    required DateTime day,
    required String startTime,
  }) async {
    final response = await _api.post(
      ApiConstants.appointments,
      body: {
        'doctor_id': doctorId,
        'date': apiDate(day),
        'start_time': startTime,
      },
      auth: true,
    );

    if (response.statusCode == 201) {
      return Appointment.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  /// [when] vaut 'upcoming' (à venir) ou 'past' (passés).
  Future<List<Appointment>> getMyAppointments(String when) async {
    final response = await _api.get(
      '${ApiConstants.myAppointments}?when=$when',
      auth: true,
    );

    if (response.statusCode == 200) {
      final body = decodeJson(response);
      // Le Backend peut renvoyer une liste directe ou { "items": [...] }.
      final list = body is List ? body : (body as Map<String, dynamic>)['items'];
      return (list as List)
          .map((a) => Appointment.fromJson(a as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }

  Future<void> cancel(int appointmentId) async {
    final response = await _api.post(
      ApiConstants.cancelAppointment(appointmentId),
      auth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 204) return;
    throw ApiException(
      errorMessage(response),
      statusCode: response.statusCode,
    );
  }
}