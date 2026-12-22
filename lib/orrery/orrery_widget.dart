// 태양계 시계 위젯: 1초마다 갱신, 마우스를 올리면 정보 카드와 시각·날짜 슬라이더가 나타난다.

import 'dart:async';

import 'package:flutter/material.dart';

import '../astro/sky.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'orrery_painter.dart';

class OrreryWidget extends StatefulWidget {
  const OrreryWidget({
    super.key,
    this.latitudeDeg = 37.5,
    this.noonOffsetHours = 0,
    this.clock = DateTime.now,
    this.onResizeStart,
  });

  final double latitudeDeg;
  final double noonOffsetHours;

  /// 테스트에서 시각을 고정하려고 바꿔 끼울 수 있다.
  final DateTime Function() clock;

  /// 오른쪽 아래 손잡이를 끌기 시작할 때. null이면 손잡이를 숨긴다.
  final VoidCallback? onResizeStart;

  @override
  State<OrreryWidget> createState() => _OrreryWidgetState();
}

class _OrreryWidgetState extends State<OrreryWidget> {
  Timer? _timer;
  late DateTime _now = widget.clock();

  /// 슬라이더로 정한 시각. null이면 실제 시각을 따라간다.
  DateTime? _scrub;
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _scrub == null) setState(() => _now = widget.clock());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  DateTime get _shown => _scrub ?? _now;

  void _setScrub({int? dayOfYear, double? minutes}) {
    final cur = _shown;
    final year = cur.year;
    final doy = dayOfYear ?? dayOfYearOf(cur);
    final min = minutes ?? (cur.hour * 60 + cur.minute).toDouble();
    setState(() {
      _scrub = DateTime(year, 1, doy, 0, min.round());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = _shown;
    final sky = SkyState.at(shown, latitudeDeg: widget.latitudeDeg, noonOffsetHours: widget.noonOffsetHours);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: OrreryPainter(
                  sky: sky,
                  fontFamily: AppFonts.family,
                  labels: OrreryLabels(
                    spring: l10n.orrerySpring,
                    summer: l10n.orrerySummer,
                    autumn: l10n.orreryAutumn,
                    winter: l10n.orreryWinter,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_hover,
                child: AnimatedOpacity(
                  opacity: _hover ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  // 카드도 시계와 같은 비율로 커지고 작아진다.
                  child: FittedBox(
                    child: SizedBox.square(
                      dimension: OrreryPainter.design,
                      child: Center(
                        child: _InfoCard(
                          sky: sky,
                          shown: shown,
                          scrubbing: _scrub != null,
                          onMinutes: (m) => _setScrub(minutes: m),
                          onDay: (d) => _setScrub(dayOfYear: d),
                          onNow: () => setState(() {
                            _scrub = null;
                            _now = widget.clock();
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_hover && widget.onResizeStart != null)
              // 정사각형 창의 모서리는 원 바깥이라, 원둘레 오른쪽 아래에 손잡이를 둔다.
              Align(
                alignment: const Alignment(0.7, 0.7),
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeUpLeftDownRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) => widget.onResizeStart!(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.open_in_full_rounded,
                        size: 16,
                        color: Colors.white,
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String moonPhaseName(AppLocalizations l10n, MoonPhase p) => switch (p) {
  MoonPhase.newMoon => l10n.moonNew,
  MoonPhase.waxingCrescent => l10n.moonWaxingCrescent,
  MoonPhase.firstQuarter => l10n.moonFirstQuarter,
  MoonPhase.waxingGibbous => l10n.moonWaxingGibbous,
  MoonPhase.fullMoon => l10n.moonFull,
  MoonPhase.waningGibbous => l10n.moonWaningGibbous,
  MoonPhase.lastQuarter => l10n.moonLastQuarter,
  MoonPhase.waningCrescent => l10n.moonWaningCrescent,
};

String formatClock(double hour) {
  var total = (hour * 60).round() % (24 * 60);
  if (total < 0) total += 24 * 60;
  return '${(total ~/ 60).toString().padLeft(2, '0')}:${(total % 60).toString().padLeft(2, '0')}';
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.sky,
    required this.shown,
    required this.scrubbing,
    required this.onMinutes,
    required this.onDay,
    required this.onNow,
  });

  final SkyState sky;
  final DateTime shown;
  final bool scrubbing;
  final ValueChanged<double> onMinutes;
  final ValueChanged<int> onDay;
  final VoidCallback onNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sun = sky.sun;
    final dayLen = sun.dayLength.clamp(0, 24).toDouble();
    final dayLengthText = sun.polarDay
        ? l10n.orreryPolarDay
        : sun.polarNight
        ? l10n.orreryPolarNight
        : l10n.orreryDayLengthValue(dayLen.floor().toString(), ((dayLen - dayLen.floor()) * 60).round().toString());
    final labelStyle = const TextStyle(fontFamily: AppFonts.family, fontSize: 11, color: OrreryColors.label);
    const valueStyle = TextStyle(fontFamily: AppFonts.family, fontSize: 12, color: Colors.white);

    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text(k, style: labelStyle)),
          Expanded(
            child: Text(v, style: valueStyle, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );

    final minutes = (shown.hour * 60 + shown.minute).toDouble();
    return Container(
      width: 252,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: OrreryColors.backdrop.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${shown.year}-${shown.month.toString().padLeft(2, '0')}-${shown.day.toString().padLeft(2, '0')}  ${formatClock(sky.hour)}',
            style: valueStyle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 6),
          row(l10n.orrerySunrise, formatClock(sun.sunrise)),
          row(l10n.orrerySunset, formatClock(sun.sunset)),
          row(l10n.orreryDayLength, dayLengthText),
          row(
            l10n.orreryMoon,
            l10n.orreryMoonValue(moonPhaseName(l10n, sky.moonPhase), sky.moonAge.toStringAsFixed(1)),
          ),
          row(l10n.orreryOrbit, '${(sky.orbitProgress * 100).toStringAsFixed(1)}%'),
          const SizedBox(height: 4),
          _SliderRow(label: l10n.orreryTime, value: minutes, min: 0, max: 1439, onChanged: onMinutes),
          _SliderRow(
            label: l10n.orreryDate,
            value: sky.dayOfYear.toDouble(),
            min: 1,
            max: 365,
            onChanged: (v) => onDay(v.round()),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: scrubbing ? onNow : null,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 24),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(l10n.orreryNow, style: const TextStyle(fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: const TextStyle(fontFamily: AppFonts.family, fontSize: 11, color: OrreryColors.label),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: SliderComponentShape.noOverlay,
              ),
              child: Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }
}
