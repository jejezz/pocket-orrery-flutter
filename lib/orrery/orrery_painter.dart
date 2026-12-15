// 태양계 시계를 그린다. 400×400 논리 좌표로 설계하고 위젯 크기에 맞춰 비례 확대한다.
// 화면 각도는 "오른쪽이 0, 반시계가 +" (astro/sky.dart와 같다) — 캔버스로 옮길 때 y를 뒤집는다.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../astro/sky.dart';

/// 그림에 쓰는 고정 색. 위젯은 바탕화면 위에 어두운 원판을 깔고 그리므로 테마와 무관하게 같다.
abstract final class OrreryColors {
  static const backdrop = Color(0xFF0A0E14);
  static const day = Color(0xFFEF9F27);
  static const night = Color(0xFF534AB7);
  static const sun = Color(0xFFEF9F27);
  static const earth = Color(0xFF378ADD);
  static const mercury = Color(0xFFB4B2A9);
  static const venus = Color(0xFFE8C27A);
  static const mars = Color(0xFFD85A30);
  static const moonLit = Color(0xFFF1EFE8);
  static const moonDark = Color(0xFF444441);
  static const orbit = Color(0x33FFFFFF);
  static const label = Color(0xFFA9B4C4);
}

/// 그림에 쓰는 문자열 (번역은 위젯이 넣는다).
class OrreryLabels {
  const OrreryLabels({required this.spring, required this.summer, required this.autumn, required this.winter});

  final String spring;
  final String summer;
  final String autumn;
  final String winter;
}

class OrreryPainter extends CustomPainter {
  OrreryPainter({required this.sky, required this.labels, this.fontFamily});

  final SkyState sky;
  final OrreryLabels labels;
  final String? fontFamily;

  static const double design = 400;
  static const double dialRadius = 170;
  static const double mercuryR = 35, venusR = 65, earthR = 100, marsR = 135, seasonR = 152;
  static const double moonOrbitR = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / design;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    _backdrop(canvas);
    _dial(canvas);
    _orbits(canvas);
    _seasonLabels(canvas);
    _sun(canvas);
    _planets(canvas);
    _earthAndMoon(canvas);
  }

  // 화면 각도 a(반시계) → 캔버스 위치.
  static Offset _pos(double a, double r) => Offset(r * math.cos(a), -r * math.sin(a));

  void _backdrop(Canvas canvas) {
    canvas.drawCircle(
      Offset.zero,
      design / 2 - 1,
      Paint()..color = OrreryColors.backdrop.withValues(alpha: 0.78),
    );
  }

  /// 24시간 다이얼: 정오가 위, 자정이 아래, 시계 방향. 시각 h → 캔버스 각도(시계 방향 +).
  static double _hourToCanvas(double h) => -math.pi / 2 + (h - 12) / 24 * 2 * math.pi;

  void _dial(Canvas canvas) {
    final rect = Rect.fromCircle(center: Offset.zero, radius: dialRadius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.butt;

    final sun = sky.sun;
    if (sun.polarDay) {
      canvas.drawArc(rect, 0, 2 * math.pi, false, stroke..color = OrreryColors.day);
    } else if (sun.polarNight) {
      canvas.drawArc(rect, 0, 2 * math.pi, false, stroke..color = OrreryColors.night.withValues(alpha: 0.35));
    } else {
      final start = _hourToCanvas(sun.sunrise);
      final sweep = sun.dayLength / 24 * 2 * math.pi;
      canvas.drawArc(rect, start, sweep, false, stroke..color = OrreryColors.day);
      canvas.drawArc(
        rect,
        start + sweep,
        2 * math.pi - sweep,
        false,
        stroke..color = OrreryColors.night.withValues(alpha: 0.35),
      );
    }

    // 0/6/12/18 라벨은 고리 바깥.
    for (final h in const [0, 6, 12, 18]) {
      final a = _hourToCanvas(h.toDouble());
      _text(canvas, '$h', Offset(math.cos(a), math.sin(a)) * (dialRadius + 18), 11, OrreryColors.label);
    }

    // 현재 시각: 중심에서 뻗는 가는 선 + 흰 점.
    final a = _hourToCanvas(sky.hour);
    final knob = Offset(math.cos(a), math.sin(a)) * dialRadius;
    canvas.drawLine(
      Offset.zero,
      knob,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(knob, 6, Paint()..color = Colors.white);
    canvas.drawCircle(
      knob,
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = OrreryColors.backdrop,
    );
  }

  void _orbits(Canvas canvas) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = OrreryColors.orbit;
    for (final r in const [mercuryR, venusR, marsR]) {
      canvas.drawCircle(Offset.zero, r, p);
    }
    // 지구 궤도는 점선.
    const dashes = 90;
    for (var i = 0; i < dashes; i++) {
      final a0 = i / dashes * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: earthR),
        a0,
        2 * math.pi / dashes * 0.5,
        false,
        p..color = OrreryColors.orbit.withValues(alpha: 0.35),
      );
    }
  }

  void _seasonLabels(Canvas canvas) {
    _text(canvas, labels.spring, _pos(0, seasonR), 9, OrreryColors.label);
    _text(canvas, labels.summer, _pos(math.pi / 2, seasonR), 9, OrreryColors.label);
    _text(canvas, labels.autumn, _pos(math.pi, seasonR), 9, OrreryColors.label);
    _text(canvas, labels.winter, _pos(1.5 * math.pi, seasonR), 9, OrreryColors.label);
  }

  void _sun(Canvas canvas) {
    canvas.drawCircle(Offset.zero, 16, Paint()..color = OrreryColors.sun);
    final h = sky.hour.floor();
    final m = ((sky.hour - h) * 60).floor();
    final t = '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    _text(canvas, t, Offset.zero, 8.5, const Color(0xFF3A2400));
  }

  void _planets(Canvas canvas) {
    canvas.drawCircle(_pos(sky.mercury, mercuryR), 3.5, Paint()..color = OrreryColors.mercury);
    canvas.drawCircle(_pos(sky.venus, venusR), 5, Paint()..color = OrreryColors.venus);
    canvas.drawCircle(_pos(sky.mars, marsR), 5, Paint()..color = OrreryColors.mars);
  }

  void _earthAndMoon(Canvas canvas) {
    final earth = _pos(sky.earth, earthR);
    canvas.drawCircle(earth, 8, Paint()..color = OrreryColors.earth);

    // 달 궤도(희미한 원)와 달.
    canvas.drawCircle(
      earth,
      moonOrbitR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.18),
    );
    final moon = earth + _pos(sky.moonAngle, moonOrbitR);
    const r = 6.0;
    canvas.drawCircle(moon, r, Paint()..color = OrreryColors.moonDark);
    // 태양(중심) 쪽 반원만 밝게. 캔버스 각도는 화면 각도의 부호를 뒤집은 값.
    final toSun = Offset.zero - moon;
    final canvasAngle = math.atan2(toSun.dy, toSun.dx);
    canvas.drawArc(
      Rect.fromCircle(center: moon, radius: r),
      canvasAngle - math.pi / 2,
      math.pi,
      true,
      Paint()..color = OrreryColors.moonLit,
    );
  }

  void _text(Canvas canvas, String s, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(OrreryPainter old) =>
      old.sky.hour != sky.hour || old.sky.dayOfYear != sky.dayOfYear || old.labels != labels;
}
