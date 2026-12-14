import '../../core/models/finance_models.dart';
import '../../domain/transaction_filter.dart';
import 'app_state_store.dart';

abstract class TransactionRepository {
  List<BankTransaction> visible();

  List<BankTransaction> search(TransactionQuery query, DateTime now);

  BankTransaction? findById(String id);
}

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl(this._store);

  final AppStateStore _store;

  @override
  List<BankTransaction> visible() => _store.current.visibleTransactions;

  @override
  List<BankTransaction> search(TransactionQuery query, DateTime now) {
    return TransactionFilter.apply(
      _store.current.visibleTransactions,
      query,
      now,
    );
  }

  @override
  BankTransaction? findById(String id) {
    for (final transaction in _store.current.transactions) {
      if (transaction.id == id) return transaction;
    }
    return null;
  }
}
