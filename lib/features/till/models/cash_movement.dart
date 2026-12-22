enum CashMovementType { dump, restore, bagRestore, adjustment }

class CashMovement {
  final String id;
  final String tillSessionId;
  final DateTime occurredAt;
  final CashMovementType type;
  final double amount;
  final String? reason;
  final String? actor;

  CashMovement({
    required this.id,
    required this.tillSessionId,
    required this.occurredAt,
    required this.type,
    required this.amount,
    this.reason,
    this.actor,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty');
    }
    if (tillSessionId.trim().isEmpty) {
      throw ArgumentError.value(
        tillSessionId,
        'tillSessionId',
        'Must not be empty',
      );
    }
    if (!amount.isFinite ||
        (type == CashMovementType.adjustment ? amount == 0 : amount <= 0)) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Invalid amount for movement type',
      );
    }
    if (type == CashMovementType.adjustment &&
        (reason == null || reason!.trim().isEmpty)) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Adjustment reason is required',
      );
    }
  }
}
