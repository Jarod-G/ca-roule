import 'package:material_ui/material_ui.dart';

import '../logic/ride_advisor.dart';
import '../theme.dart';

/// Le profil de la journée, dessiné comme un profil d'étape :
/// plus c'est haut, meilleures sont les conditions.
class StageProfile extends StatefulWidget {
  const StageProfile({
    super.key,
    required this.plan,
    required this.style,
    required this.now,
  });

  final DayPlan plan;
  final VerdictStyle style;
  final DateTime now;

  @override
  State<StageProfile> createState() => _StageProfileState();
}

class _StageProfileState extends State<StageProfile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _draw.value = 1;
    } else if (!_draw.isAnimating && _draw.value == 0) {
      _draw.forward();
    }
  }

  @override
  void didUpdateWidget(StageProfile old) {
    super.didUpdateWidget(old);
    final dayChanged = old.plan.day != widget.plan.day;
    if (dayChanged && !MediaQuery.of(context).disableAnimations) {
      _draw.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final label = plan.window == null
        ? 'Profil de la journée, aucun créneau retenu.'
        : 'Profil de la journée, meilleur créneau de '
            '${plan.windowStart!.hour} h à ${plan.windowEnd!.hour} h.';
    return Semantics(
      label: label,
      child: AspectRatio(
        aspectRatio: 2.3,
        child: AnimatedBuilder(
          animation: _draw,
          builder: (context, _) => CustomPaint(
            painter: _ProfilePainter(
              plan: plan,
              style: widget.style,
              now: widget.now,
              progress: Curves.easeInOutCubic.transform(_draw.value),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfilePainter extends CustomPainter {
  _ProfilePainter({
    required this.plan,
    required this.style,
    required this.now,
    required this.progress,
  });

  final DayPlan plan;
  final VerdictStyle style;
  final DateTime now;
  final double progress;

  static const _labelHeight = 22.0;
  static const _flagRoom = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final hours = plan.hours;
    if (hours.length < 2) return;

    final chartBottom = size.height - _labelHeight;
    final chartTop = _flagRoom;
    final step = size.width / (hours.length - 1);
    double x(int i) => i * step;
    double y(int score) =>
        chartBottom - (chartBottom - chartTop) * (0.06 + 0.94 * score / 100);

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    // Ligne de base, comme la route sous le profil.
    canvas.drawLine(
      Offset(0, chartBottom),
      Offset(size.width, chartBottom),
      Paint()
        ..color = style.ink
        ..strokeWidth = 2,
    );

    // Tranches entre deux heures, remplies selon leur statut.
    for (var i = 0; i < hours.length - 1; i++) {
      final a = hours[i];
      final b = hours[i + 1];
      // Le créneau couvre les heures first..last, donc les tranches
      // qui partent de ces heures-là.
      final w = plan.window;
      final inWindow = w != null && i >= w.first && i <= w.last;
      final Color fill;
      if (inWindow) {
        fill = style.ink;
      } else if (a.past || b.past) {
        fill = style.ink.withValues(alpha: 0.07);
      } else {
        fill = style.faint;
      }
      final path = Path()
        ..moveTo(x(i), chartBottom)
        ..lineTo(x(i), y(a.score))
        ..lineTo(x(i + 1), y(b.score))
        ..lineTo(x(i + 1), chartBottom)
        ..close();
      canvas.drawPath(path, Paint()..color = fill);
    }

    // Crête du profil.
    final ridge = Path()..moveTo(x(0), y(hours.first.score));
    for (var i = 1; i < hours.length; i++) {
      ridge.lineTo(x(i), y(hours[i].score));
    }
    canvas.drawPath(
      ridge,
      Paint()
        ..color = style.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.miter,
    );

    canvas.restore();

    _paintHourLabels(canvas, size, x, chartBottom);
    _paintNowFlag(canvas, x, chartTop, chartBottom, step);
  }

  void _paintHourLabels(
      Canvas canvas, Size size, double Function(int) x, double chartBottom) {
    for (var i = 0; i < plan.hours.length; i++) {
      final hour = plan.hours[i].hour.time.hour;
      if (hour % 3 != 0) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: '$hour h',
          style: TextStyle(
            fontFamily: display,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: style.muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (x(i) - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, chartBottom + 5));
    }
  }

  /// La flamme rouge marque l'heure qu'il est.
  void _paintNowFlag(Canvas canvas, double Function(int) x, double chartTop,
      double chartBottom, double step) {
    final first = plan.hours.first.hour.time;
    final sameDay = first.year == now.year &&
        first.month == now.month &&
        first.day == now.day;
    if (!sameDay) return;
    final offsetHours =
        now.difference(first).inMinutes / 60.0; // depuis la 1re heure
    if (offsetHours < 0 || offsetHours > plan.hours.length - 1) return;
    final nx = offsetHours * step;
    final paint = Paint()
      ..color = Palette.flag
      ..strokeWidth = 2;
    canvas.drawLine(Offset(nx, chartTop - 10), Offset(nx, chartBottom), paint);
    final flag = Path()
      ..moveTo(nx, chartTop - 14)
      ..lineTo(nx + 12, chartTop - 9)
      ..lineTo(nx, chartTop - 4)
      ..close();
    canvas.drawPath(flag, Paint()..color = Palette.flag);
  }

  @override
  bool shouldRepaint(_ProfilePainter old) =>
      old.progress != progress ||
      old.plan != plan ||
      old.style.background != style.background ||
      old.now != now;
}
