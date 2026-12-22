import '../../orders/models/pizza_size.dart';

enum DoughLevel { unset, normal, low, critical }

class DoughBalance {
  final PizzaSize size;
  final int prepared;
  final int used;
  final int? remaining;
  final DoughLevel level;

  const DoughBalance({
    required this.size,
    required this.prepared,
    required this.used,
    required this.remaining,
    required this.level,
  });
}

class DoughCalculator {
  static Map<PizzaSize, DoughBalance> calculate({
    required Map<PizzaSize, int> prepared,
    required Map<PizzaSize, int> used,
  }) {
    if (prepared.values.any((v) => v < 0) || used.values.any((v) => v < 0)) {
      throw ArgumentError('Prepared and used counts must be non-negative');
    }
    return Map.unmodifiable({
      for (final size in PizzaSize.values)
        size: _balance(size, prepared[size] ?? 0, used[size] ?? 0),
    });
  }

  static DoughBalance _balance(PizzaSize size, int prepared, int used) {
    if (prepared == 0) {
      if (used > 0) {
        return DoughBalance(
          size: size,
          prepared: 0,
          used: used,
          remaining: -used,
          level: DoughLevel.critical,
        );
      }
      return DoughBalance(
        size: size,
        prepared: 0,
        used: used,
        remaining: null,
        level: DoughLevel.unset,
      );
    }
    final remaining = prepared - used;
    final critical =
        remaining < 0 ||
        (size == PizzaSize.large ? remaining < 5 : remaining <= 1);
    final low = size == PizzaSize.large ? remaining < 10 : remaining == 2;
    return DoughBalance(
      size: size,
      prepared: prepared,
      used: used,
      remaining: remaining,
      level: critical
          ? DoughLevel.critical
          : low
          ? DoughLevel.low
          : DoughLevel.normal,
    );
  }
}
