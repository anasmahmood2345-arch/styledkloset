import 'dart:math';

import 'package:flutter/material.dart';

import '../models/outfit.dart';
import '../services/product_service.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../theme/app_theme.dart';
import '../widgets/outfit_card.dart';
import 'product_details_screen.dart';

class HomeScreen extends StatefulWidget {
  final Set<String> savedIds;
  final ValueChanged<String> onToggleSaved;
  final VoidCallback onExploreTap;
  final VoidCallback onProfileTap;

  const HomeScreen({
    super.key,
    required this.savedIds,
    required this.onToggleSaved,
    required this.onExploreTap,
    required this.onProfileTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Stream<List<Outfit>> _productsStream;

  int _shuffleSeed = DateTime.now().microsecondsSinceEpoch;

  Map<String, dynamic>? _weather;
  bool _weatherLoading = true;
  String? _weatherError;

  @override
  void initState() {
    super.initState();

    _productsStream = ProductService.instance.watchProducts();

    _loadWeather();
  }

  Future<void> _loadWeather() async {
    if (!mounted) return;

    setState(() {
      _weatherLoading = true;
      _weatherError = null;
    });

    try {
      final position = await LocationService.getCurrentLocation();

      final weather = await WeatherService.fetchWeather(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (!mounted) return;

      setState(() {
        _weather = weather;
        _weatherLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _weatherError = error.toString();
        _weatherLoading = false;
      });
    }
  }

  Future<void> _refreshProducts() async {
    setState(() {
      _shuffleSeed = DateTime.now().microsecondsSinceEpoch;
      _productsStream = ProductService.instance.watchProducts();
    });

    await Future.wait([
      _loadWeather(),
      Future<void>.delayed(const Duration(milliseconds: 500)),
    ]);
  }

  // Shuffle products inside each brand, then interleave brands.
  List<Outfit> _mixBrands(List<Outfit> products) {
    final random = Random(_shuffleSeed);
    final groups = <String, List<Outfit>>{};

    for (final product in products.where((p) => p.imageUrl.trim().isNotEmpty)) {
      final brand = product.brand.trim().isEmpty
          ? 'Other'
          : product.brand.trim();

      groups.putIfAbsent(brand, () => <Outfit>[]).add(product);
    }

    final brands = groups.keys.toList()..shuffle(random);

    for (final items in groups.values) {
      items.shuffle(random);
    }

    final mixed = <Outfit>[];
    var hasProducts = true;
    var round = 0;

    while (hasProducts) {
      hasProducts = false;

      for (final brand in brands) {
        final items = groups[brand]!;

        if (round < items.length) {
          mixed.add(items[round]);
          hasProducts = true;
        }
      }

      round++;
    }

    return mixed;
  }

  void _openProduct(Outfit product) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: product)),
    );
  }

  Widget _buildWeatherSection() {
    if (_weatherLoading) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.plum,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Getting your local weather...',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (_weatherError != null || _weather == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.muted,
              size: 25,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Weather is currently unavailable.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: _loadWeather,
              child: const Text(
                'Retry',
                style: TextStyle(color: AppColors.plum),
              ),
            ),
          ],
        ),
      );
    }

    final current = _weather!['current'] as Map<String, dynamic>;

    final temperature = current['temperature'];
    final feelsLike = current['feels_like'];
    final humidity = current['humidity'];
    final windSpeed = current['wind_speed'];

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.plum.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.plum,
                size: 17,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'LIVE WEATHER',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    color: AppColors.plum,
                  ),
                ),
              ),
              IconButton(
                onPressed: _loadWeather,
                tooltip: 'Refresh weather',
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppColors.muted,
                  size: 19,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.wb_cloudy_outlined,
                color: AppColors.plum,
                size: 38,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${temperature ?? '--'}°C',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Feels like ${feelsLike ?? '--'}°C',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _weatherDetail(
                  Icons.water_drop_outlined,
                  'Humidity',
                  '${humidity ?? '--'}%',
                ),
              ),
              Expanded(
                child: _weatherDetail(
                  Icons.air_rounded,
                  'Wind',
                  '${windSpeed ?? '--'} km/h',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weatherDetail(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.plum),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    final columns = width >= 1150
        ? 4
        : width >= 760
        ? 3
        : 2;

    final ratio = width >= 1150
        ? 0.76
        : width >= 760
        ? 0.68
        : 0.55;

    return StreamBuilder<List<Outfit>>(
      stream: _productsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load the product catalogue. '
                'Please check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.plum),
          );
        }

        final mixedProducts = _mixBrands(snapshot.data ?? const <Outfit>[]);

        final homeProducts = mixedProducts.take(16).toList();

        return SafeArea(
          child: RefreshIndicator(
            color: AppColors.plum,
            backgroundColor: AppColors.white,
            onRefresh: _refreshProducts,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                            color: AppColors.plum,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.checkroom_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'StyledKloset',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.7,
                                  color: AppColors.ink,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Your Style, Your Closet',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: AppColors.white,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: widget.onProfileTap,
                            child: const SizedBox(
                              width: 43,
                              height: 43,
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'THE STYLE EDIT',
                          style: TextStyle(
                            color: AppColors.plum,
                            fontSize: 10,
                            letterSpacing: 1.8,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 9),
                        const Text(
                          'Trending now.',
                          style: TextStyle(
                            fontSize: 31,
                            height: 1.1,
                            letterSpacing: -1.1,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Explore pieces from a mix of brands and styles.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Live weather section
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverToBoxAdapter(child: _buildWeatherSection()),
                ),

                if (homeProducts.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.checkroom_outlined,
                              size: 44,
                              color: AppColors.orchid,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No products available yet',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Products with working image URLs will appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 13,
                        mainAxisSpacing: 15,
                        childAspectRatio: ratio,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = homeProducts[index];

                        return OutfitCard(
                          outfit: product,
                          isSaved: widget.savedIds.contains(product.id),
                          onToggleSaved: () => widget.onToggleSaved(product.id),
                          onTap: () => _openProduct(product),
                        );
                      }, childCount: homeProducts.length),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
