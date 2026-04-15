import 'dart:async';

import 'package:assign_123/app/core/constants/api_constants.dart';
import 'package:assign_123/app/data/local/daos/user_dao.dart';
import 'package:assign_123/app/data/local/database/app_database.dart';
import 'package:assign_123/app/data/repositories/user_repository.dart';
import 'package:assign_123/app/services/api_client.dart';
import 'package:assign_123/app/services/connectivity_service.dart';
import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';

const userSyncTask = 'userSyncTask';

Future<int> _syncPendingUsers(UserRepository repository) async {
  final pendingUsers = await repository.getPendingUsers();
  var syncedUsersCount = 0;

  for (final user in pendingUsers) {
    try {
      final serverId = await repository.createUserOnServer(
        name: user.name,
        job: user.job,
      );

      if (serverId != null && serverId.isNotEmpty) {
        await repository.updateUserServerId(
          localUserId: user.id,
          serverId: serverId,
        );
        syncedUsersCount += 1;
      }
    } catch (error) {
      debugPrint('Failed syncing local user ${user.id}: $error');
    }
  }

  return syncedUsersCount;
}

UserRepository _createStandaloneUserRepository() {
  final db = AppDatabase();
  final userDao = UserDao(db);
  final apiClient = ApiClient(
    baseUrl: ApiConstants.reqresBaseUrl,
    apiKey: ApiConstants.reqresApiKey,
    defaultHeaders: <String, dynamic>{
      if (ApiConstants.reqresApiKey.isNotEmpty) 'x-api-key': ApiConstants.reqresApiKey,
    },
  );

  return UserRepository(
    apiClient: apiClient,
    database: db,
    userDao: userDao,
  );
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != userSyncTask) {
      return Future<bool>.value(true);
    }

    final repository = _createStandaloneUserRepository();

    try {
      final syncedUsersCount = await _syncPendingUsers(repository);
      debugPrint('WorkManager sync completed: $syncedUsersCount users synced');
      return Future<bool>.value(true);
    } catch (error) {
      debugPrint('WorkManager sync failed: $error');
      return Future<bool>.value(false);
    } finally {
      await repository.database.close();
    }
  });
}

class WorkmanagerService {
  WorkmanagerService({required UserRepository userRepository}) : _userRepository = userRepository;

  final UserRepository _userRepository;
  final _syncNotificationsController = StreamController<String>.broadcast();

  Stream<String> get syncNotifications => _syncNotificationsController.stream;

  StreamSubscription<bool>? _connectivitySubscription;
  var _lastConnectedState = false;
  var _isForegroundSyncRunning = false;

  void startConnectivityListener(ConnectivityService connectivityService) {
    _lastConnectedState = connectivityService.isConnected;

    _connectivitySubscription?.cancel();
    _connectivitySubscription = connectivityService.changes.listen((connected) async {
      final isRestored = !_lastConnectedState && connected;
      _lastConnectedState = connected;

      if (!isRestored || _isForegroundSyncRunning) {
        return;
      }

      _isForegroundSyncRunning = true;
      try {
        await registerUserSyncTask();
        final syncedUsersCount = await syncPendingUsersNow();

        if (syncedUsersCount > 0) {
          _syncNotificationsController.add('$syncedUsersCount users synced!');
        }
      } catch (error) {
        debugPrint('Connectivity-triggered sync failed: $error');
      } finally {
        _isForegroundSyncRunning = false;
      }
    });
  }

  Future<int> syncPendingUsersNow() async {
    return _syncPendingUsers(_userRepository);
  }

  Future<void> registerUserSyncTask() async {
    await Workmanager().registerOneOffTask(
      userSyncTask,
      userSyncTask,
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  }

  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    await _syncNotificationsController.close();
  }
}
