import 'package:assign_123/app/core/constants/api_constants.dart';
import 'package:assign_123/app/data/local/daos/bookmark_dao.dart';
import 'package:assign_123/app/data/local/daos/user_dao.dart';
import 'package:assign_123/app/data/local/database/app_database.dart';
import 'package:assign_123/app/data/repositories/movie_repository.dart';
import 'package:assign_123/app/data/repositories/user_repository.dart';
import 'package:assign_123/app/services/api_client.dart';
import 'package:assign_123/app/services/connectivity_service.dart';
import 'package:assign_123/app/services/workmanager_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

Future<void> setupLocator({
  bool startRuntimeListeners = true,
  String? reqresApiKeyOverride,
}) async {
  if (getIt.isRegistered<AppDatabase>()) {
    return;
  }

  final appDatabase = AppDatabase();
  getIt.registerSingleton<AppDatabase>(appDatabase);
  getIt.registerSingleton<UserDao>(UserDao(appDatabase));
  getIt.registerSingleton<BookmarkDao>(BookmarkDao(appDatabase));

  final resolvedReqresApiKey = reqresApiKeyOverride ?? ApiConstants.reqresApiKey;

  final apiClient = ApiClient(
    baseUrl: ApiConstants.reqresBaseUrl,
    apiKey: resolvedReqresApiKey,
    defaultHeaders: <String, dynamic>{
      if (resolvedReqresApiKey.isNotEmpty) 'x-api-key': resolvedReqresApiKey,
    },
  );
  getIt.registerSingleton<ApiClient>(apiClient);

  getIt.registerSingleton<ConnectivityService>(ConnectivityService(Connectivity()));

  getIt.registerLazySingleton<UserRepository>(
    () => UserRepository(
      apiClient: getIt<ApiClient>(),
      database: getIt<AppDatabase>(),
      userDao: getIt<UserDao>(),
    ),
  );

  getIt.registerLazySingleton<MovieRepository>(
    () => MovieRepository(
      apiClient: getIt<ApiClient>(),
      database: getIt<AppDatabase>(),
      bookmarkDao: getIt<BookmarkDao>(),
    ),
  );

  getIt.registerSingleton<WorkmanagerService>(
    WorkmanagerService(userRepository: getIt<UserRepository>()),
  );

  await getIt<ConnectivityService>().init();
  if (startRuntimeListeners) {
    getIt<WorkmanagerService>().startConnectivityListener(getIt<ConnectivityService>());
  }
}
