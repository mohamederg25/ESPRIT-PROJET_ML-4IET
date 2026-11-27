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

  /// Prochaines dates où le rappel doit sonner.
  /// Un cours hebdomadaire produit une date par semaine encore à venir.
  static List<DateTime> calculerOccurrences({
    required String dateDebut,
    required int minutesAvant,
    String recurrence = 'AUCUNE',
    String? dateFinRecurrence,
    DateTime? maintenant,
    int maxOccurrences = NotificationService.maxOccurrences,
  }) {
    final DateTime now = maintenant ?? DateTime.now();
    final DateTime debut = DateTime.parse(dateDebut);
    DateTime curseur = debut.subtract(Duration(minutes: minutesAvant));

    DateTime? finSerie;
    if (dateFinRecurrence != null && dateFinRecurrence.isNotEmpty) {
      finSerie = DateTime.parse(dateFinRecurrence);
    }

    bool encoreValide(DateTime declenchement) {
      if (finSerie == null) return true;
      final DateTime debutCours = declenchement.add(Duration(minutes: minutesAvant));
      final DateTime jourCours = DateTime(debutCours.year, debutCours.month, debutCours.day);
      final DateTime jourFin = DateTime(finSerie.year, finSerie.month, finSerie.day);
      return !jourCours.isAfter(jourFin);
    }

    if (recurrence != 'HEBDOMADAIRE') {
      if (curseur.isAfter(now) && encoreValide(curseur)) return [curseur];
      return [];
    }

    if (!curseur.isAfter(now)) {
      final int semaines = now.difference(curseur).inDays ~/ 7;
      curseur = curseur.add(Duration(days: 7 * semaines));
      if (!curseur.isAfter(now)) {
        curseur = curseur.add(const Duration(days: 7));
      }
    }

    final List<DateTime> dates = [];
    while (dates.length < maxOccurrences && encoreValide(curseur)) {
      if (curseur.isAfter(now)) dates.add(curseur);
      curseur = curseur.add(const Duration(days: 7));
    }
    return dates;
  }

  /// Enregistre un rappel et programme sa notification si actif
  Future<int> enregistrer(
    RappelEvenement rappel, {
    required String dateDebutEvenement,
    String? titreEvenement,
    String? corpsEvenement,
    String recurrence = 'AUCUNE',
    String? dateFinRecurrence,
  }) async {
    final List<DateTime> dates = calculerOccurrences(
      dateDebut: dateDebutEvenement,
      minutesAvant: rappel.minutesAvant,
      recurrence: recurrence,
      dateFinRecurrence: dateFinRecurrence,
    );
    final String? dateDec = dates.isEmpty ? null : _formatDateTime(dates.first);
    final rappelToSave = rappel.copyWith(dateDeclenchement: dateDec);

    int idRappel;
    if (rappelToSave.idRappel == null) {
      idRappel = await _repository.insert(rappelToSave);
    } else {
      await _repository.update(rappelToSave);
      idRappel = rappelToSave.idRappel!;
      await _notificationService.annulerNotification(idRappel);
    }

    if (rappelToSave.estActif) {
      await _notificationService.programmerSerie(
        idRappel: idRappel,
        titre: titreEvenement ?? 'Rappel de cours',
        corps: corpsEvenement ??
            'Votre événement débute dans ${rappelToSave.minutesAvant} minutes.',
        dates: dates,
        avecVibration: rappelToSave.avecVibration,
      );
    }

    return idRappel;
  }

  /// Après création ou modification d'un événement : crée le rappel par défaut
  /// ou reprogramme ceux qui existent déjà sur le nouvel horaire.
  Future<void> synchroniserAvecEvenement(
    Evenement evenement, {
    bool creerSiAucun = false,
    int minutesParDefaut = 15,
    bool avecVibration = true,
  }) async {
    if (evenement.idEvenement == null) return;
    final existants = await _repository.getByEvenement(evenement.idEvenement!);
    if (existants.isEmpty) {
      if (!creerSiAucun) return;
      await enregistrer(
        RappelEvenement(
          idEvenement: evenement.idEvenement!,
          minutesAvant: minutesParDefaut,
          avecVibration: avecVibration,
          estActif: true,
        ),
        dateDebutEvenement: evenement.dateDebut,
        titreEvenement: evenement.titre,
        corpsEvenement: _corps(evenement, minutesParDefaut),
        recurrence: evenement.recurrence,
        dateFinRecurrence: evenement.dateFinRecurrence,
      );
      return;
    }

    for (final rappel in existants) {
      await enregistrer(
        rappel,
        dateDebutEvenement: evenement.dateDebut,
        titreEvenement: evenement.titre,
        corpsEvenement: _corps(evenement, rappel.minutesAvant),
        recurrence: evenement.recurrence,
        dateFinRecurrence: evenement.dateFinRecurrence,
      );
    }
  }

  String _corps(Evenement evenement, int minutes) {
    final String lieu = (evenement.salle != null && evenement.salle!.trim().isNotEmpty)
        ? ' en salle ${evenement.salle}'
        : '';
    final String matiere =
        (evenement.matiere != null && evenement.matiere!.trim().isNotEmpty)
            ? ' (${evenement.matiere})'
            : '';
    return '${evenement.titre}$matiere$lieu commence dans $minutes minutes.';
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
      if (r.idRappel == null) continue;
      final Evenement? ev = await _evenementRepository.getById(r.idEvenement);
      if (ev == null) continue;
      final List<DateTime> dates = calculerOccurrences(
        dateDebut: ev.dateDebut,
        minutesAvant: r.minutesAvant,
        recurrence: ev.recurrence,
        dateFinRecurrence: ev.dateFinRecurrence,
        maintenant: now,
      );
      if (dates.isEmpty) continue;
      await _notificationService.programmerSerie(
        idRappel: r.idRappel!,
        titre: ev.titre,
        corps: _corps(ev, r.minutesAvant),
        dates: dates,
        avecVibration: r.avecVibration,
      );
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }
}
