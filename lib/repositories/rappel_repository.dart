import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../entities/rappel_evenement.dart';

class RappelRepository {
  final DatabaseHelper _databaseHelper;

  RappelRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<int> insert(RappelEvenement rappel) async {
    final Database db = await _databaseHelper.database;
    return await db.insert('RappelEvenement', rappel.toMap());
  }

  Future<int> update(RappelEvenement rappel) async {
    final Database db = await _databaseHelper.database;
    return await db.update(
      'RappelEvenement',
      rappel.toMap(),
      where: 'idRappel = ?',
      whereArgs: [rappel.idRappel],
    );
  }

  Future<int> delete(int idRappel) async {
    final Database db = await _databaseHelper.database;
    return await db.delete(
      'RappelEvenement',
      where: 'idRappel = ?',
      whereArgs: [idRappel],
    );
  }

  Future<int> deleteByEvenement(int idEvenement) async {
    final Database db = await _databaseHelper.database;
    return await db.delete(
      'RappelEvenement',
      where: 'idEvenement = ?',
      whereArgs: [idEvenement],
    );
  }

  Future<RappelEvenement?> getById(int idRappel) async {
    final Database db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'RappelEvenement',
      where: 'idRappel = ?',
      whereArgs: [idRappel],
    );
    if (maps.isNotEmpty) {
      return RappelEvenement.fromMap(maps.first);
    }
    return null;
  }

  Future<List<RappelEvenement>> getByEvenement(int idEvenement) async {
    final Database db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'RappelEvenement',
      where: 'idEvenement = ?',
      whereArgs: [idEvenement],
      orderBy: 'minutesAvant ASC',
    );
    return maps.map((map) => RappelEvenement.fromMap(map)).toList();
  }

  Future<List<RappelEvenement>> getAllActifs() async {
    final Database db = await _databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'RappelEvenement',
      where: 'estActif = 1',
      orderBy: 'dateDeclenchement ASC',
    );
    return maps.map((map) => RappelEvenement.fromMap(map)).toList();
  }
}
