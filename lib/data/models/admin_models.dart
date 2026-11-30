/// ADMIN — DTO·페이지네이션 모델
class PaginatedResult<T> {
  PaginatedResult({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.hasNext,
  });

  final List<T> items;
  final int total;
  final int page;
  final int limit;
  final bool hasNext;

  int get totalPages => (total / limit).ceil().clamp(1, 999999);

  factory PaginatedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final itemsRaw = json['items'] as List<dynamic>? ?? [];
    return PaginatedResult(
      items: itemsRaw.map((e) => fromItem(e as Map<String, dynamic>)).toList(),
      total: json['total'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      limit: json['limit'] as int? ?? 10,
      hasNext: json['hasNext'] as bool? ?? false,
    );
  }
}

class AdminUser {
  AdminUser({required this.id, required this.username, this.name});

  final String id;
  final String username;
  final String? name;

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        id: json['id'] as String,
        username: json['username'] as String,
        name: json['name'] as String?,
      );
}

class DashboardKpis {
  DashboardKpis({
    required this.activeUsers,
    required this.newMembers,
    required this.payments,
    required this.thresholdSec,
  });

  final int activeUsers;
  final int newMembers;
  final int payments;
  final int thresholdSec;

  factory DashboardKpis.fromJson(Map<String, dynamic> json) => DashboardKpis(
        activeUsers: _readInt(json['active_users']),
        newMembers: _readInt(json['new_members']),
        payments: _readInt(json['payments']),
        thresholdSec: _readInt(json['threshold_sec']),
      );
}

class VisitorChartPoint {
  VisitorChartPoint({
    required this.label,
    required this.male,
    required this.female,
    required this.total,
  });

  final String label;
  final int male;
  final int female;
  final int total;

  factory VisitorChartPoint.fromJson(Map<String, dynamic> json) => VisitorChartPoint(
        label: json['label'] as String? ?? '',
        male: _readInt(json['male']),
        female: _readInt(json['female']),
        total: _readInt(json['total']),
      );
}

int _readInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

class MemberRow {
  MemberRow({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  factory MemberRow.fromJson(Map<String, dynamic> json) => MemberRow(
        id: json['id'] as String,
        data: json,
      );
}

class MemberDetail {
  MemberDetail({required this.data});

  final Map<String, dynamic> data;

  factory MemberDetail.fromJson(Map<String, dynamic> json) => MemberDetail(data: json);

  String get id => data['id'] as String;
  String get name => data['name'] as String? ?? '-';
  String get nickname => data['nickname'] as String? ?? '-';
  List<String> get photos =>
      (data['photos'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
}

class PaymentListResult {
  PaymentListResult({required this.page, required this.selectedSum});

  final PaginatedResult<Map<String, dynamic>> page;
  final int selectedSum;

  factory PaymentListResult.fromJson(Map<String, dynamic> json) => PaymentListResult(
        page: PaginatedResult.fromJson(json, (e) => e),
        selectedSum: json['selected_sum'] as int? ?? 0,
      );
}

class IapAttemptSummary {
  IapAttemptSummary({
    required this.success,
    required this.fail,
    required this.duplicate,
  });

  final int success;
  final int fail;
  final int duplicate;

  factory IapAttemptSummary.fromJson(Map<String, dynamic>? json) =>
      IapAttemptSummary(
        success: json?['success'] as int? ?? 0,
        fail: json?['fail'] as int? ?? 0,
        duplicate: json?['duplicate'] as int? ?? 0,
      );
}

class IapFailCodeCount {
  IapFailCodeCount({required this.failCode, required this.count});

  final String failCode;
  final int count;

  factory IapFailCodeCount.fromJson(Map<String, dynamic> json) =>
      IapFailCodeCount(
        failCode: json['fail_code'] as String? ?? '',
        count: json['count'] as int? ?? 0,
      );
}

class IapAttemptListResult {
  IapAttemptListResult({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.hasNext,
    required this.summary,
    required this.failCodes,
  });

  final List<Map<String, dynamic>> items;
  final int total;
  final int page;
  final int limit;
  final bool hasNext;
  final IapAttemptSummary summary;
  final List<IapFailCodeCount> failCodes;

  int get totalPages => (total / limit).ceil().clamp(1, 999999);

  factory IapAttemptListResult.fromJson(Map<String, dynamic> json) {
    final itemsRaw = json['items'] as List<dynamic>? ?? [];
    final failRaw = json['fail_codes'] as List<dynamic>? ?? [];
    return IapAttemptListResult(
      items: itemsRaw.map((e) => e as Map<String, dynamic>).toList(),
      total: json['total'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      limit: json['limit'] as int? ?? 20,
      hasNext: json['hasNext'] as bool? ?? false,
      summary: IapAttemptSummary.fromJson(
        json['summary'] as Map<String, dynamic>?,
      ),
      failCodes: failRaw
          .map((e) => IapFailCodeCount.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class InquiryThread {
  InquiryThread({required this.inquiry, required this.member, required this.messages});

  final Map<String, dynamic> inquiry;
  final Map<String, dynamic> member;
  final List<Map<String, dynamic>> messages;

  factory InquiryThread.fromJson(Map<String, dynamic> json) => InquiryThread(
        inquiry: json['inquiry'] as Map<String, dynamic>,
        member: json['member'] as Map<String, dynamic>,
        messages: (json['messages'] as List<dynamic>?)
                ?.map((e) => e as Map<String, dynamic>)
                .toList() ??
            [],
      );
}
