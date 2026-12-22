// 태양계 시계를 비스듬히 내려다본 입체 모습으로 그린다. 400×400 논리 좌표로 설계하고 위젯 크기에 맞춰 비례 확대한다.
//
// 궤도면 좌표의 각도는 "오른쪽이 0, 반시계가 +" (astro/sky.dart와 같다). 궤도면을 [tilt]만큼 눕혀 보므로
// 세로는 줄고, 아래쪽(앞)에 있는 천체는 조금 크게, 태양 뒤보다 나중에 그린다. 천체는 태양 쪽이 밝다.
// 24시간 다이얼은 눕히지 않는다 — 시각을 읽는 눈금이라 정원이어야 한다.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../astro/sky.dart';

/// 그림에 쓰는 고정 색. 위젯은 바탕화면 위에 어두운 원판을 깔고 그리므로 테마와 무관하게 같다.
abstract final class OrreryColors {
  static const backdrop = Color(0xFF0A0E14);
  static const backdropCenter = Color(0xFF1B2338);
  static const day = Color(0xFFEF9F27);
  static const night = Color(0xFF534AB7);
  static const sun = Color(0xFFEF9F27);
  static const earth = Color(0xFF378ADD);
  static const mercury = Color(0xFFB4B2A9);
  static const venus = Color(0xFFE8C27A);
  static const mars = Color(0xFFD85A30);
  static const moonLit = Color(0xFFF1EFE8);
  static const orbit = Color(0x55FFFFFF);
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

/// 눕힌 궤도면의 투영. 화면 오른쪽 x, 아래쪽 y, 보는 사람 쪽 z.
abstract final class OrbitView {
  /// 내려다보는 높이각의 사인(세로 압축률).
  static const double tilt = 0.55;
  static final double _cos = math.sqrt(1 - tilt * tilt);

  /// 궤도면 각도·반지름 → 화면 위치.
  static Offset project(double angle, double radius) =>
      Offset(radius * math.cos(angle), -radius * math.sin(angle) * tilt);

  /// 앞에 있을수록 크게 (−0.14 ~ +0.14).
  static double scaleAt(double y) => 1 + 0.14 * (y / (OrreryPainter.marsR * tilt)).clamp(-1.0, 1.0);

  /// 궤도면에서 [angle] 방향(태양 쪽)을 가리키는 빛의 화면 방향과 정면 성분.
  static ({Offset dir, double facing}) light(double angle) {
    final lx = math.cos(angle), ly = math.sin(angle);
    // 앞쪽 천체가 새까맣게 보이지 않도록 정면에서 약한 보조광을 섞는다.
    return (dir: Offset(lx, -ly * tilt), facing: -ly * _cos * 0.65 + 0.35);
  }
}

class OrreryPainter extends CustomPainter {
  OrreryPainter({required this.sky, required this.labels, this.fontFamily});

  final SkyState sky;
  final OrreryLabels labels;
  final String? fontFamily;

  static const double design = 400;
  static const double dialRadius = 170;
  static const double mercuryR = 40, venusR = 68, earthR = 102, marsR = 140, seasonR = 154;
  static const double moonOrbitR = 24;
  static const double sunRadius = 19;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / design;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    _backdrop(canvas);
    _stars(canvas);
    _dial(canvas);
    _orbits(canvas);
    _seasonLabels(canvas);
    _bodies(canvas);
  }

  void _backdrop(Canvas canvas) {
    final rect = Rect.fromCircle(center: Offset.zero, radius: design / 2 - 1);
    canvas.drawCircle(
      Offset.zero,
      design / 2 - 1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            OrreryColors.backdropCenter.withValues(alpha: 0.88),
            OrreryColors.backdrop.withValues(alpha: 0.82),
          ],
          stops: const [0, 0.85],
        ).createShader(rect),
    );
  }

  /// 매번 같은 자리에 흩뿌린 별.
  void _stars(Canvas canvas) {
    final rnd = math.Random(7);
    for (var i = 0; i < 70; i++) {
      final r = math.sqrt(rnd.nextDouble()) * (dialRadius - 10);
      final a = rnd.nextDouble() * 2 * math.pi;
      canvas.drawCircle(
        Offset(math.cos(a), math.sin(a)) * r,
        0.4 + rnd.nextDouble() * 0.7,
        Paint()..color = Colors.white.withValues(alpha: 0.12 + rnd.nextDouble() * 0.3),
      );
    }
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

    // 고리의 위쪽 모서리는 밝게, 아래쪽은 어둡게 — 도톰한 테두리처럼 보인다.
    for (final (radius, color) in [
      (dialRadius + 4.5, Colors.white.withValues(alpha: 0.28)),
      (dialRadius - 4.5, Colors.black.withValues(alpha: 0.45)),
    ]) {
      canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color,
      );
    }

    // 0/6/12/18 라벨은 고리 바깥.
    for (final h in const [0, 6, 12, 18]) {
      final a = _hourToCanvas(h.toDouble());
      _text(canvas, '$h', Offset(math.cos(a), math.sin(a)) * (dialRadius + 18), 11, OrreryColors.label);
    }

    // 현재 시각: 중심에서 뻗는 가는 선 + 흰 구슬.
    final a = _hourToCanvas(sky.hour);
    final knob = Offset(math.cos(a), math.sin(a)) * dialRadius;
    canvas.drawLine(
      Offset.zero,
      knob,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeWidth = 1,
    );
    _shadedBall(canvas, knob, 7, Colors.white, const Offset(-0.5, -0.6));
  }

  void _orbits(Canvas canvas) {
    for (final r in const [mercuryR, venusR, earthR, marsR]) {
      final rect = Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2 * OrbitView.tilt);
      // 뒤(위)쪽은 흐리고 앞(아래)쪽은 진하게.
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [OrreryColors.orbit.withValues(alpha: 0.12), OrreryColors.orbit],
        ).createShader(rect);
      if (r == earthR) {
        const dashes = 90; // 지구 궤도는 점선.
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(rect, i / dashes * 2 * math.pi, math.pi / dashes, false, paint);
        }
      } else {
        canvas.drawOval(rect, paint);
      }
    }
  }

  void _seasonLabels(Canvas canvas) {
    final names = [labels.spring, labels.summer, labels.autumn, labels.winter];
    for (var i = 0; i < 4; i++) {
      _text(canvas, names[i], OrbitView.project(i * math.pi / 2, seasonR), 9, OrreryColors.label);
    }
  }

  /// 태양·행성·지구·달을 뒤(위)에서 앞(아래) 순서로 그린다.
  void _bodies(Canvas canvas) {
    final bodies = <({double depth, void Function() draw})>[(depth: 0, draw: () => _sun(canvas))];

    void planet(double angle, double orbit, double radius, Color color) {
      final p = OrbitView.project(angle, orbit);
      final r = radius * OrbitView.scaleAt(p.dy);
      bodies.add((
        depth: p.dy,
        draw: () {
          _shadow(canvas, p, r);
          _planet(canvas, p, r, color, angle + math.pi);
        }
      ));
    }

    planet(sky.mercury, mercuryR, 4.5, OrreryColors.mercury);
    planet(sky.venus, venusR, 6.5, OrreryColors.venus);
    planet(sky.mars, marsR, 6, OrreryColors.mars);
    planet(sky.earth, earthR, 10, OrreryColors.earth);

    // 달과 달 궤도.
    final earth = OrbitView.project(sky.earth, earthR);
    final moon = earth + OrbitView.project(sky.moonAngle, moonOrbitR);
    canvas.drawOval(
      Rect.fromCenter(center: earth, width: moonOrbitR * 2, height: moonOrbitR * 2 * OrbitView.tilt),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.22),
    );
    bodies.add((
      depth: moon.dy,
      // 달도 태양 빛을 받는다 (지구–태양 거리에 비해 달 궤도는 작아 지구와 같은 방향).
      draw: () => _planet(canvas, moon, 5.5 * OrbitView.scaleAt(moon.dy), OrreryColors.moonLit, sky.earth + math.pi)
    ));

    bodies.sort((a, b) => a.depth.compareTo(b.depth));
    for (final b in bodies) {
      b.draw();
    }
  }

  void _sun(Canvas canvas) {
    final glow = Rect.fromCircle(center: Offset.zero, radius: sunRadius * 2.6);
    canvas.drawCircle(
      Offset.zero,
      sunRadius * 2.6,
      Paint()
        ..shader = RadialGradient(
          colors: [OrreryColors.sun.withValues(alpha: 0.55), OrreryColors.sun.withValues(alpha: 0)],
          stops: const [0.3, 1],
        ).createShader(glow),
    );
    final rect = Rect.fromCircle(center: Offset.zero, radius: sunRadius);
    canvas.drawCircle(
      Offset.zero,
      sunRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [Color(0xFFFFF3C4), Color(0xFFFFC247), Color(0xFFE0731A)],
          stops: [0, 0.55, 1.15],
        ).createShader(rect),
    );
    final h = sky.hour.floor();
    final m = ((sky.hour - h) * 60).floor();
    final t = '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    _text(canvas, t, Offset.zero, 9.5, const Color(0xFF3A2400));
  }

  /// 궤도면에 드리운 옅은 그림자 — 천체가 면 위에 떠 있어 보인다.
  void _shadow(Canvas canvas, Offset p, double r) {
    canvas.drawOval(
      Rect.fromCenter(center: p + Offset(0, r * 1.5), width: r * 2, height: r * 0.7),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  /// 태양 빛을 받는 구. [sunAngle]은 그 천체에서 태양을 향한 궤도면 각도.
  /// 밝은 쪽 경계는 구의 명암 경계선(반원 + 납작한 타원)이라 보는 각도에 맞는 모양이 된다.
  void _planet(Canvas canvas, Offset center, double r, Color color, double sunAngle) {
    final light = OrbitView.light(sunAngle);
    final dir = light.dir / math.max(light.dir.distance, 1e-6);
    final disc = Rect.fromCircle(center: Offset.zero, radius: r);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.clipPath(Path()..addOval(disc));
    // 밤 쪽.
    canvas.drawCircle(Offset.zero, r, Paint()..color = Color.lerp(color, Colors.black, 0.6)!);

    // 낮 쪽: 빛 방향을 +x로 돌려 그린다.
    canvas.save();
    canvas.rotate(math.atan2(dir.dy, dir.dx));
    final half = Path()..addArc(disc, -math.pi / 2, math.pi);
    half.close();
    final terminator = Path()
      ..addOval(Rect.fromCenter(center: Offset.zero, width: 2 * r * light.facing.abs(), height: 2 * r));
    final lit = Path.combine(light.facing >= 0 ? PathOperation.union : PathOperation.difference, half, terminator);
    canvas.drawPath(
      lit,
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
    );
    canvas.restore();

    // 빛 쪽 반짝임과 가장자리 어두움.
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(dir.dx * 0.45, dir.dy * 0.45 - 0.2),
          radius: 0.9,
          colors: [
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.45),
          ],
          stops: const [0, 0.45, 1.1],
        ).createShader(disc),
    );
    canvas.restore();
  }

  /// 고정된 빛을 받는 구슬 (다이얼의 현재 시각 표시).
  void _shadedBall(Canvas canvas, Offset center, double r, Color color, Offset light) {
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(light.dx * 0.6, light.dy * 0.6),
          colors: [color, Color.lerp(color, OrreryColors.backdrop, 0.45)!],
          stops: const [0.25, 1],
        ).createShader(rect),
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
