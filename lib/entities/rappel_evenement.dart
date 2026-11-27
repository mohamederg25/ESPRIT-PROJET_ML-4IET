class RappelEvenement {
  final int? idRappel;
  final int idEvenement;
  final int minutesAvant; // 5, 10, 15, 30, 60, 1440...
  final bool avecVibration;
  final bool estActif;
  final String? dateDeclenchement; // yyyy-MM-dd HH:mm:ss

  const RappelEvenement({
    this.idRappel,
    required this.idEvenement,
    required this.minutesAvant,
    this.avecVibration = true,
    this.estActif = true,
    this.dateDeclenchement,
  });

  Map<String, dynamic> toMap() {
    return {
      'idRappel': idRappel,
      'idEvenement': idEvenement,
      'minutesAvant': minutesAvant,
      'avecVibration': avecVibration ? 1 : 0,
      'estActif': estActif ? 1 : 0,
      'dateDeclenchement': dateDeclenchement,
    };
  }

  factory RappelEvenement.fromMap(Map<String, dynamic> map) {
    return RappelEvenement(
      idRappel: map['idRappel'] as int?,
      idEvenement: map['idEvenement'] as int,
      minutesAvant: map['minutesAvant'] as int,
      avecVibration: (map['avecVibration'] as int?) == 1,
      estActif: (map['estActif'] as int?) == 1,
      dateDeclenchement: map['dateDeclenchement'] as String?,
    );
  }

  RappelEvenement copyWith({
    int? idRappel,
    int? idEvenement,
    int? minutesAvant,
    bool? avecVibration,
    bool? estActif,
    String? dateDeclenchement,
  }) {
    return RappelEvenement(
      idRappel: idRappel ?? this.idRappel,
      idEvenement: idEvenement ?? this.idEvenement,
      minutesAvant: minutesAvant ?? this.minutesAvant,
      avecVibration: avecVibration ?? this.avecVibration,
      estActif: estActif ?? this.estActif,
      dateDeclenchement: dateDeclenchement ?? this.dateDeclenchement,
    );
  }
}
