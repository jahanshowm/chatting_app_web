/// PT-01 — 포인트 관리 (검색·지급·차감)
library;
import 'package:data_table_2/data_table_2.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show DataCell;
import 'package:material_ui/material_ui.dart' hide DataCell, DataColumn, DataRow;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:randomchat_admin/core/navigation/admin_menu.dart';
import 'package:randomchat_admin/core/navigation/admin_screen_specs.dart';
import 'package:randomchat_admin/core/theme/app_colors.dart';
import 'package:randomchat_admin/data/admin_api.dart';
import 'package:randomchat_admin/data/models/admin_models.dart';
import 'dart:math';

import 'package:randomchat_admin/shared/widgets/admin_common.dart';
import 'package:randomchat_admin/shared/widgets/admin_page_frame.dart';

class PointManageScreen extends ConsumerStatefulWidget {
  const PointManageScreen({super.key, required this.routePath});

  final String routePath;

  @override
  ConsumerState<PointManageScreen> createState() => _PointManageScreenState();
}

class _PointManageScreenState extends ConsumerState<PointManageScreen> {
  final _keyword = TextEditingController();
  String _filter = 'all';
  int _page = 1;
  PaginatedResult<Map<String, dynamic>>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(adminApiProvider).pointUsers(
            page: _page,
            filter: _filter,
            keyword: _keyword.text.trim(),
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

  Future<void> _openAdjust(Map<String, dynamic> row) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PointAdjustDialog(user: row),
    );
    if (result == true && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _data?.items ?? [];
    final totalPages = _data?.totalPages ?? 1;

    return AdminContentArea(
      screenId: pointManageSpec.id,
      subtitle: pointManageSpec.subtitle,
      toolbar: SearchFilterBar(
        filter: _filter,
        filters: pointManageSpec.filters,
        keywordController: _keyword,
        hint: pointManageSpec.searchHint,
        onFilterChanged: (v) => setState(() => _filter = v),
        onSearch: () {
          setState(() => _page = 1);
          _load();
        },
        onReset: () {
          setState(() {
            _filter = 'all';
            _page = 1;
            _keyword.clear();
          });
          _load();
        },
      ),
      summary: Row(
        children: [
          const Spacer(),
          TextButton(
            onPressed: () => adminNavigate(ref, '/points/history'),
            child: const Text('전체 처리 이력'),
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
                              DataColumn2(label: Text('프로필'), size: ColumnSize.S),
                              DataColumn2(label: Text('닉네임')),
                              DataColumn2(label: Text('사용자 ID'), size: ColumnSize.L),
                              DataColumn2(label: Text('이메일')),
                              DataColumn2(label: Text('보유 포인트')),
                              DataColumn2(label: Text('가입일')),
                              DataColumn2(label: Text('계정 상태')),
                              DataColumn2(label: Text('관리'), size: ColumnSize.S),
                            ],
                            rows: items.map((row) {
                              final image = row['profile_image']?.toString();
                              return DataRow2(
                                cells: [
                                  DataCell(
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: AppColors.inputBg,
                                      backgroundImage: image != null &&
                                              image.isNotEmpty
                                          ? NetworkImage(image)
                                          : null,
                                      child: image == null || image.isEmpty
                                          ? const Icon(Icons.person, size: 18)
                                          : null,
                                    ),
                                  ),
                                  DataCell(Text('${row['nickname'] ?? '-'}')),
                                  DataCell(
                                    SelectableText(
                                      '${row['id'] ?? '-'}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  DataCell(Text('${row['email'] ?? '-'}')),
                                  DataCell(
                                    Text(
                                      '${row['point'] ?? 0}P',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  DataCell(Text('${row['joined_at'] ?? '-'}')),
                                  DataCell(
                                    Text('${row['account_status'] ?? '-'}'),
                                  ),
                                  DataCell(
                                    TextButton(
                                      onPressed: () => _openAdjust(row),
                                      child: const Text('포인트 관리'),
                                    ),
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

class _PointAdjustDialog extends ConsumerStatefulWidget {
  const _PointAdjustDialog({required this.user});

  final Map<String, dynamic> user;

  @override
  ConsumerState<_PointAdjustDialog> createState() => _PointAdjustDialogState();
}

class _PointAdjustDialogState extends ConsumerState<_PointAdjustDialog> {
  String _direction = 'grant';
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  final _impUid = TextEditingController();
  bool _submitting = false;
  String? _error;

  int get _currentPoint {
    final p = widget.user['point'];
    if (p is int) return p;
    if (p is num) return p.toInt();
    return int.tryParse('$p') ?? 0;
  }

  int? get _parsedAmount {
    final raw = _amount.text.trim();
    if (raw.isEmpty) return null;
    if (!RegExp(r'^[1-9]\d*$').hasMatch(raw)) return null;
    return int.tryParse(raw);
  }

  int? get _expectedAfter {
    final amount = _parsedAmount;
    if (amount == null) return null;
    if (_direction == 'grant') return _currentPoint + amount;
    return _currentPoint - amount;
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    _impUid.dispose();
    super.dispose();
  }

  String? _validate() {
    final amount = _parsedAmount;
    if (amount == null) {
      return '포인트는 1 이상의 정수만 입력할 수 있습니다.';
    }
    if (_reason.text.trim().isEmpty) {
      return '처리 사유를 입력해주세요.';
    }
    if (_direction == 'deduct' && amount > _currentPoint) {
      return '보유 포인트($_currentPoint P)보다 많은 금액을 차감할 수 없습니다.';
    }
    return null;
  }

  Future<void> _confirmAndSubmit() async {
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    final amount = _parsedAmount!;
    final after = _expectedAfter!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('최종 확인'),
        content: Text(
          '대상: ${widget.user['nickname']} (${widget.user['id']})\n'
          '작업: ${_direction == 'grant' ? '지급' : '차감'} ${amount}P\n'
          '현재: ${_currentPoint}P → 변경 후: ${after}P\n'
          '사유: ${_reason.text.trim()}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('확인'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final requestId =
          '${DateTime.now().toUtc().microsecondsSinceEpoch}_${Random().nextInt(1 << 30)}';
      await ref.read(adminApiProvider).adjustPoint(
            userId: widget.user['id'] as String,
            direction: _direction,
            amount: amount,
            reason: _reason.text.trim(),
            requestId: requestId,
            relatedImpUid: _impUid.text.trim().isEmpty
                ? null
                : _impUid.text.trim(),
          );
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _direction == 'grant'
                ? '${amount}P 지급 완료'
                : '${amount}P 차감 완료',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final expected = _expectedAfter;
    return AlertDialog(
      title: const Text('포인트 관리'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('닉네임: ${widget.user['nickname'] ?? '-'}'),
            Text('ID: ${widget.user['id'] ?? '-'}'),
            Text('전화번호: ${widget.user['phone_number'] ?? '-'}'),
            const SizedBox(height: 8),
            Text(
              '현재 보유 포인트: ${_currentPoint}P',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _direction,
              decoration: const InputDecoration(labelText: '작업 유형'),
              items: const [
                DropdownMenuItem(value: 'grant', child: Text('포인트 지급')),
                DropdownMenuItem(value: 'deduct', child: Text('포인트 차감')),
              ],
              onChanged: _submitting
                  ? null
                  : (v) {
                      if (v != null) setState(() => _direction = v);
                    },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              enabled: !_submitting,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _direction == 'grant' ? '지급할 포인트' : '차감할 포인트',
                hintText: '양의 정수만',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              enabled: !_submitting,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: '처리 사유 *',
                hintText: '예: 인앱결제 후 미지급 포인트 보상',
              ),
              onChanged: (_) => setState(() => _error = null),
            ),
            if (_direction == 'grant') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _impUid,
                enabled: !_submitting,
                decoration: const InputDecoration(
                  labelText: '관련 결제 imp_uid (선택)',
                  hintText: '미지급 보상 시 IAP 중복 방지용',
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              expected == null
                  ? '처리 후 예상 보유 포인트: -'
                  : '처리 후 예상 보유 포인트: ${expected}P',
              style: TextStyle(
                color: expected != null && expected < 0
                    ? Colors.red
                    : AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('취소'),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _confirmAndSubmit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('확인'),
        ),
      ],
    );
  }
}
