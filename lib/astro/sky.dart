// 천체 계산 — UI와 무관한 순수 Dart. 모든 각도는 라디안, 화면 각도는 "오른쪽이 0, 반시계가 +".
//
// 이 시계는 정밀 천문력이 아니라 한눈에 보는 근사다: 지구 각도·일출·일몰은 단순 사인 근사,
// 행성은 평균 경도(J2000 + 평균 운동), 달은 평균 삭망월이다.

import 'dart:math' as math;

const double _twoPi = 2 * math.pi;
double _rad(double deg) => deg * math.pi / 180;

/// 평균 삭망월(일).
const double synodicMonth = 29.530588;

/// 기준 신월: 2000-01-06 18:14 UTC.
final DateTime referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);

/// 그 해 몇 번째 날인지 (1월 1일 = 1). 시각대 영향을 받지 않도록 날짜 부분만 쓴다.
int dayOfYearOf(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(d.year, 1, 1)).inDays + 1;

/// 하루 안의 시각(0 ≤ h < 24, 소수).
double hourOfDay(DateTime d) => d.hour + d.minute / 60 + (d.second + d.millisecond / 1000) / 3600;

/// 지구의 화면 각도. 춘분(일수 80)이 오른쪽(0), 하지가 위(π/2), 추분이 왼쪽, 동지가 아래 — 반시계.
double earthAngle(int dayOfYear, double hour) => _twoPi * (dayOfYear + hour / 24 - 80) / 365;

/// 달 나이(일, 0 ≤ age < 29.53). 평균 삭망월 기준이라 실제 위상과 최대 약 ±0.6일 어긋난다.
double moonAgeAt(DateTime when) {
  final days = when.toUtc().difference(referenceNewMoon).inMicroseconds / Duration.microsecondsPerDay;
  final age = days % synodicMonth;
  return age < 0 ? age + synodicMonth : age;
}

enum MoonPhase { newMoon, waxingCrescent, firstQuarter, waxingGibbous, fullMoon, waningGibbous, lastQuarter, waningCrescent }

MoonPhase moonPhaseOf(double age) {
  // 8등분, 신월·보름 등 주 위상은 앞뒤 1/16씩 걸치게 한다.
  final i = ((age / synodicMonth) * 8 + 0.5).floor() % 8;
  return MoonPhase.values[i];
}

/// 달이 밝은 비율(0~1).
double illuminationOfAge(double age) => (1 - math.cos(_twoPi * age / synodicMonth)) / 2;

/// 일출·일몰. 시각은 "태양시 정오 = 12:00"인 지방 시각(시, 소수)이다.
class SunTimes {
  const SunTimes({required this.sunrise, required this.sunset, required this.declinationDeg});

  final double sunrise;
  final double sunset;
  final double declinationDeg;

  double get dayLength => sunset - sunrise;
  bool get polarDay => dayLength >= 24;
  bool get polarNight => dayLength <= 0;
}

/// 적위 = 23.44°·sin(2π(일수−81)/365), 시간각 H = acos(−tanφ·tanδ)/15.
/// [noonOffsetHours]는 태양 정오가 12:00에서 벗어난 만큼(경도·시간대 보정, 설정에서 받을 자리).
SunTimes sunTimes({required int dayOfYear, required double latitudeDeg, double noonOffsetHours = 0}) {
  final decl = 23.44 * math.sin(_twoPi * (dayOfYear - 81) / 365);
  final x = -math.tan(_rad(latitudeDeg)) * math.tan(_rad(decl));
  final h = x <= -1 ? 12.0 : (x >= 1 ? 0.0 : math.acos(x) * 180 / math.pi / 15);
  return SunTimes(sunrise: 12 - h + noonOffsetHours, sunset: 12 + h + noonOffsetHours, declinationDeg: decl);
}

/// 행성(J2000 평균 경도 L0, 하루 평균 운동 n — 단위 도).
class _Planet {
  const _Planet(this.l0, this.n);
  final double l0;
  final double n;
}

const _mercury = _Planet(252.25032, 360 / 87.969);
const _venus = _Planet(181.97973, 360 / 224.701);
const _earthMean = _Planet(100.46435, 360 / 365.256);
const _mars = _Planet(355.45332, 360 / 686.98);

final DateTime _j2000 = DateTime.utc(2000, 1, 1, 12);

double _meanLongitude(_Planet p, double daysSinceJ2000) => _rad(p.l0 + p.n * daysSinceJ2000);

/// 어느 순간의 하늘 전체. 위젯은 이것만 보고 그린다.
class SkyState {
  SkyState._({
    required this.hour,
    required this.dayOfYear,
    required this.earth,
    required this.mercury,
    required this.venus,
    required this.mars,
    required this.moonAge,
    required this.moonAngle,
    required this.sun,
    required this.orbitProgress,
  });

  /// [local]은 사용자가 보는 지방 시각. 달 나이만 UTC로 바꿔서 쓴다.
  factory SkyState.at(DateTime local, {double latitudeDeg = 37.5, double noonOffsetHours = 0}) {
    final doy = dayOfYearOf(local);
    final hour = hourOfDay(local);
    final earth = earthAngle(doy, hour);
    final days = local.toUtc().difference(_j2000).inMicroseconds / Duration.microsecondsPerDay;
    final lonEarth = _meanLongitude(_earthMean, days);
    // 다른 행성은 지구 기준 상대 위치를 그대로 두고, 지구 각도(계절 기준)에 맞춰 돌린다.
    double screen(_Planet p) => earth + (_meanLongitude(p, days) - lonEarth);
    final age = moonAgeAt(local);
    // 태양은 지구에서 중심 방향(earth+π). 달은 거기서 반시계로 이각만큼 간다.
    final moon = earth + math.pi + _twoPi * age / synodicMonth;
    final daysInYear = DateTime.utc(local.year, 12, 31).difference(DateTime.utc(local.year, 1, 1)).inDays + 1;
    return SkyState._(
      hour: hour,
      dayOfYear: doy,
      earth: earth,
      mercury: screen(_mercury),
      venus: screen(_venus),
      mars: screen(_mars),
      moonAge: age,
      moonAngle: moon,
      sun: sunTimes(dayOfYear: doy, latitudeDeg: latitudeDeg, noonOffsetHours: noonOffsetHours),
      orbitProgress: ((doy - 1) + hour / 24) / daysInYear,
    );
  }

  final double hour;
  final int dayOfYear;
  final double earth;
  final double mercury;
  final double venus;
  final double mars;
  final double moonAge;
  final double moonAngle;
  final SunTimes sun;

  /// 한 해 중 지나간 비율(0~1).
  final double orbitProgress;

  MoonPhase get moonPhase => moonPhaseOf(moonAge);
  double get moonIllumination => illuminationOfAge(moonAge);
}
