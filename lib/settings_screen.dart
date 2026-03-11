import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'styles.dart';
import 'app_constants.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'l10n.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:package_info_plus/package_info_plus.dart';


/// Settings Page – Ultra Premium Version
class SettingsScreen extends StatefulWidget {
  final bool darkMode;
  final ValueChanged<bool>? onDarkModeChanged;
  final ValueChanged<String>? onLocaleChanged;

  const SettingsScreen({
    super.key,
    this.darkMode = false,
    this.onDarkModeChanged,
    this.onLocaleChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late bool _darkMode;
  bool _pushEnabled = true;
  String _selectedLanguage = "Français";
  
  String _userName = 'Utilisateur';
  String _userRole = 'Acheteur';
  String _userCity = 'Cotonou';
  String _appVersion = '1.0.0';

  final List<String> _languages = const [
    "Français",
    "Fon (Fongbé)",
    "English",
    "Yoruba",
  ];

  @override
  void initState() {
    super.initState();
    _darkMode = widget.darkMode;
    _loadPrefs();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _appVersion = info.version;
      });
    }
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _darkMode = widget.darkMode;
    }
  }

  // ── PERSISTANCE ──────────────────────────────────────────────

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selectedLanguage =
          prefs.getString(AppConstants.kLanguage) ?? "Français";
      _pushEnabled = prefs.getBool('pref_push_enabled') ?? true;
      _userName = prefs.getString(AppConstants.kUserName) ?? 'Utilisateur';
      _userRole = prefs.getString(AppConstants.kUserRole) ?? 'Acheteur';
      _userCity = prefs.getString(AppConstants.kUserCity) ?? 'Cotonou';
    });
  }

  Future<void> _saveLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.kLanguage, lang);
    // On force un rebuild global si nécessaire ou on laisse le state local gérer pour cet écran
  }

  Future<void> _savePushEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pref_push_enabled', value);
  }

  // ── CALLBACKS ────────────────────────────────────────────────

  void _toggleTheme(bool value) {
    setState(() => _darkMode = value);
    widget.onDarkModeChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _darkMode;

    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 700),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                _buildHeader(context, isDark),
                const SizedBox(height: 28),
                _buildSection(L10n.of(context).translate('user_profile'), isDark, context, children: [
                  _buildProfileCard(isDark, context),
                ]),
                const SizedBox(height: 24),
                _buildSection(L10n.of(context).translate('preferences'), isDark, context, children: [
                  _buildSwitchTile(
                    context,
                    icon: Icons.notifications_active_outlined,
                    title: L10n.of(context).translate('market_alerts'),
                    subtitle: L10n.of(context).translate('market_alerts_desc'),
                    value: _pushEnabled,
                    onChanged: (v) {
                      setState(() => _pushEnabled = v);
                      _savePushEnabled(v);
                    },
                    isDark: isDark,
                  ),

                  _buildLanguageTile(isDark, context),

                  _buildSwitchTile(
                    context,
                    icon: Icons.dark_mode_outlined,
                    title: L10n.of(context).translate('dark_mode'),
                    subtitle: _darkMode 
                      ? L10n.of(context).translate('enabled') 
                      : L10n.of(context).translate('disabled'),
                    value: _darkMode,
                    onChanged: _toggleTheme,
                    isDark: isDark,
                  ),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _buildIconBubble(Icons.share_rounded, isDark, context),
                    title: Text(L10n.of(context).translate('share_app'),
                        style: AppStyles.body(context)
                            .copyWith(fontWeight: FontWeight.bold, color: AppColors.textMain(context))),
                    trailing: Icon(Icons.chevron_right, color: AppColors.textLight(context), size: 20),
                    onTap: () async {
                      try {
                        const channel = MethodChannel('com.example.download_me/app_info');
                        final String? apkPath = await channel.invokeMethod('getApkPath');
                        
                        if (!context.mounted) return;
                        if (apkPath != null) {
                          // ignore: deprecated_member_use
                          await Share.shareXFiles(
                            [XFile(apkPath)],
                            text: L10n.of(context).translate('share_message'),
                          );
                        } else {
                          // Fallback to text if path is null
                          // ignore: deprecated_member_use
                          await Share.share(L10n.of(context).translate('share_message'));
                        }
                      } catch (e) {
                        debugPrint("Error sharing APK: $e");
                        if (!context.mounted) return;
                        // Fallback to text if error
                        // ignore: deprecated_member_use
                        await Share.share(L10n.of(context).translate('share_message'));
                      }
                    },
                  ),
                ]),

                const SizedBox(height: 24),
                _buildSection(L10n.of(context).translate('about'), isDark, context, children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: AppColors.background(context).withValues(alpha: 0.5),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 90,
                            height: 90,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          L10n.of(context).translate('app_description_title'),
                          style: AppStyles.h2(context).copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          L10n.of(context).translate('app_description'),
                          textAlign: TextAlign.center,
                          style: AppStyles.body(context).copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        Divider(color: AppColors.textLight(context).withValues(alpha: 0.1)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "${L10n.of(context).translate('app_version')} $_appVersion",
                              style: AppStyles.body(context).copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textLight(context).withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ]),

                const SizedBox(height: 24),
                _buildSection(L10n.of(context).translate('account'), isDark, context, children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _buildIconBubble(Icons.logout_rounded, isDark, context, color: Colors.red.shade400),
                    title: Text(L10n.of(context).translate('logout'),
                        style: AppStyles.body(context)
                            .copyWith(fontWeight: FontWeight.bold, color: Colors.red.shade400)),
                    onTap: () => _showLogoutConfirmation(context),
                  ),
                ]),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// HEADER PREMIUM
  Widget _buildHeader(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          L10n.of(context).translate('settings_title'),
          style: AppStyles.h1(context),
        ),
        const SizedBox(height: 8),
        Text(
          L10n.of(context).translate('settings_subtitle'),
          style: AppStyles.body(context),
        ),
      ],
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(L10n.of(context).translate('logout_title'), style: AppStyles.h2(context)),
        content: Text(L10n.of(context).translate('logout_desc'), style: AppStyles.body(context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(L10n.of(context).translate('cancel'), style: AppStyles.body(context).copyWith(color: AppColors.textLight(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              // Reset language to French on logout
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(AppConstants.kLanguage, 'Français');
              widget.onLocaleChanged?.call('Français');
              if (!context.mounted) return;
              Navigator.pop(ctx);
              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: Text(L10n.of(context).translate('logout')),
          ),
        ],
      ),
    );
  }

  /// SECTION CONTAINER PREMIUM
  Widget _buildSection(String title, bool isDark, BuildContext context,
      {required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        color: AppColors.surface(context),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 8),
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppStyles.body(context).copyWith(
              fontSize: 10,
              letterSpacing: 1.3,
              fontWeight: FontWeight.w900,
              color: AppColors.accentSage,
            ),
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }

  /// PROFILE CARD PREMIUM
  Widget _buildProfileCard(bool isDark, BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
        if (result == true && mounted) {
          // Si le profil a été modifié, on demande à recharger les données
          _loadPrefs();
        }
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [AppColors.surface(context), AppColors.background(context)]
                : [const Color(0xFFF0F9FF), const Color(0xFFE0F2FE)],
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.accentSage.withValues(alpha: 0.2),
              child: Text(
                _userName.isNotEmpty ? _userName.substring(0, 1).toUpperCase() : 'U',
                style: GoogleFonts.outfit(
                  color: AppColors.accentSage,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _userName,
                    style: AppStyles.h2(context).copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "$_userRole • $_userCity",
                    style: AppStyles.body(context).copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.textLight(context)),
          ],
        ),
      ),
    );
  }

  /// SWITCH TILE PREMIUM
  Widget _buildSwitchTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _buildIconBubble(icon, isDark, context),
      title: Text(title,
          style: AppStyles.body(context)
              .copyWith(fontWeight: FontWeight.bold, color: AppColors.textMain(context))),
      subtitle: subtitle != null
          ? Text(subtitle, style: AppStyles.body(context).copyWith(fontSize: 11))
          : null,
      trailing: Switch.adaptive(
        value: value,
        activeTrackColor: AppColors.accentSage,
        onChanged: onChanged,
      ),
      onTap: () => onChanged(!value),
    );
  }

  Widget _buildLanguageTile(bool isDark, BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _buildIconBubble(Icons.language, isDark, context),
      title: Text(L10n.of(context).translate('interface_language'),
          style: AppStyles.body(context)
              .copyWith(fontWeight: FontWeight.bold, color: AppColors.textMain(context))),
      subtitle: Text(_selectedLanguage,
          style: AppStyles.body(context).copyWith(fontSize: 11)),
      trailing: PopupMenuButton<String>(
        color: AppColors.surface(context),
        icon: Icon(Icons.arrow_drop_down_circle_outlined,
            color: AppColors.textLight(context)),
        onSelected: (value) {
          setState(() => _selectedLanguage = value);
          _saveLanguage(value);
          widget.onLocaleChanged?.call(value);
        },
        itemBuilder: (_) => _languages
            .map((e) =>
                PopupMenuItem(value: e, child: Text(e, style: AppStyles.body(context))))
            .toList(),
      ),
    );
  }

  Widget _buildIconBubble(IconData icon, bool isDark, BuildContext context, {Color? color}) {
    final c = color ?? AppColors.accentSage;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? Colors.white10 : c.withValues(alpha: 0.05),
      ),
      child: Icon(icon, size: 18, color: c),
    );
  }
}
