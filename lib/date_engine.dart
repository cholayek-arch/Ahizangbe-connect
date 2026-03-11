import 'l10n.dart';

class DateEnginePro {

  /// Parse date safely
  static DateTime? _safeParse(String date) {
    try {
      if (date.isEmpty) return null;
      return DateTime.parse(date);
    } catch (_) {
      return null;
    }
  }

  /// Normalize today (remove time component)
  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Calculate days difference
  static int? daysBetweenToday(String dateString) {

    final target = _safeParse(dateString);
    if (target == null) return null;

    final diff = target.difference(_today()).inDays;

    return diff;
  }

  /// Generate market status text (🔥 SMART ENGINE)
  static String marketReadableStatus({
    required String statut,
    required String prochaineDate,
    required L10n l10n,
    int? joursAvantProchain,
  }) {
    // Priority 1: Use the numeric days remaining if available
    if (joursAvantProchain != null) {
      if (joursAvantProchain == 0) return l10n.translate('today');
      if (joursAvantProchain == 1) return l10n.translate('tomorrow');
      // Pour les autres jours : retourner uniquement le nom du jour
      // ex: "Samedi 7 Mars" → "Samedi"
      if (joursAvantProchain > 1) {
        final date = _safeParse(prochaineDate);
        if (date != null) {
          final dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
          return l10n.translate(dayKeys[date.weekday - 1]);
        }
        final parts = prochaineDate.trim().split(' ');
        return parts.isNotEmpty ? parts.first : prochaineDate;
      }
      return l10n.translate('time_ago_days').replaceFirst('{}', joursAvantProchain.abs().toString());
    }

    // Priority 2: Hardcoded status from backend
    if (statut.toLowerCase() == "ouvert") {
      return l10n.translate('today');
    }

    // Priority 3: String parsing fallback
    final String normalized = prochaineDate.toLowerCase();
    if (normalized.contains("aujourd'hui")) return l10n.translate('today');
    if (normalized.contains("demain")) return l10n.translate('tomorrow');

    // Extraire le nom du jour si possible
    final parts = prochaineDate.trim().split(' ');
    return parts.isNotEmpty ? parts.first : prochaineDate;
  }
}
