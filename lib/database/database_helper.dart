import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const String _databaseName = 'studylife.db';
  static const int _databaseVersion = 1;

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String path = join(dbPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createModule4Tables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Si la base est mise à niveau depuis une version précédente
    await _createModule4Tables(db);
  }

  Future<void> _createModule4Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS Evenement (
        idEvenement INTEGER PRIMARY KEY AUTOINCREMENT,
        idUtilisateur INTEGER NOT NULL DEFAULT 1,
        titre TEXT NOT NULL,
        typeEvenement TEXT NOT NULL DEFAULT 'COURS' CHECK (typeEvenement IN ('COURS', 'TP', 'EXAMEN', 'AUTRE')),
        matiere TEXT,
        salle TEXT,
        description TEXT,
        dateDebut TEXT NOT NULL,
        dateFin TEXT NOT NULL,
        couleur TEXT NOT NULL DEFAULT '#08979D',
        recurrence TEXT NOT NULL DEFAULT 'AUCUNE' CHECK (recurrence IN ('AUCUNE', 'HEBDOMADAIRE')),
        dateFinRecurrence TEXT,
        dateCreation TEXT NOT NULL,
        dateModification TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS RappelEvenement (
        idRappel INTEGER PRIMARY KEY AUTOINCREMENT,
        idEvenement INTEGER NOT NULL,
        minutesAvant INTEGER NOT NULL CHECK (minutesAvant >= 0),
        avecVibration INTEGER NOT NULL DEFAULT 1 CHECK (avecVibration IN (0, 1)),
        estActif INTEGER NOT NULL DEFAULT 1 CHECK (estActif IN (0, 1)),
        dateDeclenchement TEXT,
        FOREIGN KEY (idEvenement) REFERENCES Evenement (idEvenement) ON DELETE CASCADE
      )
    ''');
  }
}
