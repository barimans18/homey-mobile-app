import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/finance_repository.dart';
import 'finance_state.dart';

class FinanceCubit extends Cubit<FinanceState> {
  final FinanceRepository _financeRepository;
  StreamSubscription<List<TransactionEntity>>? _subscription;

  FinanceCubit({required FinanceRepository financeRepository})
      : _financeRepository = financeRepository,
        super(const FinanceInitial());

  void watchFamilyTransactions(String familyId) {
    emit(const FinanceLoading());
    _subscription?.cancel();

    _subscription = _financeRepository.watchFamilyTransactions(familyId).listen(
      (transactions) {
        final currentFilter = (state is FinanceLoaded)
            ? (state as FinanceLoaded).activeFilter
            : 'all';
        final currentPaymentFilter = (state is FinanceLoaded)
            ? (state as FinanceLoaded).paymentMethodFilter
            : 'all';
        final currentMonth = (state is FinanceLoaded)
            ? (state as FinanceLoaded).selectedMonth
            : DateTime(DateTime.now().year, DateTime.now().month);

        emit(FinanceLoaded(
          transactions: transactions,
          activeFilter: currentFilter,
          paymentMethodFilter: currentPaymentFilter,
          selectedMonth: currentMonth,
        ));
      },
      onError: (error) {
        emit(FinanceError('Gagal memuat catatan keuangan: $error'));
      },
    );
  }

  /// Ubah filter tipe transaksi ('all', 'expense', 'income')
  void setFilter(String filter) {
    if (state is FinanceLoaded) {
      emit((state as FinanceLoaded).copyWith(activeFilter: filter));
    }
  }

  /// Ubah filter metode bayar ('all', 'cash', 'cashless')
  void setPaymentMethodFilter(String paymentMethod) {
    if (state is FinanceLoaded) {
      emit(
        (state as FinanceLoaded).copyWith(paymentMethodFilter: paymentMethod),
      );
    }
  }

  /// Pilih bulan tertentu untuk filter buku kas
  void setMonth(DateTime month) {
    if (state is FinanceLoaded) {
      emit((state as FinanceLoaded).copyWith(
        selectedMonth: DateTime(month.year, month.month),
      ));
    }
  }

  /// Navigasi ke bulan sebelumnya (-1) atau selanjutnya (+1)
  void changeMonth(int offset) {
    if (state is FinanceLoaded) {
      final current = (state as FinanceLoaded).selectedMonth;
      emit((state as FinanceLoaded).copyWith(
        selectedMonth: HomeyFormatters.addMonths(current, offset),
      ));
    }
  }

  /// Reset filter ke bulan saat ini
  void resetToCurrentMonth() {
    final now = DateTime.now();
    setMonth(DateTime(now.year, now.month));
  }

  Future<void> addTransaction(TransactionEntity transaction) async {
    final currentState = state;
    if (currentState is FinanceLoaded) {
      final updatedList = [transaction, ...currentState.transactions];
      emit(currentState.copyWith(transactions: updatedList));
    }
    try {
      await _financeRepository.createTransaction(transaction);
    } catch (e) {
      emit(currentState);
      emit(FinanceError('Gagal menyimpan transaksi: $e'));
    }
  }

  Future<void> deleteTransaction(String transactionId) async {
    final currentState = state;
    if (currentState is FinanceLoaded) {
      final updatedList = currentState.transactions
          .where((t) => t.id != transactionId)
          .toList();
      emit(currentState.copyWith(transactions: updatedList));
    }
    try {
      await _financeRepository.deleteTransaction(transactionId);
    } catch (e) {
      emit(currentState);
      emit(FinanceError('Gagal menghapus transaksi: $e'));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
