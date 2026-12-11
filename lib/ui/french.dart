const _weekdays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// « jeudi 10 décembre »
String dayLabel(DateTime d) =>
    '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

/// « 14 h » ou « 14 h 30 »
String hourLabel(DateTime d) =>
    d.minute == 0 ? '${d.hour} h' : '${d.hour} h ${d.minute.toString().padLeft(2, '0')}';

/// « 3,5 »
String decimal(double v, [int digits = 1]) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

/// « ven. »
String shortWeekday(DateTime d) => '${_weekdays[d.weekday - 1].substring(0, 3)}.';

/// « Samedi 13 décembre »
String capitalizedDayLabel(DateTime d) {
  final s = dayLabel(d);
  return s[0].toUpperCase() + s.substring(1);
}
