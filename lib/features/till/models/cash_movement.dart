enum CashMovementType { dump, restore, bagRestore, adjustment }

class CashMovement {
  final CashMovementType type;
  final double amount;
  CashMovement({required this.type, required this.amount}) {
    if (!amount.isFinite ||
        (type == CashMovementType.adjustment ? amount == 0 : amount <= 0)) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Invalid amount for movement type',
      );
    }
  }
}
