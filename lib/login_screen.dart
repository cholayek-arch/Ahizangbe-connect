import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'styles.dart';
import 'signup_screen.dart';
import 'main.dart';
import 'app_constants.dart';
import 'l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  const LoginScreen({super.key, this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  void _login() async {
    FocusScope.of(context).unfocus();

    if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
      _showError(L10n('Français').translate('fill_all_fields_error'));
      return;
    }

    setState(() => _isLoading = true);
    
    try {
      // 1. Sign in with Firebase Auth
      final UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final User? user = userCredential.user;

      if (user != null) {
        // 1.5 Check if email is verified
        if (!user.emailVerified) {
          setState(() => _isLoading = false);
          _showVerificationDialog(user);
          // Don't sign out yet, we need the session to send verification email
          return;
        }

        // 2. Fetch user profile from Firestore
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data()!;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.kUserName, data['name'] ?? '');
          await prefs.setString(AppConstants.kUserRole, data['role'] ?? 'Utilisateur');
          await prefs.setString(AppConstants.kUserCity, data['city'] ?? 'Cotonou');
        }

        if (mounted) {
          setState(() => _isLoading = false);
          if (widget.onLoginSuccess != null) {
            widget.onLoginSuccess!();
          } else {
            final NavigationPrincipaleAppState appState = NavigationPrincipaleApp.of(context);
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => NavigationPrincipale(
                themeMode: appState.themeMode,
                locale: appState.locale,
                onThemeModeChanged: appState.setThemeMode,
                onLocaleChanged: appState.setLocale,
              )),
            );
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String message = "Erreur d'authentification.";
        if (e.code == 'user-not-found') {
          message = "Aucun utilisateur trouvé pour cet email.";
        } else if (e.code == 'wrong-password') {
          message = "Mot de passe incorrect.";
        } else if (e.code == 'invalid-email') {
          message = "Format d'email invalide.";
        }
        _showError(message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError("Une erreur inattendue est survenue : $e");
      }
    }
  }

  void _loginGoogle() async {
    setState(() => _isLoading = true);
    
    try {
      // Force account selection by signing out first
      await GoogleSignIn().signOut();
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // Obtenir le nom depuis Google ou générer une valeur par défaut
        String userName = user.displayName ?? "Utilisateur Google";
        
        // 1. Récupérer le profil pour voir s'il existe déjà
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
        final doc = await docRef.get();
        final prefs = await SharedPreferences.getInstance();
        
        if (doc.exists) {
          final data = doc.data()!;
          await prefs.setString(AppConstants.kUserName, data['name'] ?? userName);
          await prefs.setString(AppConstants.kUserRole, data['role'] ?? 'Utilisateur');
          await prefs.setString(AppConstants.kUserCity, data['city'] ?? 'Cotonou');
        } else {
          // 2. S'il n'existe pas (première connexion Google), on crée le document
          await docRef.set({
            'name': userName,
            'email': user.email ?? "",
            'role': 'Utilisateur',
            'city': 'Cotonou',
            'createdAt': FieldValue.serverTimestamp(),
          });
          // Et on sauvegarde en local
          await prefs.setString(AppConstants.kUserName, userName);
          await prefs.setString(AppConstants.kUserRole, 'Utilisateur');
          await prefs.setString(AppConstants.kUserCity, 'Cotonou');
        }

        if (mounted) {
          setState(() => _isLoading = false);
          if (widget.onLoginSuccess != null) {
            widget.onLoginSuccess!();
          } else {
            final NavigationPrincipaleAppState appState = NavigationPrincipaleApp.of(context);
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => NavigationPrincipale(
                themeMode: appState.themeMode,
                locale: appState.locale,
                onThemeModeChanged: appState.setThemeMode,
                onLocaleChanged: appState.setLocale,
              )),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError("Erreur Google Sign-In : $e");
      }
    }
  }

  void _showVerificationDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Email non vérifié", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text(
          "Veuillez vérifier votre adresse e-mail pour confirmer l'ouverture de votre compte. Un lien de confirmation vous a été envoyé lors de votre inscription.",
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text("Fermer", style: GoogleFonts.outfit(color: AppColors.textLight(context))),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await user.sendEmailVerification();
                if (context.mounted) {
                  _showInfo("E-mail de vérification renvoyé !");
                  // We can sign out now as the email is sent
                  await FirebaseAuth.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.pop(context);
                }
              } catch (e) {
                if (context.mounted) {
                  _showError("Erreur lors de l'envoi : $e");
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentSage,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text("Renvoyer l'e-mail", style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showInfo(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(msg, style: const TextStyle(color: Colors.white, fontSize: 13))),
          ],
        ),
        backgroundColor: AppColors.accentSage,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(msg, style: const TextStyle(color: Colors.white, fontSize: 13))),
          ],
        ),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColors.background(context),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      body: Stack(
        children: [
          Positioned(
            top: -100, right: -50,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentSage.withValues(alpha: isDark ? 0.15 : 0.08),
              ),
            ),
          ).animate().scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack, duration: 1000.ms),
          
          Positioned(
            bottom: -80, left: -60,
            child: Container(
              width: 200, height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentAmber.withValues(alpha: isDark ? 0.1 : 0.05),
              ),
            ),
          ).animate().scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack, duration: 1200.ms),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),
                  
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.accentSage, Color(0xFF4A6B53)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentSage.withValues(alpha: 0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.storefront_rounded, size: 42, color: Colors.white),
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0, curve: Curves.easeOut),
                  
                  const SizedBox(height: 32),

                  Column(
                    children: [
                      Text(
                        L10n('Français').translate('login_welcome'),
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                          color: AppColors.textLight(context),
                        ),
                      ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0, curve: Curves.easeOut),
                      
                      const SizedBox(height: 12),

                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [AppColors.accentSage, AppColors.accentAmber],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: Text(
                          AppConstants.appName,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                            letterSpacing: -1.5,
                            color: Colors.white,
                          ),
                        ),
                      )
                      .animate(delay: 300.ms)
                      .fadeIn(duration: 1200.ms)
                      .blur(begin: const Offset(10, 10), end: Offset.zero, duration: 1200.ms, curve: Curves.easeOutCubic)
                      .slideX(begin: 0.3, end: 0, duration: 1200.ms, curve: Curves.easeOutCubic)
                      .shimmer(delay: 1400.ms, duration: 1800.ms, color: Colors.white24),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  Text(
                    L10n('Français').translate('login_subtitle'),
                    textAlign: TextAlign.center,
                    style: AppStyles.body(context).copyWith(
                      fontSize: 15,
                      color: AppColors.textLight(context),
                    ),
                  ).animate(delay: 1000.ms).fadeIn(duration: 600.ms),

                  const SizedBox(height: 48),

                  _buildTextField(
                    context,
                    label: L10n('Français').translate('email_label'),
                    icon: Icons.email_outlined,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 32),

                  _buildTextField(
                    context,
                    label: L10n('Français').translate('password_label'),
                    icon: Icons.lock_outline_rounded,
                    controller: _passwordController,
                    isPassword: true,
                  ).animate().fadeIn(delay: 500.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textLight(context),
                        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      child: Text(L10n('Français').translate('forgot_password')),
                    ),
                  ).animate().fadeIn(delay: 600.ms),

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentSage,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        textStyle: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 24, height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : Text(L10n('Français').translate('login_button')),
                    ),
                  ).animate().fadeIn(delay: 700.ms).scale(begin: const Offset(0.9, 0.9), delay: 700.ms),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.textLight(context).withValues(alpha: 0.2))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(L10n('Français').translate('or_divider'), style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textLight(context).withValues(alpha: 0.5))),
                      ),
                      Expanded(child: Divider(color: AppColors.textLight(context).withValues(alpha: 0.2))),
                    ],
                  ).animate().fadeIn(delay: 800.ms),

                  const SizedBox(height: 24),

                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _loginGoogle,
                      icon: SvgPicture.asset(
                        'assets/images/google_logo.svg',
                        height: 20,
                      ),
                      label: Text(
                        L10n('Français').translate('login_google'),
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMain(context),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: isDark ? const Color(0xFF1E2325) : Colors.white,
                        side: BorderSide(color: AppColors.textLight(context).withValues(alpha: 0.2), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 48),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        L10n('Français').translate('no_account'),
                        style: AppStyles.body(context).copyWith(fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen()));
                        },
                        child: Text(
                          L10n('Français').translate('signup_link'),
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentSage,
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 1000.ms),
                  
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required String label,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool isPassword = false,
    String? hint,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        keyboardType: keyboardType,
        style: GoogleFonts.outfit(fontSize: 15, color: AppColors.textMain(context)),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: GoogleFonts.outfit(color: AppColors.textLight(context).withValues(alpha: 0.3)),
          labelStyle: GoogleFonts.outfit(color: AppColors.textLight(context)),
          prefixIcon: Icon(icon, color: AppColors.textLight(context), size: 20),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    color: AppColors.textLight(context),
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.accentSage, width: 2),
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }
}
