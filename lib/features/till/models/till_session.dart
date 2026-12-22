class TillSession {
  final String id;
  final DateTime businessDate;
  final DateTime openedAt;
  final DateTime? closedAt;
  final double openingTill;
  final double openingBag;
  final double? expectedTillAtClose;
  final double? countedTillAtClose;
  final double? varianceAtClose;
  final double? bagAtClose;
  final String? closingNote;

  TillSession({
    required this.id,
    required this.businessDate,
    required this.openedAt,
    this.closedAt,
    required this.openingTill,
    required this.openingBag,
    this.expectedTillAtClose,
    this.countedTillAtClose,
    this.varianceAtClose,
    this.bagAtClose,
    this.closingNote,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty');
    }
    for (final value in [openingTill, openingBag, countedTillAtClose]) {
      if (value != null && (!value.isFinite || value < 0)) {
        throw ArgumentError.value(
          value,
          'money',
          'Must be finite and non-negative',
        );
      }
    }
    for (final value in [expectedTillAtClose, bagAtClose]) {
      if (value != null && !value.isFinite) {
        throw ArgumentError.value(value, 'money', 'Must be finite');
      }
    }
    if (varianceAtClose != null && !varianceAtClose!.isFinite) {
      throw ArgumentError.value(
        varianceAtClose,
        'varianceAtClose',
        'Must be finite',
      );
    }
    final hasClosingFigures =
        expectedTillAtClose != null ||
        countedTillAtClose != null ||
        varianceAtClose != null ||
        bagAtClose != null;
    final hasCompleteClosingFigures =
        expectedTillAtClose != null &&
        countedTillAtClose != null &&
        varianceAtClose != null &&
        bagAtClose != null;
    if (closedAt == null && hasClosingFigures) {
      throw ArgumentError('Closing figures require closedAt');
    }
    if (closedAt != null && !hasCompleteClosingFigures) {
      throw ArgumentError('closedAt requires complete closing figures');
    }
  }
}
