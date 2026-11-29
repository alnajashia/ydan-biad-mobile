import 'package:equatable/equatable.dart';

/// One notification in the «الإشعارات» list.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.isRead = false,
  });

  final int id;
  final String title;
  final String body;

  /// Pre-formatted relative time («قبل 10 دقائق») until the backend
  /// sends real timestamps.
  final String timeLabel;
  final bool isRead;

  @override
  List<Object?> get props => [id, title, body, timeLabel, isRead];
}

/// Sample data matching the approved design — replaced by the
/// backend's notifications endpoint when it exists.
const sampleNotifications = [
  AppNotification(
    id: 3543,
    title: 'شحنتك #3543',
    body: 'سعر الشحنة يساوي 4500 ريال يمني',
    timeLabel: 'قبل 10 دقائق',
  ),
];
