import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'notification_service.dart';
import 'styles.dart';
import 'l10n.dart';

/// Centre de notifications — bottom sheet plein écran.
///
/// Affiche toutes les [MarketNotification] en ordre chronologique inverse,
/// groupées par date (Aujourd'hui / Hier / plus ancien).
/// Permet de marquer tout comme lu ou de vider l'historique.
class NotificationsCenter extends StatefulWidget {
  const NotificationsCenter({super.key});

  @override
  State<NotificationsCenter> createState() => _NotificationsCenterState();
}

class _NotificationsCenterState extends State<NotificationsCenter> {

  @override
  void initState() {
    super.initState();
    // Marquer tout comme lu à l'ouverture
    NotificationService.markAllRead();
  }

  List<MarketNotification> get _notifications =>
      NotificationService.allNotifications.toList();

  void _clearAll() {
    NotificationService.clearAll();
    setState(() {});
  }

  // ── Regroupement par date ──────────────────────────────────

  Map<String, List<MarketNotification>> _grouped() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final Map<String, List<MarketNotification>> result = {
      L10n.of(context).translate('grouped_today'): [],
      L10n.of(context).translate('grouped_yesterday'): [],
      L10n.of(context).translate('grouped_older'): [],
    };

    for (final n in _notifications) {
      final d = DateTime(n.timestamp.year, n.timestamp.month, n.timestamp.day);
      if (d == today) {
        result[L10n.of(context).translate('grouped_today')]!.add(n);
      } else if (d == yesterday) {
        result[L10n.of(context).translate('grouped_yesterday')]!.add(n);
      } else {
        result[L10n.of(context).translate('grouped_older')]!.add(n);
      }
    }

    // Supprimer les groupes vides
    result.removeWhere((_, v) => v.isEmpty);
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final grouped = _grouped();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [

          // ── HANDLE ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 4),
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.textLight(context).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // ── HEADER ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
            child: Row(
              children: [
                // Icône avec gradient
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.accentSage, AppColors.accentSage.withValues(alpha: 0.7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentSage.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.notifications_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(L10n.of(context).translate('notifications_center_title'),
                          style: GoogleFonts.outfit(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textMain(context),
                          )),
                      Text(
                        _notifications.isEmpty
                            ? L10n.of(context).translate('no_notifications')
                            : "${_notifications.length} notification${_notifications.length > 1 ? 's' : ''}",
                        style: AppStyles.body(context).copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                // Bouton vider
                if (_notifications.isNotEmpty)
                  TextButton.icon(
                    onPressed: _clearAll,
                    icon: Icon(Icons.delete_sweep_rounded,
                        size: 18, color: AppColors.textLight(context)),
                    label: Text(L10n.of(context).translate('clear_all'),
                        style: AppStyles.body(context)
                            .copyWith(fontSize: 12, color: AppColors.textLight(context))),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                  ),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms),

          const Divider(height: 1, indent: 24, endIndent: 24),
          const SizedBox(height: 8),

          // ── CONTENU ─────────────────────────────────────────
          Expanded(
            child: _notifications.isEmpty
                ? _buildEmptyState()
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      for (final entry in grouped.entries) ...[
                        _buildGroupHeader(entry.key, isDark),
                        const SizedBox(height: 8),
                        ...entry.value.asMap().entries.map((e) =>
                            _buildNotifCard(e.value, e.key, isDark)),
                        const SizedBox(height: 16),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ── WIDGETS INTERNES ────────────────────────────────────────

  Widget _buildGroupHeader(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
              color: AppColors.accentSage,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              color: AppColors.accentSage.withValues(alpha: 0.2),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotifCard(MarketNotification notif, int index, bool isDark) {
    final timeStr = _formatTime(notif.timestamp);

    return Dismissible(
      key: Key(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) {
        NotificationService.removeById(notif.id);
        setState(() {});
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: notif.isRead
                ? Colors.transparent
                : AppColors.accentSage.withValues(alpha: isDark ? 0.3 : 0.15),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              NotificationService.markOneRead(notif.id);
              setState(() {});
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Icône colorée
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentSage.withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(notif.icon, color: AppColors.accentSage, size: 20),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                notif.title,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain(context),
                                ),
                              ),
                            ),
                            // Point unread
                            if (!notif.isRead)
                              Container(
                                width: 8, height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.accentSage,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notif.body,
                          style: AppStyles.body(context).copyWith(fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.access_time_rounded,
                                size: 11,
                                color: AppColors.textLight(context).withValues(alpha: 0.6)),
                            const SizedBox(width: 4),
                            Text(
                              timeStr,
                              style: AppStyles.body(context).copyWith(
                                  fontSize: 11,
                                  color: AppColors.textLight(context).withValues(alpha: 0.6)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ).animate(delay: (index * 60).ms)
          .fadeIn(duration: 350.ms)
          .slideX(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.accentSage.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_none_rounded,
              size: 52,
              color: AppColors.accentSage.withValues(alpha: 0.5),
            ),
          ).animate().scale(
                begin: const Offset(0.7, 0.7),
                end: const Offset(1, 1),
                duration: 600.ms,
                curve: Curves.elasticOut,
              ),
          const SizedBox(height: 20),
          Text(
            L10n.of(context).translate('no_notifications'),
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textMain(context),
            ),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),
          Text(
            L10n.of(context).translate('empty_notif_desc'),
            textAlign: TextAlign.center,
            style: AppStyles.body(context).copyWith(fontSize: 13),
          ).animate().fadeIn(delay: 350.ms),
        ],
      ),
    );
  }

  // ── UTILITAIRES ─────────────────────────────────────────────

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return L10n.of(context).translate('time_just_now');
    if (diff.inMinutes < 60) {
      return L10n.of(context).translate('time_ago_min').replaceFirst('{}', diff.inMinutes.toString());
    }
    if (diff.inHours < 24) {
      return L10n.of(context).translate('time_ago_hours').replaceFirst('{}', diff.inHours.toString());
    }
    return "${dt.day}/${dt.month}/${dt.year}";
  }
}
