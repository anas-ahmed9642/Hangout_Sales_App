import 'package:flutter_test/flutter_test.dart';
import 'package:hangout_sales_app/features/orders/models/pizza_size.dart';
import 'package:hangout_sales_app/features/till/services/dough_calculator.dart';

void main() {
  test('calculates prepared, used, and remaining by size', () {
    final r = DoughCalculator.calculate(
      prepared: {
        PizzaSize.small: 8,
        PizzaSize.regular: 10,
        PizzaSize.large: 12,
      },
      used: {PizzaSize.small: 2, PizzaSize.regular: 3, PizzaSize.large: 4},
    );
    expect(r[PizzaSize.small]!.remaining, 6);
    expect(r[PizzaSize.regular]!.remaining, 7);
    expect(r[PizzaSize.large]!.remaining, 8);
    for (final size in PizzaSize.values) {
      expect(
        r[size]!.remaining,
        ({
              PizzaSize.small: 8,
              PizzaSize.regular: 10,
              PizzaSize.large: 12,
            }[size]!) -
            ({
              PizzaSize.small: 2,
              PizzaSize.regular: 3,
              PizzaSize.large: 4,
            }[size]!),
      );
    }
  });
  test('applies unset and size thresholds', () {
    final r = DoughCalculator.calculate(
      prepared: {PizzaSize.small: 1, PizzaSize.regular: 3, PizzaSize.large: 9},
      used: {},
    );
    expect(r[PizzaSize.large]!.level, DoughLevel.low);
    expect(r[PizzaSize.large]!.remaining, 9);
    expect(r[PizzaSize.small]!.remaining, 1);
    expect(r[PizzaSize.small]!.level, DoughLevel.critical);
    expect(r[PizzaSize.regular]!.level, DoughLevel.normal);
    final unset = DoughCalculator.calculate(prepared: {}, used: {});
    expect(unset[PizzaSize.large]!.remaining, isNull);
    expect(unset[PizzaSize.large]!.level, DoughLevel.unset);
    final overused = DoughCalculator.calculate(
      prepared: {},
      used: {PizzaSize.large: 2},
    );
    expect(overused[PizzaSize.large]!.remaining, -2);
    expect(overused[PizzaSize.large]!.level, DoughLevel.critical);
  });
  test('large thresholds are 4 critical, 5 and 9 low, 10 normal', () {
    for (final entry in {
      4: DoughLevel.critical,
      5: DoughLevel.low,
      9: DoughLevel.low,
      10: DoughLevel.normal,
    }.entries) {
      final r = DoughCalculator.calculate(
        prepared: {PizzaSize.large: entry.key},
        used: {},
      );
      expect(r[PizzaSize.large]!.level, entry.value);
    }
  });
  test('small and regular thresholds are 1 critical, 2 low, 3 normal', () {
    for (final size in [PizzaSize.small, PizzaSize.regular]) {
      for (final entry in {
        1: DoughLevel.critical,
        2: DoughLevel.low,
        3: DoughLevel.normal,
      }.entries) {
        final r = DoughCalculator.calculate(
          prepared: {size: entry.key},
          used: {},
        );
        expect(r[size]!.level, entry.value);
      }
    }
  });
  test('keeps negative remaining and marks critical', () {
    final r = DoughCalculator.calculate(
      prepared: {PizzaSize.regular: 2},
      used: {PizzaSize.regular: 4},
    );
    expect(r[PizzaSize.regular]!.remaining, -2);
    expect(r[PizzaSize.regular]!.level, DoughLevel.critical);
  });
  test('rejects negative prepared and used counts', () {
    expect(
      () =>
          DoughCalculator.calculate(prepared: {PizzaSize.small: -1}, used: {}),
      throwsArgumentError,
    );
    expect(
      () =>
          DoughCalculator.calculate(prepared: {}, used: {PizzaSize.small: -1}),
      throwsArgumentError,
    );
  });
}
