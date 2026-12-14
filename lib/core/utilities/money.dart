/// Formats integer minor units so currency math never uses binary floating point.
String formatMoney(
  int minorUnits, {
  bool showSign = false,
  String symbol = r'$',
}) {
  final negative = minorUnits < 0;
  final absolute = minorUnits.abs();
  final whole = absolute ~/ 100;
  final cents = (absolute % 100).toString().padLeft(2, '0');
  final body = '$symbol${_groupThousands(whole)}.$cents';
  if (negative) return '-$body';
  if (showSign && minorUnits > 0) return '+$body';
  return body;
}

String formatMoneyCompact(int minorUnits) => formatMoney(minorUnits);

String _groupThousands(int value) {
  final text = value.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < text.length; index++) {
    if (index > 0 && (text.length - index) % 3 == 0) buffer.write(',');
    buffer.write(text[index]);
  }
  return buffer.toString();
}
