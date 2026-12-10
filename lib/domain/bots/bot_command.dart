/// One slash command. The manifest is the single source of truth: it drives
/// dispatch, `/help`, the suggestions while typing and the unknown-command
/// reply, so they cannot drift.
class BotCommand {
  const BotCommand(this.name, this.usage, this.help);

  /// Without the slash, e.g. `start`.
  final String name;

  /// How to call it, e.g. `/start <label>`.
  final String usage;

  /// One line for `/help` and for the suggestion list.
  final String help;
}
