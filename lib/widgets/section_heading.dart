import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionText;
  final VoidCallback? onAction;

  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(
              color: AppColors.ink, fontSize: 21, fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            )),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: const TextStyle(
                color: AppColors.muted, fontSize: 12, height: 1.4,
              )),
            ],
          ],
        )),
        if (actionText != null)
          TextButton(onPressed: onAction, child: Text(actionText!,
            style: const TextStyle(color: AppColors.oliveDark,
                fontWeight: FontWeight.w700, fontSize: 12))),
      ],
    );
  }
}
