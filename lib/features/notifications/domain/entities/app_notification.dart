import 'package:equatable/equatable.dart';

/// A labelled code inside a notification body
/// («رمز التحقق عند الاستلام: 123456»).
class NotificationCode {
  const NotificationCode({required this.label, required this.code});
  final String label;
  final String code;
}

/// One notification in the «الإشعارات» list.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.isRead = false,
    this.createdAt,
    this.shipmentTrackingNumber,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    timeLabel: timeLabel,
    isRead: isRead ?? this.isRead,
    createdAt: createdAt,
    shipmentTrackingNumber: shipmentTrackingNumber,
  );

  final int id;
  final String title;
  final String body;

  /// Pre-formatted relative time («قبل 10 دقائق») until the backend
  /// sends real timestamps.
  final String timeLabel;
  final bool isRead;

  /// Real timestamp for period filters (آخر يوم/أسبوع/شهر).
  final DateTime? createdAt;

  /// Set on shipment notifications: tapping opens that
  /// shipment's details (Ahmed, 2026-12-30).
  final String? shipmentTrackingNumber;

  /// Internal custody transfers (warehouse / keeper / driver
  /// handovers) are never customer-visible (Ahmed,
  /// 2026-12-30): the customer sees only the real stages
  /// (عند المرسل، في الطريق، في الفرع، تم التسليم…).
  /// Every labelled code in the body, in order, de-duplicated.
  /// Anchored to a «رمز …:» label so phone numbers or digits in
  /// a name are never mistaken for a code (Ahmed, 2026-12-30:
  /// notifications containing a code get a copy icon).
  List<NotificationCode> get codes {
    final pattern = RegExp(
      r'(رمز[^:：\n]{0,40})[:：]\s*([A-Za-z0-9][A-Za-z0-9-]{3,})',
    );
    final seen = <String>{};
    final result = <NotificationCode>[];
    for (final match in pattern.allMatches(body)) {
      final label = match.group(1)!.trim();
      final code = match.group(2)!.trim();
      if (seen.add('$label|$code')) {
        result.add(NotificationCode(label: label, code: code));
      }
    }
    return result;
  }

  bool get isInternalCustody {
    final text = '$title $body'.toLowerCase();
    const internal = [
      'المخزن',
      'أمين',
      'عهدة',
      'تم تحويل الشحنة',
      'تحويل الشحنة إلى',
      'استلمها السائق',
      'استلم السائق',
      'سلّمها السائق',
      'سلمها السائق',
      'warehouse',
      'keeper',
      'custody',
    ];
    return internal.any(text.contains);
  }

  @override
  List<Object?> get props => [
    id,
    title,
    body,
    timeLabel,
    isRead,
    createdAt,
    shipmentTrackingNumber,
  ];
}
