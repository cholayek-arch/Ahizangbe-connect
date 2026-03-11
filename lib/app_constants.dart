/// Constantes globales de l'application Ahizangbé Connect.
/// Centralise les données statiques qui étaient hardcodées dans les widgets.
class AppConstants {
  AppConstants._();

  // ── Identité de l'application ──────────────────────────────
  static const String appName = 'Ahizangbe CONNECT';

  // ── Profil utilisateur (à remplacer par un vrai système d'auth) ──
  // ── Profil utilisateur (Maintenant géré via SharedPreferences) ──
  // static const String userName = 'Kouabô AKIM';
  // static const String userDisplayName = 'Yekini Akim';
  // static const String userRole = 'Commerçant Grossiste';
  // static const String userCity = 'Cotonou';

  // ── Clés de persistance (SharedPreferences) ──────────────────
  static const String kDarkMode       = 'pref_dark_mode';
  static const String kLanguage       = 'pref_language';
  static const String kFavoriteIds    = 'pref_favorite_ids';
  static const String kSubscribedIds  = 'pref_subscribed_ids';
  static const String kNotes          = 'pref_notes';
  static const String kUserName       = 'pref_user_name';
  static const String kUserRole       = 'pref_user_role';
  static const String kUserCity       = 'pref_user_city';
}
