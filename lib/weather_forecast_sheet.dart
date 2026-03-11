import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'market.dart';
import 'weather_service.dart';
import 'styles.dart';
import 'l10n.dart';

/// BottomSheet de prévisions météo heure par heure
/// pour le jour du prochain marché.
class WeatherForecastSheet extends StatefulWidget {
  final Marche market;

  const WeatherForecastSheet({super.key, required this.market});

  @override
  State<WeatherForecastSheet> createState() => _WeatherForecastSheetState();
}

class _WeatherForecastSheetState extends State<WeatherForecastSheet> {
  List<WeatherHourly>? _forecasts;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadForecast();
  }

  Future<void> _loadForecast() async {
    try {
      final targetDate = widget.market.currentNextMarketDate;
      final data = await WeatherService.getForecast(widget.market.lieu, targetDate)
          .timeout(const Duration(seconds: 15));
      if (mounted) {
        setState(() {
          _forecasts = data;
          _loading = false;
          if (data.isEmpty) _error = L10n.of(context).translate('no_forecast_available');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = L10n.of(context).translate('error_load_forecast');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final market = widget.market;
    final targetDate = market.currentNextMarketDate;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Résumé statistique
    double? minTemp, maxTemp, avgHumidity, avgWind;
    if (_forecasts != null && _forecasts!.isNotEmpty) {
      minTemp = _forecasts!.map((f) => f.tempMin).reduce((a, b) => a < b ? a : b);
      maxTemp = _forecasts!.map((f) => f.tempMax).reduce((a, b) => a > b ? a : b);
      avgHumidity = _forecasts!.map((f) => f.humidity.toDouble()).reduce((a, b) => a + b) / _forecasts!.length;
      avgWind = _forecasts!.map((f) => f.windSpeed).reduce((a, b) => a + b) / _forecasts!.length;
    }

    final days = [
      "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"
    ];
    final months = [
      "Jan", "Fév", "Mars", "Avr", "Mai", "Juin", "Juil", "Août", "Sep", "Oct", "Nov", "Déc"
    ];
    // Note: In a real app we'd localize days/months too, but let's keep it simple for now or use Intl.
    // Given the current l10n.dart structure, we'll keep these for now but localize the rest.
    
    final dateLabel = "${days[targetDate.weekday - 1]} ${targetDate.day} ${months[targetDate.month - 1]}";

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        
        // Tailles adaptatives
        final padding = (w * 0.05).clamp(12.0, 24.0); // Réduit un peu le padding max
        final titleSize = (w * 0.05).clamp(16.0, 22.0);
        final labelSize = (w * 0.03).clamp(10.0, 13.0);
        final tempBigSize = (w * 0.09).clamp(28.0, 42.0);
        final iconHeaderSize = (w * 0.07).clamp(22.0, 30.0);
        final statIconSize = (w * 0.05).clamp(18.0, 22.0);
        final hourlyCardWidth = (w * 0.22).clamp(80.0, 100.0);
        final hourlyCardHeight = (w * 0.4).clamp(140.0, 170.0);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Padding(
                  padding: const EdgeInsets.only(top: 12),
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
                  padding: EdgeInsets.fromLTRB(padding, 20, padding, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center, // Aligné au centre pour éviter les décalages visuels
                    children: [
                      // Icône météo
                      Container(
                        padding: EdgeInsets.all(padding * 0.4),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.accentSage, AppColors.accentSage.withValues(alpha: 0.7)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          _getWeatherIcon(market.meteo),
                          color: Colors.white,
                          size: iconHeaderSize,
                        ),
                      ),
                      SizedBox(width: padding * 0.5),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              L10n.of(context).translate('weather_market_title'),
                              style: AppStyles.body(context).copyWith(
                                color: AppColors.accentSage,
                                fontWeight: FontWeight.bold,
                                fontSize: labelSize * 0.85,
                              ),
                            ),
                            Text(
                              market.nom,
                              style: AppStyles.h2(context).copyWith(fontSize: titleSize),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.calendar_today_rounded, size: labelSize, color: AppColors.accentSage),
                                    const SizedBox(width: 4),
                                    Text(
                                      dateLabel,
                                      style: AppStyles.body(context).copyWith(
                                        fontSize: labelSize, color: AppColors.accentSage, fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.location_on_rounded, size: labelSize),
                                    const SizedBox(width: 2),
                                    Text(market.lieu, style: AppStyles.body(context).copyWith(fontSize: labelSize)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (market.temperature != null)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: w * 0.15),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                "${market.temperature!.toInt()}°",
                                style: GoogleFonts.outfit(
                                  fontSize: tempBigSize, fontWeight: FontWeight.w900,
                                  color: AppColors.textMain(context),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── CONTENU ─────────────────────────────────────────
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(color: AppColors.accentSage, strokeWidth: 2.5),
                        const SizedBox(height: 16),
                        Text(L10n.of(context).translate('loading_forecast'),
                          style: TextStyle(color: AppColors.accentSage, fontSize: labelSize)),
                      ],
                    ),
                  )
                else if (_error != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(padding, 16, padding, 40),
                    child: Column(
                      children: [
                        Icon(Icons.cloud_off_rounded, size: padding * 2, color: AppColors.textLight(context).withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center,
                          style: AppStyles.body(context).copyWith(color: AppColors.textLight(context), fontSize: labelSize)),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () { setState(() { _loading = true; _error = null; }); _loadForecast(); },
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(L10n.of(context).translate('retry_button')),
                          style: FilledButton.styleFrom(backgroundColor: AppColors.accentSage),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // ── RÉSUMÉ STATS (Correction Overflow: Wrap au lieu de Row) ────────────────────────────
                  if (minTemp != null)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: padding),
                      child: Wrap(
                        alignment: WrapAlignment.spaceEvenly,
                        spacing: padding,
                        runSpacing: 16,
                        children: [
                          _buildStat(context, Icons.thermostat_rounded, "${minTemp.toInt()}°", "Min", statIconSize, labelSize),
                          _buildStat(context, Icons.thermostat_rounded, "${maxTemp!.toInt()}°", "Max", statIconSize, labelSize, hot: true),
                          _buildStat(context, Icons.water_drop_outlined, "${avgHumidity!.toInt()}%", L10n.of(context).translate('humidity_label'), statIconSize, labelSize),
                          _buildStat(context, Icons.air_rounded, "${avgWind!.toStringAsFixed(1)} m/s", L10n.of(context).translate('wind_label'), statIconSize, labelSize),
                        ],
                      ).animate().fadeIn(duration: 400.ms),
                    ),

                  const SizedBox(height: 32),

                  // Séparateur titre
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: padding),
                    child: Row(
                      children: [
                        Text(L10n.of(context).translate('forecast_3h_title'),
                          style: AppStyles.body(context).copyWith(
                            fontWeight: FontWeight.bold, fontSize: labelSize,
                            color: AppColors.textLight(context),
                          )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── LISTE HORAIRE ─────────────────────────────
                  SizedBox(
                    height: hourlyCardHeight,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: padding),
                      itemCount: _forecasts!.length,
                      itemBuilder: (ctx, i) {
                        final f = _forecasts![i];
                        return _buildHourlyCard(context, f, isDark, i, hourlyCardWidth, labelSize)
                            .animate().fadeIn(delay: (i * 60).ms).slideX(begin: 0.1, end: 0);
                      },
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStat(BuildContext context, IconData icon, String value, String label, double iconSize, double labelSize, {bool hot = false}) {
    final color = hot ? const Color(0xFFFF6B35) : AppColors.accentSage;
    // Utiliser un SizedBox pour garantir une largeur constante dans le Wrap si besoin, ou laisser couler
    return Container(
      constraints: BoxConstraints(minWidth: 60),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(iconSize * 0.4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: iconSize),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: GoogleFonts.outfit(fontSize: labelSize * 1.2, fontWeight: FontWeight.w800, color: AppColors.textMain(context))),
          ),
          Text(label, style: AppStyles.body(context).copyWith(fontSize: labelSize * 0.8, color: AppColors.textLight(context))),
        ],
      ),
    );
  }

  Widget _buildHourlyCard(BuildContext context, WeatherHourly f, bool isDark, int index, double width, double labelSize) {
    final h = f.time.hour.toString().padLeft(2, '0');
    return Container(
      width: width,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: f.isDay
            ? AppColors.accentSage.withValues(alpha: isDark ? 0.2 : 0.08)
            : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: f.isDay
              ? AppColors.accentSage.withValues(alpha: 0.2)
              : AppColors.textLight(context).withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Heure
          Text("$h:00",
            style: GoogleFonts.outfit(
              fontSize: labelSize, fontWeight: FontWeight.w700,
              color: f.isDay ? AppColors.accentSage : AppColors.textLight(context),
            )),
          const SizedBox(height: 8),
          // Icône
          Icon(
            f.isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            size: labelSize * 2.2,
            color: f.isDay ? const Color(0xFFFFB74D) : const Color(0xFF78909C),
          ),
          const SizedBox(height: 8),
          // Température
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text("${f.temperature.toInt()}°",
              style: GoogleFonts.outfit(
                fontSize: labelSize * 1.6, fontWeight: FontWeight.w900,
                color: AppColors.textMain(context),
              )),
          ),
          const SizedBox(height: 4),
          // Description courte
          Expanded( // Utiliser Expanded pour forcer le texte à rester dans le card si verticalement trop long
            child: Center(
              child: Text(
                _shortCondition(f.condition),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppStyles.body(context).copyWith(fontSize: labelSize * 0.75, color: AppColors.textLight(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getWeatherIcon(TypeMeteo? m) {
    switch (m) {
      case TypeMeteo.ensoleille: return Icons.wb_sunny_rounded;
      case TypeMeteo.nuageux:   return Icons.cloud_rounded;
      case TypeMeteo.pluvieux:  return Icons.grain_rounded;
      case TypeMeteo.venteux:   return Icons.air_rounded;
      default:                  return Icons.cloud_rounded;
    }
  }

  String _shortCondition(String s) {
    if (s.isEmpty) return '';
    final cap = s[0].toUpperCase() + s.substring(1);
    return cap.length > 18 ? '${cap.substring(0, 16)}…' : cap;
  }
}
