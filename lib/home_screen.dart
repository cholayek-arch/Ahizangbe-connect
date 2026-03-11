import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'market.dart';
import 'mock_data.dart';
import 'market_card.dart';
import 'weather_service.dart';
import 'ai_price_service.dart';
import 'weather_forecast_sheet.dart';
import 'notification_service.dart';
import 'notifications_center.dart';
import 'l10n.dart';
import 'home_widgets.dart';
import 'app_constants.dart';
import 'styles.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenNotifications;
  final int unreadCount;

  const HomeScreen({
    super.key,
    required this.onOpenNotifications,
    this.unreadCount = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  String _activeFilter = 'all';
  bool _isLoadingPrices = true;
  String _userSearch = "";

  Timer? _weatherTimer;
  Timer? _priceTimer;
  Timer? _simulationTimer;

  final ScrollController _priceController = ScrollController();
  final ScrollController _weatherScrollController = ScrollController();

  final List<String> _subscribedIds = [];
  final List<String> _favoriteIds = [];

  String _userName = 'Utilisateur'; // Nom par défaut

  final Map<String, WeatherResult> _weatherCache = {};

  bool _isWeatherPaused = false;
  bool _isPricePaused = false;

  /// ================= INIT =================

  @override
  void initState() {
    super.initState();

    _loadPersistedLists().then((_) {
      _loadWeatherForAllMarkets();
      _fetchRealPricesFromAI();
    });

    // ── B1 : les timers n'appellent plus setState ─────────────────────
    // Les ScrollControllers sont manipulés directement (pas de rebuild UI).

    _priceTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted) return;
      if (_isPricePaused) return;
      if (!_priceController.hasClients) return;
      final max = _priceController.position.maxScrollExtent;
      final current = _priceController.offset;
      if (current >= max) {
        _priceController.jumpTo(0);
      } else {
        _priceController.jumpTo(current + 1);
      }
    });

    _simulationTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      _simulateRealTimePrices();
    });

    _weatherTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_isWeatherPaused) return;
      if (!_weatherScrollController.hasClients) return;
      final max = _weatherScrollController.position.maxScrollExtent;
      final current = _weatherScrollController.offset;
      if (current >= max) {
        _weatherScrollController.jumpTo(0);
      } else {
        _weatherScrollController.jumpTo(current + 0.5);
      }
    });
  }

  @override
  void dispose() {
    _weatherTimer?.cancel();
    _priceTimer?.cancel();
    _simulationTimer?.cancel();
    _priceController.dispose();
    _weatherScrollController.dispose();
    super.dispose();
  }

  // ── PERSISTANCE ──────────────────────────────────────────────

  Future<void> _loadPersistedLists() async {
    final prefs = await SharedPreferences.getInstance();
    final favs = prefs.getStringList(AppConstants.kFavoriteIds) ?? [];
    final subs = prefs.getStringList(AppConstants.kSubscribedIds) ?? [];
    final name = prefs.getString(AppConstants.kUserName);
    
    // Fallback : si rien de persisted, lire les marquages initiaux du mock
    if (favs.isEmpty) {
      for (var m in MockData.tousLesMarches) {
        if (m.estAime) favs.add(m.id);
      }
    }
    setState(() {
      _favoriteIds
        ..clear()
        ..addAll(favs);
      _subscribedIds
        ..clear()
        ..addAll(subs);
      _userName = name ?? L10n.of(context).translate('default_user_name');
    });
  }

  Future<void> _persistLists() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.kFavoriteIds, _favoriteIds);
    await prefs.setStringList(AppConstants.kSubscribedIds, _subscribedIds);
  }

  // ── PRIX ─────────────────────────────────────────────────────

  Future<void> _fetchRealPricesFromAI() async {
    try {
      final prices = await AiPriceService.getMarketPrices()
          .timeout(const Duration(seconds: 15));

      if (mounted && prices != null && prices.isNotEmpty) {
        setState(() {
          MockData.prixQuotidiens = prices;
          _isLoadingPrices = false;
        });
      } else if (mounted) {
        _useFallbackPrices();
      }
    } catch (e) {
      debugPrint("Erreur de récupération des prix: $e");  // Q2
      if (mounted) _useFallbackPrices();
    }
  }

  void _useFallbackPrices() {
    setState(() {
      MockData.prixQuotidiens = [
        PrixReference(produit: "Maïs (Sac)", prix: 18500, unite: "Sac", tendance: TendancePrix.stable),
        PrixReference(produit: "Gari (Bassine)", prix: 4200, unite: "Bassine", tendance: TendancePrix.baisse),
        PrixReference(produit: "Huile (25L)", prix: 22000, unite: "25L", tendance: TendancePrix.stable),
        PrixReference(produit: "Riz (50kg)", prix: 28500, unite: "50kg", tendance: TendancePrix.hausse),
      ];
      _isLoadingPrices = false;
    });
  }

  void _simulateRealTimePrices() {
    final rand = Random();
    setState(() {
      for (var p in MockData.prixQuotidiens) {
        if (rand.nextDouble() < 0.3) {
          final variation = (rand.nextDouble() * 0.04) - 0.02;
          final newPrix = p.prix * (1 + variation);
          p.tendance = newPrix > p.prix ? TendancePrix.hausse : TendancePrix.baisse;
          p.prix = newPrix;
        }
      }
    });
  }

  /// ================= WEATHER ENGINE =================

  Future<void> _loadWeatherForAllMarkets() async {

    final List<Future<void>> jobs = [];

    for (final marche in MockData.tousLesMarches) {

      if (_weatherCache.containsKey(marche.lieu)) {
        final cached = _weatherCache[marche.lieu]!;
        marche.temperature = cached.temperature;
        marche.meteo = _convertWeather(cached.condition);
        marche.descriptionMeteo = cached.condition;
        marche.isDay = cached.isDay;
        continue;
      }

      jobs.add(
        WeatherService.getWeather(marche.lieu).then((result) {
          if (!mounted) return;
          if (result != null) {
            _weatherCache[marche.lieu] = result;
            setState(() {
              marche.temperature = result.temperature;
              marche.meteo = _convertWeather(result.condition);
              marche.descriptionMeteo = result.condition;
              marche.isDay = result.isDay;
            });
            debugPrint("Météo chargée pour ${marche.nom}: ${result.temperature}°C");  // Q2
          }
        }),
      );
    }

    await Future.wait(jobs);
  }

  /// ================= UTILITIES =================

  TypeMeteo _convertWeather(String condition) {
    final c = condition.toLowerCase();
    if (c.contains("dégagé") || c.contains("clair") || c.contains("soleil")) return TypeMeteo.ensoleille;
    if (c.contains("nuage") || c.contains("couvert")) return TypeMeteo.nuageux;
    if (c.contains("pluie") || c.contains("bruine") || c.contains("orage") || c.contains("averse")) return TypeMeteo.pluvieux;
    if (c.contains("vent") || c.contains("brise")) return TypeMeteo.venteux;
    return TypeMeteo.nuageux;
  }

  /// ================= FAVORIS / ABONNEMENTS =================

  void _toggleFavorite(String marketId) {
    setState(() {
      final isNowFavorite = !_favoriteIds.contains(marketId);
      if (isNowFavorite) {
        _favoriteIds.add(marketId);
      } else {
        _favoriteIds.remove(marketId);
      }
      final marketName = MockData.tousLesMarches.firstWhere((m) => m.id == marketId).nom;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${isNowFavorite ? '+' : '-'} $marketName ${L10n.of(context).translate(isNowFavorite ? 'favorites_added' : 'favorites_removed')}"),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    });
    _persistLists();   // D2 – sauvegarde après chaque changement
  }

  void _toggleSubscribe(String marketId) {
    setState(() {
      final isSubscribed = !_subscribedIds.contains(marketId);
      final market = MockData.tousLesMarches.firstWhere((m) => m.id == marketId);
      final l10n = L10n.of(context);

      if (isSubscribed) {
        _subscribedIds.add(marketId);
        NotificationService.scheduleMarketNotifications(market: market, l10n: l10n);
      } else {
        _subscribedIds.remove(marketId);
        NotificationService.cancelMarketNotifications(marketId);
      }

      NotificationService.sendNotification(
        context: context,
        title: l10n.translate(isSubscribed ? 'notifications_enabled' : 'notifications_disabled'),
        body: isSubscribed
            ? "${l10n.translate('notifications_desc_enabled')} ${market.nom}."
            : "${l10n.translate('notifications_desc_disabled')} ${market.nom}.",
        icon: isSubscribed
            ? Icons.notifications_active_rounded
            : Icons.notifications_off_rounded,
        onViewPressed: () => _openNotificationsCenter(context),
      );
    });
    _persistLists();
  }

  // ── Q8 : Voir tout – bottom sheet listant tous les marchés avec météo ──

  /// Ouvre le centre de notifications dans un bottom sheet plein-écran.
  Future<void> _openNotificationsCenter(BuildContext ctx) {
    return showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.97,
        builder: (_, ctrl) => NotificationsCenter(),
      ),
    );
  }

  // ── Q8 : Voir tout – bottom sheet listant tous les marchés avec météo ──

  void _openAllMarketsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, ctrl) => Container(
          decoration: BoxDecoration(
            color: AppColors.surface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Handle
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 8),
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textLight(context).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Text(L10n.of(context).translate('all_markets_weather'),
                    style: AppStyles.h2(context)),
              ),
              Expanded(
                child: ListView.builder(
                  controller: ctrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: MockData.tousLesMarches.length,
                  itemBuilder: (_, i) {
                    final m = MockData.tousLesMarches[i];
                    return GestureDetector(
                      onTap: () => _openForecast(context, m),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.background(context),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Icon(_getWeatherIconData(m.meteo),
                                color: AppColors.accentSage, size: 24),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.nom,
                                      style: AppStyles.body(context).copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textMain(context))),
                                  Text(m.lieu,
                                      style: AppStyles.body(context)
                                          .copyWith(fontSize: 12)),
                                ],
                              ),
                            ),
                            Text(
                              "${m.temperature?.toInt() ?? '--'}°",
                              style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textMain(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getWeatherIconData(TypeMeteo? m) {
    switch (m) {
      case TypeMeteo.ensoleille: return Icons.wb_sunny_rounded;
      case TypeMeteo.nuageux:   return Icons.cloud_rounded;
      case TypeMeteo.pluvieux:  return Icons.grain_rounded;
      case TypeMeteo.venteux:   return Icons.air_rounded;
      default:                  return Icons.cloud_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredMarkets = MockData.tousLesMarches.where((m) {
      final nomMatch = m.nom.toLowerCase().contains(_userSearch.toLowerCase());
      final lieuMatch = m.lieu.toLowerCase().contains(_userSearch.toLowerCase());
      final matchesFilter = _activeFilter == 'all' || m.departement == _activeFilter;
      return matchesFilter && (nomMatch || lieuMatch);
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accentSage,
          backgroundColor: AppColors.surface(context),
          onRefresh: () async {
            await _loadWeatherForAllMarkets();
            await _fetchRealPricesFromAI();
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              // --- STATIC SLIVER APP BAR ---
              SliverAppBar(
                pinned: true,
                floating: false,
                elevation: 0,
                scrolledUnderElevation: 2,
                backgroundColor: AppColors.background(context),
                surfaceTintColor: AppColors.background(context),
                expandedHeight: 80,
                toolbarHeight: 70,
                automaticallyImplyLeading: false,
                title: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(L10n.of(context).translate('app_name'),
                      style: AppStyles.h1(context).copyWith(
                        fontSize: 24,
                        letterSpacing: -0.5,
                        fontWeight: FontWeight.w900,
                      )
                    ),
                  ),
                ),
                actions: [
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () async {
                      SystemSound.play(SystemSoundType.click);
                      HapticFeedback.mediumImpact();
                      await _openNotificationsCenter(context);
                      if (mounted) setState(() {}); // refresh badge after closing
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppStyles.padding),
                      child: _buildNotificationBell(),
                    ),
                  ),
                ],
              ),

              // --- DETACHED WELCOME MESSAGE ---
              SliverToBoxAdapter(
                child: HomeHeader(userName: _userName),
              ),

              // --- SEARCH BAR ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: PremiumSearchBar(onChanged: (v) => setState(() => _userSearch = v)),
                ).animate().fadeIn(delay: 200.ms),
              ),

              // --- FILTERS ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 15, left: AppStyles.padding),
                  child: MarketFilterBar(
                    activeFilter: _activeFilter,
                    onFilterChanged: (filter) => setState(() => _activeFilter = filter),
                  ),
                ).animate().fadeIn(delay: 250.ms),
              ),

              // --- WEATHER SCROLL ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppStyles.padding),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(L10n.of(context).translate('weather_section'), style: AppStyles.h2(context).copyWith(fontSize: 16)),
                            TextButton(
                              onPressed: _openAllMarketsSheet,
                              child: Text(L10n.of(context).translate('view_all'), style: AppStyles.body(context).copyWith(
                                  color: AppColors.accentSage, fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      WeatherCarousel(
                        controller: _weatherScrollController,
                        isPaused: _isWeatherPaused,
                        onPauseChanged: (paused) => setState(() => _isWeatherPaused = paused),
                        onMarketTap: (marche) => _openForecast(context, marche),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 300.ms),
              ),

              // --- PRICE TICKER ---
              SliverToBoxAdapter(
                child: PriceTickerSection(
                  isLoading: _isLoadingPrices,
                  controller: _priceController,
                  isPaused: _isPricePaused,
                  onPauseChanged: (paused) => setState(() => _isPricePaused = paused),
                ).animate().fadeIn(delay: 400.ms),
              ),

              // --- MARKET LIST ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppStyles.padding, 40, AppStyles.padding, 15),
                  child: Text(L10n.of(context).translate('popular_markets'), style: AppStyles.h2(context)),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppStyles.padding),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final market = filteredMarkets[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _buildMarketCard(market),
                      ).animate(key: ValueKey(market.id)).fadeIn(duration: 400.ms).slideX(begin: 0.01);
                    },
                    childCount: filteredMarkets.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationBell() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.3 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.notifications_none_rounded, color: AppColors.textMain(context)),
          if (NotificationService.unreadCount > 0)
            Positioned(
              right: -2, top: -2,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: AppColors.accentAmber, shape: BoxShape.circle),
                child: Text(
                  NotificationService.unreadCount.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }



  void _openForecast(BuildContext context, Marche market) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WeatherForecastSheet(market: market),
    );
  }


  Widget _buildMarketCard(Marche market) {
    return MarketCard(
      market: market,
      isSubscribed: _subscribedIds.contains(market.id),
      onSubscribe: () => _toggleSubscribe(market.id),
      isFavorite: _favoriteIds.contains(market.id),
      onFavorite: () => _toggleFavorite(market.id),
    );
  }
}
