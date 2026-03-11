import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:download_me/home_screen.dart';
import 'package:download_me/calculator_screen.dart';
import 'package:download_me/notes_screen.dart';
import 'package:download_me/settings_screen.dart';
import 'package:download_me/styles.dart';
import 'package:download_me/app_constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:download_me/login_screen.dart';
import 'package:download_me/l10n.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:download_me/firebase_options.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:download_me/splash_screen.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint("Handling a background message: ${message.messageId}");
}

// Global Navigator Key for context-independent navigation
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (Required for initialization, but doesn't block UI setup as much as others)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Background handler registration
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Note: NotificationService.initialize() and dotenv.load() moved to SplashScreen
  
  runApp(const AhizangbeApp());
}

class AhizangbeApp extends StatelessWidget {
  const AhizangbeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const NavigationPrincipaleApp();
  }
}

class NavigationPrincipaleApp extends StatefulWidget {
  const NavigationPrincipaleApp({super.key});

  static NavigationPrincipaleAppState of(BuildContext context) =>
      context.findAncestorStateOfType<NavigationPrincipaleAppState>()!;

  @override
  State<NavigationPrincipaleApp> createState() =>
      NavigationPrincipaleAppState();
}

class NavigationPrincipaleAppState
    extends State<NavigationPrincipaleApp> {

  ThemeMode _themeMode = ThemeMode.system;
  String _locale = 'Français';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Thème
    final isDark = prefs.getBool(AppConstants.kDarkMode);
    final theme = isDark != null ? (isDark ? ThemeMode.dark : ThemeMode.light) : ThemeMode.system;
    
    // Langue
    final lang = prefs.getString(AppConstants.kLanguage) ?? 'Français';
    
    setState(() {
      _themeMode = theme;
      _locale = lang;
    });
  }

  void setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.kDarkMode, mode == ThemeMode.dark);
  }

  void setLocale(String lang) async {
    setState(() => _locale = lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.kLanguage, lang);
  }

  ThemeMode get themeMode => _themeMode;
  String get locale => _locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      
      localizationsDelegates: [
        L10nDelegate(_locale),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr'),
      ],

      themeMode: _themeMode,

      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.backgroundLight,
        textTheme: GoogleFonts.outfitTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accentSage,
          brightness: Brightness.light,
          surface: AppColors.surfaceLight,
        ),
      ),

      darkTheme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.backgroundDark,
        textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accentSage,
          brightness: Brightness.dark,
          surface: AppColors.surfaceDark,
        ),
      ),

      home: SplashScreen(
        onInitializationComplete: () {
          final user = FirebaseAuth.instance.currentUser;
          // Si l'utilisateur est connecté et (soit son email est vérifié, soit il utilise Google)
          if (user != null && (user.emailVerified || user.providerData.any((p) => p.providerId == 'google.com'))) {
            navigatorKey.currentState?.pushReplacement(
              MaterialPageRoute(
                builder: (context) => NavigationPrincipale(
                  themeMode: _themeMode,
                  locale: _locale,
                  onThemeModeChanged: setThemeMode,
                  onLocaleChanged: setLocale,
                ),
              ),
            );
          } else {
            navigatorKey.currentState?.pushReplacement(
              MaterialPageRoute(
                builder: (context) => LoginScreen(
                  onLoginSuccess: () {
                    navigatorKey.currentState?.pushReplacement(
                      MaterialPageRoute(
                        builder: (context) => NavigationPrincipale(
                          themeMode: _themeMode,
                          locale: _locale,
                          onThemeModeChanged: setThemeMode,
                          onLocaleChanged: setLocale,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }
        },
      ),
    );
  }
}

class NavigationPrincipale extends StatefulWidget {
  final ThemeMode themeMode;
  final String locale;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<String> onLocaleChanged;

  const NavigationPrincipale({
    super.key,
    required this.themeMode,
    required this.locale,
    required this.onThemeModeChanged,
    required this.onLocaleChanged,
  });

  @override
  State<NavigationPrincipale> createState() =>
      _NavigationPrincipaleState();
}

class _NavigationPrincipaleState extends State<NavigationPrincipale> {
  int _index = 0;

  bool get _darkMode => widget.themeMode == ThemeMode.dark;


  void _openNotifications() {
    setState(() => _index = 3);
  }

  List<Widget> _buildScreens() {
    return [
      HomeScreen(onOpenNotifications: _openNotifications),   
      const NotesScreen(),
      const CalculatorScreen(),
      SettingsScreen(
        darkMode: _darkMode,
        onDarkModeChanged: (val) {
          widget.onThemeModeChanged(
            val ? ThemeMode.dark : ThemeMode.light,
          );
        },
        onLocaleChanged: widget.onLocaleChanged,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _buildScreens(),
      ),
      bottomNavigationBar: Container(
        height: 90,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface(context),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:
                    Theme.of(context).brightness == Brightness.dark ? 0.3 : 0.04),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(0, Icons.home_filled, L10n.of(context).translate('nav_home')),
              _buildNavItem(1, Icons.edit_note_rounded, L10n.of(context).translate('nav_notes')),
              _buildNavItem(2, Icons.calculate_rounded, L10n.of(context).translate('nav_calc')),
              _buildNavItem(3, Icons.settings_rounded, L10n.of(context).translate('nav_settings')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _index == index;
    return GestureDetector(
      onTap: () => setState(() => _index = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentSage.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.accentSage : AppColors.textLight(context).withValues(alpha: 0.2),
              size: 24,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: AppStyles.body(context).copyWith(
                  color: AppColors.accentSage,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
