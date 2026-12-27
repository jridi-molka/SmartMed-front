import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';
import '../models/app_notification.dart';

class NotificationService {
  final ApiClient _client = ApiClient();

  Future<void> registerDevice(String token, String platform) async {
    final response = await _client.post(ApiConstants.devices,
        auth: true, body: {'token': token, 'platform': platform});
    if (response.statusCode != 201) {
      throw ApiException(errorMessage(response), statusCode: response.statusCode);
    }
  }

  Future<void> unregisterDevice(String token) async {
    final path = '${ApiConstants.devices}/${Uri.encodeComponent(token)}';
    final response = await _client.delete(path, auth: true);
    if (response.statusCode != 204) {
      throw ApiException(errorMessage(response), statusCode: response.statusCode);
    }
  }

  Future<AppNotificationPage> getNotifications({
    bool unreadOnly = false,
    int skip = 0,
    int limit = 50,
  }) async {
    final params = <String, String>{'skip': '$skip', 'limit': '$limit'};
    if (unreadOnly) params['unread_only'] = 'true';

    final path = Uri(path: ApiConstants.notifications, queryParameters: params)
        .toString();
    final response = await _client.get(path, auth: true);
    if (response.statusCode == 200) {
      return AppNotificationPage.fromJson(
          decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<int> getUnreadCount() async {
    final response =
        await _client.get(ApiConstants.notificationsUnreadCount, auth: true);
    if (response.statusCode == 200) {
      final json = decodeJson(response) as Map<String, dynamic>;
      return json['count'] as int;
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<AppNotification> markRead(int id) async {
    final response =
        await _client.post(ApiConstants.notificationRead(id), auth: true);
    if (response.statusCode == 200) {
      return AppNotification.fromJson(
          decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<void> markAllRead() async {
    final response =
        await _client.post(ApiConstants.notificationsReadAll, auth: true);
    if (response.statusCode != 200) {
      throw ApiException(errorMessage(response),
          statusCode: response.statusCode);
    }
  }
}