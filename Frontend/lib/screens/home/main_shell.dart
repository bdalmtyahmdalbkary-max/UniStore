import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/utils/app_localizations.dart';
import '../../models/cart.dart';
import '../auth/login_screen.dart';
import '../cart/cart_screen.dart';
import '../favorites/favorites_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';

/// Signed-in shell holding the Home / Favorites / Cart / Profile tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;
  int _cartBadge = 0;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshCartBadge());
  }

  Future<void> _refreshCartBadge() async {
    final app = AppScope.of(context, listen: false);

    try {
      final CartSummary cart = await app.repository.cart();
      if (!mounted) return;
      setState(() => _cartBadge = cart.itemsCount);
    } catch (_) {
      // Badge is cosmetic; a failure must not block navigation.
    }
  }

  void _onTabChanged(int value) {
    setState(() => _index = value);

    if (value == 2) _refreshCartBadge();
    if (value == 3) {
      AppScope.of(context, listen: false).refreshProfile().catchError((_) {});
    }
  }

  /// After logout or a 401 the shell must stop showing guarded content.
  /// Guarded by [_leaving] so several rebuilds cannot push Login twice.
  void _leaveIfSignedOut() {
    if (_leaving) return;

    final app = AppScope.of(context, listen: false);
    if (app.isAuthenticated) return;

    _leaving = true;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final app = AppScope.of(context);

    if (!app.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _leaveIfSignedOut();
      });
    }

    // Keep the badge aligned with the profile counters returned by the API.
    final profileBadge = app.user?.cartItemsCount ?? 0;
    final badge = profileBadge > 0 ? profileBadge : _cartBadge;

    final pages = [
      const HomeScreen(),
      const FavoritesScreen(),
      const CartScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onTabChanged,
        height: 70,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border_rounded),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: l10n.navFavorites,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              child: const Icon(Icons.shopping_cart_rounded),
            ),
            label: l10n.navCart,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}