import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../controllers/evenement_controller.dart';
import '../../entities/evenement.dart';
import '../../repositories/reglages_emploi_repository.dart';

class EmploiEditeurPage extends StatefulWidget {
  final int? idEvenement;

  const EmploiEditeurPage({super.key, this.idEvenement});

  @override
  State<EmploiEditeurPage> createState() => _EmploiEditeurPageState();
}

class _EmploiEditeurPageState extends State<EmploiEditeurPage> {
  final EvenementController _controller = EvenementController();
  final _formKey = GlobalKey<FormState>();

  // Champs
  final _titreCtrl = TextEditingController();
  final _matiereCtrl = TextEditingController();
  final _salleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _type = 'COURS';
  DateTime _dateDebut = DateTime.now().copyWith(
    hour: 8,
    minute: 0,
    second: 0,
    millisecond: 0,
    microsecond: 0,
  );
  DateTime _dateFin = DateTime.now().copyWith(
    hour: 10,
    minute: 0,
    second: 0,
    millisecond: 0,
    microsecond: 0,
  );
  String _couleur = '#08979D';
  String _recurrence = 'AUCUNE';
  DateTime? _dateFinRecurrence;
  bool _rappelActif = true;
  int _minutesRappel = 15;
  bool _vibrationRappel = true;
  String? _dateCreation;

  bool _isLoading = false;
  bool _isEditing = false;
  int? _idEvenement;

  final List<Map<String, dynamic>> _types = [
    {'val': 'COURS', 'label': 'Cours', 'icon': Icons.school_outlined},
    {'val': 'TP', 'label': 'TP', 'icon': Icons.science_outlined},
    {'val': 'EXAMEN', 'label': 'Examen', 'icon': Icons.assignment_outlined},
    {'val': 'AUTRE', 'label': 'Autre', 'icon': Icons.event_outlined},
  ];

  final List<Map<String, String>> _couleurs = [
    {'hex': '#08979D', 'label': 'Teal'},
    {'hex': '#5E5CE6', 'label': 'Indigo'},
    {'hex': '#FF6B6B', 'label': 'Corail'},
    {'hex': '#F5A623', 'label': 'Orange'},
    {'hex': '#7ED321', 'label': 'Vert'},
    {'hex': '#9B59B6', 'label': 'Violet'},
  ];

  @override
  void initState() {
    super.initState();
    _chargerReglages();
    if (widget.idEvenement != null) {
      _isEditing = true;
      _idEvenement = widget.idEvenement;
      _chargerEvenement();
    }
  }

  Future<void> _chargerReglages() async {
    final reglages = ReglagesEmploiRepository();
    final minutes = await reglages.getRappelDefautMinutes();
    final vibration = await reglages.getVibrationActive();
    final notifications = await reglages.getNotificationsActives();
    if (!mounted) return;
    setState(() {
      _minutesRappel = minutes;
      _vibrationRappel = vibration;
      _rappelActif = notifications;
    });
  }

  Future<void> _chargerEvenement() async {
    setState(() => _isLoading = true);
    try {
      final ev = await _controller.getById(_idEvenement!);
      if (ev != null && mounted) {
        _titreCtrl.text = ev.titre;
        _matiereCtrl.text = ev.matiere ?? '';
        _salleCtrl.text = ev.salle ?? '';
        _descCtrl.text = ev.description ?? '';
        _dateDebut = DateTime.parse(ev.dateDebut);
        _dateFin = DateTime.parse(ev.dateFin);
        _dateCreation = ev.dateCreation;
        _couleur = ev.couleur;
        _recurrence = ev.recurrence;
        _type = ev.typeEvenement;
        if (ev.dateFinRecurrence != null && ev.dateFinRecurrence!.isNotEmpty) {
          _dateFinRecurrence = DateTime.parse(ev.dateFinRecurrence!);
        }
        setState(() {});
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _matiereCtrl.dispose();
    _salleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String _fmt(DateTime dt) => DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);

  Future<void> _pickDateTime({required bool isDebut}) async {
    final initial = isDebut ? _dateDebut : _dateFin;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isDebut) {
        _dateDebut = dt;
        // Ajuster la fin si elle est avant le début
        if (_dateFin.isBefore(_dateDebut)) {
          _dateFin = _dateDebut.add(const Duration(hours: 2));
        }
      } else {
        _dateFin = dt;
      }
    });
  }

  Future<void> _pickDateFinRecurrence() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateFinRecurrence ?? _dateDebut.add(const Duration(days: 90)),
      firstDate: _dateDebut,
      lastDate: DateTime(2035),
    );
    if (date != null && mounted) {
      setState(() {
        _dateFinRecurrence = DateTime(date.year, date.month, date.day, 23, 59, 59);
      });
    }
  }

  Future<void> _sauvegarder() async {
    if (!_formKey.currentState!.validate()) return;

    // Vérification dateFin > dateDebut
    if (!_dateFin.isAfter(_dateDebut)) {
      _showError('La date de fin doit être après la date de début.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final ev = Evenement(
        idEvenement: _idEvenement,
        titre: _titreCtrl.text.trim(),
        typeEvenement: _type,
        matiere: _matiereCtrl.text.trim().isEmpty ? null : _matiereCtrl.text.trim(),
        salle: _salleCtrl.text.trim().isEmpty ? null : _salleCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        dateDebut: _fmt(_dateDebut),
        dateFin: _fmt(_dateFin),
        couleur: _couleur,
        recurrence: _recurrence,
        dateFinRecurrence: _recurrence == 'HEBDOMADAIRE' && _dateFinRecurrence != null
            ? _fmt(_dateFinRecurrence!)
            : null,
        dateCreation: _dateCreation ?? _fmt(DateTime.now()),
        dateModification: _fmt(DateTime.now()),
      );

      // Détection de conflits (avertissement non bloquant)
      final conflits = await _controller.detecterConflits(ev);
      if (conflits.isNotEmpty && mounted) {
        final continuer = await _showConflitsDialog(conflits);
        if (!continuer) {
          setState(() => _isLoading = false);
          return;
        }
      }

      await _controller.enregistrer(
        ev,
        creerRappel: !_isEditing && _rappelActif,
        minutesRappel: _minutesRappel,
        vibrationRappel: _vibrationRappel,
      );
      if (mounted) Navigator.pop(context, true);
    } on ArgumentError catch (e) {
      _showError(e.message.toString());
    } catch (e) {
      _showError('Erreur inattendue : $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<bool> _showConflitsDialog(List<Evenement> conflits) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orange),
            const SizedBox(width: 8),
            const Expanded(child: Text('Conflit d\'horaire')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cet événement chevauche :'),
            const SizedBox(height: 8),
            ...conflits.take(3).map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('• ${c.titre}',
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                  ),
                ),
            if (conflits.length > 3)
              Text('… et ${conflits.length - 3} autre(s).',
                  style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 12),
            const Text('Veux-tu quand même enregistrer ?'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enregistrer quand même'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Color _parseCouleur(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return const Color(0xFF08979D);
    }
  }

  String _formatDt(DateTime dt) =>
      DateFormat('EEE dd/MM HH:mm', 'fr_FR').format(dt);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Modifier l\'événement' : 'Nouvel événement'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton.icon(
              onPressed: _sauvegarder,
              icon: const Icon(Icons.check),
              label: const Text('Sauvegarder'),
            ),
        ],
      ),
      body: _isLoading && _isEditing
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _SectionTitle(label: 'Informations générales'),
                  const SizedBox(height: 10),

                  // Titre
                  TextFormField(
                    controller: _titreCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Titre *',
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Le titre est obligatoire';
                      if (v.trim().length > 100) return 'Maximum 100 caractères';
                      return null;
                    },
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),

                  // Matière
                  TextFormField(
                    controller: _matiereCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Matière',
                      prefixIcon: Icon(Icons.book_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),

                  // Salle
                  TextFormField(
                    controller: _salleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Salle / Lieu',
                      prefixIcon: Icon(Icons.room_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),

                  // Description
                  TextFormField(
                    controller: _descCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      prefixIcon: Icon(Icons.notes_outlined),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                  ),
                  const SizedBox(height: 20),

                  _SectionTitle(label: 'Type'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: _types.map((t) {
                      final selected = _type == t['val'];
                      return ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(t['icon'] as IconData,
                                size: 16,
                                color: selected
                                    ? Theme.of(context).colorScheme.primary
                                    : null),
                            const SizedBox(width: 4),
                            Text(t['label'] as String),
                          ],
                        ),
                        selected: selected,
                        onSelected: (_) => setState(() => _type = t['val'] as String),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  _SectionTitle(label: 'Horaires'),
                  const SizedBox(height: 10),

                  _DateTimeRow(
                    label: 'Début',
                    value: _formatDt(_dateDebut),
                    icon: Icons.play_arrow_outlined,
                    onTap: () => _pickDateTime(isDebut: true),
                  ),
                  const SizedBox(height: 8),
                  _DateTimeRow(
                    label: 'Fin',
                    value: _formatDt(_dateFin),
                    icon: Icons.stop_outlined,
                    onTap: () => _pickDateTime(isDebut: false),
                  ),
                  const SizedBox(height: 20),

                  _SectionTitle(label: 'Récurrence'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Aucune'),
                        selected: _recurrence == 'AUCUNE',
                        onSelected: (_) =>
                            setState(() => _recurrence = 'AUCUNE'),
                      ),
                      ChoiceChip(
                        label: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.repeat, size: 16),
                            SizedBox(width: 4),
                            Text('Hebdomadaire'),
                          ],
                        ),
                        selected: _recurrence == 'HEBDOMADAIRE',
                        onSelected: (_) =>
                            setState(() => _recurrence = 'HEBDOMADAIRE'),
                      ),
                    ],
                  ),
                  if (_recurrence == 'HEBDOMADAIRE') ...[
                    const SizedBox(height: 10),
                    _DateTimeRow(
                      label: 'Fin de récurrence',
                      value: _dateFinRecurrence != null
                          ? DateFormat('dd/MM/yyyy').format(_dateFinRecurrence!)
                          : 'Sans fin',
                      icon: Icons.event_repeat_outlined,
                      onTap: _pickDateFinRecurrence,
                      trailing: _dateFinRecurrence != null
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16),
                              onPressed: () =>
                                  setState(() => _dateFinRecurrence = null),
                              tooltip: 'Supprimer la date de fin',
                            )
                          : null,
                    ),
                  ],
                  const SizedBox(height: 20),

                  if (!_isEditing) ...[
                    _SectionTitle(label: 'Rappel'),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Me prévenir avant le début'),
                      subtitle: Text(
                        _rappelActif
                            ? 'Notification et vibration $_minutesRappel min avant'
                            : 'Aucun rappel pour ce nouvel événement',
                      ),
                      value: _rappelActif,
                      onChanged: (val) => setState(() => _rappelActif = val),
                    ),
                    if (_rappelActif)
                      DropdownButton<int>(
                        value: _minutesRappel,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 5, child: Text('5 minutes avant')),
                          DropdownMenuItem(value: 10, child: Text('10 minutes avant')),
                          DropdownMenuItem(value: 15, child: Text('15 minutes avant')),
                          DropdownMenuItem(value: 30, child: Text('30 minutes avant')),
                          DropdownMenuItem(value: 60, child: Text('1 heure avant')),
                          DropdownMenuItem(value: 1440, child: Text('1 jour avant')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _minutesRappel = val);
                        },
                      ),
                    const SizedBox(height: 20),
                  ],

                  _SectionTitle(label: 'Couleur'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    children: _couleurs.map((c) {
                      final col = _parseCouleur(c['hex']!);
                      final selected = _couleur == c['hex'];
                      return GestureDetector(
                        onTap: () => setState(() => _couleur = c['hex']!),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: col,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: col.withAlpha(128),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    )
                                  ]
                                : null,
                          ),
                          child: selected
                              ? const Icon(Icons.check,
                                  color: Colors.white, size: 18)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 60),
                ],
              ),
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String label;
  const _SectionTitle({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final Widget? trailing;

  const _DateTimeRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: Theme.of(context)
                  .textTheme
                  .bodySmall!
                  .color!
                  .withAlpha(50)),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 11,
                          color:
                              Theme.of(context).textTheme.bodySmall?.color)),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right,
                    color: Theme.of(context).textTheme.bodySmall?.color),
          ],
        ),
      ),
    );
  }
}
