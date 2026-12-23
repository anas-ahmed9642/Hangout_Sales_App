import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_sales_app/features/orders/models/order_payment.dart';

OrderReceipt receipt(String id, double amount, ReceiptMethod method,
        {OrderReceiptKind kind = OrderReceiptKind.receipt, String? reason}) =>
    OrderReceipt(id: id, amount: amount, method: method,
        receivedAt: DateTime(2026, 12, 23), kind: kind, reason: reason);

void main() {
  group('order payment capture', () {
    test('part payment derives 300 due and remains stored unpaid', () {
      final s = OrderPaymentCalculator.calculate(total: 2000, receipts: [
        receipt('c', 1200, ReceiptMethod.cash),
        receipt('o', 500, ReceiptMethod.online),
      ], legacyPaymentStatus: 'unpaid');
      expect(s.amountPaid, 1700);
      expect(s.dueAmount, 300);
      expect(s.status, DerivedPaymentStatus.partiallyPaid);
      expect(s.storedPaymentStatus, 'unpaid');
    });

    test('later receipt closes due and preserves receipt history', () {
      final receipts = [receipt('c', 1200, ReceiptMethod.cash), receipt('o', 500, ReceiptMethod.online)];
      final updated = [...receipts, receipt('c2', 300, ReceiptMethod.cash)];
      expect(updated.length, 3);
      final s = OrderPaymentCalculator.calculate(total: 2000, receipts: updated, legacyPaymentStatus: 'unpaid');
      expect(s.dueAmount, 0);
      expect(s.storedPaymentStatus, 'paid');
    });

    test('legacy paid has unknown method; unpaid and missing status use total due', () {
      final paid = OrderPaymentCalculator.calculate(total: 100, receipts: const [], legacyPaymentStatus: 'paid');
      expect([paid.amountPaid, paid.dueAmount, paid.cashPaid, paid.onlinePaid], [100, 0, 0, 0]);
      expect(OrderPaymentCalculator.calculate(total: 100, receipts: const [], legacyPaymentStatus: 'unpaid').dueAmount, 100);
      expect(OrderPaymentCalculator.calculate(total: 100, receipts: const [], legacyPaymentStatus: 'unpaid').storedPaymentStatus, 'unpaid');
    });

    test('over receipt throws and tolerance snaps due to zero', () {
      expect(() => OrderPaymentCalculator.calculate(total: 100, receipts: [receipt('x', 100.02, ReceiptMethod.cash)], legacyPaymentStatus: 'unpaid'), throwsArgumentError);
      expect(OrderPaymentCalculator.calculate(total: 100, receipts: [receipt('x', 99.995, ReceiptMethod.cash)], legacyPaymentStatus: 'unpaid').dueAmount, 0);
    });

    test('reversal requires reason, cannot exceed method net, and restores due', () {
      expect(() => OrderPaymentCalculator.calculate(total: 100, receipts: [receipt('r', 10, ReceiptMethod.cash, kind: OrderReceiptKind.reversal)], legacyPaymentStatus: 'unpaid'), throwsArgumentError);
      expect(() => OrderPaymentCalculator.calculate(total: 100, receipts: [receipt('r', 10, ReceiptMethod.cash, kind: OrderReceiptKind.reversal, reason: 'mistake')], legacyPaymentStatus: 'unpaid'), throwsArgumentError);
      final s = OrderPaymentCalculator.calculate(total: 100, receipts: [receipt('c', 80, ReceiptMethod.cash), receipt('r', 30, ReceiptMethod.cash, kind: OrderReceiptKind.reversal, reason: 'mistake')], legacyPaymentStatus: 'unpaid');
      expect(s.dueAmount, 50);
    });

    test('editing total below receipts is blocked', () {
      expect(() => OrderPaymentCalculator.validateTotalEdit(50, [receipt('c', 60, ReceiptMethod.cash)]), throwsStateError);
    });
  });
}
