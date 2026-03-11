import 'package:cloud_firestore/cloud_firestore.dart';

/// Modèle d'un prix relevé sur le marché.
class NotedPrice {
  final String id;
  final String itemName;
  final double price;
  final String unit;
  final DateTime createdAt;
  final String marketName;
  final bool isArchived;

  NotedPrice({
    required this.id,
    required this.itemName,
    required this.price,
    this.unit = 'Unité',
    required this.createdAt,
    this.marketName = 'Marché Général',
    this.isArchived = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'itemName': itemName,
    'price': price,
    'unit': unit,
    'createdAt': createdAt.toIso8601String(),
    'marketName': marketName,
    'isArchived': isArchived,
  };

  factory NotedPrice.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    if (json['createdAt'] is Timestamp) {
      parsedDate = (json['createdAt'] as Timestamp).toDate();
    } else if (json['createdAt'] is String) {
      parsedDate = DateTime.parse(json['createdAt'] as String);
    } else {
      parsedDate = DateTime.now();
    }

    return NotedPrice(
      id: json['id'] as String,
      itemName: json['itemName'] as String,
      price: (json['price'] as num).toDouble(),
      unit: (json['unit'] as String?) ?? 'Unité',
      createdAt: parsedDate,
      marketName: (json['marketName'] as String?) ?? 'Marché Général',
      isArchived: (json['isArchived'] as bool?) ?? false,
    );
  }
}
