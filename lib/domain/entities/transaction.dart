/// Which way money moved.
enum TransactionKind { income, expense }

/// One recorded movement. [amount] is always positive and in minor units
/// (cents/paise); [kind] says which way it went, so totals are a signed sum.
class Transaction {
  const Transaction({
    this.id,
    required this.kind,
    required this.amount,
    required this.label,
    required this.at,
    this.category,
    this.tags = const [],
  });

  /// Database row id; null for one that has not been stored.
  final int? id;
  final TransactionKind kind;
  final int amount;
  final String label;
  final DateTime at;

  /// `@category` name, when the entry has one.
  final String? category;

  /// `#tag` names, alphabetical.
  final List<String> tags;

  /// Negative for an expense.
  int get signedAmount => kind == TransactionKind.income ? amount : -amount;
}
