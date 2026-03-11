import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Modèle d'une note de liste de courses.
///
/// Inclut [toJson] / [fromJson] pour la persistance via SharedPreferences.
class MarketNote {
  final String id;
  final String title;
  final List<String> items;
  final DateTime createdAt;
  final String marketName;
  final bool isArchived;

  MarketNote({
    required this.id,
    required this.title,
    required this.items,
    required this.createdAt,
    this.marketName = 'Marché Général',
    this.isArchived = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'items': items,
    'createdAt': createdAt.toIso8601String(),
    'marketName': marketName,
    'isArchived': isArchived,
  };

  factory MarketNote.fromJson(Map<String, dynamic> json) {
    // Handle both Firestore Timestamp and String (for backwards compatibility/local storage)
    DateTime parsedDate;
    if (json['createdAt'] is Timestamp) {
      parsedDate = (json['createdAt'] as Timestamp).toDate();
    } else if (json['createdAt'] is String) {
      parsedDate = DateTime.parse(json['createdAt'] as String);
    } else {
      parsedDate = DateTime.now(); // Fallback
    }

    return MarketNote(
      id: json['id'] as String,
      title: json['title'] as String,
      items: List<String>.from(json['items'] as List),
      createdAt: parsedDate,
      marketName: (json['marketName'] as String?) ?? 'Marché Général',
      isArchived: (json['isArchived'] as bool?) ?? false,
    );
  }

  /// Encode une liste de notes en JSON string pour SharedPreferences.
  static String encodeList(List<MarketNote> notes) =>
      jsonEncode(notes.map((n) => n.toJson()).toList());

  /// Décode une JSON string en liste de notes.
  static List<MarketNote> decodeList(String raw) {
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => MarketNote.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
