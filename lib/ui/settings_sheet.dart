import 'package:material_ui/material_ui.dart';

import '../models/ride_settings.dart';
import '../theme.dart';

/// Tes seuils. Le verdict se recalcule dès qu'on ferme la feuille.
Future<RideSettings?> showSettingsSheet(
    BuildContext context, RideSettings current) {
  return showModalBottomSheet<RideSettings>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF7F6F2),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _SettingsSheet(initial: current),
  );
}

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({required this.initial});
  final RideSettings initial;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late RideSettings s = widget.initial;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Palette.asphalt.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Tes conditions',
              style: TextStyle(
                fontFamily: display,
                fontWeight: FontWeight.w800,
                fontSize: 32,
                height: 1,
                color: Palette.asphalt,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Le verdict s’adapte à ce que tu supportes.',
              style: TextStyle(
                fontSize: 15,
                color: Palette.asphalt.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Ton vélo',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Palette.asphalt),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<Bike>(
                segments: [
                  for (final b in Bike.values)
                    ButtonSegment(value: b, label: Text(b.label)),
                ],
                selected: {s.bike},
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: Palette.asphalt,
                  selectedForegroundColor: Palette.jersey,
                  foregroundColor: Palette.asphalt,
                ),
                onSelectionChanged: (v) =>
                    setState(() => s = s.copyWith(bike: v.first)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _bikeHint(s.bike),
              style: TextStyle(
                  fontSize: 14, color: Palette.asphalt.withValues(alpha: 0.65)),
            ),
            _SliderRow(
              title: 'Ressenti minimum',
              value: '${s.minTemp.round()}°',
              slider: Slider(
                value: s.minTemp,
                min: -5,
                max: 15,
                divisions: 20,
                label: '${s.minTemp.round()}°',
                onChanged: (v) => setState(() => s = s.copyWith(minTemp: v)),
              ),
            ),
            _SliderRow(
              title: 'Vent maximum',
              value: '${s.maxWind.round()} km/h',
              slider: Slider(
                value: s.maxWind,
                min: 10,
                max: 45,
                divisions: 7,
                label: '${s.maxWind.round()} km/h',
                onChanged: (v) => setState(() => s = s.copyWith(maxWind: v)),
              ),
            ),
            _SliderRow(
              title: 'Durée de ta sortie',
              value: '${s.minHours} h',
              slider: Slider(
                value: s.minHours.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: '${s.minHours} h',
                onChanged: (v) =>
                    setState(() => s = s.copyWith(minHours: v.round())),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'La bruine ne me dérange pas',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Palette.asphalt),
              ),
              value: s.drizzleOk,
              onChanged: (v) => setState(() => s = s.copyWith(drizzleOk: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Me prévenir quand c’est le moment',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Palette.asphalt),
              ),
              subtitle: Text(
                'Une notification par jour au plus, même app fermée.',
                style: TextStyle(color: Palette.asphalt.withValues(alpha: 0.65)),
              ),
              value: s.notify,
              onChanged: (v) => setState(() => s = s.copyWith(notify: v)),
            ),
            if (s.notify)
              _SliderRow(
                title: 'Pas avant',
                value: '${s.notifyFromHour} h',
                slider: Slider(
                  value: s.notifyFromHour.toDouble(),
                  min: 6,
                  max: 12,
                  divisions: 6,
                  label: '${s.notifyFromHour} h',
                  onChanged: (v) => setState(
                      () => s = s.copyWith(notifyFromHour: v.round())),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () =>
                      setState(() => s = RideSettings.defaults),
                  style: TextButton.styleFrom(foregroundColor: Palette.asphalt),
                  child: const Text('Valeurs par défaut'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(s),
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.asphalt,
                    foregroundColor: Palette.jersey,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  child: const Text('Enregistrer'),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

String _bikeHint(Bike bike) => switch (bike) {
      Bike.gravel => 'La boue après la pluie compte dans le verdict.',
      Bike.road => 'Plus exigeant sur le vent et la chaussée mouillée.',
      Bike.city => 'Un peu plus tolérant au vent, la boue ne compte pas.',
    };

class _SliderRow extends StatelessWidget {
  const _SliderRow(
      {required this.title, required this.value, required this.slider});

  final String title;
  final String value;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Palette.asphalt),
              ),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: display,
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  color: Palette.asphalt,
                ),
              ),
            ],
          ),
          slider,
        ],
      ),
    );
  }
}
