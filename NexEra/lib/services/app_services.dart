import '../data/task_repository.dart';
import 'notification_service.dart';

/// Tiny service locator, initialised once in `main()`.
class AppServices {
  AppServices._();

  static late TaskRepository repo;
  static NotificationService get notifications => NotificationService.instance;
}
