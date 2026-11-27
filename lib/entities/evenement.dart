class Evenement {
  final int? idEvenement;
  final int idUtilisateur;
  final String titre;
  final String typeEvenement; // COURS, TP, EXAMEN, AUTRE
  final String? matiere;
  final String? salle;
  final String? description;
  final String dateDebut; // yyyy-MM-dd HH:mm:ss
  final String dateFin; // yyyy-MM-dd HH:mm:ss
  final String couleur; // hex, ex: #08979D
  final String recurrence; // AUCUNE, HEBDOMADAIRE
  final String? dateFinRecurrence; // yyyy-MM-dd HH:mm:ss
  final String dateCreation; // yyyy-MM-dd HH:mm:ss
  final String dateModification; // yyyy-MM-dd HH:mm:ss

  const Evenement({
    this.idEvenement,
    this.idUtilisateur = 1,
    required this.titre,
    this.typeEvenement = 'COURS',
    this.matiere,
    this.salle,
    this.description,
    required this.dateDebut,
    required this.dateFin,
    this.couleur = '#08979D',
    this.recurrence = 'AUCUNE',
    this.dateFinRecurrence,
    required this.dateCreation,
    required this.dateModification,
  });

  Map<String, dynamic> toMap() {
    return {
      'idEvenement': idEvenement,
      'idUtilisateur': idUtilisateur,
      'titre': titre,
      'typeEvenement': typeEvenement,
      'matiere': matiere,
      'salle': salle,
      'description': description,
      'dateDebut': dateDebut,
      'dateFin': dateFin,
      'couleur': couleur,
      'recurrence': recurrence,
      'dateFinRecurrence': dateFinRecurrence,
      'dateCreation': dateCreation,
      'dateModification': dateModification,
    };
  }

  factory Evenement.fromMap(Map<String, dynamic> map) {
    return Evenement(
      idEvenement: map['idEvenement'] as int?,
      idUtilisateur: map['idUtilisateur'] as int? ?? 1,
      titre: map['titre'] as String,
      typeEvenement: map['typeEvenement'] as String? ?? 'COURS',
      matiere: map['matiere'] as String?,
      salle: map['salle'] as String?,
      description: map['description'] as String?,
      dateDebut: map['dateDebut'] as String,
      dateFin: map['dateFin'] as String,
      couleur: map['couleur'] as String? ?? '#08979D',
      recurrence: map['recurrence'] as String? ?? 'AUCUNE',
      dateFinRecurrence: map['dateFinRecurrence'] as String?,
      dateCreation: map['dateCreation'] as String,
      dateModification: map['dateModification'] as String,
    );
  }

  Evenement copyWith({
    int? idEvenement,
    int? idUtilisateur,
    String? titre,
    String? typeEvenement,
    String? matiere,
    String? salle,
    String? description,
    String? dateDebut,
    String? dateFin,
    String? couleur,
    String? recurrence,
    String? dateFinRecurrence,
    String? dateCreation,
    String? dateModification,
  }) {
    return Evenement(
      idEvenement: idEvenement ?? this.idEvenement,
      idUtilisateur: idUtilisateur ?? this.idUtilisateur,
      titre: titre ?? this.titre,
      typeEvenement: typeEvenement ?? this.typeEvenement,
      matiere: matiere ?? this.matiere,
      salle: salle ?? this.salle,
      description: description ?? this.description,
      dateDebut: dateDebut ?? this.dateDebut,
      dateFin: dateFin ?? this.dateFin,
      couleur: couleur ?? this.couleur,
      recurrence: recurrence ?? this.recurrence,
      dateFinRecurrence: dateFinRecurrence ?? this.dateFinRecurrence,
      dateCreation: dateCreation ?? this.dateCreation,
      dateModification: dateModification ?? this.dateModification,
    );
  }
}
