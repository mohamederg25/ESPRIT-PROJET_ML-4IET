import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../constants/app_colors.dart';
import '../../entities/evenement.dart';
import 'badge_type.dart';

class VueSemaine extends StatelessWidget {
  final DateTime startOfWeek;
  final List<Evenement> evenements;
  final Function(Evenement) onEventTap;

  const VueSemaine({
    super.key,
    required this.startOfWeek,
    required this.evenements,
    required this.onEventTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: 7,
      itemBuilder: (context, index) {
        final DateTime day = startOfWeek.add(Duration(days: index));
        final bool isToday = _isSameDay(day, DateTime.now());
        final String dayTitle = DateFormat('EEEE d MMMM', 'fr_FR').format(day);

        final dayEvents = evenements.where((e) {
          final DateTime debut = DateTime.parse(e.dateDebut);
          if (e.recurrence == 'HEBDOMADAIRE') {
            return debut.weekday == day.weekday;
          }
          return debut.year == day.year &&
              debut.month == day.month &&
              debut.day == day.day;
        }).toList();

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isToday
                  ? AppColors.primary.withAlpha(120)
                  : Colors.white.withAlpha(10),
              width: isToday ? 1.5 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dayTitle[0].toUpperCase() + dayTitle.substring(1),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isToday ? AppColors.primary : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${dayEvents.length} cours',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (dayEvents.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Aucun événement prévu',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  ...dayEvents.map(
                    (ev) => InkWell(
                      onTap: () => onEventTap(ev),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border(
                            left: BorderSide(
                              color: _hexToColor(ev.couleur),
                              width: 4,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '${_formatHour(ev.dateDebut)} - ${_formatHour(ev.dateFin)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ev.titre,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            BadgeType(type: ev.typeEvenement, compact: true),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatHour(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return DateFormat('HH:mm').format(dt);
    } catch (_) {
      return '';
    }
  }

  Color _hexToColor(String hex) {
    try {
      final buffer = StringBuffer();
      if (hex.length == 6 || hex.length == 7) buffer.write('ff');
      buffer.write(hex.replaceFirst('#', ''));
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
