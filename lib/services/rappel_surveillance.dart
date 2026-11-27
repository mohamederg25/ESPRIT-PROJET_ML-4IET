import 'dart:async';

import '../controllers/rappel_controller.dart';
import '../entities/evenement.dart';
import '../repositories/evenement_repository.dart';
import '../repositories/rappel_repository.dart';
import '../repositories/reglages_emploi_repository.dart';
import 'notification_service.dart';

/// Compare l'heure actuelle aux rappels enregistrés.
/// Quand l'application est ouverte et qu'un rappel est dû, elle affiche
/// la notification et fait vibrer le téléphone, si les réglages l'autorisent.
class RappelSurveillance {
  RappelSurveillance._();
  static final RappelSurveillance instance = RappelSurveillance._();

  final RappelRepository _rappels = RappelRepository();
  final EvenementRepository _evenements = EvenementRepository();
  final ReglagesEmploiRepository _reglages = ReglagesEmploiRepository();
  final Set<String> _dejaSignales = {};
  Timer? _timer;

  void demarrer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      verifier();
    });
    verifier();
  }

  void arreter() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> verifier() async {
    try {
      final bool notifications = await _reglages.getNotificationsActives();
      final bool vibration = await _reglages.getVibrationActive();
      if (!notifications && !vibration) return;

      final actifs = await _rappels.getAllActifs();
      final DateTime now = DateTime.now();

      for (final rappel in actifs) {
        if (rappel.idRappel == null) continue;
        final Evenement? ev = await _evenements.getById(rappel.idEvenement);
        if (ev == null) continue;

        final dates = RappelController.calculerOccurrences(
          dateDebut: ev.dateDebut,
          minutesAvant: rappel.minutesAvant,
          recurrence: ev.recurrence,
          dateFinRecurrence: ev.dateFinRecurrence,
          maintenant: now.subtract(const Duration(minutes: 2)),
        );

        for (var index = 0; index < dates.length; index++) {
          final DateTime date = dates[index];
          final Duration ecart = now.difference(date);
          if (ecart.isNegative || ecart.inSeconds > 45) continue;

          final String cle = '${rappel.idRappel}-${date.toIso8601String()}';
          if (!_dejaSignales.add(cle)) continue;

          final String lieu = (ev.salle != null && ev.salle!.trim().isNotEmpty)
              ? ' en salle ${ev.salle}'
              : '';
          await NotificationService.instance.afficherRappelDu(
            idNotification: NotificationService.instance
                .getNotificationId(rappel.idRappel!, index),
            titre: ev.titre,
            corps: '${ev.titre}$lieu commence dans ${rappel.minutesAvant} minutes.',
            avecVibration: rappel.avecVibration,
          );
        }
      }
    } catch (_) {
      // La base peut ne pas être prête au tout premier lancement.
    }
  }
}
