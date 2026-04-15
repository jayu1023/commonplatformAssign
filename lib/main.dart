import 'package:assign_123/app/di/service_locator.dart';
import 'package:assign_123/app/routes/app_router.dart';
import 'package:assign_123/app/routes/app_routes.dart';
import 'package:assign_123/app/services/workmanager_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();

  Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerOneOffTask(
    userSyncTask,
    userSyncTask,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.keep,
  );

  runApp(const ProviderScope(child: UserMovieApp()));
}

class UserMovieApp extends StatelessWidget {
  const UserMovieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'User Movie App',
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.users,
      onGenerateRoute: AppRouter.onGenerateRoute,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0EA5E9)),
        useMaterial3: true,
      ),
    );
  }
}
