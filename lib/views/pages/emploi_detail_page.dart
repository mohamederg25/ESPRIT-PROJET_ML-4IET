import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../controllers/evenement_controller.dart';
import '../../controllers/rappel_controller.dart';
import '../../entities/evenement.dart';
import '../../entities/rappel_evenement.dart';

class EmploiDetailPage extends StatefulWidget {
  final int idEvenement;

  const EmploiDetailPage({super.key, required this.idEvenement});

  @override
  State<EmploiDetailPage> createState() => _EmploiDetailPageState();
}

class _EmploiDetailPageState extends State<EmploiDetailPage> {
  final EvenementController _evCtrl = EvenementController();
  final RappelController _rapCtrl = RappelController();

  late Future<_DetailData> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = _charger();
    });
  }

  Future<_DetailData> _charger() async {
    final ev = await _evCtrl.getById(widget.idEvenement);
    if (ev == null) throw Exception('Événement introuvable');
    final rappels = await _rapCtrl.getByEvenement(widget.idEvenement);
    return _DetailData(evenement: ev, rappels: rappels);
  }

  Future<void> _supprimer(Evenement ev) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer l\'événement ?'),
        content: const Text('L\'événement et tous ses rappels seront supprimés.'),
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
    if (confirm == true && mounted) {
      await _evCtrl.supprimer(widget.idEvenement);
      if (mounted) Navigator.pop(context, true);
    }
  }

  Future<void> _ajouterRappel(Evenement ev) async {
    int minutesSelectionnes = 15;
    await showDialog<void>(
      context: context,
      builder: (ctx) => _RappelDialog(
        initialMinutes: minutesSelectionnes,
        onConfirm: (minutes, vibration) async {
          await _rapCtrl.enregistrer(
            RappelEvenement(
              idEvenement: widget.idEvenement,
              minutesAvant: minutes,
              avecVibration: vibration,
              estActif: true,
            ),
            dateDebutEvenement: ev.dateDebut,
            titreEvenement: ev.titre,
            recurrence: ev.recurrence,
            dateFinRecurrence: ev.dateFinRecurrence,
            corpsEvenement:
                '${ev.titre}${ev.salle != null && ev.salle!.isNotEmpty ? ' en salle ${ev.salle}' : ''} commence dans $minutes minutes.',
          );
          if (mounted) _reload();
        },
      ),
    );
  }

  Future<void> _supprimerRappel(int idRappel) async {
    await _rapCtrl.supprimer(idRappel);
    _reload();
  }

  Color _parseCouleur(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return const Color(0xFF08979D);
    }
  }

  String _formatDt(String s) {
    try {
      return DateFormat('EEEE dd MMMM yyyy – HH:mm', 'fr_FR').format(DateTime.parse(s));
    } catch (_) {
      return s;
    }
  }

  String _formatMinutes(int min) {
    if (min < 60) return '$min min avant';
    if (min == 60) return '1 h avant';
    if (min % 60 == 0) return '${min ~/ 60} h avant';
    if (min == 1440) return '1 jour avant';
    return '$min min avant';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail'),
        actions: [
          FutureBuilder<_DetailData>(
            future: _future,
            builder: (ctx, snap) {
              if (!snap.hasData) return const SizedBox();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Modifier',
                    onPressed: () async {
                      await Navigator.pushNamed(
                        context,
                        '/emploi/editeur',
                        arguments: widget.idEvenement,
                      );
                      _reload();
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.redAccent,
                    tooltip: 'Supprimer',
                    onPressed: () => _supprimer(snap.data!.evenement),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<_DetailData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          final ev = snapshot.data!.evenement;
          final rappels = snapshot.data!.rappels;
          final color = _parseCouleur(ev.couleur);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // En-tête coloré
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withAlpha(60), color.withAlpha(20)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withAlpha(80)),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withAlpha(40),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            ev.typeEvenement,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: color,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        if (ev.recurrence == 'HEBDOMADAIRE') ...[
                          const SizedBox(width: 8),
                          Icon(Icons.repeat, size: 14, color: color),
                          const SizedBox(width: 4),
                          Text('Hebdo', style: TextStyle(fontSize: 11, color: color)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ev.titre,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (ev.matiere != null && ev.matiere!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(ev.matiere!,
                            style: TextStyle(
                                fontSize: 15,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Horaires
              _InfoCard(children: [
                _InfoRow(
                  icon: Icons.play_arrow_outlined,
                  label: 'Début',
                  value: _formatDt(ev.dateDebut),
                  color: color,
                ),
                const Divider(height: 16),
                _InfoRow(
                  icon: Icons.stop_outlined,
                  label: 'Fin',
                  value: _formatDt(ev.dateFin),
                  color: color,
                ),
                if (ev.recurrence == 'HEBDOMADAIRE' &&
                    ev.dateFinRecurrence != null &&
                    ev.dateFinRecurrence!.isNotEmpty) ...[
                  const Divider(height: 16),
                  _InfoRow(
                    icon: Icons.event_repeat_outlined,
                    label: 'Fin récurrence',
                    value: DateFormat('dd/MM/yyyy')
                        .format(DateTime.parse(ev.dateFinRecurrence!)),
                    color: color,
                  ),
                ],
              ]),
              const SizedBox(height: 12),

              // Lieu
              if (ev.salle != null && ev.salle!.isNotEmpty) ...[
                _InfoCard(children: [
                  _InfoRow(
                    icon: Icons.room_outlined,
                    label: 'Salle / Lieu',
                    value: ev.salle!,
                    color: color,
                  ),
                ]),
                const SizedBox(height: 12),
              ],

              // Description
              if (ev.description != null && ev.description!.isNotEmpty) ...[
                _InfoCard(children: [
                  _InfoRow(
                    icon: Icons.notes_outlined,
                    label: 'Description',
                    value: ev.description!,
                    color: color,
                  ),
                ]),
                const SizedBox(height: 12),
              ],

              // Rappels
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'RAPPELS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _ajouterRappel(ev),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Ajouter'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (rappels.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Aucun rappel configuré.',
                    style: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color),
                  ),
                )
              else
                ...rappels.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RappelTile(
                      rappel: r,
                      label: _formatMinutes(r.minutesAvant),
                      onDelete: () => r.idRappel != null
                          ? _supprimerRappel(r.idRappel!)
                          : null,
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // Méta
              Text(
                'Créé le ${_formatDt(ev.dateCreation)}\nModifié le ${_formatDt(ev.dateModification)}',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).textTheme.bodySmall?.color?.withAlpha(120),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DetailData {
  final Evenement evenement;
  final List<RappelEvenement> rappels;
  _DetailData({required this.evenement, required this.rappels});
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).textTheme.bodySmall?.color)),
              const SizedBox(height: 2),
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w500, fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}

class _RappelTile extends StatelessWidget {
  final RappelEvenement rappel;
  final String label;
  final VoidCallback? onDelete;

  const _RappelTile({
    required this.rappel,
    required this.label,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(
            Icons.notifications_outlined,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14)),
                if (rappel.avecVibration)
                  Row(
                    children: [
                      Icon(Icons.vibration,
                          size: 12,
                          color: Theme.of(context).textTheme.bodySmall?.color),
                      const SizedBox(width: 4),
                      Text('Avec vibration',
                          style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color)),
                    ],
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            color: Colors.redAccent,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

// Dialog pour ajouter un rappel
class _RappelDialog extends StatefulWidget {
  final int initialMinutes;
  final Future<void> Function(int minutes, bool vibration) onConfirm;

  const _RappelDialog({
    required this.initialMinutes,
    required this.onConfirm,
  });

  @override
  State<_RappelDialog> createState() => _RappelDialogState();
}

class _RappelDialogState extends State<_RappelDialog> {
  int _minutes = 15;
  bool _vibration = true;
  bool _loading = false;

  final List<Map<String, dynamic>> _options = [
    {'min': 5, 'label': '5 min'},
    {'min': 10, 'label': '10 min'},
    {'min': 15, 'label': '15 min'},
    {'min': 30, 'label': '30 min'},
    {'min': 60, 'label': '1 heure'},
    {'min': 1440, 'label': '1 jour'},
  ];

  @override
  void initState() {
    super.initState();
    _minutes = widget.initialMinutes;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Nouveau rappel'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Délai avant l\'événement :'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _options.map((o) {
              final selected = _minutes == o['min'];
              return ChoiceChip(
                label: Text(o['label'] as String),
                selected: selected,
                onSelected: (_) => setState(() => _minutes = o['min'] as int),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            value: _vibration,
            onChanged: (v) => setState(() => _vibration = v),
            title: const Text('Vibration'),
            secondary: const Icon(Icons.vibration),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _loading
              ? null
              : () async {
                  setState(() => _loading = true);
                  final nav = Navigator.of(context);
                  await widget.onConfirm(_minutes, _vibration);
                  if (!mounted) return;
                  nav.pop();
                },
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Ajouter'),
        ),
      ],
    );
  }
}
