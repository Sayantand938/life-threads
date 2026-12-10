/// The symbol a bot puts beside a reply, instead of a character in the text.
///
/// A domain name, not a glyph: the UI layer translates each value to the
/// [IconData] it draws (see `AppIcons.reply`), so the domain stays free of
/// Flutter types.
enum ReplyIcon {
  ai,
  start,
  stop,
  discard,
  status,
  income,
  expense,
  add,
  edit,
  done,
  undo,
  reopen,
  undone,
}
