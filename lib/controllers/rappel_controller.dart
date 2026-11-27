import '../entities/evenement.dart';
import '../entities/rappel_evenement.dart';
import '../repositories/evenement_repository.dart';
import '../repositories/rappel_repository.dart';
import '../services/notification_service.dart';

class RappelController {
  final RappelRepository _repository;
  final EvenementRepository _evenementRepository;
  final NotificationService _notificationService;

  RappelController({
    RappelRepository? repository,
    EvenementRepository? evenementRepository,
    NotificationService? notificationService,
  })  : _repository = repository ?? RappelRepository(),
        _evenementRepository = evenementRepository ?? EvenementRepository(),
        _notificationService = notificationService ?? NotificationService.instance;

  /// Calcule la date de déclenchement : dateDebut - minutesAvant (format yyyy-MM-dd HH:mm:ss)
  String calculerDateDeclenchement(String dateDebutStr, int minutesAvant) {
    final DateTime debut = DateTime.parse(dateDebutStr);
    final DateTime declenchement = debut.subtract(Duration(minutes: minutesAvant));
    return _formatDateTime(declenchement);
  }

  /// Enregistre un rappel et programme sa notification si actif
  Future<int> enregistrer(
    RappelEvenement rappel, {
    required String dateDebutEvenement,
    String? titreEvenement,
  }) async {
    final String dateDec = calculerDateDeclenchement(dateDebutEvenement, rappel.minutesAvant);
    final rappelToSave = rappel.copyWith(dateDeclenchement: dateDec);

    int idRappel;
    if (rappelToSave.idRappel == null) {
      idRappel = await _repository.insert(rappelToSave);
    } else {
      await _repository.update(rappelToSave);
      idRappel = rappelToSave.idRappel!;
      // Annuler l'ancienne notification avant de reprogrammer
      await _notificationService.annulerNotification(idRappel);
    }

    // Programmer la notification si le rappel est actif
    if (rappelToSave.estActif) {
      final DateTime declenchement = DateTime.parse(dateDec);
      final String titre = titreEvenement ?? 'Rappel de cours';
      final String corps = 'Votre événement débute dans ${rappelToSave.minutesAvant} minutes.';

      await _notificationService.programmerNotification(
        idRappel: idRappel,
        titre: titre,
        corps: corps,
        dateDeclenchement: declenchement,
        avecVibration: rappelToSave.avecVibration,
      );
    }

    return idRappel;
  }

  Future<List<RappelEvenement>> getByEvenement(int idEvenement) async {
    return await _repository.getByEvenement(idEvenement);
  }

  /// Supprime un rappel et annule sa notification
  Future<void> supprimer(int idRappel) async {
    await _notificationService.annulerNotification(idRappel);
    await _repository.delete(idRappel);
  }

  /// Supprime tous les rappels d'un événement et annule leurs notifications
  Future<void> supprimerByEvenement(int idEvenement) async {
    final rappels = await _repository.getByEvenement(idEvenement);
    for (final r in rappels) {
      if (r.idRappel != null) {
        await _notificationService.annulerNotification(r.idRappel!);
      }
    }
    await _repository.deleteByEvenement(idEvenement);
  }

  Future<List<RappelEvenement>> getAllActifs() async {
    return await _repository.getAllActifs();
  }

  /// Au démarrage de l'application : reprogramme tous les rappels actifs futurs
  Future<void> reprogrammerTousLesRappelsFuturs() async {
    final List<RappelEvenement> actifs = await _repository.getAllActifs();
    final DateTime now = DateTime.now();

    for (final r in actifs) {
      if (r.idRappel == null || r.dateDeclenchement == null) continue;
      final DateTime dateDec = DateTime.parse(r.dateDeclenchement!);
      if (dateDec.isAfter(now)) {
        final Evenement? ev = await _evenementRepository.getById(r.idEvenement);
        final String titre = ev?.titre ?? 'Rappel StudyLife';
        final String corps = 'Votre événement débute dans ${r.minutesAvant} minutes.';

        await _notificationService.programmerNotification(
          idRappel: r.idRappel!,
          titre: titre,
          corps: corps,
          dateDeclenchement: dateDec,
          avecVibration: r.avecVibration,
        );
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }
}
