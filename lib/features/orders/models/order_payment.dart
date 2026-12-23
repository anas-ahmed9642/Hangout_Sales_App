import '../../till/models/payment_allocation.dart';
import '../../till/models/payment_method.dart';

enum ReceiptMethod { cash, online }

enum OrderReceiptKind { receipt, reversal }

class OrderReceipt {
  final String id;
  final double amount;
  final ReceiptMethod method;
  final DateTime receivedAt;
  final String? tillSessionId;
  final OrderReceiptKind kind;
  final String? reason;

  const OrderReceipt({
    required this.id,
    required this.amount,
    required this.method,
    required this.receivedAt,
    this.tillSessionId,
    this.kind = OrderReceiptKind.receipt,
    this.reason,
  });
}

enum DerivedPaymentStatus { unpaid, partiallyPaid, paid }

class OrderPaymentSummary {
  final double amountPaid;
  final double dueAmount;
  final double cashPaid;
  final double onlinePaid;
  final DerivedPaymentStatus status;
  final String storedPaymentStatus;

  const OrderPaymentSummary({
    required this.amountPaid,
    required this.dueAmount,
    required this.cashPaid,
    required this.onlinePaid,
    required this.status,
    required this.storedPaymentStatus,
  });
}

class OrderPaymentCalculator {
  static const tolerance = 0.01;

  static OrderPaymentSummary calculate({
    required double total,
    required List<OrderReceipt> receipts,
    required String legacyPaymentStatus,
  }) {
    if (!total.isFinite || total < 0) throw ArgumentError.value(total, 'total');
    final ids = <String>{};
    final allocations = <PaymentAllocation>[];
    for (final receipt in receipts) {
      if (receipt.id.trim().isEmpty) throw ArgumentError('Receipt id must not be empty.');
      if (!ids.add(receipt.id)) throw ArgumentError('Receipt ids must be unique.');
      if (receipt.tillSessionId != null && receipt.tillSessionId!.trim().isEmpty) {
        throw ArgumentError('Till session id must not be empty.');
      }
      if (!receipt.amount.isFinite || receipt.amount <= 0) throw ArgumentError('Receipt amount must be finite and positive.');
      if (receipt.kind == OrderReceiptKind.reversal && (receipt.reason?.trim().isEmpty ?? true)) {
        throw ArgumentError('A reversal reason is required.');
      }
      allocations.add(PaymentAllocation(id: receipt.id,
        method: receipt.method == ReceiptMethod.cash ? PaymentMethod.cash : PaymentMethod.online,
        amount: receipt.amount, receivedAt: receipt.receivedAt,
        tillSessionId: receipt.tillSessionId,
        kind: receipt.kind == OrderReceiptKind.receipt ? PaymentAllocationKind.receipt : PaymentAllocationKind.reversal,
        reason: receipt.reason));
    }
    final allocationSummary = PaymentAllocationSummary(orderTotal: total, allocations: allocations);
    if (receipts.isEmpty && legacyPaymentStatus == 'paid') {
      // Legacy paid orders have no receipt evidence. Treat the recorded total
      // as paid for the summary; payment method totals remain unknown (zero).
      return OrderPaymentSummary(amountPaid: total, dueAmount: 0, cashPaid: 0, onlinePaid: 0, status: DerivedPaymentStatus.paid, storedPaymentStatus: 'paid');
    }
    return OrderPaymentSummary(amountPaid: allocationSummary.paid, dueAmount: allocationSummary.due,
      cashPaid: allocationSummary.cashPaid, onlinePaid: allocationSummary.onlinePaid,
      status: switch (allocationSummary.status) {
        AllocationPaymentStatus.paid => DerivedPaymentStatus.paid,
        AllocationPaymentStatus.unpaid => DerivedPaymentStatus.unpaid,
        AllocationPaymentStatus.partiallyPaid => DerivedPaymentStatus.partiallyPaid,
      }, storedPaymentStatus: allocationSummary.status == AllocationPaymentStatus.paid ? 'paid' : 'unpaid');
  }

  static void validateTotalEdit(double total, List<OrderReceipt> receipts) {
    final paid = receipts.fold<double>(0, (sum, r) => sum + (r.kind == OrderReceiptKind.receipt ? r.amount : -r.amount));
    if (total + tolerance < paid) throw StateError('Order total cannot be below net receipts; reverse a receipt first.');
  }
}

