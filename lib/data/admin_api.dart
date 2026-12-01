/// ADMIN API — 대시보드·회원·문의·결제·운영 REST
library;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:randomchat_admin/core/network/api_client.dart';
import 'package:randomchat_admin/data/models/admin_models.dart';

class AdminApi {
  AdminApi(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    bool rememberMe = false,
  }) {
    return _client.postData('/admin/auth/login', data: {
      'username': username,
      'password': password,
      'remember_me': rememberMe,
    });
  }

  Future<AdminUser> me() => _client.getData('/admin/auth/me', fromJson: AdminUser.fromJson);

  Future<DashboardKpis> dashboardKpis({
    String? startDate,
    String? endDate,
  }) {
    return _client.getData(
      '/admin/dashboard/kpis',
      queryParameters: {
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
      fromJson: DashboardKpis.fromJson,
    );
  }

  Future<List<VisitorChartPoint>> visitors({
    required String period,
    String? startDate,
    String? endDate,
  }) {
    return _client.getListData(
      '/admin/dashboard/visitors',
      queryParameters: {
        'period': period,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
      fromJson: VisitorChartPoint.fromJson,
    );
  }

  Future<List<Map<String, dynamic>>> recentSignups() =>
      _client.getListData('/admin/dashboard/recent-signups', fromJson: (j) => j);

  Future<List<Map<String, dynamic>>> recentPayments() =>
      _client.getListData('/admin/dashboard/recent-payments', fromJson: (j) => j);

  Future<PaginatedResult<Map<String, dynamic>>> members({
    required String tab,
    int page = 1,
    String? filter,
    String? keyword,
    String? startDate,
    String? endDate,
  }) {
    return _client.getData(
      '/admin/members',
      queryParameters: {
        'tab': tab,
        'page': page,
        'filter': ?filter,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<void> deleteMembers({required String tab, required List<String> ids}) async {
    await _client.deleteData(
      '/admin/members',
      data: {'ids': ids},
      queryParameters: {'tab': tab},
    );
  }

  Future<Map<String, dynamic>> updateMemberPhone({
    required String userId,
    required String phoneNumber,
  }) {
    return _client.patchData(
      '/admin/members/$userId/phone',
      data: {'phone_number': phoneNumber},
    );
  }

  Future<MemberDetail> memberDetail(String id) =>
      _client.getData('/admin/members/$id', fromJson: MemberDetail.fromJson);

  Future<PaginatedResult<Map<String, dynamic>>> memberActivities({
    required String userId,
    required String tab,
    int page = 1,
    int limit = 5,
  }) {
    return _client.getData(
      '/admin/members/$userId/activities',
      queryParameters: {'tab': tab, 'page': page, 'limit': limit},
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<PaymentListResult> payments({
    int page = 1,
    String? filter,
    String? keyword,
    String? startDate,
    String? endDate,
    String? period,
    String? userId,
  }) {
    return _client.getData(
      '/admin/payments',
      queryParameters: {
        'page': page,
        'filter': ?filter,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'start_date': ?startDate,
        'end_date': ?endDate,
        'period': ?period,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
      },
      fromJson: PaymentListResult.fromJson,
    );
  }

  /// PG-01 — 체크된 결제내역 삭제
  Future<void> deletePayments(List<String> ids) =>
      _client.deleteData('/admin/payments', data: {'ids': ids});

  /// PG-02 — IAP 시도(성공/실패) 관측
  Future<IapAttemptListResult> iapAttempts({
    int page = 1,
    String? result,
    String? failCode,
    String? platform,
    String? keyword,
    String? startDate,
    String? endDate,
    String? userId,
  }) {
    return _client.getData(
      '/admin/iap-attempts',
      queryParameters: {
        'page': page,
        if (result != null && result.isNotEmpty && result != 'all')
          'result': result,
        if (failCode != null && failCode.isNotEmpty) 'fail_code': failCode,
        if (platform != null && platform.isNotEmpty && platform != 'all')
          'platform': platform,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'start_date': ?startDate,
        'end_date': ?endDate,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
      },
      fromJson: IapAttemptListResult.fromJson,
    );
  }

  Future<PaginatedResult<Map<String, dynamic>>> inquiries({
    int page = 1,
    String? keyword,
    bool withdrawn = false,
    List<String>? statuses,
    String? userId,
  }) {
    return _client.getData(
      '/admin/inquiries',
      queryParameters: {
        'page': page,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'withdrawn': withdrawn,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
        'statuses': ?statuses,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<InquiryThread> inquiryMessages(String id) =>
      _client.getData('/admin/inquiries/$id/messages', fromJson: InquiryThread.fromJson);

  Future<Map<String, dynamic>> sendInquiryMessage(
    String id, {
    String? content,
    String? imagePath,
    List<int>? imageBytes,
    String? imageName,
  }) async {
    if (imageBytes != null && imageName != null) {
      final form = FormData.fromMap({
        if (content != null && content.isNotEmpty) 'content': content,
        'image': MultipartFile.fromBytes(imageBytes, filename: imageName),
      });
      return _client.postFormData('/admin/inquiries/$id/messages', formData: form);
    }
    return _client.postData('/admin/inquiries/$id/messages', data: {'content': content ?? ''});
  }

  Future<Map<String, dynamic>> updateInquiryStatus(String id, String status) =>
      _client.patchData('/admin/inquiries/$id/status', data: {'status': status});

  Future<PaginatedResult<Map<String, dynamic>>> notices({
    int page = 1,
    String? filter,
    String? keyword,
  }) {
    return _client.getData(
      '/admin/notices',
      queryParameters: {
        'page': page,
        // NTC-01-06 — 전체 필터도 명시 전달 (일자 검색 포함 분기)
        if (filter != null && filter.isNotEmpty) 'filter': filter,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<Map<String, dynamic>> noticeDetail(String id) =>
      _client.getData('/admin/notices/$id');

  Future<Map<String, dynamic>> createNotice(Map<String, dynamic> body) =>
      _client.postData('/admin/notices', data: body);

  Future<Map<String, dynamic>> updateNotice(String id, Map<String, dynamic> body) =>
      _client.patchData('/admin/notices/$id', data: body);

  Future<void> deleteNotices(List<String> ids) =>
      _client.deleteData('/admin/notices', data: {'ids': ids});

  Future<Map<String, dynamic>> popupDetail(String id) => _client.getData('/admin/popups/$id');

  Future<PaginatedResult<Map<String, dynamic>>> popups({
    int page = 1,
    String? filter,
    String? keyword,
  }) {
    return _client.getData(
      '/admin/popups',
      queryParameters: {
        'page': page,
        if (filter != null && filter != 'all') 'filter': filter,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<Map<String, dynamic>> createPopup(FormData formData) =>
      _client.postFormData('/admin/popups', formData: formData);

  Future<Map<String, dynamic>> updatePopup(String id, FormData formData) =>
      _client.patchFormData('/admin/popups/$id', formData: formData);

  Future<void> togglePopup(String id, bool isActive) =>
      _client.patchData('/admin/popups/$id/toggle', data: {'is_active': isActive});

  Future<void> deletePopups(List<String> ids) =>
      _client.deleteData('/admin/popups', data: {'ids': ids});

  Future<PaginatedResult<Map<String, dynamic>>> fcmCampaigns({
    int page = 1,
    String? startDate,
    String? endDate,
    String? keyword,
  }) {
    return _client.getData(
      '/admin/fcm',
      queryParameters: {
        'page': page,
        'start_date': ?startDate,
        'end_date': ?endDate,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<Map<String, dynamic>> fcmDetail(String id) => _client.getData('/admin/fcm/$id');

  Future<Map<String, dynamic>> createFcm(Map<String, dynamic> body) =>
      _client.postData('/admin/fcm', data: body);

  Future<Map<String, dynamic>> testFcm(Map<String, dynamic> body) =>
      _client.postData('/admin/fcm/test', data: body);

  Future<void> deleteFcmCampaigns(List<String> ids) =>
      _client.deleteData('/admin/fcm', data: {'ids': ids});

  Future<void> deleteInquiries(List<String> ids) =>
      _client.deleteData('/admin/inquiries', data: {'ids': ids});

  /// 포인트 관리 — 사용자 검색
  Future<PaginatedResult<Map<String, dynamic>>> pointUsers({
    int page = 1,
    String? filter,
    String? keyword,
    int limit = 10,
  }) {
    return _client.getData(
      '/admin/points/users',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (filter != null && filter.isNotEmpty) 'filter': filter,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<Map<String, dynamic>> pointUserDetail(String userId) =>
      _client.getData('/admin/points/users/$userId');

  Future<Map<String, dynamic>> adjustPoint({
    required String userId,
    required String direction,
    required int amount,
    required String reason,
    required String requestId,
    String? relatedPurchaseId,
    String? relatedImpUid,
    String? relatedOrderId,
    String? relatedPurchaseToken,
  }) {
    return _client.postData('/admin/points/adjust', data: {
      'user_id': userId,
      'direction': direction,
      'amount': amount,
      'reason': reason,
      'request_id': requestId,
      if (relatedPurchaseId != null && relatedPurchaseId.isNotEmpty)
        'related_purchase_id': relatedPurchaseId,
      if (relatedImpUid != null && relatedImpUid.isNotEmpty)
        'related_imp_uid': relatedImpUid,
      if (relatedOrderId != null && relatedOrderId.isNotEmpty)
        'related_order_id': relatedOrderId,
      if (relatedPurchaseToken != null && relatedPurchaseToken.isNotEmpty)
        'related_purchase_token': relatedPurchaseToken,
    });
  }

  Future<PaginatedResult<Map<String, dynamic>>> pointHistory({
    int page = 1,
    int limit = 20,
    String? userId,
    String? userKeyword,
    String? adminKeyword,
    String? direction,
    String? startDate,
    String? endDate,
  }) {
    return _client.getData(
      '/admin/points/history',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
        if (userKeyword != null && userKeyword.isNotEmpty)
          'user_keyword': userKeyword,
        if (adminKeyword != null && adminKeyword.isNotEmpty)
          'admin_keyword': adminKeyword,
        if (direction != null &&
            direction.isNotEmpty &&
            direction != 'all')
          'direction': direction,
        'start_date': ?startDate,
        'end_date': ?endDate,
      },
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }

  Future<PaginatedResult<Map<String, dynamic>>> userPointHistory({
    required String userId,
    int page = 1,
    int limit = 20,
  }) {
    return _client.getData(
      '/admin/points/users/$userId/history',
      queryParameters: {'page': page, 'limit': limit},
      fromJson: (j) => PaginatedResult.fromJson(j, (e) => e),
    );
  }
}

final adminApiProvider = Provider<AdminApi>((ref) => AdminApi(ref.watch(apiClientProvider)));
