import 'package:assign_123/app/di/service_locator.dart';
import 'package:assign_123/app/services/connectivity_service.dart';
import 'package:assign_123/app/services/workmanager_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:assign_123/main.dart';

void main() {
  testWidgets('Boots users screen', (WidgetTester tester) async {
    await setupLocator(
      startRuntimeListeners: false,
      reqresApiKeyOverride: 'test-key',
    );
    addTearDown(() async {
      if (getIt.isRegistered<WorkmanagerService>()) {
        await getIt<WorkmanagerService>().dispose();
      }
      if (getIt.isRegistered<ConnectivityService>()) {
        await getIt<ConnectivityService>().dispose();
      }
      await getIt.reset();
    });

    await tester.pumpWidget(const UserMovieApp());
    await tester.pump();

    expect(find.text('Team Directory'), findsOneWidget);
  });
}
