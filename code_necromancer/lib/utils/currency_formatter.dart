/// Helper pemformatan mata uang Rupiah (IDR) sesuai Modul 12 (hal. 50).
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Mengubah string harga (misal "2500000", "Rp 2.500.000", "Gratis")
  /// menjadi format IDR standar (misal "Rp 2.500.000").
  static String formatIdr(String rawPrice) {
    final trimmed = rawPrice.trim();
    if (trimmed.isEmpty) return 'Rp 0';
    if (trimmed.toLowerCase().contains('gratis')) return 'Gratis';

    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return trimmed;

    final amount = int.tryParse(digitsOnly);
    if (amount == null) return trimmed;
    return formatAmount(amount);
  }

  /// Memformat bilangan bulat menjadi format mata uang Rupiah (misal "Rp 2.500.000").
  static String formatAmount(int amount) {
    if (amount <= 0) return 'Rp 0';
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp $buffer';
  }

  /// Mengekstrak nilai angka integer dari string harga IDR (misal "Rp 2.500.000" -> 2500000).
  static int parseAmount(String rawPrice) {
    final lower = rawPrice.toLowerCase();
    if (lower.contains('gratis')) return 0;
    final digitsOnly = rawPrice.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digitsOnly) ?? 0;
  }
}
