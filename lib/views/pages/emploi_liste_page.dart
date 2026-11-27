import 'package:flutter/material.dart';
import '../../controllers/evenement_controller.dart';
import '../../entities/evenement.dart';
import '../widgets/evenement_card.dart';

class EmploiListePage extends StatefulWidget {
  const EmploiListePage({super.key});

  @override
  State<EmploiListePage> createState() => _EmploiListePageState();
}

class _EmploiListePageState extends State<EmploiListePage> {
  final EvenementController _controller = EvenementController();
  late Future<List<Evenement>> _futureListe;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _futureListe = _controller.getAll();
    });
  }

  Future<void> _supprimer(Evenement ev) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer l\'événement ?'),
        content: Text('« ${ev.titre} » sera supprimé définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm == true && ev.idEvenement != null) {
      await _controller.supprimer(ev.idEvenement!);
      _reload();
    }
  }

  Future<void> _naviguerVersDetail(Evenement ev) async {
    if (ev.idEvenement == null) return;
    await Navigator.pushNamed(
      context,
      '/emploi/detail',
      arguments: ev.idEvenement,
    );
    _reload();
  }

  Future<void> _naviguerVersNouvel() async {
    await Navigator.pushNamed(context, '/emploi/nouveau');
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emploi du temps'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_view_week_outlined),
            tooltip: 'Vue planning',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Vue Jour/Semaine — bientôt disponible')),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _naviguerVersNouvel,
        icon: const Icon(Icons.add),
        label: const Text('Nouvel événement'),
        heroTag: 'fab_liste',
      ),
      body: FutureBuilder<List<Evenement>>(
        future: _futureListe,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
                    const SizedBox(height: 12),
                    Text('Erreur : ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.redAccent)),
                  ],
                ),
              ),
            );
          }

          final events = snapshot.data ?? [];

          if (events.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_busy,
                      size: 72,
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withAlpha(100)),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun événement',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Appuie sur + pour ajouter ton premier cours.',
                    style: TextStyle(
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withAlpha(160),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 100),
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
    );
  }
}
