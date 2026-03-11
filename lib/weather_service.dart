import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class WeatherService {

  static final String _apiKey =
      dotenv.env['WEATHER_API_KEY'] ?? "";

  static Future<WeatherResult?> getWeather(String city) async {

    final normalizedCity = _normalizeCity(city);
    final url = Uri.parse(
      "https://api.openweathermap.org/data/2.5/weather"
      "?q=$normalizedCity,BJ"
      "&appid=$_apiKey"
      "&units=metric"
      "&lang=fr"
    );

    try {

      final response = await http.get(url);

      if (response.statusCode != 200) {
        debugPrint("Erreur météo API : ${response.statusCode}");
        return null;
      }

      final data = json.decode(response.body);

      final temp = data["main"]["temp"];
      final condition = data["weather"][0]["description"];

      final icon = data["weather"][0]["icon"] as String;
      final isDay = icon.endsWith('d');

      return WeatherResult(
        temperature: (temp as num).toDouble(),
        condition: condition.toString(),
        isDay: isDay,
      );

    } catch (e) {
      debugPrint("Erreur météo : $e");
      return null;
    }
  }

  /// Récupère les prévisions toutes les 3h pour [targetDate] dans [city].
  /// Utilise l'endpoint /data/2.5/forecast d'OpenWeatherMap.
  static Future<List<WeatherHourly>> getForecast(
    String city,
    DateTime targetDate,
  ) async {
    final normalizedCity = _normalizeCity(city);
    final url = Uri.parse(
      "https://api.openweathermap.org/data/2.5/forecast"
      "?q=$normalizedCity,BJ"
      "&appid=$_apiKey"
      "&units=metric"
      "&lang=fr"
      "&cnt=40", // 5 jours × 8 créneaux/jour
    );

    try {
      final response = await http.get(url);
      if (response.statusCode != 200) {
        debugPrint("Erreur prévision API : ${response.statusCode}");
        return [];
      }

      final data = json.decode(response.body);
      final List items = data['list'] ?? [];

      final target = DateTime(targetDate.year, targetDate.month, targetDate.day);

      final List<WeatherHourly> result = [];
      for (final item in items) {
        final dt = DateTime.fromMillisecondsSinceEpoch(
          (item['dt'] as int) * 1000,
        );
        final dayOnly = DateTime(dt.year, dt.month, dt.day);
        if (dayOnly != target) continue;

        final icon = (item['weather'][0]['icon'] as String);
        result.add(WeatherHourly(
          time: dt,
          temperature: (item['main']['temp'] as num).toDouble(),
          tempMin: (item['main']['temp_min'] as num).toDouble(),
          tempMax: (item['main']['temp_max'] as num).toDouble(),
          condition: item['weather'][0]['description'] as String,
          isDay: icon.endsWith('d'),
          humidity: (item['main']['humidity'] as num).toInt(),
          windSpeed: (item['wind']['speed'] as num).toDouble(),
        ));
      }
      return result;
    } catch (e) {
      debugPrint("Erreur prévision : $e");
      return [];
    }
  }

  static String _normalizeCity(String city) {
    // Mapping manuel pour les villes récalcitrantes sur OpenWeatherMap.
    // Adjarra et Avrankou sont des sous-communes sans station OWM :
    //   → mappées sur des villes proches reconnues par l'API.
    final Map<String, String> manualMapping = {
      'Klouékanmè': 'Aplahoue', // Klouekanmey inconnu → Aplahoué (~15km)
      'Glazoué': 'Dassa-Zoume', // Glazoue inconnu → Dassa-Zoumè (~25km)
      'Kouandé': 'Natitingou',  // Kouande inconnu → Natitingou (~50km)
      'Dassa-Zoumè': 'Dassa-Zoume',
      'Malanville': 'Malanville',
      'Banikoara': 'Banikoara',
      'Aplahoué': 'Aplahoue',
      'Tanguiéta': 'Tanguieta',
      'Bembèrèkè': 'Bembereke',
      'Bassila': 'Bassila',
      'Kandi': 'Kandi',
      'Porto-Novo': 'Porto-Novo',
      'Lokossa': 'Lokossa',
      'Dogbo': 'Dogbo',
      'Adjarra': 'Adjohoun',
      'Avrankou': 'Sakete',
      'Grand-Popo': 'Come',     // Grand-Popo inconnu → Comè (~18km)
      'Segbana': 'Kandi',       // Segbana inconnu → Kandi (~80km)
      'Ségbana': 'Kandi',
      'Athiémé': 'Lokossa',     // Athiémé inconnu → Lokossa (~10km)
      'Zagnanado': 'Cove',      // Zagnanado inconnu → Cové (~5km)
      'Ouèssè': 'Savalou',      // Ouèssè inconnu → Savalou (~60km)
      'Cobly': 'Tanguieta',     // Cobly inconnu → Tanguiéta (~45km)
      'Zinvié': 'Abomey-Calavi',// Zinvié inconnu → Abomey-Calavi (~15km)
      'Ouando': 'Porto-Novo',   // Ouando (quartier) → Porto-Novo
      'Azovè': 'Aplahoue',      // Azovè inconnu → Aplahoué (~10km)
    };

    if (manualMapping.containsKey(city)) {
      return manualMapping[city]!;
    }

    return city
        .replaceAll('è', 'e')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('ï', 'i')
        .replaceAll('ô', 'o')
        .replaceAll('û', 'u')
        .replaceAll('-', ' ');
  }
}

class WeatherResult {
  final double temperature;
  final String condition;
  final bool isDay;

  WeatherResult({
    required this.temperature,
    required this.condition,
    required this.isDay,
  });
}

/// Prévision météo pour un créneau horaire (toutes les 3h)
class WeatherHourly {
  final DateTime time;
  final double temperature;
  final double tempMin;
  final double tempMax;
  final String condition;
  final bool isDay;
  final int humidity;
  final double windSpeed;

  WeatherHourly({
    required this.time,
    required this.temperature,
    required this.tempMin,
    required this.tempMax,
    required this.condition,
    required this.isDay,
    required this.humidity,
    required this.windSpeed,
  });
}
