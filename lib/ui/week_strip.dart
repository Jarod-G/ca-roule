import 'package:material_ui/material_ui.dart';

import '../logic/ride_advisor.dart';
import '../theme.dart';
import 'french.dart';

/// Les 7 prochains jours : un pavé à la couleur du verdict, avec l'heure
/// de départ conseillée. Toucher un jour l'affiche en grand.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.plans,
    required this.selected,
    required this.style,
    required this.onSelect,
  });

  final List<DayPlan?> plans;
  final int selected;
  final VerdictStyle style;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < plans.length; i++)
          if (plans[i] != null)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == plans.length - 1 ? 0 : 6),
                child: _DayCell(
                  plan: plans[i]!,
                  label: i == 0 ? 'auj.' : shortWeekday(plans[i]!.day),
                  selected: i == selected,
                  pageStyle: style,
                  onTap: () => onSelect(i),
                ),
              ),
            ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.plan,
    required this.label,
    required this.selected,
    required this.pageStyle,
    required this.onTap,
  });

  final DayPlan plan;
  final String label;
  final bool selected;
  final VerdictStyle pageStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final own = VerdictStyle.of(plan.verdict);
    final start = plan.windowStart;
    final verdictName = switch (plan.verdict) {
      Verdict.go => 'vas-y',
      Verdict.maybe => 'jouable',
      Verdict.no => 'non',
    };
    return Semantics(
      button: true,
      selected: selected,
      label: '${dayLabel(plan.day)} : $verdictName'
          '${start == null ? '' : ', départ ${hourLabel(start)}'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(fontSize: 13, color: pageStyle.muted)),
            Text(
              '${plan.day.day}',
              style: TextStyle(
                fontFamily: display,
                fontWeight: FontWeight.w700,
                fontSize: 22,
                color: pageStyle.ink,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: own.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? pageStyle.ink : pageStyle.faint,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: Text(
                start == null ? '—' : '${start.hour} h',
                style: TextStyle(
                  fontFamily: display,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: own.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
