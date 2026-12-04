import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/l10n/app_localizations.dart';
import '../lib/main.dart';
import '../lib/navigation/screen_catalog.dart';
import '../lib/theme/app_theme.dart';

void main() {
  for (final size in [const Size(360, 640), const Size(1366, 768)]) {
    for (final isDark in [false, true]) {
      for (final isBangla in [false, true]) {
        testWidgets(
          '42-screen matrix ${size.width}x${size.height} '
          '${isDark ? 'dark' : 'light'} ${isBangla ? 'Bangla' : 'English'}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            darkMode.value = isDark;
            bangla.value = isBangla;
            largeTextMode.value = false;
            sampleAlertsEnabled.value = true;
            donorProfile.value = null;
            activeDonorRequest.value = null;
            activeBloodRequest.value = null;
            blockedDemoUsers.value = {};
            demoReports.value = [];
            hospitalDemoProfile.value = null;
            hospitalDemoStock.value = {
              'A+': 3,
              'A-': 1,
              'B+': 4,
              'B-': 1,
              'AB+': 1,
              'AB-': 0,
              'O+': 2,
              'O-': 1,
            };
            hospitalDemoCheckIns.value = [];
            hospitalDemoCamps.value = [];

            await tester.pumpWidget(const _MatrixApp());
            await tester.pump();

            var indexOpen = false;
            for (final entry in screenCatalog) {
              if (!indexOpen) {
                await _openScreenIndex(tester);
                indexOpen = true;
              }

              final label = tr(entry.english, entry.bengali);
              final entryFinder = await _scrollToText(tester, label);
              await tester.tap(entryFinder);
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 250));

              expect(
                tester.takeException(),
                isNull,
                reason: 'Screen ${entry.number} raised an exception at $size, '
                    'dark=$isDark, bangla=$isBangla',
              );
              expect(
                find.byType(DemoPlaceholderScreen),
                findsNothing,
                reason: 'Screen ${entry.number} still opens a placeholder',
              );
              if (entry.number == 42 && size.width > 800) {
                expect(
                  tester.getSize(find.byType(AdminDashboardScreen)).width,
                  greaterThan(800),
                  reason: 'Admin preview did not use the wide layout',
                );
              }

              if ([8, 15, 16].contains(entry.number)) {
                indexOpen = false;
              } else {
                tester
                    .state<NavigatorState>(find.byType(Navigator).first)
                    .pop();
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 250));
              }

              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Returning from screen ${entry.number} raised an exception',
              );
            }

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('Home camps chip opens the implemented camp screen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      darkMode.value = false;
      bangla.value = false;
      await tester.pumpWidget(const _MatrixApp());
      await tester.pump();
      await _openScreenIndex(tester);

      final homeEntry = await _scrollToText(tester, tr('Home', 'হোম'));
      await tester.tap(homeEntry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      final campsChip = await _scrollToText(tester, tr('Camps', 'ক্যাম্প'));
      await tester.tap(campsChip);
      await tester.pump();

      expect(find.byType(CampsEventsScreen), findsOneWidget);
      expect(find.byType(DemoPlaceholderScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Fulfilled report action opens the report screen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      darkMode.value = false;
      bangla.value = false;
      await tester.pumpWidget(const _MatrixApp());
      await tester.pump();
      await _openScreenIndex(tester);

      final fulfilledEntry = await _scrollToText(
          tester, tr('Request fulfilled and rating', 'অনুরোধ পূরণ ও রেটিং'));
      await tester.tap(fulfilledEntry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text(tr('Report a problem', 'সমস্যা জানান')).last);
      await tester.pump();

      expect(find.byType(ReportScreen), findsOneWidget);
      expect(find.byType(DemoPlaceholderScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SOS requires simulated location before it can send',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final previousFeed = bloodRequestFeed.value;
      final previousRequest = activeBloodRequest.value;
      addTearDown(() {
        bloodRequestFeed.value = previousFeed;
        activeBloodRequest.value = previousRequest;
      });
      var sent = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SosBroadcastPanel(
              requester: 'Sample User',
              onSent: (_) => sent = true,
            ),
          ),
        ),
      );
      await tester.pump();

      final locationToggle = find.byType(SwitchListTile).first;
      await tester.ensureVisible(locationToggle);
      tester.widget<SwitchListTile>(locationToggle).onChanged!(false);
      await tester.pump();
      expect(tester.widget<SwitchListTile>(locationToggle).value, isFalse);
      final sendButton = await _scrollToText(tester, 'SEND SOS');
      await tester.tap(sendButton);
      await tester.pump();
      expect(sent, isFalse);
      expect(
        find.text('Enable the sample location to send an SOS.'),
        findsOneWidget,
      );

      await tester.ensureVisible(locationToggle);
      tester.widget<SwitchListTile>(locationToggle).onChanged!(true);
      await tester.pump();
      expect(tester.widget<SwitchListTile>(locationToggle).value, isTrue);
      final enabledSendButton = await _scrollToText(tester, 'SEND SOS');
      await tester.tap(enabledSendButton);
      await tester.pump();
      expect(bloodRequestFeed.value.length, previousFeed.length + 1);
      await tester.pump(const Duration(milliseconds: 800));
      expect(sent, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}

class _MatrixApp extends StatelessWidget {
  const _MatrixApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: darkMode.value ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => ValueListenableBuilder<bool>(
          valueListenable: adminWideDemo,
          builder: (context, wideAdmin, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: ColoredBox(
              color: const Color(0xFF3A040E),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wideAdmin ? 1240 : 430),
                  child: Background(child: child!),
                ),
              ),
            ),
          ),
        ),
        home: const HomeShell(name: 'Sample User'),
      );
}

Future<void> _openScreenIndex(WidgetTester tester) async {
  await tester.tap(find.text(tr('More', 'আরও')).last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));

  final indexButton = await _scrollToText(
    tester,
    tr('Screen index · all 42 screens', 'স্ক্রিন সূচি · ৪২টি'),
  );
  await tester.tap(indexButton);
  await tester.pump();
}

Future<Finder> _scrollToText(WidgetTester tester, String value) async {
  final textFinder = find.text(value);
  for (var attempt = 0;
      attempt < 20 && textFinder.evaluate().isEmpty;
      attempt++) {
    final scrollables = find.byType(Scrollable);
    expect(scrollables, findsWidgets);
    await tester.drag(scrollables.last, const Offset(0, -420));
    await tester.pump();
  }

  expect(textFinder, findsWidgets, reason: 'Could not find "$value"');
  await tester.ensureVisible(textFinder.last);
  await tester.pump();
  return textFinder.last;
}
