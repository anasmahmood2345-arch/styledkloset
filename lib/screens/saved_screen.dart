import 'package:flutter/material.dart';

import '../models/outfit.dart';
import '../theme/app_theme.dart';
import '../widgets/outfit_card.dart';

class SavedScreen extends StatelessWidget {
  final List<Outfit> outfits;
  final Set<String> savedIds;
  final ValueChanged<String> onToggleSaved;

  const SavedScreen({
    super.key,
    required this.outfits,
    required this.savedIds,
    required this.onToggleSaved,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1150
        ? 4
        : width >= 760
        ? 3
        : 2;
    final ratio = width >= 760 ? .69 : .56;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 23, 22, 20),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          color: AppColors.paleTerracotta,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.checkroom_rounded,
                          color: AppColors.terracotta,
                        ),
                      ),
                      const SizedBox(width: 12),

                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YOUR CLOSET',
                              style: TextStyle(
                                fontSize: 9,
                                letterSpacing: 1.8,
                                color: AppColors.terracotta,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Your personalized closet.',
                              style: TextStyle(
                                fontSize: 23,
                                letterSpacing: -1,
                                fontWeight: FontWeight.w900,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Text(
                          '${outfits.length} saved',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.oliveDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (outfits.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 36,
                    vertical: 25,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 104,
                        height: 104,
                        decoration: const BoxDecoration(
                          color: AppColors.paleOlive,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.checkroom_outlined,
                          size: 43,
                          color: AppColors.oliveDark,
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Start your personalized closet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.6,
                          color: AppColors.ink,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Your saved outfits will be collected here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.55,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 17,
                  childAspectRatio: ratio,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final outfit = outfits[index];

                  return OutfitCard(
                    outfit: outfit,
                    isSaved: savedIds.contains(outfit.id),
                    onToggleSaved: () => onToggleSaved(outfit.id),
                  );
                }, childCount: outfits.length),
              ),
            ),
        ],
      ),
    );
  }
}
