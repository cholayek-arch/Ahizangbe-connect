import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'styles.dart';
import 'app_constants.dart';
import 'l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _roleController = TextEditingController();
  final _cityController = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;
  final User? _user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (_user == null) {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _nameController.text = prefs.getString(AppConstants.kUserName) ?? '';
        _roleController.text = prefs.getString(AppConstants.kUserRole) ?? '';
        _cityController.text = prefs.getString(AppConstants.kUserCity) ?? '';
        _isLoading = false;
      });
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_user.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _nameController.text = data['name'] ?? '';
          _roleController.text = data['role'] ?? '';
          _cityController.text = data['city'] ?? '';
        });
      }
    } catch (e) {
      debugPrint("Error loading profile from Firestore: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();

    if (_nameController.text.trim().isEmpty) {
      _showError(L10n.of(context).translate('name_empty_error'));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final profileData = {
        'name': _nameController.text.trim(),
        'role': _roleController.text.trim(),
        'city': _cityController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_user != null) {
        await FirebaseFirestore.instance.collection('users').doc(_user.uid).update(profileData);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.kUserName, _nameController.text.trim());
      await prefs.setString(AppConstants.kUserRole, _roleController.text.trim());
      await prefs.setString(AppConstants.kUserCity, _cityController.text.trim());

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showError("Erreur lors de la sauvegarde : $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
        title: Text(L10n.of(context).translate('edit_profile'), style: AppStyles.h2(context).copyWith(fontSize: 18)),
        centerTitle: true,
        backgroundColor: isDark ? AppColors.surface(context).withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.9),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textMain(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accentSage))
          : SingleChildScrollView(
              padding: const EdgeInsets.only(left: 28, right: 28, top: 120, bottom: 40),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Avatar Header
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accentSage.withValues(alpha: 0.15),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentSage.withValues(alpha: 0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _nameController.text.isNotEmpty ? _nameController.text.substring(0, 1).toUpperCase() : 'U',
                          style: GoogleFonts.outfit(
                            color: AppColors.accentSage,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ).animate().scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack, duration: 600.ms),

                  const SizedBox(height: 48),

                  _buildTextField(
                    context,
                    label: L10n.of(context).translate('full_name'),
                    icon: Icons.person_outline_rounded,
                    controller: _nameController,
                  ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 20),

                  _buildTextField(
                    context,
                    label: L10n.of(context).translate('role_label'),
                    icon: Icons.work_outline_rounded,
                    controller: _roleController,
                  ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 20),

                  _buildTextField(
                    context,
                    label: L10n.of(context).translate('city_label'),
                    icon: Icons.location_city_rounded,
                    controller: _cityController,
                  ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentSage,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        textStyle: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 24, height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : Text(L10n.of(context).translate('save_profile_button')),
                    ),
                  ).animate().fadeIn(delay: 500.ms).scale(begin: const Offset(0.9, 0.9)),
                ],
              ),
            ),
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required String label,
    required IconData icon,
    required TextEditingController controller,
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
        style: GoogleFonts.outfit(fontSize: 15, color: AppColors.textMain(context)),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.outfit(color: AppColors.textLight(context)),
          prefixIcon: Icon(icon, color: AppColors.textLight(context), size: 20),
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
