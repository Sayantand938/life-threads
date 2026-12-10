import '../config/app_config.dart';

/// Formatting shared by every bot: wall-clock local times, durations, money and
/// the labels written beside an entry. Lists are drawn by the widget layer from
/// a `ReplyList`, not padded into a string.
abstract final class BotText {
  static String two(int value) => value.toString().padLeft(2, '0');

  /// "09:30".
  static String clock(DateTime t) => '${two(t.hour)}:${two(t.minute)}';

  /// "2026-12-06".
  static String day(DateTime t) => '${t.year}-${two(t.month)}-${two(t.day)}';

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Start of the day containing [t], local time.
  static DateTime dayStart(DateTime t) => DateTime(t.year, t.month, t.day);

  /// "1h 05m" / "7m" — for prose.
  static String duration(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    return h == 0 ? '${m}m' : '${h}h ${two(m)}m';
  }

  /// "1:05" — for tables.
  static String durationShort(Duration d) =>
      '${d.inMinutes ~/ 60}:${two(d.inMinutes % 60)}';

  /// "₹12.50" from minor units, with a leading "-" for money going out.
  static String money(int minor) {
    final units = minor.abs();
    return '${minor < 0 ? '-' : ''}${AppConfig.currency}'
        '${units ~/ 100}.${two(units % 100)}';
  }

  /// " @work #focus", or empty when the entry carries no labels.
  static String marks(String? category, List<String> tags) {
    final all = [
      if (category case final name?) '@$name',
      for (final tag in tags) '#$tag',
    ];
    return all.isEmpty ? '' : ' ${all.join(' ')}';
  }
}
