import 'package:flutter/material.dart';

import '../models/outfit.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';

import 'explore_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final Set<String> _savedIds = <String>{};

  void _toggleSaved(String id) {
    setState(() {
      if (_savedIds.contains(id)) {
        _savedIds.remove(id);
      } else {
        _savedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      // 0 - Home
      HomeScreen(
        savedIds: _savedIds,
        onToggleSaved: _toggleSaved,
        onExploreTap: () => setState(() => _currentIndex = 1),
        onProfileTap: () => setState(() => _currentIndex = 4),
      ),

      // 1 - Explore
      ExploreScreen(savedIds: _savedIds, onToggleSaved: _toggleSaved),

      // 2 - Closet
      StreamBuilder<List<Outfit>>(
        stream: ProductService.instance.watchProducts(),
        builder: (context, snapshot) => SavedScreen(
          outfits: (snapshot.data ?? const <Outfit>[])
              .where((outfit) => _savedIds.contains(outfit.id))
              .toList(),
          savedIds: _savedIds,
          onToggleSaved: _toggleSaved,
        ),
      ),

      // 3 - Stylo (Blank for now)
      const _StyloScreen(),

      // 4 - Profile
      const ProfileScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: pages[_currentIndex],
        ),
      ),

      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(15, 5, 15, 10),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: .09),
                blurRadius: 28,
                offset: const Offset(0, 8),
              ),
            ],
          ),

          child: Row(
            children: [
              // Home
              _NavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
                selected: _currentIndex == 0,
                onTap: () => setState(() => _currentIndex = 0),
              ),

              // Explore
              _NavItem(
                icon: Icons.explore_outlined,
                activeIcon: Icons.explore_rounded,
                label: 'Explore',
                selected: _currentIndex == 1,
                onTap: () => setState(() => _currentIndex = 1),
              ),

              // Closet
              _NavItem(
                icon: Icons.checkroom_outlined,
                activeIcon: Icons.checkroom_rounded,
                label: 'Closet',
                selected: _currentIndex == 2,
                onTap: () => setState(() => _currentIndex = 2),
              ),

              // Stylo
              _NavItem(
                icon: Icons.auto_awesome_outlined,
                activeIcon: Icons.auto_awesome,
                label: 'Stylo',
                selected: _currentIndex == 3,
                onTap: () => setState(() => _currentIndex = 3),
              ),

              // Profile
              _NavItem(
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
                selected: _currentIndex == 4,
                onTap: () => setState(() => _currentIndex = 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Blank Stylo page for future recommendation features.
class _StyloScreen extends StatelessWidget {
  const _StyloScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: const SizedBox.expand(),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              vertical: 8,
              horizontal: selected ? 8 : 3,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.oliveDark : Colors.transparent,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? activeIcon : icon,
                  size: 21,
                  color: selected ? Colors.white : AppColors.muted,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? Colors.white : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
