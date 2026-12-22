import 'payment_method.dart';

const double paymentMoneyTolerance = 0.01;

class PaymentAllocation {
  final PaymentMethod method;
  final double amount;

  PaymentAllocation({required this.method, required this.amount}) {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Must be finite and positive',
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
       paid = allocations
           .where((a) => a.method != PaymentMethod.due)
           .fold<double>(0, (sum, a) => sum + a.amount),
       due =
           (orderTotal -
                       allocations
                           .where((a) => a.method != PaymentMethod.due)
                           .fold<double>(0, (sum, a) => sum + a.amount))
                   .abs() <=
               paymentMoneyTolerance
           ? 0
           : orderTotal -
                 allocations
                     .where((a) => a.method != PaymentMethod.due)
                     .fold<double>(0, (sum, a) => sum + a.amount),
       cashPaid = allocations
           .where((a) => a.method == PaymentMethod.cash)
           .fold<double>(0, (sum, a) => sum + a.amount),
       onlinePaid = allocations
           .where((a) => a.method == PaymentMethod.online)
           .fold<double>(0, (sum, a) => sum + a.amount),
       status = orderTotal == 0
           ? AllocationPaymentStatus.paid
           : allocations
                     .where((a) => a.method != PaymentMethod.due)
                     .fold<double>(0, (sum, a) => sum + a.amount) <=
                 paymentMoneyTolerance
           ? AllocationPaymentStatus.unpaid
           : allocations
                     .where((a) => a.method != PaymentMethod.due)
                     .fold<double>(0, (sum, a) => sum + a.amount) >=
                 orderTotal - paymentMoneyTolerance
           ? AllocationPaymentStatus.paid
           : AllocationPaymentStatus.partiallyPaid {
    if (!orderTotal.isFinite || orderTotal < 0) {
      throw ArgumentError.value(
        orderTotal,
        'orderTotal',
        'Must be finite and non-negative',
      );
    }
    final allocated = allocations.fold<double>(0, (sum, a) => sum + a.amount);
    if ((allocated - orderTotal).abs() > paymentMoneyTolerance) {
      throw ArgumentError('Allocations must sum to order total');
    }
  }
}
