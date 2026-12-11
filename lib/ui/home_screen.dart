import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../background/background_refresh.dart';
import '../background/ride_notification.dart';
import '../home_controller.dart';
import '../logic/ride_advisor.dart';
import '../logic/weather_codes.dart';
import '../theme.dart';
import 'french.dart';
import 'settings_sheet.dart';
import 'stage_profile.dart';
import 'week_strip.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final HomeController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  HomeController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.init().then((_) => _setUpBackground(askPermission: c.settings.notify));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// En revenant sur l'app, on rafraîchit si la prévision date un peu.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final f = c.forecast;
    if (state == AppLifecycleState.resumed &&
        (f == null || c.now.difference(f.fetchedAt).inMinutes >= 30)) {
      c.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final plan = c.plan;
        final style = VerdictStyle.of(plan?.verdict);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: style.brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: AnimatedContainer(
            duration: MediaQuery.of(context).disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: Curves.easeOut,
            color: style.background,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        color: Palette.asphalt,
                        backgroundColor: Palette.jersey,
                        onRefresh: c.refresh,
                        child: DayView(
                          controller: c,
                          plan: plan,
                          style: style,
                          onOpenSettings: _openSettings,
                        ),
                      ),
                    ),
                    // Fixée en bas : elle ne bouge pas quand on change de jour.
                    if (plan != null)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: style.faint)),
                        ),
                        child: WeekStrip(
                          plans: c.plans,
                          selected: c.dayOffset,
                          style: style,
                          onSelect: c.showDay,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSettings() async {
    final updated = await showSettingsSheet(context, c.settings);
    if (updated == null) return;
    final turnedOn = updated.notify && !c.settings.notify;
    await c.updateSettings(updated);
    if (turnedOn) await _setUpBackground(askPermission: true);
  }

  /// Programme la mise à jour horaire (widget et notification).
  Future<void> _setUpBackground({required bool askPermission}) async {
    try {
      if (askPermission) await RideNotification.askPermission();
      await BackgroundRefresh.schedule();
    } catch (_) {
      // Sans tâche de fond, l'app reste utilisable.
    }
  }
}

class DayView extends StatelessWidget {
  const DayView({
    super.key,
    required this.controller,
    required this.plan,
    required this.style,
    required this.onOpenSettings,
  });

  final HomeController controller;
  final DayPlan? plan;
  final VerdictStyle style;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final plan = this.plan;
    final ink = style.ink;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        _TopBar(
          place: c.place?.name ?? 'Près de chez toi',
          approximate: c.place != null && !c.place!.fromDevice,
          loading: c.loading,
          bike: c.settings.bike.label,
          style: style,
          onOpenSettings: onOpenSettings,
        ),
        const SizedBox(height: 28),
        if (plan == null)
          _Empty(style: style, loading: c.loading, problem: c.problem)
        else ...[
          Text(
            _dayTitle(plan.day, c.dayOffset),
            style: TextStyle(fontSize: 17, color: style.muted),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              VerdictStyle.of(plan.verdict).word,
              style: TextStyle(
                fontFamily: display,
                fontWeight: FontWeight.w900,
                fontSize: 112,
                height: 0.92,
                letterSpacing: -1.5,
                color: ink,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _windowSentence(plan, c.dayOffset),
            style: TextStyle(
              fontSize: 21,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: ink,
            ),
          ),
          const SizedBox(height: 28),
          StageProfile(plan: plan, style: style, now: c.now),
          const SizedBox(height: 28),
          if (plan.conditions != null)
            _ConditionsGrid(plan: plan, style: style),
          if (plan.reasons.isNotEmpty) ...[
            const SizedBox(height: 24),
            for (final r in plan.reasons) _Line(text: r, style: style),
          ],
          if (plan.tips.isNotEmpty) ...[
            const SizedBox(height: 28),
            _SectionTitle('Avant de partir', style: style),
            const SizedBox(height: 8),
            for (final tip in plan.tips) _TipRow(tip: tip, style: style),
          ],
          if (c.problem != null) ...[
            const SizedBox(height: 20),
            Text(c.problem!, style: TextStyle(fontSize: 15, color: ink)),
          ],
          const SizedBox(height: 24),
          Text(
            'Prévisions Open-Meteo, mises à jour à ${hourLabel(c.forecast!.fetchedAt)}.',
            style: TextStyle(fontSize: 13, color: style.muted),
          ),
        ],
      ],
    );
  }

  static String _dayTitle(DateTime day, int offset) => switch (offset) {
        0 => 'Aujourd’hui, ${dayLabel(day)}',
        1 => 'Demain, ${dayLabel(day)}',
        _ => capitalizedDayLabel(day),
      };

  static String _windowSentence(DayPlan plan, int offset) {
    if (plan.window == null) {
      if (!plan.hasRideableHours) return 'La journée de vélo est terminée.';
      return offset == 0
          ? 'Aucun créneau assez long d’ici la nuit.'
          : 'Aucun créneau assez long ce jour-là.';
    }
    final from = hourLabel(plan.windowStart!);
    final to = hourLabel(plan.windowEnd!);
    return switch (plan.verdict) {
      Verdict.go => 'Le meilleur moment : de $from à $to.',
      Verdict.maybe => 'Le moins pire : de $from à $to.',
      Verdict.no => 'Même le meilleur créneau, de $from à $to, reste limite.',
    };
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.place,
    required this.approximate,
    required this.loading,
    required this.bike,
    required this.style,
    required this.onOpenSettings,
  });

  final String place;
  final bool approximate;
  final bool loading;
  final String bike;
  final VerdictStyle style;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(approximate ? Icons.location_off_outlined : Icons.place_outlined,
            size: 20, color: style.ink),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            approximate ? '$place (position non à jour)' : place,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 17,
              color: style.ink,
            ),
          ),
        ),
        if (loading) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: style.ink),
          ),
        ],
        const Spacer(),
        TextButton.icon(
          onPressed: onOpenSettings,
          style: TextButton.styleFrom(foregroundColor: style.ink),
          icon: const Icon(Icons.tune, size: 20),
          label: Text(bike,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {required this.style});
  final String text;
  final VerdictStyle style;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            fontFamily: display,
            fontWeight: FontWeight.w800,
            fontSize: 28,
            height: 1,
            color: style.ink,
          ),
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line({required this.text, required this.style});
  final String text;
  final VerdictStyle style;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 9, right: 10),
              child: Container(width: 10, height: 2, color: style.ink),
            ),
            Expanded(
              child: Text(text,
                  style:
                      TextStyle(fontSize: 17, color: style.ink, height: 1.35)),
            ),
          ],
        ),
      );
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.tip, required this.style});
  final Tip tip;
  final VerdictStyle style;

  static IconData _icon(TipKind k) => switch (k) {
        TipKind.outfit => Icons.checkroom,
        TipKind.wind => Icons.explore_outlined,
        TipKind.light => Icons.flashlight_on_outlined,
        TipKind.mud => Icons.terrain,
        TipKind.pollen => Icons.local_florist_outlined,
      };

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon(tip.kind), size: 22, color: style.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Text(tip.text,
                  style:
                      TextStyle(fontSize: 17, height: 1.35, color: style.ink)),
            ),
          ],
        ),
      );
}

class _ConditionsGrid extends StatelessWidget {
  const _ConditionsGrid({required this.plan, required this.style});

  final DayPlan plan;
  final VerdictStyle style;

  static String _airLabel(int aqi) {
    if (aqi < 20) return 'Bon';
    if (aqi < 40) return 'Correct';
    if (aqi < 60) return 'Moyen';
    if (aqi < 80) return 'Dégradé';
    return 'Mauvais';
  }

  @override
  Widget build(BuildContext context) {
    final k = plan.conditions!;
    final temp = k.tempMin.round() == k.tempMax.round()
        ? '${k.tempMax.round()}°'
        : '${k.tempMin.round()}–${k.tempMax.round()}°';
    final rain = k.rainTotal < 0.1 ? '0 mm' : '${decimal(k.rainTotal)} mm';
    final sunset = plan.sunset;
    final cells = [
      _Figure(temp, 'ressenti ${k.feelsMin.round()}° au plus froid', style),
      _Figure('${k.windMax.round()} km/h',
          '${windFrom(k.windDirection)}, rafales ${k.gustMax.round()}', style),
      _Figure(rain, 'risque d’averse ${k.rainChanceMax} %', style),
      _Figure(WeatherCodes.label(k.weatherCode), 'le ciel', style,
          icon: WeatherCodes.icon(k.weatherCode)),
      _Figure(sunset == null ? '—' : hourLabel(sunset), 'coucher du soleil',
          style),
      _Figure(
        k.aqiMax == null ? '—' : _airLabel(k.aqiMax!),
        k.aqiMax == null
            ? 'qualité de l’air indisponible'
            : 'qualité de l’air, indice ${k.aqiMax}',
        style,
      ),
    ];
    final line = BorderSide(color: style.faint, width: 1);
    return Container(
      decoration: BoxDecoration(border: Border(top: line)),
      child: Column(
        children: [
          for (var row = 0; row < cells.length ~/ 2; row++)
            Container(
              decoration: BoxDecoration(border: Border(bottom: line)),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cells[row * 2]),
                    VerticalDivider(width: 1, thickness: 1, color: style.faint),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: cells[row * 2 + 1],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.value, this.caption, this.style, {this.icon});

  final String value;
  final String caption;
  final VerdictStyle style;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: style.ink),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: display,
                    fontWeight: FontWeight.w700,
                    fontSize: icon == null ? 34 : 24,
                    height: 1.15,
                    color: style.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(caption, style: TextStyle(fontSize: 14, color: style.muted)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(
      {required this.style, required this.loading, required this.problem});

  final VerdictStyle style;
  final bool loading;
  final String? problem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loading ? 'On regarde le ciel…' : 'Pas de prévision.',
            style: TextStyle(
              fontFamily: display,
              fontWeight: FontWeight.w900,
              fontSize: 64,
              height: 0.95,
              color: style.ink,
            ),
          ),
          if (!loading && problem != null) ...[
            const SizedBox(height: 16),
            Text(problem!, style: TextStyle(fontSize: 18, color: style.ink)),
          ],
        ],
      ),
    );
  }
}
