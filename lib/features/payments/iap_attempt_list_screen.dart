/// IAP 시도(성공/실패) 관측 목록
library;
import 'package:data_table_2/data_table_2.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show DataCell;
import 'package:material_ui/material_ui.dart' hide DataCell, DataColumn, DataRow;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:randomchat_admin/core/navigation/admin_screen_specs.dart';
import 'package:randomchat_admin/core/theme/app_colors.dart';
import 'package:randomchat_admin/data/admin_api.dart';
import 'package:randomchat_admin/data/models/admin_models.dart';
import 'package:randomchat_admin/shared/utils/admin_list_query.dart';
import 'package:randomchat_admin/shared/widgets/admin_common.dart';
import 'package:randomchat_admin/shared/widgets/admin_page_frame.dart';
import 'package:randomchat_admin/shared/widgets/date_range_bar.dart';

class IapAttemptListScreen extends ConsumerStatefulWidget {
  const IapAttemptListScreen({super.key, required this.routePath});

  final String routePath;

  @override
  ConsumerState<IapAttemptListScreen> createState() =>
      _IapAttemptListScreenState();
}

class _IapAttemptListScreenState extends ConsumerState<IapAttemptListScreen> {
  late DateTime _start;
  late DateTime _end;
  final _keyword = TextEditingController();
  late String _filter;
  late int _page;
  IapAttemptListResult? _data;
  bool _loading = true;

  static const _basePath = '/payments/iap-attempts';

  AdminListQuery get _query => AdminListQuery(
        start: _start,
        end: _end,
        filter: _filter,
        keyword: _keyword.text,
        page: _page,
      );

  @override
  void initState() {
    super.initState();
    _applyQuery(AdminListQuery.fromPath(widget.routePath), syncPath: false);
    _load();
  }

  @override
  void didUpdateWidget(IapAttemptListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routePath != widget.routePath) {
      final incoming = AdminListQuery.fromPath(widget.routePath);
      if (!incoming.sameAs(_query)) {
        _applyQuery(incoming, syncPath: false);
        _load();
      }
    }
  }

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  void _applyQuery(AdminListQuery q, {required bool syncPath}) {
    _start = q.start;
    _end = q.end;
    _filter = q.filter;
    _page = q.page;
    if (_keyword.text != q.keyword) _keyword.text = q.keyword;
    if (syncPath) syncAdminListPath(ref, _basePath, _query);
  }

  void _persistAndLoad({bool resetPage = false}) {
    if (resetPage) _page = 1;
    syncAdminListPath(ref, _basePath, _query);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(adminApiProvider).iapAttempts(
            page: _page,
            result: _filter == 'all' ? null : _filter,
            keyword: _keyword.text.trim(),
            startDate: DateRangeBar.formatApi(_start),
            endDate: DateRangeBar.formatApi(_end),
          );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _data?.items ?? [];
    final totalPages = _data?.totalPages ?? 1;
    final summary = _data?.summary;
    final failCodes = _data?.failCodes ?? [];

    return AdminContentArea(
      screenId: iapAttemptSpec.id,
      subtitle: iapAttemptSpec.subtitle,
      toolbar: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DateRangeBar(
            start: _start,
            end: _end,
            onChanged: (s, e) {
              setState(() {
                _start = s;
                _end = e;
              });
              _persistAndLoad(resetPage: true);
            },
          ),
          const SizedBox(height: 16),
          SearchFilterBar(
            filter: _filter,
            filters: iapAttemptSpec.filters,
            keywordController: _keyword,
            hint: 'order_id / fail_code / user_id',
            onFilterChanged: (v) => setState(() => _filter = v),
            onSearch: () {
              setState(() {});
              _persistAndLoad(resetPage: true);
            },
            onReset: () {
              final d = AdminListQuery.today();
              setState(() {
                _start = d;
                _end = d;
                _filter = 'all';
                _page = 1;
                _keyword.clear();
              });
              _persistAndLoad();
            },
          ),
          if (summary != null) ...[
            const SizedBox(height: 12),
            Text(
              '요약  success ${summary.success} · fail ${summary.fail} · duplicate ${summary.duplicate}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (failCodes.isNotEmpty)
              Text(
                '실패코드  ${failCodes.map((e) => '${e.failCode}(${e.count})').join(' · ')}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
          ],
        ],
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : AdminListPanel(
              child: items.isEmpty
                  ? const SizedBox(
                      height: 240,
                      child: Center(child: AdminEmptyList()),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: DataTable2(
                            columnSpacing: 10,
                            horizontalMargin: 12,
                            minWidth: 1100,
                            headingRowColor:
                                WidgetStateProperty.all(AppColors.inputBg),
                            columns: const [
                              DataColumn2(label: Text('시각'), size: ColumnSize.S),
                              DataColumn2(label: Text('결과'), size: ColumnSize.S),
                              DataColumn2(label: Text('단계'), size: ColumnSize.S),
                              DataColumn2(label: Text('상품'), size: ColumnSize.S),
                              DataColumn2(label: Text('fail_code'), size: ColumnSize.L),
                              DataColumn2(label: Text('order_id'), size: ColumnSize.L),
                              DataColumn2(label: Text('user'), size: ColumnSize.L),
                              DataColumn2(label: Text('메시지'), size: ColumnSize.L),
                            ],
                            rows: items.map((row) {
                              final result = '${row['result'] ?? ''}';
                              final fail = '${row['fail_code'] ?? ''}';
                              final provider =
                                  '${row['provider_message'] ?? row['client_message'] ?? ''}';
                              return DataRow2(
                                cells: [
                                  DataCell(Text('${row['created_at_label'] ?? '-'}')),
                                  DataCell(Text(
                                    result,
                                    style: TextStyle(
                                      color: result == 'fail'
                                          ? const Color(0xFFB42318)
                                          : result == 'success'
                                              ? const Color(0xFF027A48)
                                              : null,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )),
                                  DataCell(Text('${row['stage'] ?? '-'}')),
                                  DataCell(Text('${row['store_product_id'] ?? '-'}')),
                                  DataCell(Text(fail.isEmpty ? '-' : fail)),
                                  DataCell(Text('${row['order_id'] ?? '-'}')),
                                  DataCell(Text(
                                    '${row['user_id'] ?? '-'}'.length > 12
                                        ? '${'${row['user_id']}'.substring(0, 8)}…'
                                        : '${row['user_id'] ?? '-'}',
                                  )),
                                  DataCell(Text(
                                    provider.isEmpty
                                        ? '-'
                                        : (provider.length > 60
                                            ? '${provider.substring(0, 60)}…'
                                            : provider),
                                  )),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                        ListPageFooter(
                          page: _page,
                          totalPages: totalPages,
                          totalCount: _data?.total ?? items.length,
                          onPageChanged: (p) {
                            setState(() => _page = p);
                            _persistAndLoad();
                          },
                        ),
                      ],
                    ),
            ),
    );
  }
}
