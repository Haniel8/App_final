// ╔══════════════════════════════════════════════════════════════╗
// ║  BOTTOM NAV BAR  —  lib/widgets/bottom_nav_bar.dart         ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Shell con navegación inferior.                             ║
// ║  5 tabs: Inicio, Buscar, Reservas, Favoritos, Chat IA.      ║
// ║                                                              ║
// ║  Detecta la ruta activa con GoRouter para resaltar          ║
// ║  el tab correcto.                                           ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/constants.dart';

class BottomNavShell extends StatelessWidget {
  final Widget child;
  const BottomNavShell({super.key, required this.child});

  // Mapeo ruta → índice del tab
  static const _routes = ['/home', '/search', '/reservations', '/favorites', '/chat'];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final idx = _routes.indexWhere((r) => location.startsWith(r));
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _currentIndex(context);

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          child: NavigationBar(
            selectedIndex:    idx,
            backgroundColor:  Colors.white,
            surfaceTintColor: Colors.transparent,
            indicatorColor:   AppColors.primary.withOpacity(0.1),
            labelBehavior:    NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (i) => context.go(_routes[i]),
            destinations: const [
              NavigationDestination(
                icon:         Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: AppColors.primary),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon:         Icon(Icons.search),
                selectedIcon: Icon(Icons.search, color: AppColors.primary),
                label: 'Buscar',
              ),
              NavigationDestination(
                icon:         Icon(Icons.calendar_today_outlined),
                selectedIcon: Icon(Icons.calendar_today, color: AppColors.primary),
                label: 'Reservas',
              ),
              NavigationDestination(
                icon:         Icon(Icons.favorite_outline),
                selectedIcon: Icon(Icons.favorite, color: AppColors.primary),
                label: 'Favoritos',
              ),
              NavigationDestination(
                icon:         Icon(Icons.chat_bubble_outline),
                selectedIcon: Icon(Icons.chat_bubble, color: AppColors.primary),
                label: 'Chat IA',
              ),
            ],
          ),
        ),
      ),
    );
  }
}