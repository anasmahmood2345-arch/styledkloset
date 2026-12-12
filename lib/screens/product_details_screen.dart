import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/outfit.dart';
import '../theme/app_theme.dart';
import '../widgets/network_photo.dart';

class ProductDetailsScreen extends StatelessWidget {
  final Outfit product;
  const ProductDetailsScreen({super.key, required this.product});

  Future<void> _openProduct(BuildContext context) async {
    final uri = Uri.tryParse(product.productUrl);
    if (uri == null || !uri.hasScheme) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product link is not available.')),
      );
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the product website.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = <MapEntry<String, String>>[
      MapEntry('Brand', product.brand),
      MapEntry('Gender', product.gender),
      MapEntry('Category', product.category),
      MapEntry('Sizes', product.sizes),
      MapEntry('Colors', product.colors),
      MapEntry('Fabric', product.fabric),
      MapEntry('Style', product.style),
      MapEntry('Occasion', product.occasion),
      MapEntry('Season', product.season),
      MapEntry('Pattern', product.pattern),
      MapEntry('Fit', product.fit),
    ].where((entry) => entry.value.trim().isNotEmpty).toList();

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        title: const Text('Product details'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: .82,
              child: NetworkPhoto(url: product.imageUrl),
            ),
          ),
          const SizedBox(height: 20),
          Text(product.brand.toUpperCase(),
              style: const TextStyle(color: AppColors.terracotta, fontSize: 10,
                  letterSpacing: 1.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Text(product.title, style: const TextStyle(fontSize: 24,
              height: 1.15, fontWeight: FontWeight.w900, color: AppColors.ink)),
          const SizedBox(height: 9),
          Text('PKR ${product.pricePkr.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                  color: AppColors.oliveDark)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line)),
            child: Column(
              children: details.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 92, child: Text(entry.key,
                        style: const TextStyle(fontSize: 12,
                            color: AppColors.muted, fontWeight: FontWeight.w700))),
                    Expanded(child: Text(entry.value,
                        style: const TextStyle(fontSize: 12,
                            color: AppColors.ink, fontWeight: FontWeight.w700))),
                  ],
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(height: 52, child: FilledButton.icon(
            onPressed: product.productUrl.isEmpty ? null : () => _openProduct(context),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('View Original Product'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.oliveDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          )),
        ],
      ),
    );
  }
}
