import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_sales_app/features/till/models/cash_movement.dart';
import 'package:hangout_sales_app/features/till/models/dough_batch.dart';
import 'package:hangout_sales_app/features/till/models/expense_funding_source.dart';
import 'package:hangout_sales_app/features/till/models/payment_allocation.dart';
import 'package:hangout_sales_app/features/till/models/payment_method.dart';
import 'package:hangout_sales_app/features/till/models/till_session.dart';
import 'package:hangout_sales_app/features/orders/models/pizza_size.dart';
import 'package:hangout_sales_app/features/till/services/till_calculator.dart';

void main() {
  test('validates till models and exposes bag as default funding source', () {
    expect(defaultExpenseFundingSource, ExpenseFundingSource.bag);
    expect(
      () => DoughBatch(
        size: PizzaSize.large,
        quantity: 0,
        preparedAt: DateTime(2026),
      ),
      throwsArgumentError,
    );
    expect(
      () => TillSession(
        businessDate: DateTime(2026),
        openedAt: DateTime(2026),
        openingTill: -1,
        openingBag: 0,
      ),
      throwsArgumentError,
    );
    expect(
      TillSession(
        businessDate: DateTime(2026),
        openedAt: DateTime(2026),
        openingTill: 0,
        openingBag: 0,
        expectedTillAtClose: -2,
        bagAtClose: -3,
        varianceAtClose: -2,
      ).expectedTillAtClose,
      -2,
    );
    for (final value in [
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      expect(
        () => TillSession(
          businessDate: DateTime(2026),
          openedAt: DateTime(2026),
          openingTill: 0,
          openingBag: 0,
          expectedTillAtClose: value,
        ),
        throwsArgumentError,
      );
      expect(
        () => TillSession(
          businessDate: DateTime(2026),
          openedAt: DateTime(2026),
          openingTill: 0,
          openingBag: 0,
          countedTillAtClose: value,
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => TillSession(
        businessDate: DateTime(2026),
        openedAt: DateTime(2026),
        openingTill: 0,
        openingBag: 0,
        varianceAtClose: double.infinity,
      ),
      throwsArgumentError,
    );
  });
  group('payment allocations', () {
    test('supports split payments and derives status/due', () {
      final summary = PaymentAllocationSummary(
        orderTotal: 2000,
        allocations: [
          PaymentAllocation(method: PaymentMethod.cash, amount: 1200),
          PaymentAllocation(method: PaymentMethod.online, amount: 500),
          PaymentAllocation(method: PaymentMethod.due, amount: 300),
        ],
      );
      expect(summary.paid, 1700);
      expect(summary.cashPaid, 1200);
      expect(summary.onlinePaid, 500);
      expect(summary.due, 300);
      expect(summary.status, AllocationPaymentStatus.partiallyPaid);
    });
    test('rejects over-allocation and non-positive amounts', () {
      expect(
        () => PaymentAllocation(method: PaymentMethod.cash, amount: 0),
        throwsArgumentError,
      );
      for (final allocations in [
        <PaymentAllocation>[],
        [PaymentAllocation(method: PaymentMethod.cash, amount: 9)],
        [PaymentAllocation(method: PaymentMethod.cash, amount: 11)],
      ]) {
        expect(
          () => PaymentAllocationSummary(
            orderTotal: 10,
            allocations: allocations,
          ),
          throwsArgumentError,
        );
      }
    });
    test('handles zero, due, fully paid and decimal split totals', () {
      final zero = PaymentAllocationSummary(orderTotal: 0, allocations: []);
      expect(zero.status, AllocationPaymentStatus.paid);
      expect(zero.due, 0);
      final due = PaymentAllocationSummary(
        orderTotal: 10,
        allocations: [PaymentAllocation(method: PaymentMethod.due, amount: 10)],
      );
      expect(due.status, AllocationPaymentStatus.unpaid);
      final paid = PaymentAllocationSummary(
        orderTotal: 10,
        allocations: [
          PaymentAllocation(method: PaymentMethod.cash, amount: 10),
        ],
      );
      expect(paid.status, AllocationPaymentStatus.paid);
      final decimal = PaymentAllocationSummary(
        orderTotal: 0.3,
        allocations: [
          PaymentAllocation(method: PaymentMethod.cash, amount: 0.1),
          PaymentAllocation(method: PaymentMethod.online, amount: 0.2),
        ],
      );
      expect(decimal.due, 0);
      expect(decimal.status, AllocationPaymentStatus.paid);
      expect(
        () => PaymentAllocation(method: PaymentMethod.cash, amount: -1),
        throwsArgumentError,
      );
      expect(
        () => PaymentAllocationSummary(
          orderTotal: 10,
          allocations: [
            PaymentAllocation(method: PaymentMethod.cash, amount: 11),
          ],
        ),
        throwsArgumentError,
      );
    });
  });

  test('cash sale enters till; online and due do not', () {
    final r = TillCalculator.calculate(
      openingTill: 100,
      openingBag: 0,
      cashOrderPayments: 20,
      onlineOrderPayments: 30,
      dueSales: 40,
    );
    expect(r.expectedTill, 120);
    expect(r.onlineTotal, 30);
    expect(r.dueOutstanding, 40);
  });
  test('split due receipt enters only cash part into till', () {
    final r = TillCalculator.calculate(
      openingTill: 0,
      openingBag: 0,
      dueSales: 100,
      cashDueReceipts: 30,
      onlineDueReceipts: 20,
    );
    expect(r.expectedTill, 30);
    expect(r.onlineTotal, 20);
    expect(r.dueOutstanding, 50);
  });
  test(
    'prior day due receipts increase till and clear opening outstanding',
    () {
      final r = TillCalculator.calculate(
        openingTill: 0,
        openingBag: 0,
        openingDueOutstanding: 5000,
        cashDueReceipts: 5000,
      );
      expect(r.expectedTill, 5000);
      expect(r.dueOutstanding, 0);
    },
  );
  test('expenses follow funding source', () {
    final r = TillCalculator.calculate(
      openingTill: 100,
      openingBag: 80,
      expenses: {
        ExpenseFundingSource.till: 10,
        ExpenseFundingSource.bag: 20,
        ExpenseFundingSource.online: 30,
        ExpenseFundingSource.owner: 40,
      },
    );
    expect(r.expectedTill, 90);
    expect(r.bagBalance, 60);
  });
  test('dump, restore, bag restore, signed adjustment and variance', () {
    final r = TillCalculator.calculate(
      openingTill: 100,
      openingBag: 20,
      movements: [
        CashMovement(type: CashMovementType.dump, amount: 30),
        CashMovement(type: CashMovementType.restore, amount: 5),
        CashMovement(type: CashMovementType.bagRestore, amount: 7),
        CashMovement(type: CashMovementType.adjustment, amount: -2),
      ],
      countedCash: 73,
    );
    expect(r.expectedTill, 73);
    expect(r.accounted, 125);
    expect(r.bagBalance, 52);
    expect(r.variance, 0);
    expect(
      TillCalculator.calculate(
        openingTill: 10,
        openingBag: 0,
        movements: [CashMovement(type: CashMovementType.adjustment, amount: 2)],
      ).expectedTill,
      12,
    );
    expect(
      TillCalculator.calculate(
        openingTill: 10,
        openingBag: 0,
        countedCash: 12,
      ).variance,
      2,
    );
    expect(
      TillCalculator.calculate(
        openingTill: 10,
        openingBag: 0,
        countedCash: 8,
      ).variance,
      -2,
    );
  });
  test(
    'rejects receipts above opening dues and sales; validates movements',
    () {
      expect(
        () => TillCalculator.calculate(
          openingTill: 0,
          openingBag: 0,
          dueSales: 10,
          cashDueReceipts: 11,
        ),
        throwsArgumentError,
      );
      expect(
        () => TillCalculator.calculate(
          openingTill: 0,
          openingBag: 0,
          openingDueOutstanding: 10,
          cashDueReceipts: 11,
        ),
        throwsArgumentError,
      );
      for (final type in [
        CashMovementType.dump,
        CashMovementType.restore,
        CashMovementType.bagRestore,
      ]) {
        expect(() => CashMovement(type: type, amount: 0), throwsArgumentError);
      }
      expect(
        () => CashMovement(type: CashMovementType.adjustment, amount: 0),
        throwsArgumentError,
      );
    },
  );
  test('flags negative bag and rejects negative regular inputs', () {
    expect(
      TillCalculator.calculate(
        openingTill: 0,
        openingBag: 2,
        expenses: {ExpenseFundingSource.bag: 3},
      ).bagNegativeBlocker,
      isTrue,
    );
    expect(
      () => TillCalculator.calculate(openingTill: -1, openingBag: 0),
      throwsArgumentError,
    );
    for (final value in [
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      expect(
        () => TillCalculator.calculate(openingTill: value, openingBag: 0),
        throwsArgumentError,
      );
    }
  });
}
