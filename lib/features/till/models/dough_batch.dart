import '../../orders/models/pizza_size.dart';

class DoughBatch {
  final PizzaSize size;
  final int quantity;
  final DateTime preparedAt;
  final String? note;

  DoughBatch({
    required this.size,
    required this.quantity,
    required this.preparedAt,
    this.note,
  }) {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive');
    }
  }
}
