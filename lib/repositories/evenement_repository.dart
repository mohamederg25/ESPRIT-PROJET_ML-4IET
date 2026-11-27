import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../entities/evenement.dart';

class EvenementRepository {
  final DatabaseHelper _databaseHelper;

  EvenementRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<int> insert(Evenement evenement) async {
    final Database db = await _databaseHelper.database;
    return await db.insert('Evenement', evenement.toMap());
  }

  Future<int> update(Evenement evenement) async {
    final Database db = await _databaseHelper.database;
    return await db.update(
      'Evenement',
      evenement.toMap(),
      where: 'idEvenement = ?',
      whereArgs: [evenement.idEvenement],
    );
  }

  Future<int> delete(int idEvenement) async {
    final Database db = await _databaseHelper.database;
    return await db.delete(
      'Evenement',
      where: 'idEvenement = ?',
      whereArgs: [idEvenement],
    );
  }

  Future<Evenement?> getById(int idEvenement) async {
    final Database db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Evenement',
      where: 'idEvenement = ?',
      whereArgs: [idEvenement],
    );
    if (maps.isNotEmpty) {
      return Evenement.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Evenement>> getAll() async {
    final Database db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Evenement',
      orderBy: 'dateDebut ASC',
    );
    return maps.map((map) => Evenement.fromMap(map)).toList();
  }

  /// Récupère tous les événements qui ont lieu un jour donné (format dateJour: yyyy-MM-dd)
  /// Prend en compte les événements du jour ainsi que les récurrences hebdomadaires actives.
  Future<List<Evenement>> getByJour(DateTime date) async {
    final String startOfDay = '${_formatDate(date)} 00:00:00';
    final String endOfDay = '${_formatDate(date)} 23:59:59';
    final int weekday = date.weekday; // 1 = Monday, 7 = Sunday

    final List<Evenement> allEvents = await getAll();
    return allEvents.where((e) {
      if (e.recurrence == 'HEBDOMADAIRE') {
        final DateTime eventStart = DateTime.parse(e.dateDebut);
        if (eventStart.weekday != weekday) return false;
        // Si l'événement d'origine commence après ce jour, il n'a pas encore commencé
        final DateTime dayDate = DateTime(date.year, date.month, date.day);
        final DateTime eventStartDate = DateTime(eventStart.year, eventStart.month, eventStart.day);
        if (eventStartDate.isAfter(dayDate)) return false;

        // Vérifier si dateFinRecurrence est dépassée
        if (e.dateFinRecurrence != null && e.dateFinRecurrence!.isNotEmpty) {
          final DateTime finRec = DateTime.parse(e.dateFinRecurrence!);
          final DateTime finRecDate = DateTime(finRec.year, finRec.month, finRec.day);
          if (dayDate.isAfter(finRecDate)) return false;
        }
        return true;
      } else {
        // Événement simple : commence avant la fin du jour et se termine après le début du jour
        return e.dateDebut.compareTo(endOfDay) <= 0 && e.dateFin.compareTo(startOfDay) >= 0;
      }
    }).toList();
  }

  /// Récupère tous les événements qui ont lieu pendant une semaine donnée
  /// [startOfWeek] doit être le début de la semaine (lundi 00:00:00) et [endOfWeek] la fin (dimanche 23:59:59)
  Future<List<Evenement>> getBySemaine(DateTime startOfWeek, DateTime endOfWeek) async {
    final String startStr = '${_formatDate(startOfWeek)} 00:00:00';
    final String endStr = '${_formatDate(endOfWeek)} 23:59:59';

    final List<Evenement> allEvents = await getAll();
    return allEvents.where((e) {
      if (e.recurrence == 'HEBDOMADAIRE') {
        final DateTime eventStart = DateTime.parse(e.dateDebut);
        final DateTime eventStartDate = DateTime(eventStart.year, eventStart.month, eventStart.day);
        final DateTime endWeekDate = DateTime(endOfWeek.year, endOfWeek.month, endOfWeek.day);
        if (eventStartDate.isAfter(endWeekDate)) return false;

        if (e.dateFinRecurrence != null && e.dateFinRecurrence!.isNotEmpty) {
          final DateTime finRec = DateTime.parse(e.dateFinRecurrence!);
          final DateTime finRecDate = DateTime(finRec.year, finRec.month, finRec.day);
          final DateTime startWeekDate = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
          if (startWeekDate.isAfter(finRecDate)) return false;
        }
        return true;
      } else {
        return e.dateDebut.compareTo(endStr) <= 0 && e.dateFin.compareTo(startStr) >= 0;
      }
    }).toList();
  }

  String _formatDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }
}
