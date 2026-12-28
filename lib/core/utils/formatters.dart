/// Display formatters (Arabic-first UI).
abstract final class Formatters {
  /// Backend decimal columns (weight / price / fees) arrive as
  /// numbers OR numeric strings (`"2.50"`) depending on the
  /// serializer — parse both, never crash on a string, and treat
  /// zero / negative / garbage as "not set yet" (null): a weight
  /// or price of 0 means not weighed / not calculated, never a
  /// real 0 shown to the customer.
  static double? positiveDecimal(Object? raw) {
    final value = raw is num
        ? raw.toDouble()
        : double.tryParse(raw?.toString().trim() ?? '');
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  /// Counts may also arrive as numeric strings; zero / negative /
  /// missing means unknown (null) — never fabricate 0 or 1.
  static int? positiveCount(Object? raw) {
    final value = raw is num
        ? raw.toInt()
        : int.tryParse(raw?.toString().trim() ?? '') ??
              double.tryParse(raw?.toString().trim() ?? '')?.toInt();
    if (value == null || value <= 0) return null;
    return value;
  }

  /// Weight always with two decimals: `2.5` -> `2.50`.
  /// Null / zero / negative -> null (caller shows «لم يوزن بعد»).
  static String? weightValue(double? kg) =>
      (kg == null || !kg.isFinite || kg <= 0) ? null : kg.toStringAsFixed(2);

  /// Price grouped, two decimals when fractional:
  /// `2500` -> `2,500`, `2500.5` -> `2,500.50`.
  /// Null / zero / negative -> null (caller shows «لم يحسب بعد»).
  static String? priceValue(double? amount) {
    if (amount == null || !amount.isFinite || amount <= 0) return null;
    final raw = amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2);
    final parts = raw.split('.');
    final grouped = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  }

  /// `777123456` -> `777 123 456`
  static String yemeniPhone(String digits) {
    final d = digits.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length != 9) return digits;
    return '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
  }

  /// `1500` -> `1,500 ر.ي`
  static String money(num amount, {String currency = 'ر.ي'}) {
    final isNegative = amount < 0;
    final raw = amount.abs().toStringAsFixed(amount % 1 == 0 ? 0 : 2);
    final parts = raw.split('.');
    final grouped = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    final formatted = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
    return '${isNegative ? '-' : ''}$formatted $currency';
  }

  static const _arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// ISO-8601 -> human Arabic, local time, never raw ISO:
  /// `2026-12-20T18:31:55+00:00` -> `20 ديسمبر 2026، 9:31 مساءً`
  /// (in Yemen time). Unparseable input is returned unchanged only
  /// when it is not ISO-looking; ISO-looking garbage becomes ''.
  static String arabicDateTime(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '';
    final parsed = DateTime.tryParse(iso.trim());
    if (parsed == null) {
      return iso.contains('T') ? '' : iso;
    }
    final local = parsed.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final period = local.hour < 12 ? 'صباحاً' : 'مساءً';
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${_arabicMonths[local.month - 1]} ${local.year}، '
        '$hour12:$minute $period';
  }

  /// ISO-8601 / `yyyy-MM-dd HH:mm:ss` -> `28/11/2026`
  static String date(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year}';
  }
}
