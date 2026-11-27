import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:studylife/entities/evenement.dart';
import 'package:studylife/entities/rappel_evenement.dart';
import 'package:studylife/repositories/evenement_repository.dart';
import 'package:studylife/repositories/rappel_repository.dart';
import 'package:studylife/controllers/evenement_controller.dart';
import 'package:studylife/controllers/rappel_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Future<Database> createTestDb() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS Evenement (
              idEvenement INTEGER PRIMARY KEY AUTOINCREMENT,
              idUtilisateur INTEGER NOT NULL DEFAULT 1,
              titre TEXT NOT NULL,
              typeEvenement TEXT NOT NULL DEFAULT 'COURS',
              matiere TEXT,
              salle TEXT,
              description TEXT,
              dateDebut TEXT NOT NULL,
              dateFin TEXT NOT NULL,
              couleur TEXT NOT NULL DEFAULT '#08979D',
              recurrence TEXT NOT NULL DEFAULT 'AUCUNE',
              dateFinRecurrence TEXT,
              dateCreation TEXT NOT NULL,
              dateModification TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS RappelEvenement (
              idRappel INTEGER PRIMARY KEY AUTOINCREMENT,
              idEvenement INTEGER NOT NULL,
              minutesAvant INTEGER NOT NULL,
              avecVibration INTEGER NOT NULL DEFAULT 1,
              estActif INTEGER NOT NULL DEFAULT 1,
              dateDeclenchement TEXT,
              FOREIGN KEY (idEvenement) REFERENCES Evenement (idEvenement) ON DELETE CASCADE
            )
          ''');
        },
      ),
    );
    return db;
  }

  // ─────────────────────────────────────────────────────────────
  // Groupe 1 : CRUD Evenement
  // ─────────────────────────────────────────────────────────────
  group('CRUD Evenement', () {
    late Database db;
    late _EvenementRepoFfi repo;

    setUp(() async {
      db = await createTestDb();
      repo = _EvenementRepoFfi(db);
    });
    tearDown(() async => await db.close());

    test('insert + getById', () async {
      final ev = _makeEvenement('Mathématiques', '2026-10-26 08:30:00', '2026-10-26 10:30:00');
      final id = await repo.insert(ev);
      expect(id, isPositive);
      final fetched = await repo.getById(id);
      expect(fetched, isNotNull);
      expect(fetched!.titre, 'Mathématiques');
    });

    test('update', () async {
      final id = await repo.insert(_makeEvenement('Maths', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      final fetched = await repo.getById(id);
      await repo.update(fetched!.copyWith(titre: 'Maths Avancées'));
      final updated = await repo.getById(id);
      expect(updated!.titre, 'Maths Avancées');
    });

    test('delete', () async {
      final id = await repo.insert(_makeEvenement('Physique', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      await repo.delete(id);
      expect(await repo.getById(id), isNull);
    });

    test('getAll trié par dateDebut', () async {
      await repo.insert(_makeEvenement('B', '2026-10-26 10:00:00', '2026-10-26 12:00:00'));
      await repo.insert(_makeEvenement('A', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      final all = await repo.getAll();
      expect(all.length, 2);
      expect(all[0].titre, 'A');
      expect(all[1].titre, 'B');
    });
  });

  // ─────────────────────────────────────────────────────────────
  // Groupe 2 : CRUD RappelEvenement
  // ─────────────────────────────────────────────────────────────
  group('CRUD RappelEvenement', () {
    late Database db;
    late _EvenementRepoFfi evRepo;
    late _RappelRepoFfi rapRepo;

    setUp(() async {
      db = await createTestDb();
      evRepo = _EvenementRepoFfi(db);
      rapRepo = _RappelRepoFfi(db);
    });
    tearDown(() async => await db.close());

    test('insert + getByEvenement', () async {
      final evId = await evRepo.insert(_makeEvenement('Chimie', '2026-10-26 14:00:00', '2026-10-26 16:00:00'));
      final rId = await rapRepo.insert(RappelEvenement(idEvenement: evId, minutesAvant: 15));
      expect(rId, isPositive);
      final list = await rapRepo.getByEvenement(evId);
      expect(list.length, 1);
      expect(list.first.minutesAvant, 15);
    });

    test('update rappel', () async {
      final evId = await evRepo.insert(_makeEvenement('Bio', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      final rId = await rapRepo.insert(RappelEvenement(idEvenement: evId, minutesAvant: 15));
      final fetched = (await rapRepo.getByEvenement(evId)).first;
      await rapRepo.update(fetched.copyWith(minutesAvant: 30));
      final updated = await rapRepo.getById(rId);
      expect(updated!.minutesAvant, 30);
    });

    test('delete rappel', () async {
      final evId = await evRepo.insert(_makeEvenement('Bio', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      final rId = await rapRepo.insert(RappelEvenement(idEvenement: evId, minutesAvant: 15));
      await rapRepo.delete(rId);
      expect(await rapRepo.getById(rId), isNull);
    });

    test('ON DELETE CASCADE : suppression événement -> rappels supprimés', () async {
      final evId = await evRepo.insert(_makeEvenement('Géo', '2026-10-27 10:00:00', '2026-10-27 12:00:00'));
      await rapRepo.insert(RappelEvenement(idEvenement: evId, minutesAvant: 15));
      await rapRepo.insert(RappelEvenement(idEvenement: evId, minutesAvant: 60));
      expect((await rapRepo.getByEvenement(evId)).length, 2);

      await evRepo.delete(evId);

      expect(await rapRepo.getByEvenement(evId), isEmpty);
    });
  });

  // ─────────────────────────────────────────────────────────────
  // Groupe 3 : Validation
  // ─────────────────────────────────────────────────────────────
  group('Validation EvenementController', () {
    late EvenementController ctrl;

    setUp(() async {
      final db = await createTestDb();
      ctrl = EvenementController(repository: _EvenementRepoFfi(db));
    });

    test('titre vide -> ArgumentError', () {
      expect(
        () => ctrl.valider(_makeEvenement('   ', '2026-10-26 08:00:00', '2026-10-26 10:00:00')),
        throwsArgumentError,
      );
    });

    test('titre > 100 caractères -> ArgumentError', () {
      expect(
        () => ctrl.valider(_makeEvenement('A' * 101, '2026-10-26 08:00:00', '2026-10-26 10:00:00')),
        throwsArgumentError,
      );
    });

    test('dateFin < dateDebut -> ArgumentError', () {
      expect(
        () => ctrl.valider(_makeEvenement('X', '2026-10-26 10:00:00', '2026-10-26 09:00:00')),
        throwsArgumentError,
      );
    });

    test('dateFin == dateDebut -> ArgumentError', () {
      expect(
        () => ctrl.valider(_makeEvenement('X', '2026-10-26 10:00:00', '2026-10-26 10:00:00')),
        throwsArgumentError,
      );
    });
  });

  // ─────────────────────────────────────────────────────────────
  // Groupe 4 : getByJour / getBySemaine
  // ─────────────────────────────────────────────────────────────
  group('getByJour et getBySemaine (ponctuel & HEBDOMADAIRE)', () {
    late Database db;
    late _EvenementRepoFfi repo;

    setUp(() async {
      db = await createTestDb();
      repo = _EvenementRepoFfi(db);
      // 2026-10-26 = Lundi
      // Événement 1 : ponctuel Lundi 2026-10-26
      await repo.insert(_makeEvenement('Ponctuel S1', '2026-10-26 08:00:00', '2026-10-26 10:00:00',
          recurrence: 'AUCUNE'));
      // Événement 2 : hebdo chaque Lundi, sans fin
      await repo.insert(_makeEvenement('Hebdo Infini', '2026-10-26 10:00:00', '2026-10-26 12:00:00',
          recurrence: 'HEBDOMADAIRE'));
      // Événement 3 : hebdo chaque Lundi, fin le 2026-10-30
      await repo.insert(_makeEvenement('Hebdo Fini', '2026-10-26 14:00:00', '2026-10-26 16:00:00',
          recurrence: 'HEBDOMADAIRE', dateFinRecurrence: '2026-10-30 23:59:59'));
    });
    tearDown(() async => await db.close());

    test('getByJour Lundi S1 -> 3 événements', () async {
      final events = await repo.getByJour(DateTime(2026, 10, 26));
      expect(events.length, 3);
    });

    test('getByJour Mardi S1 -> 0 événements', () async {
      final events = await repo.getByJour(DateTime(2026, 10, 27));
      expect(events.length, 0);
    });

    test('getByJour Lundi S2 -> seul Hebdo Infini', () async {
      final events = await repo.getByJour(DateTime(2026, 11, 2));
      expect(events.length, 1);
      expect(events.first.titre, 'Hebdo Infini');
    });

    test('getBySemaine S1 -> 3 événements', () async {
      final events = await repo.getBySemaine(DateTime(2026, 10, 26), DateTime(2026, 11, 1));
      expect(events.length, 3);
    });

    test('getBySemaine S2 -> 1 événement (Hebdo Infini)', () async {
      final events = await repo.getBySemaine(DateTime(2026, 11, 2), DateTime(2026, 11, 8));
      expect(events.length, 1);
      expect(events.first.titre, 'Hebdo Infini');
    });
  });

  // ─────────────────────────────────────────────────────────────
  // Groupe 5 : Détection de conflits
  // ─────────────────────────────────────────────────────────────
  group('Détection des conflits (detecterConflits)', () {
    late Database db;
    late _EvenementRepoFfi repo;
    late EvenementController ctrl;

    setUp(() async {
      db = await createTestDb();
      repo = _EvenementRepoFfi(db);
      ctrl = EvenementController(repository: repo);
    });
    tearDown(() async => await db.close());

    test('Chevauchement franc -> 1 conflit détecté', () async {
      await repo.insert(_makeEvenement('Cours 1', '2026-10-26 08:30:00', '2026-10-26 10:30:00'));
      final nouveau = _makeEvenement('Cours 2', '2026-10-26 09:30:00', '2026-10-26 11:30:00');
      final conflits = await ctrl.detecterConflits(nouveau);
      expect(conflits.length, 1);
      expect(conflits.first.titre, 'Cours 1');
    });

    test('Événements qui se touchent (fin 10:00 / début 10:00) -> Aucun conflit', () async {
      await repo.insert(_makeEvenement('Matin', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      final nouveau = _makeEvenement('Aprem', '2026-10-26 10:00:00', '2026-10-26 12:00:00');
      final conflits = await ctrl.detecterConflits(nouveau);
      expect(conflits, isEmpty);
    });

    test('Modification d\'un événement existant -> pas de conflit avec lui-même', () async {
      final id = await repo.insert(_makeEvenement('Mon Cours', '2026-10-26 08:00:00', '2026-10-26 10:00:00'));
      final modifie = Evenement(
        idEvenement: id,
        titre: 'Mon Cours Renommé',
        dateDebut: '2026-10-26 08:00:00',
        dateFin: '2026-10-26 10:00:00',
        dateCreation: '2026-10-24 10:00:00',
        dateModification: '2026-10-24 10:00:00',
      );
      final conflits = await ctrl.detecterConflits(modifie);
      expect(conflits, isEmpty);
    });
  });

  // ─────────────────────────────────────────────────────────────
  // Groupe 6 : RappelController - calcul dateDeclenchement
  // ─────────────────────────────────────────────────────────────
  group('RappelController - dateDeclenchement', () {
    late RappelController ctrl;

    setUp(() async {
      final db = await createTestDb();
      ctrl = RappelController(repository: _RappelRepoFfi(db));
    });

    test('15 min avant -> 08:15:00', () {
      expect(
        ctrl.calculerDateDeclenchement('2026-10-26 08:30:00', 15),
        '2026-10-26 08:15:00',
      );
    });

    test('60 min avant -> 07:30:00', () {
      expect(
        ctrl.calculerDateDeclenchement('2026-10-26 08:30:00', 60),
        '2026-10-26 07:30:00',
      );
    });

    test('1440 min avant (1 jour) -> 2026-10-25 08:30:00', () {
      expect(
        ctrl.calculerDateDeclenchement('2026-10-26 08:30:00', 1440),
        '2026-10-25 08:30:00',
      );
    });

    test('ponctuel déjà passé -> aucune occurrence', () {
      final dates = RappelController.calculerOccurrences(
        dateDebut: '2026-10-26 08:30:00',
        minutesAvant: 15,
        maintenant: DateTime(2026, 10, 26, 8, 20),
      );
      expect(dates, isEmpty);
    });

    test('hebdomadaire -> une date par semaine jusqu\'à la fin', () {
      final dates = RappelController.calculerOccurrences(
        dateDebut: '2026-10-26 08:30:00',
        minutesAvant: 15,
        recurrence: 'HEBDOMADAIRE',
        dateFinRecurrence: '2026-11-09 23:59:59',
        maintenant: DateTime(2026, 10, 20),
      );
      expect(dates.length, 3);
      expect(dates.first, DateTime(2026, 10, 26, 8, 15));
      expect(dates.last, DateTime(2026, 11, 9, 8, 15));
    });

    test('hebdomadaire ignore les semaines déjà passées', () {
      final dates = RappelController.calculerOccurrences(
        dateDebut: '2026-10-26 08:30:00',
        minutesAvant: 15,
        recurrence: 'HEBDOMADAIRE',
        maintenant: DateTime(2026, 11, 2, 9),
      );
      expect(dates.first, DateTime(2026, 11, 9, 8, 15));
    });
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

Evenement _makeEvenement(
  String titre,
  String debut,
  String fin, {
  String recurrence = 'AUCUNE',
  String? dateFinRecurrence,
}) {
  return Evenement(
    titre: titre,
    typeEvenement: 'COURS',
    dateDebut: debut,
    dateFin: fin,
    recurrence: recurrence,
    dateFinRecurrence: dateFinRecurrence,
    dateCreation: '2026-10-24 10:00:00',
    dateModification: '2026-10-24 10:00:00',
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Sous-classes concrètes de repositories injectant la DB de test
// ─────────────────────────────────────────────────────────────────────────────

class _EvenementRepoFfi extends EvenementRepository {
  final Database _db;
  _EvenementRepoFfi(this._db);

  @override
  Future<int> insert(Evenement e) => _db.insert('Evenement', e.toMap());

  @override
  Future<int> update(Evenement e) => _db.update(
        'Evenement',
        e.toMap(),
        where: 'idEvenement = ?',
        whereArgs: [e.idEvenement],
      );

  @override
  Future<int> delete(int id) => _db.delete(
        'Evenement',
        where: 'idEvenement = ?',
        whereArgs: [id],
      );

  @override
  Future<Evenement?> getById(int id) async {
    final l = await _db.query('Evenement', where: 'idEvenement = ?', whereArgs: [id]);
    return l.isNotEmpty ? Evenement.fromMap(l.first) : null;
  }

  @override
  Future<List<Evenement>> getAll() async {
    final l = await _db.query('Evenement', orderBy: 'dateDebut ASC');
    return l.map(Evenement.fromMap).toList();
  }
}

class _RappelRepoFfi extends RappelRepository {
  final Database _db;
  _RappelRepoFfi(this._db);

  @override
  Future<int> insert(RappelEvenement r) => _db.insert('RappelEvenement', r.toMap());

  @override
  Future<int> update(RappelEvenement r) => _db.update(
        'RappelEvenement',
        r.toMap(),
        where: 'idRappel = ?',
        whereArgs: [r.idRappel],
      );

  @override
  Future<int> delete(int id) =>
      _db.delete('RappelEvenement', where: 'idRappel = ?', whereArgs: [id]);

  @override
  Future<int> deleteByEvenement(int evId) =>
      _db.delete('RappelEvenement', where: 'idEvenement = ?', whereArgs: [evId]);

  @override
  Future<RappelEvenement?> getById(int id) async {
    final l = await _db.query('RappelEvenement', where: 'idRappel = ?', whereArgs: [id]);
    return l.isNotEmpty ? RappelEvenement.fromMap(l.first) : null;
  }

  @override
  Future<List<RappelEvenement>> getByEvenement(int evId) async {
    final l = await _db.query('RappelEvenement',
        where: 'idEvenement = ?', whereArgs: [evId], orderBy: 'minutesAvant ASC');
    return l.map(RappelEvenement.fromMap).toList();
  }

  @override
  Future<List<RappelEvenement>> getAllActifs() async {
    final l = await _db.query('RappelEvenement',
        where: 'estActif = 1', orderBy: 'dateDeclenchement ASC');
    return l.map(RappelEvenement.fromMap).toList();
  }
}
