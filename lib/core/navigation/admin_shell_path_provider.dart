/// ADMIN NAV — CMS 내부 path 스택
library;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_url_sync.dart';

class AdminShellPathNotifier extends Notifier<String> {
  final List<String> _stack = [];

  void _log(String msg) => debugPrint('[RC/AdminNav] $msg');

  @override
  String build() {
    // NTC-01-06 — 새로고침 시 대시보드로 떨어지지 않도록 복원
    final restored = readPersistedAdminCmsPath();
    final initial =
        (restored != null && restored.isNotEmpty) ? restored : '/dashboard';
    _stack.add(initial);
    _log('build initial=$initial');
    return initial;
  }

  void _persist(String path) => persistAdminCmsPath(path);

  /// 사이드바 등 탭 전환 — 스택 push + 브라우저 history push (/admin URL 고정)
  void setPath(String path, {bool syncBrowserUrl = false}) {
    if (path.isEmpty || state == path) {
      _log('setPath noop emptyOrSame path=$path state=$state');
      return;
    }

    // 같은 목록 화면인데 쿼리 없는 경로로 다시 들어오면(사이드바 재클릭 등)
    // bare path를 push하지 않고, 기존 날짜·페이지 쿼리를 유지한다.
    final current = _uriOf(state);
    final next = _uriOf(path);
    if (current.path == next.path && next.query.isEmpty && current.query.isNotEmpty) {
      _log('setPath keep-query reject bare=$path keep=$state');
      return;
    }
    if (current.path == next.path) {
      _log('setPath → replace same-path $path');
      setPathReplace(path);
      return;
    }

    _stack.add(path);
    state = path;
    _persist(path);
    _log('setPath push path=$path stackLen=${_stack.length} stack=$_stack');
    if (syncBrowserUrl) {
      replaceAdminBrowserUrl(path);
    } else {
      pushAdminBrowserHistory('/admin');
    }
  }

  /// 목록 필터·페이지·상세↔목록 — 스택 top만 교체, history 추가 없음
  void setPathReplace(String path) {
    if (path.isEmpty || state == path) {
      _log('setPathReplace noop emptyOrSame path=$path state=$state');
      return;
    }
    if (_stack.isEmpty) {
      _stack.add(path);
    } else {
      _stack[_stack.length - 1] = path;
    }
    state = path;
    _persist(path);
    _log('setPathReplace path=$path stack=$_stack');
  }

  /// 북마크/직접 URL 진입 — 스택 초기화, URL /admin 고정
  void setPathFromRedirect(String path) {
    if (path.isEmpty ||
        path == '/' ||
        path == '/admin' ||
        path == '/login') {
      return;
    }
    _stack
      ..clear()
      ..add(path);
    state = path;
    _persist(path);
    _log('setPathFromRedirect path=$path');
    resetAdminBrowserHistory('/admin');
  }

  void resetTo(String path) {
    _stack
      ..clear()
      ..add(path);
    state = path;
    _persist(path);
    _log('resetTo path=$path');
    resetAdminBrowserHistory('/admin');
  }

  bool get canPop => _stack.length > 1;

  /// 브라우저(크롬 등) 뒤로가기(popstate) — 이전 CMS 화면으로, 루트면 /admin 유지.
  /// 상세 `from`에 날짜·페이지가 있으면 스택의 bare 목록보다 `from`을 우선한다.
  /// 중간 bare 상태로 notify 하지 않아 목록 State가 오늘/1페이지로 덮이지 않게 한다.
  void handleBrowserBack() {
    if (_stack.length <= 1) {
      _log('handleBrowserBack root — re-push /admin');
      // 히스토리 끝 — 한 번 더 뒤로 나가기 전에 /admin 엔트리 다시 쌓음
      pushAdminBrowserHistory('/admin');
      return;
    }
    final leaving = _stack.removeLast();
    var next = _stack.isEmpty ? '/dashboard' : _stack.last;
    final from = _uriOf(leaving).queryParameters['from'];
    _log(
      'handleBrowserBack leaving=$leaving stackTop=$next from=$from',
    );
    if (from != null && from.isNotEmpty) {
      final preferred = _preferQueryPath(next, from);
      _log('handleBrowserBack preferQuery current=$next from=$from → $preferred');
      next = preferred;
    }
    if (_stack.isEmpty) {
      _stack.add(next);
    } else {
      _stack[_stack.length - 1] = next;
    }
    state = next;
    _persist(next);
    _log('handleBrowserBack result=$next stack=$_stack');
    // go_router/브라우저 URL이 / 로 바뀐 경우 /admin 으로 고정
    resetAdminBrowserHistory('/admin');
  }

  /// 「목록으로」— [fallbackPath](`from`)로 항상 복귀 (날짜·검색 쿼리 포함).
  /// 스택의 기간 없는 `/members/new`보다 `from`을 우선한다.
  /// pop 중간 상태를 emit하지 않고 fallback 한 번만 반영한다.
  void navigateBackOr(String fallbackPath) {
    if (fallbackPath.isEmpty) {
      _log('navigateBackOr empty fallback → handleBrowserBack');
      handleBrowserBack();
      return;
    }

    final hadStack = _stack.length > 1;
    _log(
      'navigateBackOr fallback=$fallbackPath hadStack=$hadStack before=$_stack state=$state',
    );
    if (hadStack && adminBrowserHistoryAvailable) {
      suppressNextAdminPopState();
    }

    if (hadStack) {
      _stack.removeLast();
    }
    if (_stack.isEmpty) {
      _stack.add(fallbackPath);
    } else {
      _stack[_stack.length - 1] = fallbackPath;
    }
    state = fallbackPath;
    _persist(fallbackPath);
    _log('navigateBackOr result=$fallbackPath stack=$_stack');

    if (hadStack && adminBrowserHistoryAvailable) {
      goAdminBrowserBack();
    }
  }

  /// 같은 목록 path이면 쿼리 있는 fallback을 쓰고, 아니면 current 유지
  String _preferQueryPath(String currentPath, String fallbackPath) {
    final fallback = _uriOf(fallbackPath);
    final current = _uriOf(currentPath);
    if (fallback.path != current.path) return currentPath;
    if (fallback.query.isEmpty) return currentPath;
    if (fallback.query == current.query) return currentPath;
    return fallbackPath;
  }

  static Uri _uriOf(String path) =>
      Uri.parse(path.startsWith('/') ? path : '/$path');
}

final adminShellPathProvider =
    NotifierProvider<AdminShellPathNotifier, String>(AdminShellPathNotifier.new);
