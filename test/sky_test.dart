import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_orrery/astro/sky.dart';

/// 순환하는 나이의 차이(신월 근처의 29.x와 0.x를 같게 본다).
double _ageDiff(double a, double b) {
  final d = (a - b).abs();
  return math.min(d, synodicMonth - d);
}

void main() {
  group('달', () {
    test('기준 신월에서 나이는 0', () {
      expect(moonAgeAt(referenceNewMoon), closeTo(0, 1e-9));
      expect(moonPhaseOf(0), MoonPhase.newMoon);
    });

    test('실제 보름(2000-01-21 04:40 UTC)은 달 나이 14.77일 근처', () {
      final age = moonAgeAt(DateTime.utc(2000, 1, 21, 4, 40));
      expect(_ageDiff(age, synodicMonth / 2), lessThan(0.6));
      expect(moonPhaseOf(age), MoonPhase.fullMoon);
    });

    test('실제 신월(2024-01-11 11:57 UTC)은 달 나이 0 근처', () {
      final age = moonAgeAt(DateTime.utc(2024, 1, 11, 11, 57));
      expect(_ageDiff(age, 0), lessThan(0.7));
      expect(moonPhaseOf(age), MoonPhase.newMoon);
    });

    test('실제 보름(2024-03-25 07:00 UTC)', () {
      final age = moonAgeAt(DateTime.utc(2024, 3, 25, 7));
      expect(_ageDiff(age, synodicMonth / 2), lessThan(0.7));
    });

    test('나이는 항상 [0, 삭망월)', () {
      for (var d = 0; d < 3000; d += 7) {
        final age = moonAgeAt(DateTime.utc(1990).add(Duration(days: d)));
        expect(age, inInclusiveRange(0, synodicMonth));
      }
    });

    test('위상 이름은 8단계 순서', () {
      expect(moonPhaseOf(synodicMonth * 0.25), MoonPhase.firstQuarter);
      expect(moonPhaseOf(synodicMonth * 0.75), MoonPhase.lastQuarter);
      expect(moonPhaseOf(synodicMonth * 0.125), MoonPhase.waxingCrescent);
      expect(moonPhaseOf(synodicMonth * 0.97), MoonPhase.newMoon);
    });

    test('밝은 비율: 신월 0, 보름 1, 상현 0.5', () {
      expect(illuminationOfAge(0), closeTo(0, 1e-9));
      expect(illuminationOfAge(synodicMonth / 2), closeTo(1, 1e-9));
      expect(illuminationOfAge(synodicMonth / 4), closeTo(0.5, 1e-9));
    });
  });

  group('일출·일몰 (위도 37.5°)', () {
    test('춘분 무렵에는 낮이 12시간에 가깝다', () {
      final s = sunTimes(dayOfYear: 80, latitudeDeg: 37.5);
      expect(s.dayLength, closeTo(12, 0.1));
      expect(s.sunrise, closeTo(6, 0.1));
      expect(s.sunset, closeTo(18, 0.1));
    });

    test('하지: 낮이 약 14.6시간, 일출 4시 42분 무렵', () {
      final s = sunTimes(dayOfYear: 172, latitudeDeg: 37.5);
      expect(s.dayLength, inInclusiveRange(14.4, 14.8));
      expect(s.sunrise, closeTo(4.7, 0.1));
    });

    test('동지: 낮이 약 9.4시간', () {
      final s = sunTimes(dayOfYear: 355, latitudeDeg: 37.5);
      expect(s.dayLength, inInclusiveRange(9.2, 9.6));
    });

    test('극지방: 백야·극야', () {
      expect(sunTimes(dayOfYear: 172, latitudeDeg: 80).polarDay, isTrue);
      expect(sunTimes(dayOfYear: 355, latitudeDeg: 80).polarNight, isTrue);
    });

    test('시간대 보정은 일출·일몰을 같이 옮긴다', () {
      final a = sunTimes(dayOfYear: 100, latitudeDeg: 37.5);
      final b = sunTimes(dayOfYear: 100, latitudeDeg: 37.5, noonOffsetHours: 0.5);
      expect(b.sunrise - a.sunrise, closeTo(0.5, 1e-9));
      expect(b.dayLength, closeTo(a.dayLength, 1e-9));
    });
  });

  group('지구 궤도 각도', () {
    test('춘분 0시 = 0(오른쪽), 하지 ≈ π/2(위), 추분 ≈ π(왼쪽), 동지 ≈ 3π/2(아래)', () {
      expect(earthAngle(80, 0), closeTo(0, 1e-9));
      expect(earthAngle(172, 0), closeTo(math.pi / 2, 0.03));
      expect(earthAngle(266, 0), closeTo(math.pi, 0.07));
      expect(earthAngle(355, 0), closeTo(1.5 * math.pi, 0.1));
    });

    test('하루 안의 시각도 반영한다', () {
      expect(earthAngle(80, 12) - earthAngle(80, 0), closeTo(2 * math.pi / 365 / 2, 1e-9));
    });
  });

  group('SkyState', () {
    test('공전 진행률은 한 해 동안 0→1', () {
      final a = SkyState.at(DateTime(2026, 1, 1));
      final b = SkyState.at(DateTime(2026, 7, 2, 12));
      expect(a.orbitProgress, closeTo(0, 1e-9));
      expect(b.orbitProgress, closeTo(0.5, 0.01));
    });

    test('신월에는 달이 지구와 태양 사이(중심 쪽), 보름에는 바깥쪽', () {
      final nm = SkyState.at(referenceNewMoon.toLocal());
      expect(math.cos(nm.moonAngle - nm.earth), closeTo(-1, 1e-6));
      final full = SkyState.at(referenceNewMoon.add(const Duration(hours: 354, minutes: 22)).toLocal());
      expect(math.cos(full.moonAngle - full.earth), closeTo(1, 0.01));
    });

    test('수성은 88일에 한 바퀴 (지구 기준 상대 각 보정 후)', () {
      final t0 = DateTime(2026, 1, 1);
      final a = SkyState.at(t0);
      final b = SkyState.at(t0.add(const Duration(days: 88)));
      // 화면 각 = 지구 각 + (행성 경도 - 지구 경도): 행성 경도 변화 = 화면 변화 - 지구 변화 + 지구 경도 변화.
      final dLon = (b.mercury - a.mercury) - (b.earth - a.earth) + 2 * math.pi * 88 / 365.256;
      expect(dLon, closeTo(2 * math.pi * 88 / 87.969, 0.01));
    });
  });
}
