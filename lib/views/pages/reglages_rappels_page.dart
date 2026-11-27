import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../repositories/reglages_emploi_repository.dart';
import '../../services/notification_service.dart';
import '../../services/permission_service.dart';

class ReglagesRappelsPage extends StatefulWidget {
  const ReglagesRappelsPage({super.key});

  @override
  State<ReglagesRappelsPage> createState() => _ReglagesRappelsPageState();
}

class _ReglagesRappelsPageState extends State<ReglagesRappelsPage> {
  final ReglagesEmploiRepository _repo = ReglagesEmploiRepository();
  final PermissionService _permService = PermissionService.instance;

  bool _notificationsActives = true;
  bool _vibrationActive = true;
  int _delaiDefaut = 15;
  String _vueDefaut = 'JOUR';

  bool _notifPermissionGranted = false;
  bool _alarmPermissionGranted = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final notifs = await _repo.getNotificationsActives();
    final vibration = await _repo.getVibrationActive();
    final delai = await _repo.getRappelDefautMinutes();
    final vue = await _repo.getVueParDefaut();

    final notifGranted = await _permService.isNotificationGranted();
    final alarmGranted = await _permService.isExactAlarmGranted();

    setState(() {
      _notificationsActives = notifs;
      _vibrationActive = vibration;
      _delaiDefaut = delai;
      _vueDefaut = vue;
      _notifPermissionGranted = notifGranted;
      _alarmPermissionGranted = alarmGranted;
      _loading = false;
    });
  }

  Future<void> _testerNotification() async {
    final granted =
        await _permService.requestNotificationPermissionOnly();
    if (!mounted) return;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Autorise les notifications pour StudyLife, puis réessaie.',
          ),
        ),
      );
      await _loadSettings();
      return;
    }

    final message = await NotificationService.instance.testerMaintenant();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    await _loadSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Réglages des rappels'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionHeader('NOTIFICATIONS & VIBRATION'),
                SwitchListTile(
                  title: const Text('Activer tous les rappels'),
                  subtitle: const Text(
                      'Recevoir des notifications pour les événements du module 4'),
                  value: _notificationsActives,
                  activeTrackColor: AppColors.primary,
                  onChanged: (val) async {
                    await _repo.setNotificationsActives(val);
                    setState(() => _notificationsActives = val);
                  },
                ),
                SwitchListTile(
                  title: const Text('Vibration'),
                  subtitle: const Text('Faire vibrer le téléphone lors du rappel'),
                  value: _vibrationActive,
                  activeTrackColor: AppColors.primary,
                  onChanged: (val) async {
                    await _repo.setVibrationActive(val);
                    setState(() => _vibrationActive = val);
                  },
                ),
                const Divider(height: 32),
                _buildSectionHeader('DÉLAI PAR DÉFAUT'),
                ListTile(
                  title: const Text('Délai de rappel par défaut'),
                  subtitle: Text('Proposé lors de l\'ajout d\'un événement : $_delaiDefaut minutes avant'),
                  trailing: DropdownButton<int>(
                    value: _delaiDefaut,
                    dropdownColor: AppColors.card,
                    items: const [
                      DropdownMenuItem(value: 5, child: Text('5 min')),
                      DropdownMenuItem(value: 10, child: Text('10 min')),
                      DropdownMenuItem(value: 15, child: Text('15 min')),
                      DropdownMenuItem(value: 30, child: Text('30 min')),
                      DropdownMenuItem(value: 60, child: Text('1 heure')),
                      DropdownMenuItem(value: 1440, child: Text('1 jour')),
                    ],
                    onChanged: (val) async {
                      if (val != null) {
                        await _repo.setRappelDefautMinutes(val);
                        setState(() => _delaiDefaut = val);
                      }
                    },
                  ),
                ),
                const Divider(height: 32),
                _buildSectionHeader('AFFICHAGE PAR DÉFAUT'),
                ListTile(
                  title: const Text('Vue par défaut au démarrage'),
                  subtitle: Text(_vueDefaut == 'JOUR' ? 'Vue journalière' : 'Vue hebdomadaire'),
                  trailing: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'JOUR', label: Text('Jour')),
                      ButtonSegment(value: 'SEMAINE', label: Text('Semaine')),
                    ],
                    selected: {_vueDefaut},
                    onSelectionChanged: (set) async {
                      final val = set.first;
                      await _repo.setVueParDefaut(val);
                      setState(() => _vueDefaut = val);
                    },
                  ),
                ),
                const Divider(height: 32),
                _buildSectionHeader('ÉTAT DES PERMISSIONS MATÉRIELLES'),
                ListTile(
                  leading: Icon(
                    _notifPermissionGranted ? Icons.check_circle : Icons.warning_amber_rounded,
                    color: _notifPermissionGranted ? AppColors.success : AppColors.warning,
                  ),
                  title: const Text('Permission Notifications (Android 13+)'),
                  subtitle: Text(_notifPermissionGranted ? 'Accordée' : 'Non accordée ou refusée'),
                ),
                ListTile(
                  leading: Icon(
                    _alarmPermissionGranted ? Icons.check_circle : Icons.warning_amber_rounded,
                    color: _alarmPermissionGranted ? AppColors.success : AppColors.warning,
                  ),
                  title: const Text('Alarmes exactes (Android 12+)'),
                  subtitle: Text(_alarmPermissionGranted ? 'Accordée' : 'Non accordée (rappels approximatifs)'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _testerNotification,
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Tester notification et vibration'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await _permService.requestNotificationPermissions();
                    _loadSettings();
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Demander / Ouvrir les paramètres système'),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
