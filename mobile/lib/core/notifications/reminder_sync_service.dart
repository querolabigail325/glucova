import 'notification_service.dart';

class ReminderSyncService {
  Future<void> _queue = Future<void>.value();

  Future<void> _execute(Future<void> Function() action) {
    final operation = _queue.then((_) => action());

    _queue = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );

    return operation;
  }

  Future<void> synchronize(List<Map<String, dynamic>> reminders) {
    return _execute(() async {
      if (!notificationService.supported) return;

      await notificationService.cancelAll();

      if (!await notificationService.hasPermission()) {
        return;
      }

      var notificationId = 1000;

      for (final reminder in reminders) {
        if (reminder['enabled'] != true) {
          continue;
        }

        await notificationService.scheduleDaily(
          id: notificationId,
          time: reminder['time'].toString(),
        );

        notificationId++;
      }
    });
  }

  Future<void> clear() {
    return _execute(() async {
      await notificationService.cancelAll();
    });
  }
}

final reminderSyncService = ReminderSyncService();
