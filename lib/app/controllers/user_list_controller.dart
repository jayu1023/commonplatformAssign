import 'dart:async';

import 'package:assign_123/app/di/service_locator.dart';
import 'package:assign_123/app/data/models/user_model.dart';
import 'package:assign_123/app/data/repositories/user_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final userListControllerProvider = ChangeNotifierProvider<UserListController>((ref) {
  final controller = UserListController(userRepository: getIt<UserRepository>());
  controller.init();
  return controller;
});

class UserListController extends ChangeNotifier {
  UserListController({required this.userRepository});

  final UserRepository userRepository;
  final users = <UserModel>[];
  bool isLoading = false;
  bool hasError = false;
  bool isRetrying = false;

  final ScrollController scrollController = ScrollController();
  int currentPage = 1;
  bool hasMore = true;
  bool _isPaginationError = false;
  bool _initialized = false;

  bool get hasPaginationError => _isPaginationError;

  void init() {
    if (_initialized) {
      return;
    }
    _initialized = true;
    scrollController.addListener(_onScroll);
    unawaited(_hydrateLocalUsers());
    unawaited(fetchUsers(reset: true));
  }

  Future<void> _hydrateLocalUsers() async {
    try {
      final localRows = await userRepository.getLocalUsers();
      final localUsers = localRows.map((row) {
        final parsed = _splitName(row.name);
        final isPending = row.syncStatus == 'pending';
        return UserModel(
          id: row.id,
          email: isPending ? 'pending.sync@local.dev' : 'synced.local@reqres.in',
          firstName: parsed.$1,
          lastName: parsed.$2,
          avatar: '',
        );
      }).toList();

      _mergeWithoutDuplicates(localUsers);
      notifyListeners();
    } catch (_) {
      // Keep startup resilient; remote fetch still runs independently.
    }
  }

  Future<void> fetchUsers({bool reset = false}) async {
    if (isLoading) {
      return;
    }

    if (reset) {
      currentPage = 1;
      hasMore = true;
      _isPaginationError = false;
      hasError = false;
      users.clear();
    }

    if (!hasMore && !reset) {
      return;
    }

    isLoading = true;
    hasError = false;
    _isPaginationError = false;
    notifyListeners();

    const maxAttempts = 3;
    var attempt = 0;

    while (attempt < maxAttempts) {
      try {
        if (attempt > 0) {
          isRetrying = true;
          notifyListeners();
          await Future<void>.delayed(Duration(seconds: 1 << (attempt - 1)));
        }

        final pageResult = await userRepository.getUsers(currentPage);
        _mergeWithoutDuplicates(pageResult.users);

        hasMore = pageResult.hasMore && pageResult.users.isNotEmpty;
        if (hasMore) {
          currentPage += 1;
        }

        isRetrying = false;
        isLoading = false;
        notifyListeners();
        return;
      } catch (_) {
        attempt += 1;

        if (attempt >= maxAttempts) {
          isRetrying = false;
          isLoading = false;

          if (users.isEmpty) {
            hasError = true;
          } else {
            _isPaginationError = true;
          }

          notifyListeners();
          return;
        }
      }
    }
  }

  Future<void> retryInitialLoad() => fetchUsers(reset: true);

  Future<void> retryPagination() async {
    _isPaginationError = false;
    notifyListeners();
    await fetchUsers();
  }

  String? handleAddUserResult(Map<String, dynamic> result) {
    final localUserId = (result['localUserId'] as num?)?.toInt();
    final name = (result['name'] as String?)?.trim() ?? '';
    final message = (result['message'] as String?)?.trim() ?? '';
    final wasOnline = result['wasOnline'] == true;

    if (localUserId == null || name.isEmpty) {
      return null;
    }

    final parsed = _splitName(name);
    final newUser = UserModel(
      id: localUserId,
      email: wasOnline ? 'new.user@reqres.in' : 'offline.user@local.dev',
      firstName: parsed.$1,
      lastName: parsed.$2,
      avatar: '',
    );

    users.removeWhere((user) => user.id == localUserId);
    users.insert(0, newUser);
    notifyListeners();
    return message.isEmpty
        ? (wasOnline ? 'User created!' : 'Saved offline - will sync when online')
        : message;
  }

  void _onScroll() {
    if (!scrollController.hasClients || isLoading || !hasMore || _isPaginationError) {
      return;
    }

    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 220) {
      unawaited(fetchUsers());
    }
  }

  void _mergeWithoutDuplicates(List<UserModel> incomingUsers) {
    final ids = users.map((user) => user.id).toSet();
    for (final user in incomingUsers) {
      if (!ids.contains(user.id)) {
        users.add(user);
        ids.add(user.id);
      }
    }
  }

  (String, String) _splitName(String name) {
    final parts = name
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return ('User', '');
    }
    if (parts.length == 1) {
      return (parts.first, '');
    }
    return (parts.first, parts.sublist(1).join(' '));
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }
}
