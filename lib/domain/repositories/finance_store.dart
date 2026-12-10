import '../entities/transaction.dart';

/// Money movements, in the sessions' database so `#tag` and `@category` mean
/// the same thing in every thread. Amounts are integer minor units.
abstract class FinanceStore {
  /// The row an entry lands in when it carries no category.
  static const uncategorised = '—';

  Transaction add(
    TransactionKind kind,
    int amount,
    String label,
    DateTime at, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  Transaction? find(int id);

  /// Replaces an entry's kind, amount, label and marks. The date stays.
  void update(
    int id,
    TransactionKind kind,
    int amount,
    String label, {
    int? categoryId,
    List<int> tagIds = const [],
  });

  void remove(int id);

  /// Everything dated inside [from, to), oldest first.
  List<Transaction> between(DateTime from, DateTime to);

  /// Money per category and kind inside [from, to), for `/summary`.
  List<({String category, TransactionKind kind, int minor})> totals(
    DateTime from,
    DateTime to,
  );
}
