import 'package:flutter/material.dart';
import '../../entities/evenement.dart';
import 'badge_type.dart';

class EvenementCard extends StatelessWidget {
  final Evenement evenement;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const EvenementCard({
    super.key,
    required this.evenement,
    this.onTap,
    this.onDelete,
  });

  Color _parseCouleur(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return const Color(0xFF08979D);
    }
  }

  IconData _iconType(String type) {
    switch (type) {
      case 'EXAMEN':
        return Icons.assignment_outlined;
      case 'TP':
        return Icons.science_outlined;
      case 'COURS':
        return Icons.school_outlined;
      default:
        return Icons.event_outlined;
    }
  }

  String _formatHeure(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '--:--';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseCouleur(evenement.couleur);
    final textSecondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border(
                left: BorderSide(color: color, width: 4),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Icône type
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withAlpha(30),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_iconType(evenement.typeEvenement), color: color, size: 20),
                ),
                const SizedBox(width: 12),
                // Contenu
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              evenement.titre,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (evenement.recurrence == 'HEBDOMADAIRE')
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(Icons.repeat, size: 14, color: color),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 12, color: textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            '${_formatHeure(evenement.dateDebut)} – ${_formatHeure(evenement.dateFin)}',
                            style: TextStyle(fontSize: 12, color: textSecondary),
                          ),
                          if (evenement.matiere != null && evenement.matiere!.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            const Text('·', style: TextStyle(color: Colors.grey)),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                evenement.matiere!,
                                style: TextStyle(fontSize: 12, color: textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (evenement.salle != null && evenement.salle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              Icon(Icons.room_outlined, size: 12, color: textSecondary),
                              const SizedBox(width: 4),
                              Text(
                                evenement.salle!,
                                style: TextStyle(fontSize: 12, color: textSecondary),
                              ),
                            ],
                          ),
                        ),
                      BadgeType(type: evenement.typeEvenement, compact: true),
                    ],
                  ),
                ),
                // Bouton supprimer
                if (onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: Colors.redAccent,
                    onPressed: onDelete,
                    tooltip: 'Supprimer',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
