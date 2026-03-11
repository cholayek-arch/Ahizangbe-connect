import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'styles.dart';
import 'market.dart';
import 'mock_data.dart';
import 'l10n.dart';


/// --- EN-TÊTE DE L'ACCUEIL ---
class HomeHeader extends StatelessWidget {
  final String userName;
  const HomeHeader({super.key, required this.userName});

  @override
  Widget build(BuildContext context) {

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppStyles.padding, 10, AppStyles.padding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 20, height: 2,
                decoration: BoxDecoration(
                  color: AppColors.accentSage.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 8),
              Text(L10n.of(context).translate('welcome_back'),
                style: AppStyles.body(context).copyWith(
                  fontSize: 14,
                  color: AppColors.textLight(context),
                  fontWeight: FontWeight.w600,
                )
              ),
            ],
          ).animate().fadeIn(delay: 300.ms, duration: 600.ms),
          const SizedBox(height: 6),
          Text(userName,
            style: GoogleFonts.outfit(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: AppColors.accentSage,
              height: 1.1,
            )
          ).animate().fadeIn(duration: 800.ms).slideX(begin: -0.1),
        ],
      ),
    );
  }
}

/// --- BARRE DE RECHERCHE ---
class PremiumSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const PremiumSearchBar({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppStyles.padding),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      height: 55,
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.04),
              blurRadius: 15,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.accentSage),
          const SizedBox(width: 12),
          Expanded(child: TextField(
            decoration: InputDecoration(
              hintText: L10n.of(context).translate('search_hint'),
              hintStyle: AppStyles.body(context).copyWith(color: AppColors.textLight(context).withValues(alpha: 0.5)),
              border: InputBorder.none,
            ),
            onChanged: onChanged,
          )),
          Icon(Icons.tune_rounded, color: AppColors.accentSage.withValues(alpha: 0.5)),
        ],
      ),
    );
  }
}

/// --- BARRE DE FILTRE MARCHÉS ---
class MarketFilterBar extends StatelessWidget {
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;

  const MarketFilterBar({
    super.key,
    required this.activeFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final filters = [
      'all', 'Littoral', 'Ouémé', 'Atlantique', 'Zou', 
      'Couffo', 'Borgou', 'Collines', 'Mono', 'Plateau', 
      'Donga', 'Atacora', 'Alibori'
    ];

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isActive = filter == activeFilter;
          final displayName = filter == 'all' 
              ? L10n.of(context).translate('all_markets') 
              : filter;

          return GestureDetector(
            onTap: () => onFilterChanged(filter),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? AppColors.accentSage : AppColors.surface(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive ? AppColors.accentSage : AppColors.accentSage.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                displayName,
                style: AppStyles.body(context).copyWith(
                  color: isActive ? Colors.white : AppColors.textMain(context),
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


/// --- TICKER DE PRIX ---
class PriceTickerSection extends StatelessWidget {
  final bool isLoading;
  final ScrollController controller;
  final bool isPaused;
  final Function(bool) onPauseChanged;
  
  const PriceTickerSection({
    super.key, 
    required this.isLoading, 
    required this.controller,
    required this.isPaused,
    required this.onPauseChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppStyles.padding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(L10n.of(context).translate('daily_rates'), style: AppStyles.h2(context).copyWith(
                  fontSize: 16, color: AppColors.accentSage)),
              if (isLoading)
                const SizedBox(width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else
                const Icon(Icons.auto_awesome, color: AppColors.accentAmber, size: 18),
            ],
          ),
        ),
        const SizedBox(height: 15),
        SizedBox(
          height: 110,
          child: Listener(
            onPointerDown: (_) => onPauseChanged(true),
            onPointerUp: (_) => onPauseChanged(false),
            onPointerCancel: (_) => onPauseChanged(false),
            child: ListView.builder(
              controller: controller,
              scrollDirection: Axis.horizontal,
              // Permettre le défilement manuel (physics) au lieu de NeverScrollableScrollPhysics
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppStyles.padding),
              itemCount: MockData.prixQuotidiens.length * 10,
              itemBuilder: (context, index) {
                final item = MockData.prixQuotidiens[index % MockData.prixQuotidiens.length];
                return _PriceCard(item: item);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceCard extends StatelessWidget {
  final PrixReference item;
  const _PriceCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final bool isUp = item.tendance == TendancePrix.hausse;
    final bool isDown = item.tendance == TendancePrix.baisse;

    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accentSage.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(item.produit, style: AppStyles.body(context).copyWith(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain(context))),
          const SizedBox(height: 4),
          Row(
            children: [
              Text("${item.prix.toInt()} F", style: AppStyles.price(context).copyWith(fontSize: 16)),
              const Spacer(),
              Icon(
                isUp ? Icons.trending_up_rounded : (isDown ? Icons.trending_down_rounded : Icons.trending_flat_rounded),
                size: 16,
                color: isUp ? AppColors.hausse : (isDown ? AppColors.baisse : AppColors.stable),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// --- CARROUSEL MÉTÉO ---
class WeatherCarousel extends StatelessWidget {
  final ScrollController controller;
  final bool isPaused;
  final Function(bool) onPauseChanged;
  final Function(Marche) onMarketTap;

  const WeatherCarousel({
    super.key,
    required this.controller,
    required this.isPaused,
    required this.onPauseChanged,
    required this.onMarketTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 130,
      child: Listener(
        onPointerDown: (_) => onPauseChanged(true),
        onPointerUp: (_) => onPauseChanged(false),
        onPointerCancel: (_) => onPauseChanged(false),
        child: ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppStyles.padding),
          itemCount: MockData.tousLesMarches.length,
          itemBuilder: (context, index) {
            final market = MockData.tousLesMarches[index];
            return GestureDetector(
              onTap: () => onMarketTap(market),
              child: _WeatherCard(market: market)
                  .animate(key: ValueKey("weather-anim-${market.id}"))
                  .fadeIn(duration: 800.ms, delay: (index * 100).ms)
                  .slideX(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
            );
          },
        ),
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final Marche market;
  const _WeatherCard({required this.market});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accentSage, AppColors.accentSage.withValues(alpha: 0.8)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppStyles.borderRadius),
        boxShadow: [
          BoxShadow(color: AppColors.accentSage.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10, bottom: -10,
            child: Icon(Icons.cloud_rounded, size: 80, color: Colors.white.withValues(alpha: 0.1))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(begin: 0, end: 10, duration: 3.seconds, curve: Curves.easeInOut),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(market.nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.h2(context).copyWith(color: Colors.white, fontSize: 18)
                      ),
                      const SizedBox(height: 4),
                      Text("${market.lieu} • ${market.descriptionMeteo ?? 'Actualisation...'}",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.body(context).copyWith(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text("${market.temperature?.toInt() ?? '--'}°",
                  style: GoogleFonts.outfit(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
