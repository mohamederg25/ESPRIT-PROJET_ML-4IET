import 'package:permission_handler/permission_handler.dart' as ph;

class PermissionService {
  PermissionService._();
  static final PermissionService instance = PermissionService._();

  /// Demande uniquement la permission d'afficher des notifications (dialogue Android 13+).
  Future<bool> requestNotificationPermissionOnly() async {
    ph.PermissionStatus status = await ph.Permission.notification.status;
    if (!status.isGranted && !status.isPermanentlyDenied) {
      status = await ph.Permission.notification.request();
    }
    return status.isGranted;
  }

  /// Vérifie et demande les permissions nécessaires pour les rappels
  Future<bool> requestNotificationPermissions() async {
    final granted = await requestNotificationPermissionOnly();

    // Alarmes exactes (Android 12+) — ouvre l'écran système si besoin
    final exactAlarmStatus = await ph.Permission.scheduleExactAlarm.status;
    if (!exactAlarmStatus.isGranted) {
      await ph.Permission.scheduleExactAlarm.request();
    }

    return granted;
  }

  /// Vérifie si les notifications sont accordées
  Future<bool> isNotificationGranted() async {
    return await ph.Permission.notification.isGranted;
  }

  /// Vérifie si les alarmes exactes sont accordées
  Future<bool> isExactAlarmGranted() async {
    return await ph.Permission.scheduleExactAlarm.isGranted;
  }

  /// Ouvre les paramètres système de l'application si permission refusée
  Future<bool> openAppSettings() async {
    return ph.openAppSettings();
  }
}
