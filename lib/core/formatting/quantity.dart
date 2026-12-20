/// Formats an ingredient quantity such as `150 g`, `2` or `to taste`.
///
/// Whole numbers are shown without decimals and other numbers with at most
/// two. A missing [amount] leaves only the [unit], which then describes the
/// quantity in words.
String formatQuantity(double? amount, String unit) {
  if (amount == null) {
    return unit;
  }
  final number = amount == amount.roundToDouble()
      ? amount.toInt().toString()
      : amount.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return unit.isEmpty ? number : '$number $unit';
}
