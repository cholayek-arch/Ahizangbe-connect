import 'market.dart';

class MockData {
  // --- LISTE DES MARCHÉS DU BÉNIN ---
  // Source : données utilisateur (référence mars 2026)
  // Le calcul du prochain jour de marché est 100% local :
  //   prochaineDate = derniereDate + (N × cycleDays) tel que prochaineDate >= aujourd'hui
  static List<Marche> tousLesMarches = [
    // LITTORAL
    Marche(
      id: "1", nom: "Marché Dantokpa", lieu: "Cotonou", departement: "Littoral",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 3),
      cycleDays: 4,
      imageUrl: "assets/images/dantokpa.jpg",
    ),

    // OUÉMÉ
    Marche(
      id: "2", nom: "Marché Ouando", lieu: "Porto-Novo", departement: "Ouémé",
      frequence: "chaque 2 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 2,
      imageUrl: "assets/images/ouando.jpg",
    ),
    Marche(
      id: "3", nom: "Marché Adjarra", lieu: "Adjarra", departement: "Ouémé",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/adjarra.jpg",
    ),
    Marche(
      id: "4", nom: "Marché Avrankou", lieu: "Avrankou", departement: "Ouémé",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 3),
      cycleDays: 4,
      imageUrl: "assets/images/avrankou.jpg",
    ),

    // ATLANTIQUE
    Marche(
      id: "5", nom: "Marché Ouidah", lieu: "Ouidah", departement: "Atlantique",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/ouidah.jpg",
    ),
    Marche(
      id: "6", nom: "Marché Allada", lieu: "Allada", departement: "Atlantique",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 4,
      imageUrl: "assets/images/allada.jpg",
    ),

    // ZOU
    Marche(
      id: "7", nom: "Marché Bohicon", lieu: "Bohicon", departement: "Zou",
      frequence: "chaque 5 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 5,
      imageUrl: "assets/images/bohicon.jpg",
    ),

    // COUFFO
    Marche(
      id: "8", nom: "Marché Azovè", lieu: "Aplahoué", departement: "Couffo",
      frequence: "chaque 5 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 5,
      imageUrl: "assets/images/azove.jpg",
    ),
    Marche(
      id: "9", nom: "Marché Klouékanmè", lieu: "Klouékanmè", departement: "Couffo",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/klouekanme.jpg",
    ),
    Marche(
      id: "10", nom: "Marché Dogbo", lieu: "Dogbo", departement: "Couffo",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 4,
      imageUrl: "assets/images/dogbo.jpg",
    ),

    // BORGOU
    Marche(
      id: "11", nom: "Marché Arzéké", lieu: "Parakou", departement: "Borgou",
      frequence: "chaque 7 jours",
      derniereDate: DateTime(2026, 3, 7), // prochain = 07 mars (jour à venir)
      cycleDays: 7,
      imageUrl: "assets/images/parakou.jpg",
    ),
    Marche(
      id: "12", nom: "Marché Nikki", lieu: "Nikki", departement: "Borgou",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 4),
      cycleDays: 4,
      imageUrl: "assets/images/nikki.jpg",
    ),
    Marche(
      id: "13", nom: "Marché Bembèrèkè", lieu: "Bembèrèkè", departement: "Borgou",
      frequence: "chaque 7 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 7,
      imageUrl: "assets/images/bembereke.jpg",
    ),

    // COLLINES
    Marche(
      id: "14", nom: "Marché Glazoué", lieu: "Glazoué", departement: "Collines",
      frequence: "chaque 7 jours",
      derniereDate: DateTime(2026, 3, 4),
      cycleDays: 7,
      imageUrl: "assets/images/glazoue.jpg",
    ),
    Marche(
      id: "15", nom: "Marché Savalou", lieu: "Savalou", departement: "Collines",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/savalou.jpg",
    ),
    Marche(
      id: "16", nom: "Marché Dassa-Zoumè", lieu: "Dassa-Zoumè", departement: "Collines",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 4,
      imageUrl: "assets/images/dassa.jpg",
    ),

    // MONO
    Marche(
      id: "17", nom: "Marché Comé", lieu: "Comé", departement: "Mono",
      frequence: "chaque 5 jours",
      derniereDate: DateTime(2026, 3, 3),
      cycleDays: 5,
      imageUrl: "assets/images/come.jpg",
    ),
    Marche(
      id: "18", nom: "Marché Lokossa", lieu: "Lokossa", departement: "Mono",
      frequence: "chaque 2 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 2,
      imageUrl: "assets/images/lokossa.jpg",
    ),

    // PLATEAU
    Marche(
      id: "19", nom: "Marché Pobè", lieu: "Pobè", departement: "Plateau",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/pobe.jpg",
    ),
    Marche(
      id: "20", nom: "Marché Sakété", lieu: "Sakété", departement: "Plateau",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 3),
      cycleDays: 4,
      imageUrl: "assets/images/sakete.jpg",
    ),
    Marche(
      id: "21", nom: "Marché Kétou", lieu: "Kétou", departement: "Plateau",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/ketou.jpg",
    ),

    // DONGA
    Marche(
      id: "22", nom: "Marché Djougou", lieu: "Djougou", departement: "Donga",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/djougou.jpg",
    ),
    Marche(
      id: "23", nom: "Marché Bassila", lieu: "Bassila", departement: "Donga",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/bassila.jpg",
    ),

    // ATACORA
    Marche(
      id: "24", nom: "Marché Natitingou", lieu: "Natitingou", departement: "Atacora",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 3),
      cycleDays: 4,
      imageUrl: "assets/images/natitingou.jpg",
    ),
    Marche(
      id: "25", nom: "Marché Tanguiéta", lieu: "Tanguiéta", departement: "Atacora",
      frequence: "chaque 7 jours",
      derniereDate: DateTime(2026, 3, 2),
      cycleDays: 7,
      imageUrl: "assets/images/tanguieta.jpg",
    ),
    Marche(
      id: "26", nom: "Marché Kouandé", lieu: "Kouandé", departement: "Atacora",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 4,
      imageUrl: "assets/images/kouande.jpg",
    ),

    // ALIBORI
    Marche(
      id: "27", nom: "Marché Kandi", lieu: "Kandi", departement: "Alibori",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 6),
      cycleDays: 4,
      imageUrl: "assets/images/kandi.jpg",
    ),
    Marche(
      id: "28", nom: "Marché Banikoara", lieu: "Banikoara", departement: "Alibori",
      frequence: "chaque 4 jours",
      derniereDate: DateTime(2026, 3, 5),
      cycleDays: 4,
      imageUrl: "assets/images/banikoara.jpg",
    ),
  ];

  static List<PrixReference> prixQuotidiens = [];
}
