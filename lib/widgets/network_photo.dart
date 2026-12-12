import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NetworkPhoto extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const NetworkPhoto({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    Widget photo = Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: AppColors.paleOlive,
          alignment: Alignment.center,
          child: const SizedBox(width: 22, height: 22,
            child: CircularProgressIndicator(strokeWidth: 2,
                color: AppColors.olive)),
        );
      },
      errorBuilder: (context, error, stackTrace) => Container(
        color: AppColors.paleOlive,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported_outlined,
            color: AppColors.olive, size: 34),
      ),
    );
    if (borderRadius != null) {
      photo = ClipRRect(borderRadius: borderRadius!, child: photo);
    }
    return photo;
  }
}
