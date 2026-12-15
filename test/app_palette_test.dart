// 색 구성 연결 테스트 (conventions/theming.md §3): 설정 창에서 고른 색 구성(accent_palette)이
// main.dart의 App 테마까지 닿는지. 테마와 설정 창은 따로 시험되지만 둘을 잇는 이 부분은
// 빠져 있었다 — main.dart가 palette를 넘기지 않아 항상 Saturn으로 보였다.
// 앱이 main.dart의 App 생성자를 바꿨다면 아래 pumpWidget 줄만 맞춘다.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_orrery/main.dart';
import 'package:pocket_orrery/settings/app_settings.dart';
import 'package:pocket_orrery/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // 창 밝기 맞추기(window_manager)는 테스트에 플러그인이 없으니 받아만 둔다.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('window_manager'), (_) async => null);
  });

  testWidgets('the saved color scheme reaches the app theme, and changes apply at once', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark', AppSettings.accentPaletteKey: 'teal'});
    final settings = await AppSettings.load();
    await tester.pumpWidget(App(settings: settings));
    await tester.pump();

    Color primary() => Theme.of(tester.element(find.byType(Scaffold).first)).colorScheme.primary;
    expect(primary(), AccentPalette.teal.primaryFor(Brightness.dark));

    await settings.setAccentPalette(AccentPalette.rose);
    await tester.pumpAndSettle();
    expect(primary(), AccentPalette.rose.primaryFor(Brightness.dark));
  });
}
