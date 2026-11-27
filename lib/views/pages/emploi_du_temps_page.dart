import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../controllers/evenement_controller.dart';
import '../../controllers/planning_controller.dart';
import '../../controllers/rappel_controller.dart';
import '../../entities/evenement.dart';
import '../../repositories/reglages_emploi_repository.dart';
import '../../services/permission_service.dart';
import '../widgets/evenement_card.dart';
import '../widgets/selecteur_jour.dart';
import '../widgets/vue_semaine.dart';

class EmploiDuTempsPage extends StatefulWidget {
  const EmploiDuTempsPage({super.key});

  @override
  State<EmploiDuTempsPage> createState() => _EmploiDuTempsPageState();
}

class _EmploiDuTempsPageState extends State<EmploiDuTempsPage> {
  final EvenementController _evenementController = EvenementController();
  final PlanningController _planningController = PlanningController();
  final ReglagesEmploiRepository _reglagesRepo = ReglagesEmploiRepository();

  DateTime _selectedDate = DateTime.now();
  String _modeAffichage = 'JOUR'; // 'JOUR' ou 'SEMAINE'
  late Future<List<Evenement>> _futureEvents =
      _planningController.getEvenementsDuJour(DateTime.now());

  @override
  void initState() {
    super.initState();
    _chargerEvenements();
    _initSettingsAndLoad();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _demanderNotificationsPuisReprogrammer();
    });
  }

  Future<void> _demanderNotificationsPuisReprogrammer() async {
    await PermissionService.instance.requestNotificationPermissionOnly();
    try {
      await RappelController().reprogrammerTousLesRappelsFuturs();
    } catch (_) {}
  }

  Future<void> _initSettingsAndLoad() async {
    final vue = await _reglagesRepo.getVueParDefaut();
    if (mounted) {
      setState(() {
        _modeAffichage = vue;
      });
    }
    _chargerEvenements();
  }

  void _chargerEvenements() {
    setState(() {
      if (_modeAffichage == 'JOUR') {
        _futureEvents = _planningController.getEvenementsDuJour(_selectedDate);
      } else {
        _futureEvents = _planningController.getEvenementsDeLaSemaine(_selectedDate);
      }
    });
  }

  Future<void> _naviguerVersNouveau() async {
    await Navigator.pushNamed(context, '/emploi/nouveau');
    _chargerEvenements();
  }

  Future<void> _naviguerVersDetail(Evenement ev) async {
    if (ev.idEvenement == null) return;
    await Navigator.pushNamed(
      context,
      '/emploi/detail',
      arguments: ev.idEvenement,
    );
    _chargerEvenements();
  }

  Future<void> _supprimer(Evenement ev) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer l\'événement ?'),
        content: Text('« ${ev.titre} » sera supprimé définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm == true && ev.idEvenement != null) {
      await _evenementController.supprimer(ev.idEvenement!);
      _chargerEvenements();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emploi du temps'),
        actions: [
          IconButton(
            icon: Icon(
              _modeAffichage == 'JOUR'
                  ? Icons.calendar_view_week
                  : Icons.calendar_view_day,
            ),
            tooltip: _modeAffichage == 'JOUR'
                ? 'Passer en vue Semaine'
                : 'Passer en vue Jour',
            onPressed: () async {
              final newMode = _modeAffichage == 'JOUR' ? 'SEMAINE' : 'JOUR';
              await _reglagesRepo.setVueParDefaut(newMode);
              setState(() {
                _modeAffichage = newMode;
              });
              _chargerEvenements();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Réglages des rappels',
            onPressed: () async {
              await Navigator.pushNamed(context, '/emploi/reglages');
              _chargerEvenements();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _naviguerVersNouveau,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
        heroTag: 'fab_emploi',
      ),
      body: Column(
        children: [
          SelecteurJour(
            selectedDay: _selectedDate,
            onDaySelected: (day) {
              setState(() {
                _selectedDate = day;
              });
              _chargerEvenements();
            },
          ),
          const Divider(height: 1, color: Colors.white12),
          Expanded(
            child: FutureBuilder<List<Evenement>>(
              future: _futureEvents,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erreur : ${snapshot.error}',
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  );
                }

                final events = snapshot.data ?? [];

                if (_modeAffichage == 'SEMAINE') {
                  final startOfWeek = _selectedDate
                      .subtract(Duration(days: _selectedDate.weekday - 1));
                  return VueSemaine(
                    startOfWeek: startOfWeek,
                    evenements: events,
                    onEventTap: _naviguerVersDetail,
                  );
                }

                if (events.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_available,
                          size: 64,
                          color: AppColors.primary.withAlpha(100),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Aucun cours pour ce jour',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Profite de ta journée ou ajoute un nouvel événement.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _chargerEvenements(),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 90),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final ev = events[index];
                      return EvenementCard(
                        evenement: ev,
                        onTap: () => _naviguerVersDetail(ev),
                        onDelete: () => _supprimer(ev),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
