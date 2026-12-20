import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Logical size of a common phone in portrait.
const phoneSize = Size(390, 844);

/// Logical size of a small phone, used to check that layouts adapt.
const smallPhoneSize = Size(320, 568);

/// Makes the test window [size] logical pixels large until the test ends.
void setScreenSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Shows [screen] on its own, inside a minimal app with [overrides] applied.
///
/// Any location the screen navigates to renders the text `Opened <location>`,
/// so tests can check where a screen sends the user without the real router.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  List<Override> overrides = const [],
  Size size = phoneSize,
}) async {
  setScreenSize(tester, size);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(body: screen),
        routes: [
          GoRoute(
            path: ':rest(.+)',
            builder: (context, state) {
              return Scaffold(body: Text('Opened ${state.uri}'));
            },
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      // As in the app: failures are shown, not retried in the background.
      retry: (retryCount, error) => null,
      overrides: overrides,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}
