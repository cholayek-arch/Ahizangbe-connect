import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'styles.dart';
import 'main.dart';
import 'app_constants.dart';
import 'l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class SignupScreen extends StatefulWidget {
  final VoidCallback? onSignupSuccess;
  const SignupScreen({super.key, this.onSignupSuccess});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  bool _isPasswordStrong(String password) {
    // Au moins 6 caractères
    return password.length >= 6;
  }

  void _signup() async {
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showError(L10n('Français').translate('fill_all_fields_error'));
      return;
    }

    if (!_isValidEmail(email)) {
      _showError("Veuillez saisir une adresse email valide.");
      return;
    }

    if (!_isPasswordStrong(password)) {
      _showError("Le mot de passe doit contenir au moins 6 caractères.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Create user with Firebase Auth
      final UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;

        if (user != null) {
          bool emailSent = true;
          // 1.5 Send email verification
          try {
            await user.sendEmailVerification();
          } catch (e) {
            emailSent = false;
            debugPrint("Erreur lors de l'envoi de l'email de vérification : $e");
          }

          // 2. Save user profile to Firestore
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'name': _nameController.text.trim(),
            'email': _emailController.text.trim(),
            'role': 'Commerçant',
            'city': 'Cotonou',
            'createdAt': FieldValue.serverTimestamp(),
          });

          // 3. Save to SharedPreferences
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(AppConstants.kUserName, _nameController.text.trim());
          await prefs.setString(AppConstants.kUserRole, 'Commerçant');
          await prefs.setString(AppConstants.kUserCity, 'Cotonou');

          if (mounted) {
            setState(() => _isLoading = false);
            
            if (emailSent) {
              _showInfo("Compte crée ! Un e-mail de vérification vous a été envoyé pour confirmer votre adresse et valider l'ouverture de votre compte.");
            } else {
              _showInfo("Compte crée, mais l'e-mail de vérification n'a pas pu être envoyé. Vous pourrez le renvoyer lors de votre prochaine connexion.");
            }
            
            // Return to login screen after 8 seconds to allow reading the message
            Future.delayed(const Duration(seconds: 8), () {
              if (mounted) {
                Navigator.of(context).pop();
              }
            });
          }
        }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String message = "Une erreur est survenue lors de l'inscription.";
        if (e.code == 'weak-password') {
          message = "Le mot de passe est trop faible.";
        } else if (e.code == 'email-already-in-use') {
          message = "Un compte existe déjà pour cet email.";
        }
        _showError(message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError("Erreur inattendue : $e");
      }
    }
  }

  void _signupGoogle() async {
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
        // Enregistrer l'utilisateur Google dans Firestore s'il n'existe pas déjà
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        final String detectedName = user.displayName ?? 'Utilisateur Google';
        
        if (!userDoc.exists) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'name': detectedName,
            'email': user.email,
            'role': 'Acheteur',
            'city': 'Porto-Novo',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.kUserName, userDoc.exists ? (userDoc.data()!['name'] ?? detectedName) : detectedName);
        await prefs.setString(AppConstants.kUserRole, userDoc.exists ? (userDoc.data()!['role'] ?? 'Acheteur') : 'Acheteur');
        await prefs.setString(AppConstants.kUserCity, userDoc.exists ? (userDoc.data()!['city'] ?? 'Porto-Novo') : 'Porto-Novo');

        if (mounted) {
          setState(() => _isLoading = false);
          if (widget.onSignupSuccess != null) {
            widget.onSignupSuccess!();
          } else {
            final NavigationPrincipaleAppState appState = NavigationPrincipaleApp.of(context);
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => NavigationPrincipale(
                themeMode: appState.themeMode,
                locale: appState.locale,
                onThemeModeChanged: appState.setThemeMode,
                onLocaleChanged: appState.setLocale,
              )),
              (route) => false,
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
        duration: const Duration(seconds: 8),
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
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textMain(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      body: Stack(
        children: [
          Positioned(
            top: -80, left: -60,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentSage.withValues(alpha: isDark ? 0.15 : 0.08),
              ),
            ),
          ).animate().scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack, duration: 1000.ms),
          
          Positioned(
            bottom: -100, right: -50,
            child: Container(
              width: 220, height: 220,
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
                  const SizedBox(height: 10),
                  
                  Text(
                    "Créer un compte",
                    style: GoogleFonts.outfit(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      letterSpacing: -1,
                      color: AppColors.textMain(context),
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.1, end: 0),
                  
                  const SizedBox(height: 12),
                  
                  Text(
                    "Rejoignez ${AppConstants.appName} pour optimiser vos achats sur les marchés locaux.",
                    style: AppStyles.body(context).copyWith(
                      fontSize: 15,
                      color: AppColors.textLight(context),
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideX(begin: -0.1, end: 0),

                  const SizedBox(height: 48),

                  _buildTextField(
                    context,
                    label: L10n('Français').translate('name_label'),
                    icon: Icons.person_outline_rounded,
                    controller: _nameController,
                    keyboardType: TextInputType.name,
                  ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 20),

                  _buildTextField(
                    context,
                    label: L10n('Français').translate('email_label'),
                    icon: Icons.email_outlined,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ).animate().fadeIn(delay: 500.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 20),

                  _buildTextField(
                    context,
                    label: L10n('Français').translate('password_label'),
                    icon: Icons.lock_outline_rounded,
                    controller: _passwordController,
                    isPassword: true,
                  ).animate().fadeIn(delay: 600.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signup,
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
                          : const Text("S'INSCRIRE"),
                    ),
                  ).animate().fadeIn(delay: 700.ms).scale(begin: const Offset(0.9, 0.9), delay: 700.ms),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.textLight(context).withValues(alpha: 0.2))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text("OU", style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textLight(context).withValues(alpha: 0.5))),
                      ),
                      Expanded(child: Divider(color: AppColors.textLight(context).withValues(alpha: 0.2))),
                    ],
                  ).animate().fadeIn(delay: 800.ms),

                  const SizedBox(height: 24),

                  SizedBox(
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _signupGoogle,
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

                  const SizedBox(height: 32),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        L10n('Français').translate('have_account'),
                        style: AppStyles.body(context).copyWith(fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.pop(context);
                        },
                        child: Text(
                          L10n('Français').translate('login_link'),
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
                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppColors.textLight(context),
                    size: 20,
                  ),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                )
              : null,
          border: InputBorder.none,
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
