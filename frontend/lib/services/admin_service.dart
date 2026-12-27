import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/response_utils.dart';
import '../core/utils/time_utils.dart';
import '../models/admin.dart';

class AdminService {
  final ApiClient _client = ApiClient();

  Future<AdminUserPage> getUsers({
    String? q,
    String? role,
    bool? isActive,
    int skip = 0,
    int limit = 20,
  }) async {
    final params = <String, String>{'skip': '$skip', 'limit': '$limit'};
    if (q != null && q.isNotEmpty) params['q'] = q;
    if (role != null) params['role'] = role;
    if (isActive != null) params['is_active'] = '$isActive';

    final path =
        Uri(path: ApiConstants.adminUsers, queryParameters: params).toString();
    final response = await _client.get(path, auth: true);
    if (response.statusCode == 200) {
      return AdminUserPage.fromJson(
          decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<AdminUser> setUserActive(int id, bool isActive) async {
    final response = await _client.patch(
      ApiConstants.adminUser(id),
      body: {'is_active': isActive},
      auth: true,
    );
    if (response.statusCode == 200) {
      return AdminUser.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<AdminDoctorPage> getDoctors({
    bool? verified,
    int skip = 0,
    int limit = 50,
  }) async {
    final params = <String, String>{'skip': '$skip', 'limit': '$limit'};
    if (verified != null) params['verified'] = '$verified';

    final path = Uri(path: ApiConstants.adminDoctors, queryParameters: params)
        .toString();
    final response = await _client.get(path, auth: true);
    if (response.statusCode == 200) {
      return AdminDoctorPage.fromJson(
          decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<AdminDoctor> setDoctorVerified(int id, bool isVerified) async {
    final response = await _client.patch(
      ApiConstants.adminDoctor(id),
      body: {'is_verified': isVerified},
      auth: true,
    );
    if (response.statusCode == 200) {
      return AdminDoctor.fromJson(
          decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  
  }
    Future<AdminReviewPage> getReviews({
    bool? hidden,
    int skip = 0,
    int limit = 50,
  }) async {
    final params = <String, String>{'skip': '$skip', 'limit': '$limit'};
    if (hidden != null) params['hidden'] = '$hidden';

    final path = Uri(path: ApiConstants.adminReviews, queryParameters: params)
        .toString();
    final response = await _client.get(path, auth: true);
    if (response.statusCode == 200) {
      return AdminReviewPage.fromJson(
          decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<AdminReview> setReviewHidden(
    int id,
    bool hidden, {
    String? reason,
  }) async {
    final response = await _client.patch(
      ApiConstants.adminReview(id),
      body: {'hidden': hidden, 'reason': ?reason},
      auth: true,
    );
    if (response.statusCode == 200) {
      return AdminReview.fromJson(decodeJson(response) as Map<String, dynamic>);
    }
    throw ApiException(errorMessage(response), statusCode: response.statusCode);
  }

  Future<AdminStats> getStats(List<DateTime> period) async {
    final path = Uri(
      path: ApiConstants.adminStats,
      queryParameters: {'from': apiDate(period.first), 'to': apiDate(period.last)},
    ).toString();
    final response = await _client
        .get(path, auth: true)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw ApiException(errorMessage(response), statusCode: response.statusCode);
    }
    return AdminStats.fromJson(decodeJson(response) as Map<String, dynamic>);
  }
}
