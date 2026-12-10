/// Where an amount stops: ₹10,000,000,000 in minor units. Anything beyond it is
/// a typo, and multiplying it by 100 would overflow the int and wrap negative.
const _maxMinor = 1000000000000;

/// "12", "12.5", "12.50" as minor units (cents/paise); null for anything else,
/// for zero, and for more than [_maxMinor], so a misread amount is never
/// recorded.
int? parseAmount(String text) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final units = int.tryParse(match[1]!);
  // the ceiling is checked before the ×100, which would otherwise wrap
  if (units == null || units > _maxMinor ~/ 100) return null;
  final minor = units * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
  return minor == 0 || minor > _maxMinor ? null : minor;
}
