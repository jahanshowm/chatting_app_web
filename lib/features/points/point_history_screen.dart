/// PT-02 — 관리자 포인트 처리 이력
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

class PointHistoryScreen extends ConsumerStatefulWidget {
  const PointHistoryScreen({
    super.key,
    required this.routePath,
    this.userId,
  });

  final String routePath;
  final String? userId;

  @override
  ConsumerState<PointHistoryScreen> createState() => _PointHistoryScreenState();
}

class _PointHistoryScreenState extends ConsumerState<PointHistoryScreen> {
  late DateTime _start;
  late DateTime _end;
  final _userKeyword = TextEditingController();
  final _adminKeyword = TextEditingController();
  String _direction = 'all';
  int _page = 1;
  PaginatedResult<Map<String, dynamic>>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final q = AdminListQuery.fromPath(widget.routePath, defaultPeriod: 'daily');
    _start = q.start;
    _end = q.end;
    _page = q.page;
    _direction = q.filter == 'grant' || q.filter == 'deduct' ? q.filter : 'all';
    if (q.keyword.isNotEmpty) _userKeyword.text = q.keyword;
    _load();
  }

  @override
  void dispose() {
    _userKeyword.dispose();
    _adminKeyword.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(adminApiProvider).pointHistory(
            page: _page,
            userId: widget.userId,
            userKeyword: _userKeyword.text.trim(),
            adminKeyword: _adminKeyword.text.trim(),
            direction: _direction,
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

    return AdminContentArea(
      screenId: pointHistorySpec.id,
      subtitle: pointHistorySpec.subtitle,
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
                _page = 1;
              });
              _load();
            },
          ),
          const SizedBox(height: 16),
          SearchFilterBar(
            filter: _direction,
            filters: pointHistorySpec.filters,
            keywordController: _userKeyword,
            hint: pointHistorySpec.searchHint,
            onFilterChanged: (v) => setState(() => _direction = v),
            onSearch: () {
              setState(() => _page = 1);
              _load();
            },
            onReset: () {
              final d = AdminListQuery.today();
              setState(() {
                _start = d;
                _end = d;
                _direction = 'all';
                _page = 1;
                _userKeyword.clear();
                _adminKeyword.clear();
              });
              _load();
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _adminKeyword,
            decoration: const InputDecoration(
              hintText: '관리자 검색 (아이디·이름)',
            ),
            onSubmitted: (_) {
              setState(() => _page = 1);
              _load();
            },
          ),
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
                            columnSpacing: 12,
                            horizontalMargin: 12,
                            minWidth: 1100,
                            headingRowColor:
                                WidgetStateProperty.all(AppColors.inputBg),
                            columns: const [
                              DataColumn2(label: Text('처리 일시')),
                              DataColumn2(label: Text('유형'), size: ColumnSize.S),
                              DataColumn2(label: Text('변경 포인트')),
                              DataColumn2(label: Text('변경 전')),
                              DataColumn2(label: Text('변경 후')),
                              DataColumn2(label: Text('사용자')),
                              DataColumn2(label: Text('사유'), size: ColumnSize.L),
                              DataColumn2(label: Text('관리자')),
                            ],
                            rows: items.map((row) {
                              final display =
                                  '${row['amount_display'] ?? row['amount'] ?? ''}';
                              final isGrant = row['direction'] == 'grant';
                              return DataRow2(
                                cells: [
                                  DataCell(
                                    Text('${row['processed_at'] ?? '-'}'),
                                  ),
                                  DataCell(
                                    Text('${row['type_label'] ?? '-'}'),
                                  ),
                                  DataCell(
                                    Text(
                                      display,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: isGrant
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFFB91C1C),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text('${row['balance_before'] ?? '-'}P'),
                                  ),
                                  DataCell(
                                    Text('${row['balance_after'] ?? '-'}P'),
                                  ),
                                  DataCell(
                                    Text(
                                      '${row['user_nickname'] ?? '-'}\n${row['user_id'] ?? ''}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  DataCell(Text('${row['reason'] ?? '-'}')),
                                  DataCell(
                                    Text('${row['admin_name'] ?? '-'}'),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        PaginationBar(
                          page: _page,
                          totalPages: totalPages,
                          onPageChanged: (p) {
                            setState(() => _page = p);
                            _load();
                          },
                        ),
                      ],
                    ),
            ),
    );
  }
}
