/// Display formatters (Arabic-first UI).
abstract final class Formatters {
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
