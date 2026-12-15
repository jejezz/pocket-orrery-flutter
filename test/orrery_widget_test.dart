import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_orrery/l10n/app_localizations.dart';
import 'package:pocket_orrery/orrery/orrery_widget.dart';

Widget _app(Locale locale) => MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 400, height: 400, child: OrreryWidget(clock: () => DateTime(2026, 6, 21, 12, 30))),
        ),
      ),
    );

void main() {
  testWidgets('호버하면 정보 카드(일출·일몰·달·공전)가 나타나고 슬라이더로 날짜를 바꿀 수 있다', (tester) async {
    await tester.pumpWidget(_app(const Locale('ko')));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(OrreryWidget)));
    await tester.pumpAndSettle();

    expect(find.text('일출'), findsOneWidget);
    expect(find.text('일몰'), findsOneWidget);
    expect(find.text('낮 길이'), findsOneWidget);
    expect(find.text('지구 공전'), findsOneWidget);
    expect(find.textContaining('2026-06-21'), findsOneWidget);

    await tester.drag(find.byType(Slider).last, const Offset(-60, 0));
    await tester.pump();
    expect(find.textContaining('2026-06-21'), findsNothing);
    await tester.tap(find.text('지금'));
    await tester.pump();
    expect(find.textContaining('2026-06-21'), findsOneWidget);
  });

  testWidgets('영어 문구', (tester) async {
    await tester.pumpWidget(_app(const Locale('en')));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(OrreryWidget)));
    await tester.pumpAndSettle();
    expect(find.text('Sunrise'), findsOneWidget);
    expect(find.text('Daylight'), findsOneWidget);
  });

  test('formatClock', () {
    expect(formatClock(6.5), '06:30');
    expect(formatClock(23.999), '00:00');
  });
}
