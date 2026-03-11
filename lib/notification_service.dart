import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'market.dart';
import 'l10n.dart';

/// Service de notifications simulées de l'application.
///
/// Les notifications sont stockées en mémoire et affichées via des SnackBars.
/// [unreadCount] est un vrai compteur remis à zéro par [markAllRead].
class NotificationService {
  static final List<MarketNotification> _notifications = [];
  static int _unreadCount = 0;
  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  /// Initialise FCM, les notifications locales et les fuseaux horaires.
  static Future<void> initialize() async {
    // Initialiser les fuseaux horaires pour la planification
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Porto-Novo')); // Bénin

    final messaging = FirebaseMessaging.instance;

    // Demander les permissions (iOS/Web/Android 13+) - Non bloquant
    messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Initialiser les notifications locales pour le premier plan sur Android
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotifications.initialize(initSettings);

    // Écouter les messages en premier plan
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        _handleIncomingMessage(message);
      }
    });

    // Optionnel : Récupérer le token (Non bloquant)
    messaging.getToken().then((token) {
      debugPrint("FCM Token: $token");
    });
  }

  static void _handleIncomingMessage(RemoteMessage message) {
    final notification = message.notification;


    if (notification != null) {
      // Ajouter à la liste interne
      final notif = MarketNotification(
        id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: notification.title ?? 'Alerte Marché',
        body: notification.body ?? '',
        timestamp: DateTime.now(),
        icon: Icons.notifications_active_rounded,
      );
      _notifications.insert(0, notif);
      _unreadCount++;

      // Afficher une notification locale si nécessaire (car FCM ne le fait pas auto en foreground)
      _localNotifications.show(
        notif.hashCode,
        notif.title,
        notif.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'market_alerts_channel',
            'Market Alerts',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }
  }

  /// Envoie une notification et affiche un SnackBar.
  ///
  /// [onViewPressed] est appelé si l'utilisateur presse "VOIR".
  static void sendNotification({
    required BuildContext context,
    required String title,
    required String body,
    IconData icon = Icons.notifications_active_rounded,
    VoidCallback? onViewPressed,
  }) {
    final notif = MarketNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      body: body,
      timestamp: DateTime.now(),
      icon: icon,
    );

    _notifications.insert(0, notif);
    _unreadCount++;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(body, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2D3436),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'VOIR',
          textColor: const Color(0xFF6B8E76),
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            if (onViewPressed != null) {
              onViewPressed();
            }
          },
        ),
      ),
    );

    // Démontage forcé du SnackBar après 4 secondes si l'utilisateur n'a pas réagi
    final messenger = ScaffoldMessenger.of(context);
    Future.delayed(const Duration(seconds: 4), () {
      if (messenger.mounted) {
        messenger.hideCurrentSnackBar();
      }
    });
  }

  /// Marque toutes les notifications comme lues et remet le compteur à 0.
  static void markAllRead() {
    for (final n in _notifications) {
      n.isRead = true;
    }
    _unreadCount = 0;
  }

  /// Marque une notification individuelle comme lue.
  static void markOneRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index].isRead = true;
      if (_unreadCount > 0) _unreadCount--;
    }
  }

  /// Supprime une notification par son identifiant.
  static void removeById(String id) {
    final removed = _notifications.firstWhere(
      (n) => n.id == id,
      orElse: () => MarketNotification(
          id: '', title: '', body: '',
          timestamp: DateTime.now(), icon: Icons.circle),
    );
    if (removed.id.isNotEmpty) {
      if (!removed.isRead && _unreadCount > 0) _unreadCount--;
      _notifications.removeWhere((n) => n.id == id);
    }
  }

  /// Supprime toutes les notifications.
  static void clearAll() {
    _notifications.clear();
    _unreadCount = 0;
  }

  /// Planifie les alertes pour un marché : la veille et le jour même à 08h00.
  static Future<void> scheduleMarketNotifications({
    required Marche market,
    required L10n l10n,
  }) async {
    final nextDate = market.currentNextMarketDate;
    final int baseId = int.tryParse(market.id) ?? market.hashCode;

    // 1. Notification du JOUR MÊME (08:00)
    final dayOf = tz.TZDateTime(
      tz.local, nextDate.year, nextDate.month, nextDate.day, 8, 0,
    );
    
    // Si 8h est passé aujourd'hui, on ne planifie pas pour aujourd'hui (car TZDateTime pourrait déclencher immédiatement)
    if (dayOf.isAfter(tz.TZDateTime.now(tz.local))) {
      await _schedule(
        id: baseId * 2,
        title: "Marché ouvert ! 🧺",
        body: "Le ${market.nom} est ouvert aujourd'hui à ${market.lieu}. Bonne journée !",
        scheduledDate: dayOf,
      );
    }

    // 2. Notification de la VEILLE (08:00)
    final dayBefore = dayOf.subtract(const Duration(days: 1));
    if (dayBefore.isAfter(tz.TZDateTime.now(tz.local))) {
      await _schedule(
        id: baseId * 2 + 1,
        title: "Demain : Jour de marché ! 🔔",
        body: "N'oubliez pas ! Le ${market.nom} ouvre demain à ${market.lieu}.",
        scheduledDate: dayBefore,
      );
    }
  }

  /// Annule les alertes planifiées pour un marché spécifique.
  static Future<void> cancelMarketNotifications(String marketId) async {
    final int baseId = int.tryParse(marketId) ?? marketId.hashCode;
    await _localNotifications.cancel(baseId * 2);
    await _localNotifications.cancel(baseId * 2 + 1);
  }

  static Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
  }) async {
    await _localNotifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'market_reminders_channel',
          'Rappels de Marchés',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static List<MarketNotification> get allNotifications =>
      List.unmodifiable(_notifications);

  /// Nombre de notifications non lues (remis à 0 par [markAllRead]).
  static int get unreadCount => _unreadCount;
}

class MarketNotification {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final IconData icon;
  bool isRead;

  MarketNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.icon,
    this.isRead = false,
  });
}
