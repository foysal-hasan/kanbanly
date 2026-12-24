/// Smoke-test harness.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanbanly/core/core.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:flutter_test/flutter_test.dart';
export 'package:kanbanly/core/core.dart';

/// Launches the app on two phone sizes and in dark mode, opens every tab, and
/// fails on any exception or layout overflow.
///
void smokeTest({
  required String name,
  required MockSeed seed,
  required Widget Function(AppServices services) app,
}) {
  for (final (label, size, mode) in [
    ('phone', const Size(390, 844), null),
    ('small phone', const Size(360, 640), null),
    ('dark mode', const Size(390, 844), ThemeMode.dark),
  ]) {
    testWidgets('$name renders every tab on $label', (tester) async {
      await tester.runAsync(_loadFonts);
      tester.view
        ..physicalSize = size * 2
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      await pumpTestApp(tester, name: name, seed: seed, app: app, mode: mode);

      final tabs = find.byType(NavigationDestination).evaluate().length;
      for (var i = 0; i < (tabs == 0 ? 1 : tabs); i++) {
        if (tabs > 0) {
          await tester.tap(find.byKey(ValueKey('nav_$i')));
        }
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'tab $i');
        expect(
          find.text('Could not load'),
          findsNothing,
          reason: 'tab $i: repository path missing from the mock seed',
        );
      }
      debugDisableShadows = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}

/// Pumps the app with a zero-latency mock backend.
Future<void> pumpTestApp(
  WidgetTester tester, {
  required String name,
  required MockSeed seed,
  required Widget Function(AppServices services) app,
  ThemeMode? mode,
  bool signedIn = true,
}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    if (mode != null) '$name.themeMode': mode.name,
    if (signedIn) ...{
      AccountCubit.introKey(name): true,
      AccountCubit.userKey(name): jsonEncode({
        'id': 'demo',
        'name': DemoAccount.name,
        'email': DemoAccount.email,
      }),
      '$name.token': 'mock.demo',
    },
  });
  final services = await AppServices.create(
    namespace: name,
    seed: seed,
    latency: Duration.zero,
  );
  await tester.pumpWidget(
    RepaintBoundary(key: _boundary, child: app(services)),
  );
  await settle(tester);
}

/// Advances past loading and entrance animations. Unlike `pumpAndSettle`, safe
/// with endless animations and running timers.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// One screen of the product. [open] starts on the home tab and navigates to it.
class Shot {
  const Shot(this.name, this.open, {this.signedIn = true, this.mode});

  /// File name without number or extension, for example `trip_detail`.
  final String name;
  final Future<void> Function(WidgetTester tester) open;

  /// When false the app starts at onboarding.
  final bool signedIn;
  final ThemeMode? mode;
}

/// Opens every screen on a large and a small phone and fails on exceptions or
/// overflow. With `UPDATE_SCREENSHOTS=true` it also writes `screenshots/*.png`.
void screenTour({
  required String name,
  required MockSeed seed,
  required Widget Function(AppServices services) app,
  required List<Shot> shots,
}) {
  final update = Platform.environment['UPDATE_SCREENSHOTS'] == 'true';
  setUpAll(() {
    final directory = Directory('screenshots');
    if (update && directory.existsSync()) directory.deleteSync(recursive: true);
  });
  testWidgets('first launch reaches the app', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view
      ..physicalSize = const Size(780, 1688)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpTestApp(
      tester,
      name: name,
      seed: seed,
      app: app,
      signedIn: false,
    );
    while (find.text('Continue').evaluate().isNotEmpty) {
      await tester.open(find.text('Continue'));
      expect(tester.takeException(), isNull);
    }
    await tester.open(find.text('Get started'));
    expect(tester.takeException(), isNull);
    if (find.byType(SignInPage).evaluate().isNotEmpty) {
      await tester.open(find.widgetWithText(FilledButton, 'Sign in'));
      expect(tester.takeException(), isNull);
      expect(find.byType(SignInPage), findsNothing);
    }
    expect(find.text('Could not load'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
  for (final (size, capture) in [
    (const Size(390, 844), update),
    (const Size(360, 640), false),
  ]) {
    for (final (index, shot) in shots.indexed) {
      testWidgets('${shot.name} at ${size.width.toInt()}', (tester) async {
        await tester.runAsync(_loadFonts);
        tester.view
          ..physicalSize = size * 2
          ..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        debugDisableShadows = false;
        try {
          await pumpTestApp(
            tester,
            name: name,
            seed: seed,
            app: app,
            mode: shot.mode,
            signedIn: shot.signedIn,
          );
          await shot.open(tester);
          await settle(tester);
          expect(tester.takeException(), isNull);
          expect(find.text('Could not load'), findsNothing);
          if (capture) {
            final number = '${index + 1}'.padLeft(2, '0');
            await _capture(tester, 'screenshots/${number}_${shot.name}.png');
          }
        } finally {
          debugDisableShadows = true;
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}

extension TourActions on WidgetTester {
  /// Switches to bottom tab [index].
  Future<void> tab(int index) async {
    await tap(find.byKey(ValueKey('nav_$index')));
    await settle(this);
  }

  /// Scrolls [finder] into view when needed, then taps its first match.
  Future<void> open(Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await scrollUntilVisible(
        finder,
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .hitTestable()
            .first,
      );
    }
    await ensureVisible(finder.first);
    await settle(this);
    await tap(finder.first);
    await settle(this);
  }
}

const _boundary = ValueKey('screenshot_boundary');
bool _fontsLoaded = false;

Future<void> _loadFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font
        in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _capture(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(path).create(recursive: true);
    await File(path).writeAsBytes(bytes!.buffer.asUint8List());
  });
}
