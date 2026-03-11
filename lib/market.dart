import 'l10n.dart';

enum StatutMarche {
  ouvert,
  ferme,
  prochainement
}

enum TypeMeteo {
  ensoleille,
  nuageux,
  pluvieux,
  venteux
}

enum TendancePrix {
  hausse,
  baisse,
  stable
}

/// ===============================
/// MODELE DATA - CALCUL 100% LOCAL
/// ===============================
class Marche {

  final String id;
  final String nom;
  final String lieu;
  final String departement;
  final String frequence;
  final String imageUrl;

  final StatutMarche statut;
  final bool estAime;

  /// Backend managed fields
  TypeMeteo? meteo;
  String? descriptionMeteo;
  bool? isDay;
  double? temperature;

  /// Données de calendrier fournies par l'utilisateur
  /// [derniereDate] : date réelle du dernier marché (ancrage du cycle)
  /// [cycleDays]    : fréquence en jours (ex: 4, 5, 7, 2...)
  final DateTime derniereDate;
  final int cycleDays;

  Marche({
    required this.id,
    required this.nom,
    required this.lieu,
    required this.departement,
    required this.frequence,
    required this.derniereDate,
    required this.cycleDays,
    required this.imageUrl,
    this.statut = StatutMarche.ferme,
    this.estAime = false,
    this.meteo,
    this.descriptionMeteo,
    this.isDay,
    this.temperature,
  });

  // ──────────────────────────────────────────────
  //  CALCUL LOCAL DU PROCHAIN JOUR DE MARCHÉ
  // ──────────────────────────────────────────────

  /// Retourne la date du prochain marché à partir d'aujourd'hui.
  ///
  /// Algorithme :
  ///   1. Partir de [derniereDate] (ancrage réel fourni par l'utilisateur)
  ///   2. Avancer par tranches de [cycleDays] jusqu'à atteindre ou dépasser aujourd'hui
  ///   3. Le résultat est la prochaine occurrence >= aujourd'hui
  DateTime get currentNextMarketDate {
    final today = _today();
    var candidate = DateTime(
      derniereDate.year, derniereDate.month, derniereDate.day,
    );

    if (candidate.isBefore(today)) {
      final daysPast = today.difference(candidate).inDays;
      // Nombre de cycles entiers à sauter pour dépasser aujourd'hui
      final cyclesToSkip = (daysPast / cycleDays).ceil();
      candidate = candidate.add(Duration(days: cyclesToSkip * cycleDays));
    }

    return candidate;
  }

  /// Nombre de jours restant avant le prochain marché (0 = aujourd'hui)
  int get joursAvantProchain {
    return currentNextMarketDate.difference(_today()).inDays;
  }

  /// Date formatée pour l'affichage (ex: "Samedi 7 Mars")
  String dateAbsolue(L10n l10n) {
    final date = currentNextMarketDate;
    final dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final monthKeys = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
    
    return "${l10n.translate(dayKeys[date.weekday - 1])} ${date.day} ${l10n.translate(monthKeys[date.month - 1])}";
  }

  /// Fréquence lisible (ex: "Tous les 4 jours")
  String frequenceLisible(L10n l10n) {
    if (cycleDays == 1) return l10n.translate('daily');
    return l10n.translate('every_x_days').replaceFirst('{}', cycleDays.toString());
  }

  /// Statut calculé dynamiquement selon le nombre de jours restants
  StatutMarche get statutDynamique {
    final days = joursAvantProchain;
    if (days == 0) return StatutMarche.ouvert;
    return StatutMarche.prochainement;
  }

  // ──────────────────────────────────────────────
  //  CHAMP LEGACY (compatibilité market_card.dart)
  // ──────────────────────────────────────────────

  /// Alias pour compatibilité avec les widgets existants
  String get prochaineDate =>
      "${currentNextMarketDate.year.toString().padLeft(4, '0')}"
      "-${currentNextMarketDate.month.toString().padLeft(2, '0')}"
      "-${currentNextMarketDate.day.toString().padLeft(2, '0')}";

  // ──────────────────────────────────────────────
  //  UTILITAIRES
  // ──────────────────────────────────────────────

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }
}

/// ===============================
/// PRIX REFERENCE DATA MODEL
/// ===============================
class PrixReference {

  final String produit;
  double prix;
  final String unite;
  TendancePrix tendance;

  PrixReference({
    required this.produit,
    required this.prix,
    required this.unite,
    required this.tendance,
  });

  String get prixFormate =>
      "${prix.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]} '
      )} FCFA";
}
