import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../repositories/reglages_emploi_repository.dart';
import 'vibration_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const int module4Offset = 4000000;
  static const int seriesBase = 5000000;
  static const int maxOccurrences = 16;
  static const int testNotificationId = 4999999;
  static const String channelIdVibre = 'rappels_emploi_vibre';
  static const String channelIdCalme = 'rappels_emploi_calme';
  static const String channelNameEmploi = 'Rappels Emploi du temps';
  static const String channelDescEmploi =
      'Notifications des cours, TP et examens à venir';

  static final Int64List vibrationPattern =
      Int64List.fromList([0, 400, 180, 400, 180, 600]);

  final ReglagesEmploiRepository _reglagesRepo = ReglagesEmploiRepository();

  /// Initialise le fuseau horaire et flutter_local_notifications.
  Future<void> initialize() async {
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      settings: initSettings,
    );

    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      AndroidNotificationChannel(
        channelIdVibre,
        channelNameEmploi,
        description: channelDescEmploi,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: vibrationPattern,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelIdCalme,
        '$channelNameEmploi (sans vibration)',
        description: channelDescEmploi,
        importance: Importance.max,
        playSound: true,
        enableVibration: false,
      ),
    );
  }

  /// Première occurrence : 4 000 000 + idRappel.
  /// Les semaines suivantes utilisent une plage séparée pour ne pas écraser un autre rappel.
  int getNotificationId(int idRappel, [int occurrence = 0]) {
    if (occurrence <= 0) return module4Offset + idRappel;
    return seriesBase + idRappel * maxOccurrences + (occurrence - 1);
  }

  /// Programme une notification locale
  Future<void> programmerNotification({
    required int idRappel,
    required String titre,
    required String corps,
    required DateTime dateDeclenchement,
    bool avecVibration = true,
  }) async {
    final bool actif = await _reglagesRepo.getNotificationsActives();
    if (!actif) return;

    if (dateDeclenchement.isBefore(DateTime.now())) return;

    final bool vibrationGlobale = await _reglagesRepo.getVibrationActive();
    final bool enableVibration = avecVibration && vibrationGlobale;

    await _zonedSchedule(
      id: getNotificationId(idRappel),
      titre: titre,
      corps: corps,
      dateDeclenchement: dateDeclenchement,
      enableVibration: enableVibration,
    );
  }

  /// Programme chaque date future du rappel, puis oublie les anciennes alarmes.
  Future<void> programmerSerie({
    required int idRappel,
    required String titre,
    required String corps,
    required List<DateTime> dates,
    required bool avecVibration,
  }) async {
    await annulerNotification(idRappel);

    final bool actif = await _reglagesRepo.getNotificationsActives();
    if (!actif) return;

    final bool vibrationGlobale = await _reglagesRepo.getVibrationActive();
    final bool enableVibration = avecVibration && vibrationGlobale;
    final maintenant = DateTime.now();
    var index = 0;
    for (final date in dates) {
      if (index >= maxOccurrences) break;
      if (!date.isAfter(maintenant)) continue;
      await _zonedSchedule(
        id: getNotificationId(idRappel, index),
        titre: titre,
        corps: corps,
        dateDeclenchement: date,
        enableVibration: enableVibration,
      );
      index++;
    }
  }

  /// Affiche tout de suite le rappel dont l'heure vient d'être atteinte.
  Future<void> afficherRappelDu({
    required int idNotification,
    required String titre,
    required String corps,
    required bool avecVibration,
  }) async {
    final bool notifications = await _reglagesRepo.getNotificationsActives();
    final bool vibrationGlobale = await _reglagesRepo.getVibrationActive();
    final bool vibrer = avecVibration && vibrationGlobale;
    if (vibrer) {
      await VibrationService.instance.vibrerNotification();
    }
    if (!notifications) return;
    await _notificationsPlugin.show(
      id: idNotification,
      title: titre,
      body: corps,
      notificationDetails: _androidDetails(enableVibration: vibrer),
    );
  }

  /// Affiche une notification tout de suite et en programme une dans 5 secondes.
  /// La vibration part immédiatement, pour vérifier le téléphone.
  Future<String> testerMaintenant() async {
    await VibrationService.instance.vibrerNotification();

    final details = _androidDetails(enableVibration: true);
    await _notificationsPlugin.show(
      id: testNotificationId,
      title: 'StudyLife',
      body: 'Notification de test. Le téléphone doit vibrer.',
      notificationDetails: details,
    );

    final dansCinqSecondes = DateTime.now().add(const Duration(seconds: 5));
    await _zonedSchedule(
      id: testNotificationId + 1,
      titre: 'StudyLife',
      corps: 'Rappel programmé : si tu vois ceci, les alarmes fonctionnent.',
      dateDeclenchement: dansCinqSecondes,
      enableVibration: true,
      ignorerReglage: true,
    );

    return 'Notification envoyée. Une deuxième arrive dans 5 secondes.';
  }

  Future<void> _zonedSchedule({
    required int id,
    required String titre,
    required String corps,
    required DateTime dateDeclenchement,
    required bool enableVibration,
    bool ignorerReglage = false,
  }) async {
    if (!ignorerReglage) {
      final bool actif = await _reglagesRepo.getNotificationsActives();
      if (!actif) return;
    }

    final details = _androidDetails(enableVibration: enableVibration);
    final tz.TZDateTime tzDate =
        tz.TZDateTime.from(dateDeclenchement, tz.local);

    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    final bool canExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;

    try {
      await _notificationsPlugin.zonedSchedule(
        id: id,
        title: titre,
        body: corps,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: canExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      try {
        await _notificationsPlugin.zonedSchedule(
          id: id,
          title: titre,
          body: corps,
          scheduledDate: tzDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {}
    }
  }

  NotificationDetails _androidDetails({required bool enableVibration}) {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      enableVibration ? channelIdVibre : channelIdCalme,
      enableVibration
          ? channelNameEmploi
          : '$channelNameEmploi (sans vibration)',
      channelDescription: channelDescEmploi,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: enableVibration,
      vibrationPattern: enableVibration ? vibrationPattern : null,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
  }

  /// Annule le rappel et toutes ses occurrences hebdomadaires.
  Future<void> annulerNotification(int idRappel) async {
    for (var occurrence = 0; occurrence < maxOccurrences; occurrence++) {
      await _notificationsPlugin.cancel(
        id: getNotificationId(idRappel, occurrence),
      );
    }
  }

  /// Annule toutes les notifications du plugin
  Future<void> annulerToutesNotifications() async {
    await _notificationsPlugin.cancelAll();
  }
}
