// From jejezz/application-release-templates common/.
// 모바일 상태 표시줄 아이콘 밝기 (conventions/theming.md §4): 앱 바 배경이 투명해서 Flutter의
// 자동 판단에 맡기면 라이트 테마에서 아이콘이 흰색이 된다. pocket_orrery를 앱의 pubspec name으로 바꾼다.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_orrery/theme/app_theme.dart';

void main() {
  Future<Brightness?> statusBarIcons(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(MaterialApp(theme: theme, home: Scaffold(appBar: AppBar())));
    await tester.pump();
    return SystemChrome.latestStyle?.statusBarIconBrightness;
  }

  testWidgets('라이트 테마는 상태 표시줄 아이콘이 어둡다', (tester) async {
    expect(await statusBarIcons(tester, AppTheme.light(dense: false)), Brightness.dark);
  });

  testWidgets('다크 테마는 상태 표시줄 아이콘이 밝다', (tester) async {
    expect(await statusBarIcons(tester, AppTheme.dark(dense: false)), Brightness.light);
  });
}
