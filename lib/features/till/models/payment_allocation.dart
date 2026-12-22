import 'payment_method.dart';

const double paymentMoneyTolerance = 0.01;

/// Receipt records add money; reversal records subtract it from the stated method.
/// Both are append-only. Reversals require a non-empty reason and cannot exceed
/// the earlier net receipts for their payment method or the order total.
enum PaymentAllocationKind { receipt, reversal }

/// An append-only record of money actually received for an order.
class PaymentAllocation {
  final String id;
  final PaymentMethod method;
  final double amount;
  final DateTime receivedAt;
  final String? tillSessionId;
  final String? note;
  final PaymentAllocationKind kind;
  final String? reason;

  PaymentAllocation({
    required this.id,
    required this.method,
    required this.amount,
    required this.receivedAt,
    this.tillSessionId,
    this.note,
    this.kind = PaymentAllocationKind.receipt,
    this.reason,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty');
    }
    if (method == PaymentMethod.due) {
      throw ArgumentError.value(
        method,
        'method',
        'Due is not a receipt method',
      );
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Must be finite and positive',
      );
    }
    if (kind == PaymentAllocationKind.reversal &&
        (reason == null || reason!.trim().isEmpty)) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Reversal reason is required',
      );
    }
    if (tillSessionId != null && tillSessionId!.trim().isEmpty) {
      throw ArgumentError.value(
        tillSessionId,
        'tillSessionId',
        'Must not be empty',
      );
    }
  }
}

enum AllocationPaymentStatus { unpaid, partiallyPaid, paid }

class PaymentAllocationSummary {
  final double orderTotal;
  final List<PaymentAllocation> allocations;
  final double paid;
  final double due;
  final double cashPaid;
  final double onlinePaid;
  final AllocationPaymentStatus status;

  PaymentAllocationSummary({
    required this.orderTotal,
    required List<PaymentAllocation> allocations,
  }) : allocations = List.unmodifiable(allocations),
       paid = _netPaid(allocations),
       due = _due(orderTotal, _netPaid(allocations)),
       cashPaid = allocations
           .where((a) => a.method == PaymentMethod.cash)
           .fold<double>(0, (sum, a) => sum + _signed(a)),
       onlinePaid = allocations
           .where((a) => a.method == PaymentMethod.online)
           .fold<double>(0, (sum, a) => sum + _signed(a)),
       status = orderTotal <= paymentMoneyTolerance
           ? AllocationPaymentStatus.paid
           : _netPaid(allocations) <= paymentMoneyTolerance
           ? AllocationPaymentStatus.unpaid
           : _netPaid(allocations) >= orderTotal - paymentMoneyTolerance
           ? AllocationPaymentStatus.paid
           : AllocationPaymentStatus.partiallyPaid {
    if (!orderTotal.isFinite || orderTotal < 0) {
      throw ArgumentError.value(
        orderTotal,
        'orderTotal',
        'Must be finite and non-negative',
      );
    }
    var received = 0.0;
    final byMethod = <PaymentMethod, double>{};
    for (final allocation in allocations) {
      final signed = _signed(allocation);
      final methodTotal = (byMethod[allocation.method] ?? 0) + signed;
      received += signed;
      if (methodTotal < -paymentMoneyTolerance ||
          received < -paymentMoneyTolerance) {
        throw ArgumentError('Reversals must not exceed prior receipts');
      }
      byMethod[allocation.method] = methodTotal;
    }
    if (received - orderTotal > paymentMoneyTolerance) {
      throw ArgumentError('Receipts must not exceed order total');
    }
  }

  static double _signed(PaymentAllocation a) =>
      a.kind == PaymentAllocationKind.reversal ? -a.amount : a.amount;
  static double _netPaid(List<PaymentAllocation> allocations) =>
      allocations.fold<double>(0, (sum, a) => sum + _signed(a));
  static double _due(double total, double paid) {
    final due = (total - paid).clamp(0, double.infinity).toDouble();
    return due <= paymentMoneyTolerance ? 0 : due;
  }
}
