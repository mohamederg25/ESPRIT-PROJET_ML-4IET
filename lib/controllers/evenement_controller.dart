import '../entities/evenement.dart';
import '../repositories/evenement_repository.dart';
import 'rappel_controller.dart';

class EvenementController {
  final EvenementRepository _repository;
  final RappelController? _rappels;

  EvenementController({
    EvenementRepository? repository,
    RappelController? rappels,
  })  : _repository = repository ?? EvenementRepository(),
        _rappels = rappels ?? (repository == null ? RappelController() : null);

  /// Valide les champs obligatoires et règles de l'événement.
  /// Lance un ArgumentError si une règle bloquante est enfreinte.
  void valider(Evenement evenement) {
    if (evenement.titre.trim().isEmpty) {
      throw ArgumentError('Le titre est obligatoire');
    }

    if (evenement.titre.trim().length > 100) {
      throw ArgumentError('Le titre ne peut pas dépasser 100 caractères');
    }

    final DateTime debut = DateTime.parse(evenement.dateDebut);
    final DateTime fin = DateTime.parse(evenement.dateFin);

    if (!fin.isAfter(debut)) {
      throw ArgumentError('La date de fin doit être strictement après la date de début');
    }

    if (evenement.recurrence == 'HEBDOMADAIRE' &&
        evenement.dateFinRecurrence != null &&
        evenement.dateFinRecurrence!.isNotEmpty) {
      final DateTime finRec = DateTime.parse(evenement.dateFinRecurrence!);
      if (finRec.isBefore(debut)) {
        throw ArgumentError('La fin de récurrence ne peut pas être avant le début de l\'événement');
      }
    }
  }

  /// Détecte les chevauchements avec d'autres événements existants (avertissement non bloquant).
  /// Retourne la liste des événements en conflit.
  Future<List<Evenement>> detecterConflits(Evenement evenement) async {
    final List<Evenement> all = await _repository.getAll();
    final DateTime targetStart = DateTime.parse(evenement.dateDebut);
    final DateTime targetEnd = DateTime.parse(evenement.dateFin);

    final List<Evenement> conflits = [];

    for (final other in all) {
      // Ignorer soi-même lors d'une mise à jour
      if (evenement.idEvenement != null && other.idEvenement == evenement.idEvenement) {
        continue;
      }

      if (_seChevauchent(evenement, targetStart, targetEnd, other)) {
        conflits.add(other);
      }
    }

    return conflits;
  }

  bool _seChevauchent(
    Evenement target,
    DateTime targetStart,
    DateTime targetEnd,
    Evenement other,
  ) {
    final DateTime otherStart = DateTime.parse(other.dateDebut);
    final DateTime otherEnd = DateTime.parse(other.dateFin);

    // Cas 1 : les deux sont ponctuels (AUCUNE)
    if (target.recurrence != 'HEBDOMADAIRE' && other.recurrence != 'HEBDOMADAIRE') {
      return targetStart.isBefore(otherEnd) && targetEnd.isAfter(otherStart);
    }

    // Cas 2 : au moins un est hebdomadaire
    // On vérifie s'ils partagent le même jour de la semaine
    // et si leurs plages horaires (heure:minute) se croisent.
    // Et si leurs plages de dates de validité se chevauchent.
    final bool sameWeekday = targetStart.weekday == otherStart.weekday;
    if (!sameWeekday) return false;

    // Plage horaire intrajournalière (en minutes depuis minuit)
    final int targetStartMinutes = targetStart.hour * 60 + targetStart.minute;
    final int targetEndMinutes = targetEnd.hour * 60 + targetEnd.minute;
    final int otherStartMinutes = otherStart.hour * 60 + otherStart.minute;
    final int otherEndMinutes = otherEnd.hour * 60 + otherEnd.minute;

    final bool timeOverlap =
        targetStartMinutes < otherEndMinutes && targetEndMinutes > otherStartMinutes;
    if (!timeOverlap) return false;

    // Vérifier la cohérence de date
    final DateTime tDateDebut = DateTime(targetStart.year, targetStart.month, targetStart.day);
    final DateTime? tDateFinRec = (target.dateFinRecurrence != null && target.dateFinRecurrence!.isNotEmpty)
        ? DateTime.parse(target.dateFinRecurrence!)
        : (target.recurrence == 'HEBDOMADAIRE' ? null : tDateDebut);

    final DateTime oDateDebut = DateTime(otherStart.year, otherStart.month, otherStart.day);
    final DateTime? oDateFinRec = (other.dateFinRecurrence != null && other.dateFinRecurrence!.isNotEmpty)
        ? DateTime.parse(other.dateFinRecurrence!)
        : (other.recurrence == 'HEBDOMADAIRE' ? null : oDateDebut);

    // Chevauchement de période
    final bool afterOtherFin = oDateFinRec != null && tDateDebut.isAfter(oDateFinRec);
    final bool beforeOtherStart = tDateFinRec != null && tDateFinRec.isBefore(oDateDebut);

    if (afterOtherFin || beforeOtherStart) return false;

    return true;
  }

  Future<int> enregistrer(
    Evenement evenement, {
    bool creerRappel = false,
    int minutesRappel = 15,
    bool vibrationRappel = true,
  }) async {
    valider(evenement);
    final String now = _formatDateTime(DateTime.now());

    final int id;
    final Evenement saved;
    if (evenement.idEvenement == null) {
      final toInsert = evenement.copyWith(
        dateCreation: now,
        dateModification: now,
      );
      id = await _repository.insert(toInsert);
      saved = toInsert.copyWith(idEvenement: id);
    } else {
      final toUpdate = evenement.copyWith(
        dateModification: now,
      );
      await _repository.update(toUpdate);
      id = evenement.idEvenement!;
      saved = toUpdate;
    }

    if (_rappels != null) {
      await _rappels.synchroniserAvecEvenement(
        saved,
        creerSiAucun: creerRappel && evenement.idEvenement == null,
        minutesParDefaut: minutesRappel,
        avecVibration: vibrationRappel,
      );
    }
    return id;
  }

  Future<void> supprimer(int idEvenement) async {
    if (_rappels != null) {
      await _rappels.supprimerByEvenement(idEvenement);
    }
    await _repository.delete(idEvenement);
  }

  Future<Evenement?> getById(int idEvenement) async {
    return await _repository.getById(idEvenement);
  }

  Future<List<Evenement>> getAll() async {
    return await _repository.getAll();
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }
}
