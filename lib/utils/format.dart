/// Flag emoji from a 2-letter ISO country code ("SG" -> 🇸🇬).
String flagEmoji(String countryCode) {
  final cc = countryCode.trim().toUpperCase();
  if (cc.length != 2 || !RegExp(r'^[A-Z]{2}$').hasMatch(cc)) return '🌐';
  return String.fromCharCodes(
      cc.codeUnits.map((c) => 0x1F1E6 + (c - 65)).toList());
}

/// 12345 -> "12.1 KB/s"
String formatSpeed(int bytesPerSecond) => '${formatBytes(bytesPerSecond)}/s';

String formatBytes(int bytes) {
  if (bytes < 0) bytes = 0;
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  double v = bytes.toDouble();
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return i == 0 ? '${v.toInt()} ${units[i]}' : '${v.toStringAsFixed(1)} ${units[i]}';
}
