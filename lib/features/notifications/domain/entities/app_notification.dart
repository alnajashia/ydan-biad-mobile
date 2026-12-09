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
