import '../entities/evenement.dart';
import '../repositories/evenement_repository.dart';

class PlanningController {
  final EvenementRepository _repository;

  PlanningController({EvenementRepository? repository})
      : _repository = repository ?? EvenementRepository();

  /// Récupère la liste des événements pour un jour donné (triés par heure de début).
  Future<List<Evenement>> getEvenementsDuJour(DateTime date) async {
    return await _repository.getByJour(date);
  }

  /// Récupère la liste des événements pour une semaine donnée contenant [dateReference].
  /// La semaine commence le lundi et finit le dimanche.
  Future<List<Evenement>> getEvenementsDeLaSemaine(DateTime dateReference) async {
    // Calcul du lundi de la semaine (weekday: 1 = lundi, ..., 7 = dimanche)
    final int daysFromMonday = dateReference.weekday - 1;
    final DateTime lundi = DateTime(
      dateReference.year,
      dateReference.month,
      dateReference.day - daysFromMonday,
    );
    final DateTime dimanche = DateTime(
      lundi.year,
      lundi.month,
      lundi.day + 6,
    );

    return await _repository.getBySemaine(lundi, dimanche);
  }
}
