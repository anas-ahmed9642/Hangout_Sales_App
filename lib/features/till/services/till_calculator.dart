import '../models/cash_movement.dart';
import '../models/expense_funding_source.dart';

class TillCalculation {
  final double expectedTill;
  final double accounted;
  final double bagBalance;
  final double onlineTotal;
  final double dueOutstanding;
  final double? variance;
  final bool bagNegativeBlocker;
  final bool expectedTillNegativeBlocker;

  const TillCalculation({
    required this.expectedTill,
    required this.accounted,
    required this.bagBalance,
    required this.onlineTotal,
    required this.dueOutstanding,
    required this.variance,
    required this.bagNegativeBlocker,
    required this.expectedTillNegativeBlocker,
  });
}

class TillCalculator {
  static const double moneyTolerance = 0.01;

  static TillCalculation calculate({
    required double openingTill,
    required double openingBag,
    double cashOrderPayments = 0,
    double onlineOrderPayments = 0,
    double dueSales = 0,
    double openingDueOutstanding = 0,
    double cashDueReceipts = 0,
    double onlineDueReceipts = 0,
    Map<ExpenseFundingSource, double> expenses = const {},
    List<CashMovement> movements = const [],
    double? countedCash,
  }) {
    final inputs = [
      openingTill,
      openingBag,
      cashOrderPayments,
      onlineOrderPayments,
      dueSales,
      openingDueOutstanding,
      cashDueReceipts,
      onlineDueReceipts,
      ...expenses.values,
    ];
    if (inputs.any((v) => !v.isFinite || v < 0)) {
      throw ArgumentError('Money inputs must be finite and non-negative');
    }
    if (countedCash != null && (!countedCash.isFinite || countedCash < 0)) {
      throw ArgumentError.value(
        countedCash,
        'countedCash',
        'Must be finite and non-negative',
      );
    }
    final dueAvailable = openingDueOutstanding + dueSales;
    final dueReceipts = cashDueReceipts + onlineDueReceipts;
    if (dueReceipts - dueAvailable > moneyTolerance) {
      throw ArgumentError('Due receipts exceed due sales');
    }
    for (final movement in movements) {
      if (!movement.amount.isFinite ||
          (movement.type == CashMovementType.adjustment
              ? movement.amount == 0
              : movement.amount <= 0)) {
        throw ArgumentError(
          'Movement amounts must be finite; non-adjustments must be non-negative',
        );
      }
    }
    final tillExpenses = expenses[ExpenseFundingSource.till] ?? 0;
    final bagExpenses = expenses[ExpenseFundingSource.bag] ?? 0;
    var till = openingTill + cashOrderPayments + cashDueReceipts - tillExpenses;
    var bag = openingBag - bagExpenses;
    for (final movement in movements) {
      switch (movement.type) {
        case CashMovementType.dump:
          till -= movement.amount;
          bag += movement.amount;
        case CashMovementType.restore:
          till += movement.amount;
          bag -= movement.amount;
        case CashMovementType.bagRestore:
          bag += movement.amount;
        case CashMovementType.adjustment:
          till += movement.amount;
      }
    }
    return TillCalculation(
      expectedTill: till,
      accounted: till + bag,
      bagBalance: bag,
      onlineTotal: onlineOrderPayments + onlineDueReceipts,
      dueOutstanding: (dueAvailable - dueReceipts).abs() <= moneyTolerance
          ? 0
          : dueAvailable - dueReceipts,
      variance: countedCash == null ? null : countedCash - till,
      bagNegativeBlocker: bag < 0,
      expectedTillNegativeBlocker: till < 0,
    );
  }
}
