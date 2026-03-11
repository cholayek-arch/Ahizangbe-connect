import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'market.dart';

class AiPriceService {
  static final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? "";

  static Future<List<PrixReference>?> getMarketPrices() async {
    // 1. Tenter de charger le cache
    final cachedData = await _getCachedPrices();
    
    if (_apiKey.isEmpty) return cachedData;

    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: _apiKey,
      );

      final prompt = '''
Tu es un expert en économie rurale et en prix des denrées alimentaires au Bénin.
Ta mission est de fournir les prix actuels RÉELS et CRÉDIBLES (en FCFA) pour les produits suivants sur les marchés béninois (Dantokpa, Bohicon, Parakou, etc.). Pas d'approximations, pas de fourchettes, juste des prix moyens basés sur les données les plus récentes disponibles (2026).

Produits à analyser :
- Maïs (Sac de 100kg)
- Gari (Bassine)
- Huile végétale (Bidon 25L)
- Riz importé (Sac 50kg)
- Haricot (Sac 100kg)
- Piment frais (Grand panier)
- Tomate (Grand panier)
- Oignon (Sac)

Pour chaque produit, fournis :
1. Le prix moyen actuel en FCFA.
2. La tendance actuelle (hausse, baisse, stable).
3. L'unité de mesure standard.

La réponse DOIT ETRE UNIQUEMENT ET STRICTEMENT DU JSON VALIDE avec cette structure :
{
  "prix": [
    {
      "produit": "Nom du produit",
      "valeur": double,
      "unite": "Unité",
      "tendance": "hausse" | "baisse" | "stable"
    },
    ...
  ]
}
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        String jsonString = response.text!.trim();
        if (jsonString.startsWith('```json')) {
          jsonString = jsonString.replaceAll('```json', '').replaceAll('```', '').trim();
        } else if (jsonString.startsWith('```')) {
          jsonString = jsonString.replaceAll('```', '').trim();
        }

        final Map<String, dynamic> jsonData = json.decode(jsonString);
        final List<dynamic> prixList = jsonData['prix'];

        final result = prixList.map((item) {
          TendancePrix tendance = TendancePrix.stable;
          if (item['tendance'] == 'hausse') tendance = TendancePrix.hausse;
          if (item['tendance'] == 'baisse') tendance = TendancePrix.baisse;

          return PrixReference(
            produit: item['produit'],
            prix: (item['valeur'] as num).toDouble(),
            unite: item['unite'],
            tendance: tendance,
          );
        }).toList();

        // Sauvegarder dans le cache
        await _saveToCache(jsonString);
        return result;
      }
      return cachedData;
    } catch (e) {
      debugPrint("Erreur AiPriceService : $e");
      return cachedData;
    }
  }

  static Future<void> _saveToCache(String jsonString) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_ai_prices', jsonString);
      await prefs.setString('cached_ai_prices_time', DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint("Erreur sauvegarde cache : $e");
    }
  }

  static Future<List<PrixReference>?> _getCachedPrices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('cached_ai_prices');
      if (jsonString == null) return null;

      final Map<String, dynamic> jsonData = json.decode(jsonString);
      final List<dynamic> prixList = jsonData['prix'];

      return prixList.map((item) {
        TendancePrix tendance = TendancePrix.stable;
        if (item['tendance'] == 'hausse') tendance = TendancePrix.hausse;
        if (item['tendance'] == 'baisse') tendance = TendancePrix.baisse;

        return PrixReference(
          produit: item['produit'],
          prix: (item['valeur'] as num).toDouble(),
          unite: item['unite'],
          tendance: tendance,
        );
      }).toList();
    } catch (e) {
      return null;
    }
  }
}
