import 'dart:math';

/// Utility untuk menghasilkan SOS ID unik dengan format:
/// PL-{YYYYMMDD}-{RANDOM4HEX}
/// Contoh: PL-20260813-A7F3
class SosIdGenerator {
  SosIdGenerator._();

  static final Random _random = Random.secure();

  static String generate() {
    final now = DateTime.now();
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final randomPart = _generateRandomHex(4);
    return 'PL-$datePart-$randomPart';
  }

  static String _generateRandomHex(int length) {
    const chars = 'ABCDEF0123456789';
    return List.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }
}
