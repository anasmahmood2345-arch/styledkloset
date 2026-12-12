import 'package:flutter/material.dart';

import '../models/outfit.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/outfit_card.dart';
import 'product_details_screen.dart';

class ExploreScreen extends StatefulWidget {
  final Set<String> savedIds;
  final ValueChanged<String> onToggleSaved;

  const ExploreScreen({
    super.key,
    required this.savedIds,
    required this.onToggleSaved,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _query = '';
  String _category = 'All';
  String _gender = 'All';

  int get _activeFilterCount =>
      (_category == 'All' ? 0 : 1) + (_gender == 'All' ? 0 : 1);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilters(List<Outfit> products) async {
    final categories =
        products
            .map((product) => product.category.trim())
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    var draftCategory = _category;
    var draftGender = _gender;

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.82,
            ),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            decoration: const BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filters',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setSheetState(() {
                        draftCategory = 'All';
                        draftGender = 'All';
                      }),
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          color: AppColors.plum,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'CATEGORY',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: ['All', ...categories].map((category) {
                        final selected = draftCategory == category;

                        return ChoiceChip(
                          label: Text(category),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.plum,
                          backgroundColor: AppColors.white,
                          side: BorderSide(
                            color: selected ? AppColors.plum : AppColors.line,
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => draftCategory = category),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'SHOP BY',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: ['All', 'Women', 'Men', 'Unisex'].map((gender) {
                    final selected = draftGender == gender;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Center(child: Text(gender)),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.plum,
                          backgroundColor: AppColors.white,
                          side: BorderSide(
                            color: selected ? AppColors.plum : AppColors.line,
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppColors.ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => draftGender = gender),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, {
                      'category': draftCategory,
                      'gender': draftGender,
                    }),
                    child: const Text('Show results'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _category = result['category'] ?? 'All';
        _gender = result['gender'] ?? 'All';
      });
    }
  }

  void _clearAll() {
    setState(() {
      _query = '';
      _searchController.clear();
      _category = 'All';
      _gender = 'All';
    });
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
      stream: ProductService.instance.watchProducts(),
      builder: (context, snapshot) {
        final products = snapshot.data ?? const <Outfit>[];

        final availableProducts = products
            .where((product) => product.imageUrl.trim().isNotEmpty)
            .toList();

        final results = availableProducts.where((outfit) {
          final categoryMatches =
              _category == 'All' || outfit.category == _category;

          final genderMatches =
              _gender == 'All' ||
              outfit.gender.toLowerCase() == _gender.toLowerCase();

          final searchable =
              '${outfit.title} ${outfit.subtitle} ${outfit.palette} '
                      '${outfit.occasion} ${outfit.brand} ${outfit.fabric} '
                      '${outfit.style} ${outfit.season} ${outfit.pattern}'
                  .toLowerCase();

          return categoryMatches &&
              genderMatches &&
              searchable.contains(_query.trim().toLowerCase());
        }).toList();

        return SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'THE LOOKBOOK',
                        style: TextStyle(
                          color: AppColors.plum,
                          fontSize: 10,
                          letterSpacing: 1.7,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Explore your style.',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 30,
                          height: 1.1,
                          letterSpacing: -1.1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Discover pieces from brands you love.',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 21),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _query = value),
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: 'Search clothes, brands, colours...',
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.muted,
                                ),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () => setState(() {
                                          _query = '';
                                          _searchController.clear();
                                        }),
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Material(
                            color: AppColors.plum,
                            borderRadius: BorderRadius.circular(15),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => _openFilters(availableProducts),
                              child: SizedBox(
                                width: 54,
                                height: 54,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    const Center(
                                      child: Icon(
                                        Icons.tune_rounded,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ),
                                    if (_activeFilterCount > 0)
                                      Positioned(
                                        right: -3,
                                        top: -4,
                                        child: Container(
                                          width: 19,
                                          height: 19,
                                          alignment: Alignment.center,
                                          decoration: const BoxDecoration(
                                            color: AppColors.orchid,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '$_activeFilterCount',
                                            style: const TextStyle(
                                              color: AppColors.ink,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_activeFilterCount > 0 || _query.isNotEmpty) ...[
                        const SizedBox(height: 13),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (_category != 'All')
                              _ActiveFilterChip(
                                label: _category,
                                onRemove: () =>
                                    setState(() => _category = 'All'),
                              ),
                            if (_gender != 'All')
                              _ActiveFilterChip(
                                label: _gender,
                                onRemove: () => setState(() => _gender = 'All'),
                              ),
                            if (_query.isNotEmpty)
                              _ActiveFilterChip(
                                label: 'Search: $_query',
                                onRemove: () => setState(() {
                                  _query = '';
                                  _searchController.clear();
                                }),
                              ),
                            TextButton(
                              onPressed: _clearAll,
                              child: const Text(
                                'Clear all',
                                style: TextStyle(
                                  color: AppColors.plum,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 25),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Expanded(
                            child: Text(
                              'The collection',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.7,
                              ),
                            ),
                          ),
                          Text(
                            '${results.length} items',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.plum),
                  ),
                )
              else if (results.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 13,
                      mainAxisSpacing: 16,
                      childAspectRatio: ratio,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final product = results[index];

                      return OutfitCard(
                        outfit: product,
                        isSaved: widget.savedIds.contains(product.id),
                        onToggleSaved: () => widget.onToggleSaved(product.id),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailsScreen(product: product),
                          ),
                        ),
                      );
                    }, childCount: results.length),
                  ),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(
                              color: AppColors.paleOrchid,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.search_off_rounded,
                              size: 32,
                              color: AppColors.plum,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No products found',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Try another search or adjust your filters.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton(
                            onPressed: _clearAll,
                            child: const Text('Clear search and filters'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _ActiveFilterChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 11, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.paleOrchid,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.plumDark,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 3),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: onRemove,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 14, color: AppColors.plum),
            ),
          ),
        ],
      ),
    );
  }
}
